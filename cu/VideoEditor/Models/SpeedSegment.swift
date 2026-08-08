//
//  SpeedSegment.swift
//  cu
//
//  Model representing a speed/timelapse modification segment
//

import Foundation

public struct SpeedSegment: Identifiable, Codable, Equatable, Sendable {
  public let id: UUID
  public var startTime: TimeInterval
  public var duration: TimeInterval
  public var rate: Double // 0.25 ... 8.0

  public init(
    id: UUID = UUID(),
    startTime: TimeInterval,
    duration: TimeInterval = 2.0,
    rate: Double = 2.0
  ) {
    self.id = id
    self.startTime = startTime
    self.duration = duration
    self.rate = min(max(rate, 0.25), 8.0)
  }

  public var endTime: TimeInterval {
    startTime + duration
  }

  public func contains(time: TimeInterval) -> Bool {
    time >= startTime && time <= endTime
  }
}
