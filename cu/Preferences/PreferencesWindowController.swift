//
//  PreferencesWindowController.swift
//  cu
//
//  Window controller managing the dedicated Preferences NSWindow
//

import AppKit
import SwiftUI

@MainActor
public final class PreferencesWindowController {

    public static let shared = PreferencesWindowController()

    private var windowController: NSWindowController?

    private init() {}

    /// Show the Preferences window and bring it to front
    public func showPreferences() {
        if let existingWindow = windowController?.window {
            existingWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let preferencesView = PreferencesView()
        let hostingController = NSHostingController(rootView: preferencesView)

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 660, height: 460),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )

        window.center()
        window.setFrameAutosaveName("cuPreferencesWindow")
        window.title = "cu Settings"
        window.appearance = ThemeManager.shared.nsAppearance
        window.contentViewController = hostingController
        window.isReleasedWhenClosed = false

        let controller = NSWindowController(window: window)
        self.windowController = controller

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
