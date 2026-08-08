//
//  VideoEditorZoomCalculator.swift
//  cu
//
//  Calculates cubic ease-in-out zoom progress and crop rectangles for editor playback and export
//

import CoreGraphics
import Foundation

public struct ZoomFrameState: Equatable, Sendable {
  public let zoomLevel: CGFloat
  public let center: CGPoint // Top-left normalized (0...1, 0...1)
}

public enum VideoEditorZoomCalculator {
  /// Cubic ease-in-out easing curve matching Apple & Screen Studio smooth camera movement
  public static func easeInOutCubic(_ t: Double) -> Double {
    let clamped = min(max(t, 0.0), 1.0)
    return clamped < 0.5
      ? 4.0 * clamped * clamped * clamped
      : 1.0 - pow(-2.0 * clamped + 2.0, 3.0) / 2.0
  }

  /// Calculates the active zoom state (level and center) for a given playback timestamp
  public static func calculateZoomState(
    at time: TimeInterval,
    segments: [ZoomSegment],
    transitionDuration: TimeInterval = 0.4
  ) -> ZoomFrameState {
    let sorted = segments.sorted { $0.startTime < $1.startTime }
    guard let currentSegment = sorted.first(where: { time >= $0.startTime && time <= $0.endTime }) else {
      // Check if transitioning into a segment
      if let nextSegment = sorted.first(where: { time < $0.startTime }),
         nextSegment.startTime - time <= transitionDuration {
        let t = 1.0 - ((nextSegment.startTime - time) / transitionDuration)
        let eased = easeInOutCubic(t)
        let level = 1.0 + (nextSegment.zoomLevel - 1.0) * CGFloat(eased)
        let center = CGPoint(
          x: 0.5 + (nextSegment.zoomCenter.x - 0.5) * CGFloat(eased),
          y: 0.5 + (nextSegment.zoomCenter.y - 0.5) * CGFloat(eased)
        )
        return ZoomFrameState(zoomLevel: level, center: center)
      }
      return ZoomFrameState(zoomLevel: 1.0, center: CGPoint(x: 0.5, y: 0.5))
    }

    let segStart = currentSegment.startTime
    let segEnd = currentSegment.endTime
    let duration = currentSegment.duration
    let trans = min(transitionDuration, duration * 0.4)

    // Ease-in at start of segment
    if time - segStart < trans {
      let t = (time - segStart) / trans
      let eased = easeInOutCubic(t)
      let level = 1.0 + (currentSegment.zoomLevel - 1.0) * CGFloat(eased)
      let center = CGPoint(
        x: 0.5 + (currentSegment.zoomCenter.x - 0.5) * CGFloat(eased),
        y: 0.5 + (currentSegment.zoomCenter.y - 0.5) * CGFloat(eased)
      )
      return ZoomFrameState(zoomLevel: level, center: center)
    }

    // Ease-out at end of segment
    if segEnd - time < trans {
      let t = (segEnd - time) / trans
      let eased = easeInOutCubic(t)
      let level = 1.0 + (currentSegment.zoomLevel - 1.0) * CGFloat(eased)
      let center = CGPoint(
        x: 0.5 + (currentSegment.zoomCenter.x - 0.5) * CGFloat(eased),
        y: 0.5 + (currentSegment.zoomCenter.y - 0.5) * CGFloat(eased)
      )
      return ZoomFrameState(zoomLevel: level, center: center)
    }

    return ZoomFrameState(zoomLevel: currentSegment.zoomLevel, center: currentSegment.zoomCenter)
  }
}
