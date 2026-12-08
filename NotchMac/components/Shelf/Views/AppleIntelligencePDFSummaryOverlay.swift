//
//  AppleIntelligencePDFSummaryOverlay.swift
//  NotchMac
//
//  Muestra el resumen que Apple Intelligence genera de un PDF soltado en la
//  zona de acciones. Solo lectura: NotchMac no incluye chat con IA.
//

import SwiftUI

/// Alto del notch abierto mientras se muestra el resumen.
let summaryNotchHeight: CGFloat = 300

@MainActor
struct AppleIntelligencePDFSummaryOverlay: View {
    @ObservedObject private var state = AppleIntelligencePDFState.shared
    @ObservedObject private var coordinator = DynamicIslandViewCoordinator.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            Divider().overlay(Color.white.opacity(0.08))
            ScrollView {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.trailing, 4)
            }
            .scrollIndicators(.visible)
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles")
                .foregroundStyle(.purple)
            VStack(alignment: .leading, spacing: 1) {
                Text("Resumen con Apple Intelligence")
                    .font(.system(size: 12, weight: .semibold))
                if !state.fileName.isEmpty {
                    Text(state.fileName)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            Spacer()
            if case .done = state.phase {
                Button {
                    let pb = NSPasteboard.general
                    pb.clearContents()
                    pb.setString(state.summary, forType: .string)
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .buttonStyle(.plain)
                .help("Copiar resumen")
            }
            Button {
                coordinator.currentView = .shelf
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Cerrar")
        }
    }

    @ViewBuilder
    private var content: some View {
        switch state.phase {
        case .idle:
            Text("Suelta un PDF en «Resumir con IA».")
                .foregroundStyle(.secondary)
        case .extracting:
            ProgressView("Leyendo el PDF…").controlSize(.small)
        case .summarizing:
            ProgressView("Resumiendo…").controlSize(.small)
        case .error(let message):
            Label(message, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.orange)
        case .done:
            Text(markdown(state.summary))
                .font(.system(size: 12))
                .textSelection(.enabled)
        }
    }

    private func markdown(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(text)
    }
}
