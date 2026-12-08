//
//  TerminalManager.swift
//  NotchMac
//
//  NotchMac no incluye la pestaña de terminal de Atoll (dependía de SwiftTerm y
//  de shaders Metal, y la app quiere ser ligera). Este stub mantiene la API que
//  usa el resto del código para que la función quede apagada de forma limpia.
//

import SwiftUI

@MainActor
final class TerminalManager: ObservableObject {
    static let shared = TerminalManager()
    private init() {}

    @Published private(set) var isPoppedOut = false

    func shouldOpenToTerminal() -> Bool { false }
    func popOut() {}
    func focusTerminalIfPossible() {}
    func refreshTerminalAppearanceIfNeeded() {}
    func resignTerminalFirstResponderIfNeeded() {}
}

/// Vista vacía: la pestaña de terminal nunca se muestra en NotchMac.
struct NotchTerminalView: View {
    var body: some View { EmptyView() }
}
