//
//  VideoEditorWindow.swift
//  cu
//
//  Dark mode video editor window configuration
//

import AppKit

public extension Notification.Name {
  static let videoEditorCloudUpload = Notification.Name("videoEditorCloudUpload")
}

public class VideoEditorWindow: NSWindow {
  public init(contentRect: NSRect) {
    super.init(
      contentRect: contentRect,
      styleMask: [.titled, .closable, .miniaturizable, .resizable],
      backing: .buffered,
      defer: false
    )
    configure()
  }

  public override func layoutIfNeeded() {
    super.layoutIfNeeded()
    layoutTrafficLights()
  }

  private func configure() {
    applyTheme()

    styleMask.insert(.fullSizeContentView)

    titlebarAppearsTransparent = true
    titleVisibility = .hidden
    minSize = NSSize(width: 600, height: 400)
    isReleasedWhenClosed = false

    level = .normal
    collectionBehavior = [.managed, .participatesInCycle, .fullScreenPrimary]
    applyCornerRadius()

    standardWindowButton(.zoomButton)?.isEnabled = true
  }

  public func applyTheme() {
    let themeManager = ThemeManager.shared
    appearance = themeManager.nsAppearance
    backgroundColor = NSColor.windowBackgroundColor
  }

  public override var canBecomeKey: Bool { true }
  public override var canBecomeMain: Bool { true }
}
