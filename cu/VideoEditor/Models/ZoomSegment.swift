//
//  ZoomSegment.swift
//  cu
//
//  Model representing a zoom keyframe/segment in the video timeline
//

import CoreGraphics
import Foundation

public enum ZoomType: String, Codable, CaseIterable, Identifiable {
  case auto
  case manual

  public var id: String { rawValue }
}

public struct ZoomSegment: Identifiable, Codable, Equatable, Sendable {
  public let id: UUID
  public var startTime: TimeInterval
  public var duration: TimeInterval
  public var zoomLevel: CGFloat // 1.0 ... 4.0
  public var zoomCenter: CGPoint // Normalized (0...1, 0...1) in top-left space
  public var type: ZoomType
  public var transitionDuration: TimeInterval

  public init(
    id: UUID = UUID(),
    startTime: TimeInterval,
    duration: TimeInterval = 2.0,
    zoomLevel: CGFloat = 2.0,
    zoomCenter: CGPoint = CGPoint(x: 0.5, y: 0.5),
    type: ZoomType = .manual,
    transitionDuration: TimeInterval = 0.4
  ) {
    self.id = id
    self.startTime = startTime
    self.duration = duration
    self.zoomLevel = min(max(zoomLevel, 1.0), 4.0)
    self.zoomCenter = CGPoint(
      x: min(max(zoomCenter.x, 0.0), 1.0),
      y: min(max(zoomCenter.y, 0.0), 1.0)
    )
    self.type = type
    self.transitionDuration = transitionDuration
  }

  public var endTime: TimeInterval {
    startTime + duration
  }

  public func contains(time: TimeInterval) -> Bool {
    time >= startTime && time <= endTime
  }
}
