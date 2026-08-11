//
//  VideoEditorWindowController.swift
//  cu
//
//  Controller managing video editor window lifecycle
//

import AppKit
import Combine
import SwiftUI

@MainActor
public final class VideoEditorWindowController: NSWindowController, NSWindowDelegate {
  public static let shared = VideoEditorWindowController()

  private var sourceURL: URL?
  private(set) public var state: VideoEditorState?
  private var documentEditedCancellable: AnyCancellable?

  public var onVideoLoaded: ((URL) -> Void)?

  public init() {
    super.init(window: Self.createWindow())
    self.window?.delegate = self
  }

  public init(url: URL, mouseSamples: [RecordedMouseSample] = []) {
    self.sourceURL = url
    let editorState = VideoEditorState(url: url, mouseSamples: mouseSamples)
    self.state = editorState

    super.init(window: Self.createWindow())
    self.window?.delegate = self
    setupContent()
  }

  public required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  private static func createWindow() -> VideoEditorWindow {
    let screen = NSScreen.main ?? NSScreen.screens.first!
    let visibleFrame = screen.visibleFrame

    return VideoEditorWindow(
      contentRect: visibleFrame
    )
  }

  public func openEditor(with url: URL, mouseSamples: [RecordedMouseSample] = []) {
    self.sourceURL = url
    let editorState = VideoEditorState(url: url, mouseSamples: mouseSamples)
    self.state = editorState

    setupContent()
    showWindow()
  }

  private func setupContent() {
    guard let state = state else { return }
    let mainView = VideoEditorMainView(state: state)
    window?.contentView = NSHostingView(rootView: mainView)
  }

  public func showWindow() {
    NSApp.setActivationPolicy(.regular)
    if let window = window, let screen = window.screen ?? NSScreen.main ?? NSScreen.screens.first {
      window.setFrame(screen.visibleFrame, display: true)
    }
    window?.makeKeyAndOrderFront(nil)
    window?.makeMain()
    NSApp.activate(ignoringOtherApps: true)
  }

  public func windowWillUseStandardFrame(_ window: NSWindow, defaultFrame: NSRect) -> NSRect {
    guard let screen = window.screen ?? NSScreen.main else { return defaultFrame }
    return screen.visibleFrame
  }

  public func windowWillClose(_ notification: Notification) {
    state?.pause()
    if !VideoEditorManager.shared.hasOpenWindows {
      NSApp.setActivationPolicy(.accessory)
    }
  }
}
