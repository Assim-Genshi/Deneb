//
//  VideoEditorAutoFocusSettings.swift
//  cu
//
//  Smart Camera / Follow Mouse path reconstruction tunables
//

import CoreGraphics
import Foundation

public struct VideoEditorAutoFocusSettings: Codable, Equatable, Sendable {
  public var followSpeed: Double // 0.2 ... 1.0 (default 0.55)
  public var focusMargin: Double // 0.2 ... 0.9 (default 0.45)
  public var defaultZoomLevel: CGFloat // default 2.0

  public init(
    followSpeed: Double = 0.55,
    focusMargin: Double = 0.45,
    defaultZoomLevel: CGFloat = 2.0
  ) {
    self.followSpeed = min(max(followSpeed, 0.2), 1.0)
    self.focusMargin = min(max(focusMargin, 0.2), 0.9)
    self.defaultZoomLevel = min(max(defaultZoomLevel, 1.0), 4.0)
  }
}
