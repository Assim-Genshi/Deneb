//
//  ZoomSegment.swift
//  cu
//
//  Data model for zoom segments in video timeline
//

import CoreGraphics
import Foundation

/// Represents a zoom effect segment on the video timeline
public struct ZoomSegment: Identifiable, Codable, Equatable, Hashable, Sendable {
  public let id: UUID
  public var startTime: TimeInterval      // seconds from video start
  public var duration: TimeInterval       // zoom duration in seconds
  public var zoomLevel: CGFloat           // 1.0 (100%) to 4.0 (400%)
  public var zoomCenter: CGPoint          // normalized 0-1 for x,y position
  public var zoomType: ZoomType
  public var followSpeed: Double
  public var focusMargin: CGFloat
  public var isEnabled: Bool

  // MARK: - Computed Properties

  public var endTime: TimeInterval {
    startTime + duration
  }

  // MARK: - Constants

  public static let defaultDuration: TimeInterval = 2.0
  public static let defaultZoomLevel: CGFloat = 2.0
  public static let minDuration: TimeInterval = 0.5
  public static let maxDuration: TimeInterval = 30.0
  public static let minZoomLevel: CGFloat = 1.0
  public static let maxZoomLevel: CGFloat = 4.0

  // MARK: - Initialization

  public init(
    id: UUID = UUID(),
    startTime: TimeInterval,
    duration: TimeInterval = ZoomSegment.defaultDuration,
    zoomLevel: CGFloat = ZoomSegment.defaultZoomLevel,
    zoomCenter: CGPoint = CGPoint(x: 0.5, y: 0.5),
    zoomType: ZoomType = .manual,
    followSpeed: Double = AutoFocusSettings.defaultFollowSpeed,
    focusMargin: CGFloat = AutoFocusSettings.defaultFocusMargin,
    isEnabled: Bool = true
  ) {
    self.id = id
    self.startTime = max(0, startTime)
    self.duration = max(Self.minDuration, min(duration, Self.maxDuration))
    self.zoomLevel = max(Self.minZoomLevel, min(zoomLevel, Self.maxZoomLevel))
    self.zoomCenter = CGPoint(
      x: max(0, min(zoomCenter.x, 1)),
      y: max(0, min(zoomCenter.y, 1))
    )
    self.zoomType = zoomType
    self.followSpeed = AutoFocusSettings.clampFollowSpeed(followSpeed)
    self.focusMargin = AutoFocusSettings.clampFocusMargin(focusMargin)
    self.isEnabled = isEnabled
  }

  // MARK: - Validation

  public func contains(time: TimeInterval) -> Bool {
    time >= startTime && time < endTime
  }

  public func overlaps(with other: ZoomSegment) -> Bool {
    startTime < other.endTime && endTime > other.startTime
  }

  public func clamped(to videoDuration: TimeInterval) -> ZoomSegment {
    var clamped = self
    clamped.startTime = max(0, min(startTime, videoDuration - Self.minDuration))
    clamped.duration = min(duration, videoDuration - clamped.startTime)
    return clamped
  }
}

// MARK: - Zoom Type

public enum ZoomType: String, Codable, CaseIterable, Equatable, Sendable {
  case auto    // follow recorded mouse path within the zoom item's range
  case manual  // user-defined camera framing

  public var displayName: String {
    switch self {
    case .auto: return L10n.VideoEditor.auto
    case .manual: return L10n.VideoEditor.manual
    }
  }

  public var iconName: String {
    switch self {
    case .auto: return "cursorarrow.click"
    case .manual: return "hand.tap"
    }
  }
}

// MARK: - Zoom Segment Extensions

extension ZoomSegment {
  public var autoFocusSettings: AutoFocusSettings {
    AutoFocusSettings(
      isEnabled: zoomType == .auto,
      zoomLevel: zoomLevel,
      followSpeed: followSpeed,
      focusMargin: focusMargin
    )
  }

  public var isAutoMode: Bool {
    zoomType == .auto
  }

  public static func centered(
    at time: TimeInterval,
    duration: TimeInterval = defaultDuration,
    zoomLevel: CGFloat = defaultZoomLevel,
    center: CGPoint = CGPoint(x: 0.5, y: 0.5),
    type: ZoomType = .manual
  ) -> ZoomSegment {
    ZoomSegment(
      startTime: max(0, time - duration / 2),
      duration: duration,
      zoomLevel: zoomLevel,
      zoomCenter: center,
      zoomType: type
    )
  }

  public var formattedZoomLevel: String {
    if zoomLevel == floor(zoomLevel) {
      return String(format: "%.0fx", zoomLevel)
    } else {
      return String(format: "%.1fx", zoomLevel)
    }
  }

  public var formattedDuration: String {
    if duration < 1 {
      return String(format: "%.1fs", duration)
    } else if duration == floor(duration) {
      return String(format: "%.0fs", duration)
    } else {
      return String(format: "%.1fs", duration)
    }
  }
}
