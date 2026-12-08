//
//  TabSelectionView.swift
//  boringNotch
//
//  Created by Hugo Persson on 2024-08-25.
//

import Defaults
import SwiftUI

struct TabModel: Identifiable {
    let id = UUID()
    let label: String
    let icon: String
    let view: NotchViews
}

struct TabSelectionView: View {
    @ObservedObject var coordinator = BoringViewCoordinator.shared
    @Default(.boringShelf) private var showShelf
    @Default(.showTimerModule) private var showTimer
    @Default(.enableAirPodsWidget) private var showAirPods
    @Default(.airPodsDebugAlwaysShow) private var airPodsDebugAlwaysShow
    @Default(.enableStatsFeature) private var showStats
    @ObservedObject private var airPods = AirPodsManager.shared
    @Default(.tabSwitchOnHover) private var tabSwitchOnHover
    @Namespace var animation

    // Cambio de pestaña al pasar el cursor (comportamiento de Atoll, GPL-3.0).
    /// Pestaña sobre la que descansa el cursor.
    @State private var hoveredTab: NotchViews?
    /// El notch se abre con el cursor ya encima de la barra: el primer hover no
    /// es una elección, así que se ignora hasta que termina de abrirse.
    @State private var hoverArmed = false
    private let hoverDwell = Duration.milliseconds(150)
    private let hoverArmingDelay = Duration.milliseconds(500)

    var body: some View {
        HStack(spacing: 2) {
            ForEach(visibleTabs) { tab in
                let selected = coordinator.currentView == tab.view
                TabButton(label: tab.label, icon: tab.icon, selected: selected) {
                    select(tab.view)
                }
                .frame(height: 26)
                .foregroundStyle(selected ? .white : .gray)
                .background {
                    if selected {
                        Capsule()
                            .fill(Color(nsColor: .secondarySystemFill))
                            .matchedGeometryEffect(id: "capsule", in: animation)
                    } else {
                        Capsule()
                            .fill(Color.clear)
                            .matchedGeometryEffect(id: "capsule", in: animation)
                            .hidden()
                    }
                }
                .contentShape(Capsule())
                .onHover { inside in
                    guard tabSwitchOnHover else { return }
                    if inside {
                        hoveredTab = tab.view
                    } else if hoveredTab == tab.view {
                        hoveredTab = nil
                    }
                }
                .help(tab.label)
            }
        }
        .clipShape(Capsule())
        .task {
            hoverArmed = false
            try? await Task.sleep(for: hoverArmingDelay)
            guard !Task.isCancelled else { return }
            hoverArmed = true
        }
        // Moverse a otro icono cancela el cambio pendiente: solo gana el icono
        // en el que el cursor se detiene.
        .task(id: hoveredTab) {
            guard tabSwitchOnHover, hoverArmed, let hoveredTab,
                  hoveredTab != coordinator.currentView else { return }
            try? await Task.sleep(for: hoverDwell)
            guard !Task.isCancelled else { return }
            select(hoveredTab)
        }
    }

    private func select(_ view: NotchViews) {
        withAnimation(.smooth) {
            coordinator.currentView = view
        }
    }

    private var visibleTabs: [TabModel] {
        var base = [TabModel(label: "Inicio", icon: "house.fill", view: .home)]
        if showShelf {
            base.append(TabModel(label: "Bandeja", icon: "tray.fill", view: .shelf))
        }
        if showTimer {
            base.append(TabModel(label: "Pomodoro", icon: "timer", view: .focus))
        }
        if showStats {
            base.append(TabModel(label: "Estadísticas", icon: "chart.xyaxis.line", view: .stats))
        }
        if AirPodsModule.visible && showAirPods && (airPods.state != nil || airPodsDebugAlwaysShow) {
            base.append(TabModel(label: "AirPods", icon: "airpods", view: .airpods))
        }
        return base
    }
}

#Preview {
    BoringHeader().environmentObject(BoringViewModel())
}
