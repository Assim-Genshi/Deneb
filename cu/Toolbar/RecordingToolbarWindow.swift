//
//  RecordingToolbarWindow.swift
//  cu
//
//  Fully transparent, borderless NSPanel container for the recording toolbar
//

import AppKit
import Combine
import SwiftUI

final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
    return true
  }
}

@MainActor
public final class RecordingToolbarWindow: NSPanel {

  public let state = RecordingToolbarState()
  private var hostingView: FirstMouseHostingView<RecordingToolbarView>?
  private var cancellables = Set<AnyCancellable>()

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
    observeStateChanges()
    centerOnScreen()
  }

  private func configurePanel() {
    isOpaque = false
    backgroundColor = .clear
    sharingType = .none
    level = .floating
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    hasShadow = false
    isMovableByWindowBackground = true
    isReleasedWhenClosed = false
    hidesOnDeactivate = false
    titleVisibility = .hidden
    titlebarAppearsTransparent = true
    isFloatingPanel = true
    becomesKeyOnlyIfNeeded = true
    // Prevent macOS from saving/restoring this ephemeral panel's state.
    // Eliminates _NSPersistentUIDeleteItemAtFileURL disk I/O on main thread.
    isRestorable = false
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

    let hosting = FirstMouseHostingView(rootView: toolbarView)

    let fittingSize = hosting.fittingSize
    hosting.frame = CGRect(origin: .zero, size: fittingSize)

    // Wrap in a plain NSView so the hosting view's intrinsic content size
    // changes do NOT auto-resize the window. Only our explicit
    // animateWindowFittingSize() should control the window frame.
    let wrapper = NSView(frame: CGRect(origin: .zero, size: fittingSize))
    hosting.autoresizingMask = [.width, .height]
    wrapper.addSubview(hosting)

    contentView = wrapper
    hostingView = hosting

    setContentSize(fittingSize)
  }

  /// Captured horizontal center before SwiftUI's layout animation shifts the window.
  private var savedMidX: CGFloat?

  private func observeStateChanges() {
    // Observe recording state changes — animate window resize while keeping toolbar centered
    state.$isRecording
      .receive(on: DispatchQueue.main)
      .sink { [weak self] _ in
        guard let self else { return }
        // Snapshot midX NOW, before SwiftUI's layout pass shifts the hosting view
        // and macOS auto-resizes the window from the top-left corner.
        self.savedMidX = self.frame.midX
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
          self.animateWindowFittingSize()
        }
      }
      .store(in: &cancellables)

    // Observe pause state changes — content width may shift
    state.$isPaused
      .dropFirst()
      .receive(on: DispatchQueue.main)
      .sink { [weak self] _ in
        guard let self else { return }
        self.savedMidX = self.frame.midX
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) {
          self.animateWindowFittingSize()
        }
      }
      .store(in: &cancellables)
  }

  /// Smoothly animates the window frame to fit the new content size,
  /// keeping the toolbar horizontally centered at its pre-transition position.
  public func animateWindowFittingSize() {
    guard let hosting = hostingView else { return }
    hosting.layoutSubtreeIfNeeded()
    let fittingSize = hosting.fittingSize
    guard fittingSize.width > 0 && fittingSize.height > 0 else { return }

    // Use the saved midX (captured before layout drift) or fall back to current
    let anchorMidX = savedMidX ?? frame.midX
    savedMidX = nil
    let currentOriginY = frame.origin.y

    let newX = anchorMidX - fittingSize.width / 2
    let newFrame = CGRect(
      x: newX,
      y: currentOriginY,
      width: fittingSize.width,
      height: fittingSize.height
    )

    // Skip animation if frame hasn't meaningfully changed
    if abs(frame.width - newFrame.width) < 1 && abs(frame.origin.x - newFrame.origin.x) < 1 {
      return
    }

    NSAnimationContext.runAnimationGroup { context in
      context.duration = 0.35
      context.timingFunction = CAMediaTimingFunction(controlPoints: 0.25, 0.1, 0.25, 1.0)
      context.allowsImplicitAnimation = true
      self.animator().setFrame(newFrame, display: true)
    }
  }

  /// Non-animated fallback for programmatic resize (e.g. initial layout)
  public func updateWindowFittingSize() {
    guard let hosting = hostingView else { return }
    let fittingSize = hosting.fittingSize
    guard fittingSize.width > 0 && fittingSize.height > 0 else { return }

    let currentOrigin = frame.origin
    let currentMidX = frame.midX

    setContentSize(fittingSize)

    // Keep toolbar horizontally centered at its current height position
    let newX = currentMidX - fittingSize.width / 2
    setFrameOrigin(CGPoint(x: newX, y: currentOrigin.y))
  }

  public func centerOnScreen() {
    guard let screen = NSScreen.main else { return }
    let screenFrame = screen.visibleFrame
    let panelSize = frame.size

    let x = screenFrame.midX - panelSize.width / 2
    let y = screenFrame.minY + 60

    setFrameOrigin(CGPoint(x: x, y: y))
  }

  override public var canBecomeKey: Bool { true }
  override public var canBecomeMain: Bool { true }
}
