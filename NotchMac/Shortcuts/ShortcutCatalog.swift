/*
 * Atoll (DynamicIsland)
 * Copyright (C) 2024-2026 Atoll Contributors
 *
 * Originally from boring.notch project
 * Modified and adapted for Atoll (DynamicIsland)
 * See NOTICE for details.
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program. If not, see <https://www.gnu.org/licenses/>.
 */

import Defaults
import KeyboardShortcuts
import SwiftUI

/// Which part of the app a hotkey belongs to, used to group the rows in the
/// Shortcuts pane the same way the sidebar groups the panes.
enum ShortcutCategory: String, CaseIterable, Identifiable {
    case navigation
    case media
    case productivity
    case utilities
    case system

    var id: String { rawValue }

    var title: String {
        switch self {
        case .navigation:   return String(localized: "Navigation")
        case .media:        return String(localized: "Media")
        case .productivity: return String(localized: "Productivity")
        case .utilities:    return String(localized: "Utilities")
        case .system:       return String(localized: "System")
        }
    }

    var systemImage: String {
        switch self {
        case .navigation:   return "arrow.up.left.and.arrow.down.right"
        case .media:        return "play.circle"
        case .productivity: return "checklist"
        case .utilities:    return "wrench.and.screwdriver"
        case .system:       return "macwindow"
        }
    }
}

/// One global hotkey, with everything the Shortcuts pane and the key handlers
/// need to agree on: its label, its own on/off switch, and the feature that
/// has to be enabled for it to do anything.
struct ShortcutDescriptor: Identifiable {
    let name: KeyboardShortcuts.Name
    let category: ShortcutCategory
    let title: String
    let summary: String
    let systemImage: String
    /// This hotkey's own switch. Turning it off keeps the recorded keys.
    let enabledKey: Defaults.Key<Bool>
    /// The feature the hotkey drives; `nil` when it always applies.
    let featureKey: Defaults.Key<Bool>?
    /// Shown when `featureKey` is off, e.g. "Timer" → "Timer is turned off".
    let featureTitle: String?
    /// Which pane turns that feature on, so the row can point there.
    let featureTab: String?

    var id: String { name.rawValue }

    /// `true` when the owning feature is on (or there is none).
    var isFeatureAvailable: Bool {
        guard let featureKey else { return true }
        return Defaults[featureKey]
    }

    /// `true` when the hotkey is live: shortcuts on globally, this one on, and
    /// its feature available.
    var isActive: Bool {
        Defaults[.enableShortcuts] && Defaults[enabledKey] && isFeatureAvailable
    }
}

/// Every global hotkey the app registers a handler for.
///
/// Declaring them in one place is what lets the Shortcuts pane list them all:
/// before this, a hotkey could be wired up in `DynamicIslandApp` and never
/// appear in Settings, which is how Toggle Terminal shipped undiscoverable.
/// A new hotkey belongs here the moment it gets a handler.
enum ShortcutCatalog {
    static let all: [ShortcutDescriptor] = [
        ShortcutDescriptor(
            name: .toggleNotchOpen,
            category: .navigation,
            title: String(localized: "Open or close the notch"),
            summary: String(localized: "Opens the Dynamic Island from anywhere, or closes it when it is already open."),
            systemImage: "arrow.up.left.and.arrow.down.right",
            enabledKey: .shortcutEnabledToggleNotchOpen,
            featureKey: nil,
            featureTitle: nil,
            featureTab: nil
        ),
        ShortcutDescriptor(
            name: .toggleSneakPeek,
            category: .media,
            title: String(localized: "Show Sneak Peek"),
            summary: String(localized: "Shows the title and artist of what is playing under the closed notch for a few seconds."),
            systemImage: "music.note",
            enabledKey: .shortcutEnabledToggleSneakPeek,
            featureKey: nil,
            featureTitle: nil,
            featureTab: nil
        ),
        ShortcutDescriptor(
            name: .startDemoTimer,
            category: .productivity,
            title: String(localized: "Start a 5-minute timer"),
            summary: String(localized: "Starts a five-minute timer and shows it as a live activity."),
            systemImage: "timer",
            enabledKey: .shortcutEnabledStartDemoTimer,
            featureKey: .enableTimerFeature,
            featureTitle: String(localized: "Timer"),
            featureTab: String(localized: "Timer")
        ),
        ShortcutDescriptor(
            name: .clipboardHistoryPanel,
            category: .utilities,
            title: String(localized: "Clipboard history"),
            summary: String(localized: "Opens the clipboard history, in the panel or tab chosen in the Clipboard pane."),
            systemImage: "clipboard",
            enabledKey: .shortcutEnabledClipboardHistoryPanel,
            featureKey: .enableClipboardManager,
            featureTitle: String(localized: "Clipboard"),
            featureTab: String(localized: "Clipboard")
        ),
        ShortcutDescriptor(
            name: .colorPickerPanel,
            category: .utilities,
            title: String(localized: "Color picker"),
            summary: String(localized: "Opens the color picker to sample any color on screen."),
            systemImage: "eyedropper",
            enabledKey: .shortcutEnabledColorPickerPanel,
            featureKey: .enableColorPickerFeature,
            featureTitle: String(localized: "Color Picker"),
            featureTab: String(localized: "Color Picker")
        ),
        ShortcutDescriptor(
            name: .toggleTerminalTab,
            category: .utilities,
            title: String(localized: "Open or close the terminal"),
            summary: String(localized: "Opens the terminal tab in the notch, or brings the popped-out terminal window forward."),
            systemImage: "apple.terminal",
            enabledKey: .shortcutEnabledToggleTerminalTab,
            featureKey: .enableTerminalFeature,
            featureTitle: String(localized: "Terminal"),
            featureTab: String(localized: "Stats")
        ),
        ShortcutDescriptor(
            name: .toggleCaffeinate,
            category: .system,
            title: String(localized: "Keep Awake"),
            summary: String(localized: "Starts Keep Awake for the default duration set in General, or ends a running session."),
            systemImage: "cup.and.saucer",
            enabledKey: .shortcutEnabledToggleCaffeinate,
            featureKey: .enableCaffeinate,
            featureTitle: String(localized: "Keep Awake"),
            featureTab: String(localized: "General")
        )
    ]

    /// The hotkeys of one category, in catalog order.
    static func entries(in category: ShortcutCategory) -> [ShortcutDescriptor] {
        all.filter { $0.category == category }
    }

    /// Categories that actually hold a hotkey, in declaration order.
    static var populatedCategories: [ShortcutCategory] {
        ShortcutCategory.allCases.filter { !entries(in: $0).isEmpty }
    }

    static func descriptor(for name: KeyboardShortcuts.Name) -> ShortcutDescriptor? {
        all.first { $0.name == name }
    }

    /// Whether a handler should run. Every `onKeyDown` handler checks this
    /// instead of spelling out the master switch and its feature flag, so a
    /// hotkey cannot end up obeying the pane's switch in one place and
    /// ignoring it in another.
    static func isActive(_ name: KeyboardShortcuts.Name) -> Bool {
        descriptor(for: name)?.isActive ?? Defaults[.enableShortcuts]
    }
}
