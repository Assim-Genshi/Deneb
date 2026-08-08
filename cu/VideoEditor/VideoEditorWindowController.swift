//
//  VideoEditorWindowController.swift
//  cu
//
//  Window controller for presenting the Video Editor window
//

import AppKit
import SwiftUI

@MainActor
public final class VideoEditorWindowController {
  public static let shared = VideoEditorWindowController()

  private var windowController: NSWindowController?
  private(set) public var state: VideoEditorState?

  private init() {}

  public func openEditor(with videoURL: URL, mouseSamples: [RecordedMouseSample] = []) {
    if let existingWindow = windowController?.window {
      state?.loadVideo(url: videoURL)
      state?.mouseSamples = mouseSamples
      existingWindow.makeKeyAndOrderFront(nil)
      NSApp.activate(ignoringOtherApps: true)
      return
    }

    let editorState = VideoEditorState(videoURL: videoURL, mouseSamples: mouseSamples)
    self.state = editorState

    let editorView = VideoEditorMainView(state: editorState)
    let hostingController = NSHostingController(rootView: editorView)

    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 1200, height: 800),
      styleMask: [.titled, .closable, .resizable, .miniaturizable],
      backing: .buffered,
      defer: false
    )

    window.center()
    window.title = "cu Video Editor"
    window.appearance = ThemeManager.shared.nsAppearance
    window.contentViewController = hostingController
    window.isReleasedWhenClosed = false

    let controller = NSWindowController(window: window)
    self.windowController = controller

    // Switch activation policy to regular app while editor is active
    NSApp.setActivationPolicy(.regular)

    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
  }

  public func closeEditor() {
    windowController?.window?.close()
    windowController = nil
    state = nil
    NSApp.setActivationPolicy(.accessory)
  }
}
