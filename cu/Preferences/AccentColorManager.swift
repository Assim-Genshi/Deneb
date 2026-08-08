//
//  AccentColorManager.swift
//  cu
//
//  Centralized accent color algorithm & state manager with exported color function
//

import Combine
import SwiftUI

/// Key used to store selected accent color in UserDefaults
public let selectedAccentColorPresetKey = "cuSelectedAccentColorPreset"

/// Centralized manager controlling app-wide accent color algorithm and selection
@MainActor
public final class AccentColorManager: ObservableObject {

    public static let shared = AccentColorManager()

    /// Currently active accent color preset, persisted to UserDefaults
    @Published public var activePreset: AccentColorPreset {
        didSet {
            currentColor = activePreset.fallbackColor
            savePreset()
        }
    }

    /// The resolved SwiftUI Color representing the active accent color
    @Published public private(set) var currentColor: Color

    private init() {
        let savedRaw = UserDefaults.standard.string(forKey: selectedAccentColorPresetKey) ?? ""
        let initialPreset = AccentColorPreset(rawValue: savedRaw) ?? .cyberBlue
        self.activePreset = initialPreset
        self.currentColor = initialPreset.fallbackColor
    }

    /// Select a new accent color preset programmatically
    public func setAccentColor(_ preset: AccentColorPreset) {
        objectWillChange.send()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            self.activePreset = preset
            self.currentColor = preset.fallbackColor
        }
    }

    private func savePreset() {
        UserDefaults.standard.set(activePreset.rawValue, forKey: selectedAccentColorPresetKey)
    }
}

// MARK: - Exported Color Functions

/// Global exported function returning the active app accent color.
/// Can be called anywhere in UI code: `cuAccentColor()`
@MainActor
public func cuAccentColor() -> Color {
    AccentColorManager.shared.currentColor
}

/// Alias for exported accent color function
@MainActor
public func accentColor() -> Color {
    AccentColorManager.shared.currentColor
}

// MARK: - Color Extension Helper

extension Color {
    /// Convenient static property returning the current dynamic accent color
    @MainActor
    public static var cuAccent: Color {
        AccentColorManager.shared.currentColor
    }
}
