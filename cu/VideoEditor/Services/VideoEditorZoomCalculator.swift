//
//  ZoomCalculator.swift
//  cu
//
//  Utility functions for zoom calculations and animations
//

import Foundation
import CoreGraphics

public struct ZoomFrameState: Equatable, Sendable {
  public let zoomLevel: CGFloat
  public let center: CGPoint // Top-left normalized (0...1, 0...1)

  public init(zoomLevel: CGFloat, center: CGPoint) {
    self.zoomLevel = zoomLevel
    self.center = center
  }
}

public enum ZoomCalculator {

  // MARK: - Transition Configuration

  public static let transitionDurationRange: ClosedRange<TimeInterval> = 0.15...0.75
  public static let defaultTransitionDuration: TimeInterval = 0.4
  public static let fastTransitionDuration: TimeInterval = 0.25
  public static let balancedTransitionDuration: TimeInterval = 0.4
  public static let smoothTransitionDuration: TimeInterval = 0.6
  public static let neutralCenter: CGPoint = CGPoint(x: 0.5, y: 0.5)

  // MARK: - Crop Rect Calculation

  public static func calculateCropRect(
    center: CGPoint,
    zoomLevel: CGFloat,
    frameSize: CGSize
  ) -> CGRect {
    guard zoomLevel > 1.0 else {
      return CGRect(origin: .zero, size: frameSize)
    }

    let cropWidth = frameSize.width / zoomLevel
    let cropHeight = frameSize.height / zoomLevel

    let maxOriginX = frameSize.width - cropWidth
    let maxOriginY = frameSize.height - cropHeight

    let flippedCenterY = 1.0 - center.y

    let originX = max(0, min((center.x * frameSize.width) - (cropWidth / 2), maxOriginX))
    let originY = max(0, min((flippedCenterY * frameSize.height) - (cropHeight / 2), maxOriginY))

    return CGRect(x: originX, y: originY, width: cropWidth, height: cropHeight)
  }

  // MARK: - Easing Functions

  public static func easeInOutCubic(_ t: Double) -> Double {
    t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2
  }

  public static func easeInOutQuad(_ t: Double) -> Double {
    t < 0.5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2
  }

  public static func linear(_ t: Double) -> Double {
    t
  }

  public static func clampTransitionDuration(_ value: TimeInterval) -> TimeInterval {
    min(max(value, transitionDurationRange.lowerBound), transitionDurationRange.upperBound)
  }

  public static func interpolateCenter(
    from start: CGPoint,
    to end: CGPoint,
    progress: Double
  ) -> CGPoint {
    let t = CGFloat(min(max(progress, 0), 1))
    return CGPoint(
      x: start.x + (end.x - start.x) * t,
      y: start.y + (end.y - start.y) * t
    )
  }

  // MARK: - Zoom Interpolation

  public static func interpolateZoom(
    segment: ZoomSegment,
    currentTime: TimeInterval,
    transitionDuration: TimeInterval = defaultTransitionDuration
  ) -> (level: CGFloat, center: CGPoint, progress: Double) {
    guard segment.isEnabled else {
      return (level: 1.0, center: CGPoint(x: 0.5, y: 0.5), progress: 0)
    }

    let timeInSegment = currentTime - segment.startTime

    guard timeInSegment >= 0 else {
      return (level: 1.0, center: segment.zoomCenter, progress: 0)
    }

    guard timeInSegment < segment.duration else {
      return (level: 1.0, center: segment.zoomCenter, progress: 0)
    }

    let clampedTransition = clampTransitionDuration(transitionDuration)
    let maxTransitionPerEdge = segment.duration * 0.45
    let effectiveTransition = min(clampedTransition, maxTransitionPerEdge)
    let zoomInEnd = max(effectiveTransition, 0.0001)
    let zoomOutStart = min(max(segment.duration - effectiveTransition, 0), segment.duration)

    var progress: Double

    if timeInSegment < zoomInEnd {
      let t = timeInSegment / zoomInEnd
      progress = easeInOutCubic(t)
    } else if timeInSegment > zoomOutStart {
      let t = (timeInSegment - zoomOutStart) / (segment.duration - zoomOutStart)
      progress = 1.0 - easeInOutCubic(t)
    } else {
      progress = 1.0
    }

    let currentLevel = 1.0 + (segment.zoomLevel - 1.0) * CGFloat(progress)

    return (level: currentLevel, center: segment.zoomCenter, progress: progress)
  }

  public static func calculateZoomState(
    at time: TimeInterval,
    segments: [ZoomSegment],
    transitionDuration: TimeInterval = defaultTransitionDuration
  ) -> ZoomFrameState {
    guard let activeSeg = activeSegment(at: time, in: segments) else {
      return ZoomFrameState(zoomLevel: 1.0, center: CGPoint(x: 0.5, y: 0.5))
    }
    let (level, center, _) = interpolateZoom(segment: activeSeg, currentTime: time, transitionDuration: transitionDuration)
    return ZoomFrameState(zoomLevel: level, center: center)
  }

  // MARK: - Transform Calculation

  public static func calculateTransform(
    zoomLevel: CGFloat,
    center: CGPoint,
    viewSize: CGSize
  ) -> (scale: CGFloat, offset: CGSize) {
    guard zoomLevel > 1.0 else {
      return (scale: 1.0, offset: .zero)
    }

    let offsetX = (center.x - 0.5) * viewSize.width * zoomLevel
    let offsetY = (center.y - 0.5) * viewSize.height * zoomLevel

    return (scale: zoomLevel, offset: CGSize(width: -offsetX, height: -offsetY))
  }

  // MARK: - Segment Utilities

  public static func activeSegment(
    at time: TimeInterval,
    in segments: [ZoomSegment]
  ) -> ZoomSegment? {
    segments.filter { $0.isEnabled && $0.contains(time: time) }.last
  }

  public static func sortedByStartTime(_ segments: [ZoomSegment]) -> [ZoomSegment] {
    segments.sorted { $0.startTime < $1.startTime }
  }

  public static func hasOverlap(
    at time: TimeInterval,
    duration: TimeInterval,
    in segments: [ZoomSegment],
    excluding: UUID? = nil
  ) -> Bool {
    let testSegment = ZoomSegment(startTime: time, duration: duration)
    return segments.contains { segment in
      segment.id != excluding && segment.overlaps(with: testSegment)
    }
  }
}

public typealias VideoEditorZoomCalculator = ZoomCalculator
