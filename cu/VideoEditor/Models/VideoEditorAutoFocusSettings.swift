//
//  VideoEditorAutoFocusSettings.swift
//  cu
//
//  Configuration for mouse-follow smart camera behavior.
//

import CoreGraphics
import Foundation

public struct AutoFocusSettings: Equatable, Codable, Sendable {
  public static let zoomRange: ClosedRange<CGFloat> = 1.0...4.0
  public static let followSpeedRange: ClosedRange<Double> = 0.2...1.0
  public static let focusMarginRange: ClosedRange<CGFloat> = 0.2...0.9
  public static let defaultZoomLevel: CGFloat = 2.0
  public static let defaultFollowSpeed: Double = 0.55
  public static let defaultFocusMargin: CGFloat = 0.45

  public var isEnabled: Bool = false
  public var zoomLevel: CGFloat = Self.defaultZoomLevel
  public var followSpeed: Double = Self.defaultFollowSpeed
  public var focusMargin: CGFloat = Self.defaultFocusMargin

  public init(
    isEnabled: Bool = false,
    zoomLevel: CGFloat = Self.defaultZoomLevel,
    followSpeed: Double = Self.defaultFollowSpeed,
    focusMargin: CGFloat = Self.defaultFocusMargin
  ) {
    self.isEnabled = isEnabled
    self.zoomLevel = Self.clampZoomLevel(zoomLevel)
    self.followSpeed = Self.clampFollowSpeed(followSpeed)
    self.focusMargin = Self.clampFocusMargin(focusMargin)
  }

  public var zoomDisplayValue: String {
    if zoomLevel == floor(zoomLevel) {
      return String(format: "%.0fx", zoomLevel)
    }
    return String(format: "%.1fx", zoomLevel)
  }

  public var followSpeedDisplayValue: String {
    "\(Int((followSpeed * 100).rounded()))%"
  }

  public var focusMarginDisplayValue: String {
    "\(Int((focusMargin * 100).rounded()))%"
  }

  public static func clampZoomLevel(_ value: CGFloat) -> CGFloat {
    Swift.min(Swift.max(value, zoomRange.lowerBound), zoomRange.upperBound)
  }

  public static func clampFollowSpeed(_ value: Double) -> Double {
    Swift.min(Swift.max(value, followSpeedRange.lowerBound), followSpeedRange.upperBound)
  }

  public static func clampFocusMargin(_ value: CGFloat) -> CGFloat {
    Swift.min(Swift.max(value, focusMarginRange.lowerBound), focusMarginRange.upperBound)
  }
}

public struct AutoFocusCameraSample: Equatable, Sendable {
  public var time: TimeInterval
  public var center: CGPoint

  public init(time: TimeInterval, center: CGPoint) {
    self.time = time
    self.center = center
  }
}

public struct VideoEditorCameraState: Equatable, Sendable {
  public var zoomLevel: CGFloat
  public var center: CGPoint

  public static let identity = VideoEditorCameraState(
    zoomLevel: 1.0,
    center: CGPoint(x: 0.5, y: 0.5)
  )

  public init(zoomLevel: CGFloat, center: CGPoint) {
    self.zoomLevel = zoomLevel
    self.center = center
  }
}
