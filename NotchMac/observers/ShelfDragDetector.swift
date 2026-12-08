//
//  ShelfDragDetector.swift
//  NotchMac
//
//  Abre el notch en la bandeja cuando arrastras un archivo hacia él.
//
//  Atoll quitó el detector global que tenía boring.notch y solo dependía de que el
//  arrastre cayera exactamente sobre el notch cerrado, que es una diana diminuta:
//  en la práctica el notch nunca se abría y no se podía soltar nada. Esto recupera
//  el detector de boring.notch (GPL-3.0): vigila los arrastres con contenido y,
//  cuando el cursor entra en la zona del notch abierto, lo abre en la bandeja.
//

import Cocoa
import UniformTypeIdentifiers

@MainActor
final class ShelfDragDetector {
    /// Zonas (en coordenadas de pantalla) donde un arrastre abre el notch, una por pantalla.
    var regionsProvider: () -> [(screen: NSScreen, rect: CGRect)] = { [] }
    /// Se llama al entrar con un arrastre en la zona del notch de una pantalla.
    var onDragEntersNotch: (NSScreen) -> Void = { _ in }

    private var monitors: [Any] = []
    private var pasteboardChangeCount = -1
    private var isMouseDown = false
    private var isContentDragging = false
    private var enteredScreen: NSScreen?
    private let dragPasteboard = NSPasteboard(name: .drag)

    func start() {
        stop()
        if let m = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown], handler: { [weak self] _ in
            Task { @MainActor in self?.mouseDown() }
        }) { monitors.append(m) }
        if let m = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged], handler: { [weak self] _ in
            Task { @MainActor in self?.mouseDragged() }
        }) { monitors.append(m) }
        if let m = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseUp], handler: { [weak self] _ in
            Task { @MainActor in self?.reset() }
        }) { monitors.append(m) }
    }

    func stop() {
        monitors.forEach { NSEvent.removeMonitor($0) }
        monitors.removeAll()
        reset()
    }

    private func mouseDown() {
        pasteboardChangeCount = dragPasteboard.changeCount
        isMouseDown = true
        isContentDragging = false
        enteredScreen = nil
    }

    private func reset() {
        isMouseDown = false
        isContentDragging = false
        enteredScreen = nil
        pasteboardChangeCount = -1
    }

    /// Solo cuenta como arrastre de contenido si el portapapeles de arrastre cambió
    /// y lleva algo que la bandeja acepta (archivos, enlaces o texto).
    private func hasValidDragContent() -> Bool {
        let validTypes: [NSPasteboard.PasteboardType] = [
            .fileURL, NSPasteboard.PasteboardType(UTType.url.identifier), .string,
        ]
        return dragPasteboard.types?.contains(where: validTypes.contains) ?? false
    }

    private func mouseDragged() {
        guard isMouseDown else { return }
        if !isContentDragging,
           dragPasteboard.changeCount != pasteboardChangeCount,
           hasValidDragContent() {
            isContentDragging = true
        }
        guard isContentDragging else { return }

        let location = NSEvent.mouseLocation
        let hit = regionsProvider().first { $0.rect.contains(location) }
        if let hit, enteredScreen != hit.screen {
            enteredScreen = hit.screen
            onDragEntersNotch(hit.screen)
        } else if hit == nil {
            enteredScreen = nil
        }
    }
}
