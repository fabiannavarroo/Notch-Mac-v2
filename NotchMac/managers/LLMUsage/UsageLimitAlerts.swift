//
//  UsageLimitAlerts.swift
//  NotchMac
//
//  Avisa con una notificación del sistema cuando un proveedor de IA se acerca a
//  su límite. Solo usa los límites que el propio proveedor devuelve
//  (sessionLimit / weekLimit); si un proveedor no los da, no se avisa nada.
//

import Defaults
import Foundation
import UserNotifications

extension Defaults.Keys {
    /// Activar avisos de límite de uso de IA.
    static let llmUsageAlertsEnabled = Key<Bool>("llmUsageAlertsEnabled", default: true)
    /// Porcentaje (0–1) a partir del cual se avisa.
    static let llmUsageAlertThreshold = Key<Double>("llmUsageAlertThreshold", default: 0.8)
    /// Avisos ya enviados, para no repetirlos dentro de la misma ventana de límite.
    static let llmUsageAlertsSent = Key<[String]>("llmUsageAlertsSent", default: [])
}

@MainActor
enum UsageLimitAlerts {
    private static var permissionRequested = false
    private static var backgroundTimer: Timer?

    /// Comprobación en segundo plano cada 15 min (una petición ligera por proveedor
    /// activo) para poder avisar aunque no se abra la pestaña de uso.
    static func startBackgroundChecks() {
        backgroundTimer?.invalidate()
        backgroundTimer = Timer.scheduledTimer(withTimeInterval: 15 * 60, repeats: true) { _ in
            Task { @MainActor in
                guard Defaults[.llmUsageAlertsEnabled], Defaults[.enableLLMUsageFeature] else { return }
                LLMUsageManager.shared.refreshAll()
            }
        }
        backgroundTimer?.tolerance = 60
    }

    static func evaluate(_ results: [ProviderID: UsageResult]) {
        guard Defaults[.llmUsageAlertsEnabled], PermissionGate.canPromptAutomatically else { return }
        let threshold = Defaults[.llmUsageAlertThreshold]

        for (provider, result) in results {
            guard case .success(let snapshot) = result else { continue }
            let windows: [(String, UsageLimit?)] = [
                ("sesión de 5 h", snapshot.sessionLimit),
                ("semana", snapshot.weekLimit),
            ]
            for (label, limit) in windows {
                guard let limit, limit.limit > 0, limit.fraction >= threshold else { continue }
                // Una sola alerta por proveedor, ventana y reinicio.
                let resetStamp = limit.resetsAt.map { String(Int($0.timeIntervalSince1970)) } ?? "sin-reinicio"
                let key = "\(provider.rawValue)|\(label)|\(resetStamp)"
                guard !Defaults[.llmUsageAlertsSent].contains(key) else { continue }
                Defaults[.llmUsageAlertsSent] = Array((Defaults[.llmUsageAlertsSent] + [key]).suffix(50))
                post(provider: provider, window: label, limit: limit)
            }
        }
    }

    private static func post(provider: ProviderID, window: String, limit: UsageLimit) {
        let center = UNUserNotificationCenter.current()
        let percent = Int((limit.fraction * 100).rounded())

        let content = UNMutableNotificationContent()
        content.title = "\(provider.displayName): \(percent) % del límite"
        if let reset = limit.resetsAt {
            let formatter = RelativeDateTimeFormatter()
            formatter.locale = Locale(identifier: "es_ES")
            content.body = "Has usado el \(percent) % de tu \(window). Se restablece \(formatter.localizedString(for: reset, relativeTo: Date()))."
        } else {
            content.body = "Has usado el \(percent) % de tu \(window)."
        }

        let request = UNNotificationRequest(identifier: "llm-usage-\(provider.rawValue)-\(window)", content: content, trigger: nil)

        if permissionRequested {
            center.add(request)
        } else {
            permissionRequested = true
            center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                if granted { center.add(request) }
            }
        }
    }
}
