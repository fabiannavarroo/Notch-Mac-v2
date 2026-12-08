//
//  PermissionGate.swift
//  NotchMac
//
//  En la primera apertura, varias partes de la app pedían permisos por su cuenta
//  (accesibilidad, localización, Bluetooth, cámara…) a la vez que la bienvenida,
//  y macOS los mostraba todos de golpe. Ahora nada pide permisos automáticamente
//  hasta que termina la bienvenida; dentro de ella se piden uno a uno.
//

import Defaults
import Foundation

extension Defaults.Keys {
    /// La bienvenida se completó (o la app ya se usaba antes de NotchMac 2).
    static let notchMacOnboardingCompleted = Key<Bool>("notchMacOnboardingCompleted", default: false)
}

extension Notification.Name {
    /// El hello de la primera apertura ha terminado y el notch se ha cerrado.
    static let notchMacHelloFinished = Notification.Name("notchMacHelloFinished")
}

enum PermissionGate {
    /// Si las funciones pueden lanzar avisos de permisos del sistema por su cuenta.
    static var canPromptAutomatically: Bool {
        Defaults[.notchMacOnboardingCompleted]
    }
}
