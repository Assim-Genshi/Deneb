//
//  cuApp.swift
//  cu
//
//  Created by Assim Genshi on 7/8/2026.
//

import SwiftUI
import AppKit

@main
struct cuApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @ObservedObject private var themeManager = ThemeManager.shared

    var body: some Scene {
        Settings {
            PreferencesView()
                .preferredColorScheme(themeManager.systemAppearance)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var toolbarWindow: RecordingToolbarWindow?
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Configure app as a menu bar accessory application
        NSApp.setActivationPolicy(.accessory)

        // Sync theme appearance across windows
        ThemeManager.shared.updateSystemAppearance()

        // Initialize status bar item
        setupStatusBarItem()

        // Initialize floating toolbar window
        setupToolbarWindow()
    }

    // MARK: - Menu Bar Setup

    private func setupStatusBarItem() {
        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
            let image = NSImage(systemSymbolName: "record.circle.fill", accessibilityDescription: "cu Utility")?.withSymbolConfiguration(config)
            image?.isTemplate = true
            button.image = image
            button.toolTip = "cu Screen Recorder"
        }

        let menu = NSMenu()

        let titleItem = NSMenuItem(title: "cu Recorder", action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)

        menu.addItem(NSMenuItem.separator())

        let toggleItem = NSMenuItem(title: "Toggle Toolbar", action: #selector(toggleToolbar), keyEquivalent: "t")
        toggleItem.target = self
        menu.addItem(toggleItem)

        let prefsItem = NSMenuItem(title: "Preferences...", action: #selector(openPreferences), keyEquivalent: ",")
        prefsItem.keyEquivalentModifierMask = .command
        prefsItem.target = self
        menu.addItem(prefsItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit cu", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.keyEquivalentModifierMask = .command
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        self.statusItem = statusItem
    }

    private func setupToolbarWindow() {
        let window = RecordingToolbarWindow()
        window.onRecord = { [weak window] in
            guard let window = window else { return }
            if ScreenRecordingManager.shared.state.isRecordingOrPaused {
                RecordingCoordinator.shared.stopRecording()
            } else {
                RecordingCoordinator.shared.startRecording(from: window)
            }
        }
        window.onCancel = { [weak window] in
            if ScreenRecordingManager.shared.state.isRecordingOrPaused {
                Task {
                  _ = await ScreenRecordingManager.shared.stopRecording()
                  window?.orderOut(nil)
                  window?.state.isRecording = false
                  window?.state.isPaused = false
                  window?.state.elapsedTime = 0
                }
            } else {
                window?.orderOut(nil)
            }
        }

        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        self.toolbarWindow = window
    }

    // MARK: - Actions

    @objc func toggleToolbar() {
        guard let window = toolbarWindow else { return }
        if window.isVisible {
            window.orderOut(nil)
        } else {
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
        }
    }

    @objc func openPreferences() {
        PreferencesWindowController.shared.showPreferences()
    }

    @objc func quitApp() {
        NSApp.terminate(nil)
    }
}
