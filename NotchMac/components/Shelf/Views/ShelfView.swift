//
//  ShelfItemView.swift
//  boringNotch
//
//  Created by Alexander on 2025-09-24.
//

import SwiftUI
import AppKit
import Defaults

struct ShelfView: View {
    @EnvironmentObject var vm: BoringViewModel
    @StateObject var tvm = ShelfStateViewModel.shared
    @StateObject var selection = ShelfSelectionModel.shared
    @StateObject private var quickLookService = QuickLookService()
    @Default(.enableAppleIntelligenceShelf) private var enableAIShelf
    @Default(.showDropActions) private var showDropActionsSetting
    @ObservedObject private var dropQuickLook = QuickLookService.dropShared
    /// Zona de acciones visible mientras dura el arrastre (con margen para no parpadear
    /// al pasar de una casilla a otra).
    @State private var showingDropActions = false
    @State private var hideDropActionsTask: Task<Void, Never>?
    private let spacing: CGFloat = 8

    var body: some View {
        Group {
            if showingDropActions {
                DropActionsView()
                    .transition(.scale(scale: 0.96).combined(with: .opacity))
            } else {
                shelfBody
                    .transition(.opacity)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: showingDropActions)
        .onChange(of: vm.anyDropZoneTargeting) { _, dragging in
            guard showDropActionsSetting else { return }
            hideDropActionsTask?.cancel()
            if dragging {
                showingDropActions = true
            } else {
                hideDropActionsTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(450))
                    guard !Task.isCancelled else { return }
                    showingDropActions = false
                }
            }
        }
        .quickLookPresenter(using: dropQuickLook)
    }

    private var shelfBody: some View {
        HStack(spacing: 12) {
            FileShareView()
                .aspectRatio(1, contentMode: .fit)
                .environmentObject(vm)
            panel
                .onDrop(of: [.fileURL, .url, .utf8PlainText, .plainText, .data], isTargeted: $vm.dragDetectorTargeting) { providers in
                    handleDrop(providers: providers)
                }
        }
        .padding(.top, 14)
        .padding(.bottom, 6)
        // Bind Quick Look to shelf selection
        .onChange(of: selection.selectedIDs) {
            updateQuickLookSelection()
        }
        .quickLookPresenter(using: quickLookService)
    }
    
    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard !selection.isDragging else { return false }
        vm.dropEvent = true
        ShelfStateViewModel.shared.load(providers)
        return true
    }
    
    private func updateQuickLookSelection() {
        guard quickLookService.isQuickLookOpen && !selection.selectedIDs.isEmpty else { return }
        
        let selectedItems = selection.selectedItems(in: tvm.items)
        let urls: [URL] = selectedItems.compactMap { item in
            if let fileURL = item.fileURL {
                return fileURL
            }
            if case .link(let url) = item.kind {
                return url
            }
            return nil
        }
        
        if !urls.isEmpty {
            quickLookService.updateSelection(urls: urls)
        }
    }

    var panel: some View {
        RoundedRectangle(cornerRadius: 16)
            .stroke(
                vm.dragDetectorTargeting
                    ? Color.accentColor.opacity(0.9)
                    : Color.white.opacity(0.1),
                style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [10])
            )
            .overlay {
                content
                    .padding()
            }
            .overlay(alignment: .topLeading) {
                if !tvm.isEmpty {
                    Button {
                        selection.clear()
                        for item in tvm.items { tvm.remove(item) }
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.75))
                            .padding(6)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("Vaciar shelf")
                    .padding(6)
                }
            }
            .transaction { transaction in
                transaction.animation = vm.animation
            }
    }

    var content: some View {
        Group {
            if tvm.isEmpty && !enableAIShelf {
                VStack(spacing: 10) {
                    Image(systemName: "tray.and.arrow.down")
                        .symbolVariant(.fill)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.white, .gray)
                        .imageScale(.large)

                    Text("Drop files here")
                        .foregroundStyle(.gray)
                        .font(.system(.title3, design: .rounded))
                        .fontWeight(.medium)
                }
            } else {
                GeometryReader { geo in
                    let availableH = max(60, geo.size.height - 4)
                    let tile: CGFloat = min(availableH, 96)
                    let columns = [GridItem(.adaptive(minimum: tile, maximum: tile), spacing: spacing, alignment: .top)]

                    ScrollView(.vertical, showsIndicators: true) {
                        LazyVGrid(columns: columns, alignment: .leading, spacing: spacing) {
                            if enableAIShelf {
                                AppleIntelligencePDFDropView(size: tile)
                            }
                            ForEach(tvm.items) { item in
                                ShelfItemView(item: item, size: tile)
                                    .environmentObject(quickLookService)
                            }
                        }
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .scrollIndicators(.visible)
                    .onDrop(of: [.fileURL, .url, .utf8PlainText, .plainText, .data], isTargeted: $vm.dragDetectorTargeting) { providers in
                        handleDrop(providers: providers)
                    }
                }
            }
        }
        .onAppear {
            ShelfStateViewModel.shared.cleanupInvalidItems()
        }
    }
}
