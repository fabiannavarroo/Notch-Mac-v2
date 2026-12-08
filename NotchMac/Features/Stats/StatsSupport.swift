//
//  StatsSupport.swift
//  NotchMac
//
//  Claves de ajustes y tipos de apoyo para la pestaña de estadísticas portada
//  de Atoll (GPL-3.0, © Atoll Contributors; ver THIRD_PARTY_LICENSES).
//

import Defaults
import Foundation

enum StatsTemperatureUnit: String, CaseIterable, Defaults.Serializable, Identifiable {
    case celsius = "Celsius"
    case fahrenheit = "Fahrenheit"

    var id: String { rawValue }

    static var matchingSystemPreference: StatsTemperatureUnit {
        UnitTemperature(forLocale: .current) == .fahrenheit ? .fahrenheit : .celsius
    }

    var usesMetricSystem: Bool { self == .celsius }

    var symbol: String {
        switch self {
        case .celsius: return "°C"
        case .fahrenheit: return "°F"
        }
    }

    var localizedName: String {
        switch self {
        case .celsius: return String(localized: "Celsius")
        case .fahrenheit: return String(localized: "Fahrenheit")
        }
    }
}

extension Defaults.Keys {
    /// Cambiar de pestaña al detener el cursor sobre su icono (como Atoll).
    static let tabSwitchOnHover = Key<Bool>("tabSwitchOnHover", default: true)

    static let enableStatsFeature = Key<Bool>("enableStatsFeature", default: true)
    static let statsStopWhenNotchCloses = Key<Bool>("statsStopWhenNotchCloses", default: true)
    static let statsUpdateInterval = Key<Double>("statsUpdateInterval", default: 1.0)
    static let showCpuGraph = Key<Bool>("showCpuGraph", default: true)
    static let showMemoryGraph = Key<Bool>("showMemoryGraph", default: true)
    static let showGpuGraph = Key<Bool>("showGpuGraph", default: true)
    static let showNetworkGraph = Key<Bool>("showNetworkGraph", default: true)
    static let showDiskGraph = Key<Bool>("showDiskGraph", default: true)
    static let showBatteryGraph = Key<Bool>("showBatteryGraph", default: true)
    static let cpuTemperatureUnit = Key<StatsTemperatureUnit>("cpuTemperatureUnit", default: .matchingSystemPreference)
}

// Medidas de la rejilla de estadísticas (mismas que Atoll).
let statsSecondRowContentHeight: CGFloat = 120
let statsGridSpacingHeight: CGFloat = 12

/// Número de gráficas activas en la pestaña de estadísticas.
var enabledStatsGraphCount: Int {
    [
        Defaults[.showCpuGraph], Defaults[.showMemoryGraph], Defaults[.showGpuGraph],
        Defaults[.showNetworkGraph], Defaults[.showDiskGraph], Defaults[.showBatteryGraph],
    ].filter { $0 }.count
}

/// Con más de tres gráficas la rejilla pasa a dos filas y el notch crece.
var statsNotchSize: CGSize {
    guard enabledStatsGraphCount > 3 else { return openNotchSize }
    return CGSize(width: openNotchSize.width,
                  height: openNotchSize.height + statsSecondRowContentHeight + statsGridSpacingHeight)
}
