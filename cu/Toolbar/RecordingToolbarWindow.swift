//
//  RecordingToolbarWindow.swift
//  cu
//
//  Fully transparent, borderless NSPanel container for the recording toolbar
//

import AppKit
import SwiftUI

// MARK: - Custom NSHostingView to accept first mouse click without window activation delay

final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
    return true
  }
}

@MainActor
public final class RecordingToolbarWindow: NSPanel {

  public let state = RecordingToolbarState()
  private var hostingView: NSHostingView<AnyView>?

  public var onRecord: (() -> Void)?
  public var onCancel: (() -> Void)?

  public init() {
    super.init(
      contentRect: .zero,
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered,
      defer: false
    )

    configurePanel()
    setupContent()
    centerOnScreen()
  }

  private func configurePanel() {
    isOpaque = false
    backgroundColor = .clear
    sharingType = .none
    level = .floating
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    hasShadow = false // Shadow and glass container fully constructed in SwiftUI
    isMovableByWindowBackground = true
    isReleasedWhenClosed = false
    hidesOnDeactivate = false
    titleVisibility = .hidden
    titlebarAppearsTransparent = true
    isFloatingPanel = true
    becomesKeyOnlyIfNeeded = true
  }

  private func setupContent() {
    let toolbarView = RecordingToolbarView(
      state: state,
      onRecord: { [weak self] in
        self?.onRecord?()
      },
      onCancel: { [weak self] in
        self?.onCancel?()
      }
    )

    let hosting = FirstMouseHostingView(rootView: AnyView(toolbarView))
    hosting.translatesAutoresizingMaskIntoConstraints = false

    let fittingSize = hosting.fittingSize
    hosting.frame = CGRect(origin: .zero, size: fittingSize)

    contentView = hosting
    hostingView = hosting

    setContentSize(fittingSize)
  }

  public func centerOnScreen() {
    guard let screen = NSScreen.main else { return }
    let screenFrame = screen.visibleFrame
    let panelSize = frame.size

    let x = screenFrame.midX - panelSize.width / 2
    let y = screenFrame.minY + 60 // Positioned nicely near the bottom of screen like Screen Studio

    setFrameOrigin(CGPoint(x: x, y: y))
  }

  override public var canBecomeKey: Bool { true }
  override public var canBecomeMain: Bool { true }
}
