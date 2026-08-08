//
//  ThemeManager.swift
//  cu
//
//  Centralized theme and appearance management for SwiftUI and AppKit
//

import AppKit
import Combine
import SwiftUI

/// Manages app-wide appearance/theme state (System, Light, Dark)
@MainActor
public final class ThemeManager: ObservableObject {

    public static let shared = ThemeManager()

    /// User's preferred appearance mode, persisted to UserDefaults
    @AppStorage("cuAppearanceMode")
    public var preferredAppearance: AppearanceMode = .system {
        didSet {
            updateSystemAppearance()
        }
    }

    /// Resolved color scheme for SwiftUI's .preferredColorScheme() modifier.
    /// Always returns concrete value (.light or .dark), never nil.
    /// Automatically tracks system appearance changes when in .system mode.
    @Published public private(set) var systemAppearance: ColorScheme = .light

    private var appearanceObserver: NSObjectProtocol?
    private var appLaunchObserver: NSObjectProtocol?

    private init() {
        // Listen to system appearance changes
        appearanceObserver = DistributedNotificationCenter.default.addObserver(
            forName: NSNotification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.updateSystemAppearance()
            }
        }

        // Update color scheme after app finishes launching
        appLaunchObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didFinishLaunchingNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.updateSystemAppearance()
            }
        }

        updateSystemAppearance()
    }

    deinit {
        if let observer = appearanceObserver {
            DistributedNotificationCenter.default.removeObserver(observer)
        }
        if let observer = appLaunchObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    // MARK: - Public API

    public func updateSystemAppearance() {
        let newScheme: ColorScheme = switch preferredAppearance {
        case .system: currentSystemColorScheme
        case .light: .light
        case .dark: .dark
        }
        if systemAppearance != newScheme {
            systemAppearance = newScheme
        }
        applyAppearanceToWindows()
    }

    /// Returns current system color scheme by checking NSApp.effectiveAppearance
    private var currentSystemColorScheme: ColorScheme {
        let appearance = NSApp?.effectiveAppearance ?? NSAppearance.currentDrawing()
        return appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .dark : .light
    }

    public func applyAppearanceToWindows() {
        guard NSApp != nil else { return }
        let appearance = nsAppearance
        for window in NSApp.windows {
            let className = window.className
            if className.contains("StatusBar") || className.contains("StatusItem") {
                window.appearance = nil
                continue
            }
            window.appearance = appearance
        }
    }

    /// NSAppearance for NSWindow.appearance property
    /// Returns nil to follow system appearance
    public var nsAppearance: NSAppearance? {
        switch preferredAppearance {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}
