//
//  VideoPlayerSection.swift
//  cu
//
//  NSViewRepresentable wrapper for AVPlayerView with controls disabled
//  and scroll events blocked to prevent accidental playback interaction.
//

import AVKit
import SwiftUI

/// Custom AVPlayerView subclass that blocks scroll wheel events
/// to prevent trackpad scrolling from triggering AVKit playback controls.
public final class NonScrollablePlayerView: AVPlayerView {
  public override func scrollWheel(with event: NSEvent) {
    // Block scroll events — do not forward to AVPlayerView.
    // This prevents trackpad scrolling from inadvertently scrubbing or
    // interacting with the player's internal gesture handlers.
    nextResponder?.scrollWheel(with: event)
  }
}

public struct VideoPlayerSection: NSViewRepresentable {
  public let player: AVPlayer?

  public init(player: AVPlayer?) {
    self.player = player
  }

  public func makeNSView(context: Context) -> NonScrollablePlayerView {
    let view = NonScrollablePlayerView()
    view.player = player
    view.controlsStyle = .none
    view.showsFullScreenToggleButton = false
    view.videoGravity = .resizeAspect
    return view
  }

  public func updateNSView(_ nsView: NonScrollablePlayerView, context: Context) {
    if nsView.player != player {
      nsView.player = player
    }
  }
}
