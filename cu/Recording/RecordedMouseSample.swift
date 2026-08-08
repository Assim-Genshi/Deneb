//
//  RecordedMouseSample.swift
//  cu
//
//  Data model storing mouse position coordinates relative to recording rect
//

import Foundation
import CoreGraphics

public struct RecordedMouseSample: Codable, Sendable {
  /// Elapsed timestamp in seconds from recording start (excluding paused duration)
  public let time: TimeInterval
  /// Top-left normalized X position (0...1) relative to recording rect
  public let normalizedX: CGFloat
  /// Top-left normalized Y position (0...1) relative to recording rect
  public let normalizedY: CGFloat
  /// Whether cursor is inside active capture rect at this sample timestamp
  public let isInsideCapture: Bool

  public init(time: TimeInterval, normalizedX: CGFloat, normalizedY: CGFloat, isInsideCapture: Bool) {
    self.time = time
    self.normalizedX = normalizedX
    self.normalizedY = normalizedY
    self.isInsideCapture = isInsideCapture
  }
}
