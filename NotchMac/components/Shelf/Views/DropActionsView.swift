//
//  DropActionsView.swift
//  NotchMac
//
//  Zona de recepción que aparece al arrastrar archivos sobre el notch. Cada
//  casilla es un destino de soltado con su propia acción. Reutiliza los
//  servicios que ya existían en la bandeja (ShelfStateViewModel, Quick Look,
//  Apple Intelligence) en lugar de duplicarlos.
//

import AppKit
import Defaults
import SwiftUI
import UniformTypeIdentifiers

enum DropAction: String, CaseIterable, Identifiable {
    case shelf, airDrop, summarize, copyPath, quickLook

    var id: String { rawValue }

    var title: String {
        switch self {
        case .shelf: return "Guardar en la bandeja"
        case .airDrop: return "AirDrop"
        case .summarize: return "Resumir con IA"
        case .copyPath: return "Copiar ruta"
        case .quickLook: return "Vista rápida"
        }
    }

    var icon: String {
        switch self {
        case .shelf: return "tray.and.arrow.down.fill"
        case .airDrop: return "dot.radiowaves.left.and.right"
        case .summarize: return "sparkles"
        case .copyPath: return "doc.on.clipboard"
        case .quickLook: return "eye"
        }
    }

    var tint: Color {
        switch self {
        case .shelf: return .blue
        case .airDrop: return .cyan
        case .summarize: return .purple
        case .copyPath: return .orange
        case .quickLook: return .green
        }
    }

    /// Tipos que acepta cada casilla.
    var acceptedTypes: [UTType] {
        switch self {
        case .shelf: return [.fileURL, .url, .utf8PlainText, .plainText, .data]
        case .summarize: return [.pdf, .fileURL]
        default: return [.fileURL]
        }
    }
}

struct DropActionsView: View {
    @EnvironmentObject private var vm: DynamicIslandViewModel
    @Default(.enabledDropActions) private var enabledActions
    @State private var targeted: DropAction?
    @State private var feedback: String?

    private var actions: [DropAction] {
        DropAction.allCases.filter { enabledActions.contains($0.rawValue) }
    }

    var body: some View {
        HStack(spacing: 8) {
            ForEach(actions) { action in
                DropActionTile(
                    action: action,
                    isTargeted: targeted == action,
                    isAvailable: isAvailable(action)
                )
                .onDrop(of: action.acceptedTypes, isTargeted: Binding(
                    get: { targeted == action },
                    set: { inside in
                        if inside { targeted = action } else if targeted == action { targeted = nil }
                        // Mantiene abierto el notch mientras el cursor recorre las casillas.
                        vm.generalDropTargeting = targeted != nil
                    }
                )) { providers in
                    guard isAvailable(action) else { return false }
                    vm.dropEvent = true
                    perform(action, providers: providers)
                    return true
                }
            }
        }
        .padding(.top, 14)
        .padding(.bottom, 6)
        .animation(.spring(response: 0.28, dampingFraction: 0.8), value: targeted)
    }

    private func isAvailable(_ action: DropAction) -> Bool {
        action == .summarize ? AppleIntelligenceManager.shared.isAvailable : true
    }

    // MARK: - Acciones

    private func perform(_ action: DropAction, providers: [NSItemProvider]) {
        switch action {
        case .shelf:
            ShelfStateViewModel.shared.load(providers)
        case .airDrop:
            Task { @MainActor in
                let urls = await Self.fileURLs(from: providers)
                guard !urls.isEmpty, let service = NSSharingService(named: .sendViaAirDrop) else { return }
                if service.canPerform(withItems: urls) {
                    service.perform(withItems: urls)
                }
            }
        case .summarize:
            Task { @MainActor in
                guard let pdf = await Self.fileURLs(from: providers).first(where: { $0.pathExtension.lowercased() == "pdf" }) else {
                    AppleIntelligencePDFState.shared.phase = .error("Solo se pueden resumir PDF")
                    return
                }
                await AppleIntelligencePDFDropView.summarize(url: pdf, vm: vm)
            }
        case .copyPath:
            Task { @MainActor in
                let urls = await Self.fileURLs(from: providers)
                guard !urls.isEmpty else { return }
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setString(urls.map(\.path).joined(separator: "\n"), forType: .string)
            }
        case .quickLook:
            Task { @MainActor in
                let urls = await Self.fileURLs(from: providers)
                guard !urls.isEmpty else { return }
                QuickLookService.dropShared.show(urls: urls)
            }
        }
    }

    /// Extrae las URL de archivo de los proveedores arrastrados.
    static func fileURLs(from providers: [NSItemProvider]) async -> [URL] {
        var result: [URL] = []
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            let url: URL? = await withCheckedContinuation { cont in
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    if let url = item as? URL {
                        cont.resume(returning: url)
                    } else if let data = item as? Data {
                        cont.resume(returning: URL(dataRepresentation: data, relativeTo: nil))
                    } else {
                        cont.resume(returning: nil)
                    }
                }
            }
            if let url { result.append(url) }
        }
        return result
    }
}

private struct DropActionTile: View {
    let action: DropAction
    let isTargeted: Bool
    let isAvailable: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: action.icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(isTargeted ? .white : action.tint)
                .symbolEffect(.bounce, value: isTargeted)
            Text(isAvailable ? action.title : "Requiere Apple Intelligence")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(isTargeted ? 1 : 0.8))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isTargeted ? action.tint.opacity(0.45) : Color.white.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    isTargeted ? action.tint : Color.white.opacity(0.14),
                    style: StrokeStyle(lineWidth: isTargeted ? 2 : 1, dash: isTargeted ? [] : [6])
                )
        )
        .scaleEffect(isTargeted ? 1.04 : 1)
        .opacity(isAvailable ? 1 : 0.45)
    }
}

extension QuickLookService {
    /// Servicio compartido para la acción «Vista rápida» de la zona de soltar.
    static let dropShared = QuickLookService()
}

extension Defaults.Keys {
    /// Acciones visibles en la zona de soltar (configurable en Ajustes).
    static let enabledDropActions = Key<[String]>("enabledDropActions", default: DropAction.allCases.map(\.rawValue))
    /// Mostrar la zona de acciones al arrastrar; si está desactivada se usa la bandeja clásica.
    static let showDropActions = Key<Bool>("showDropActions", default: true)
}
