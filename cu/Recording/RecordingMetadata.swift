//
//  RecordingMetadata.swift
//  cu
//
//  Metadata model for recorded mouse samples and coordinate spaces
//

import CoreGraphics
import Foundation

public enum RecordingCoordinateSpace: String, Codable, Sendable {
  case topLeftNormalized
  case bottomLeftNormalized
}

extension RecordedMouseSample {
  public var normalizedPoint: CGPoint {
    CGPoint(x: normalizedX, y: normalizedY)
  }
}

public struct RecordingMetadata: Codable, Sendable {
  public var samplesPerSecond: Int
  public var mouseSamples: [RecordedMouseSample]
  public var coordinateSpace: RecordingCoordinateSpace

  public init(
    samplesPerSecond: Int = 60,
    mouseSamples: [RecordedMouseSample] = [],
    coordinateSpace: RecordingCoordinateSpace = .topLeftNormalized
  ) {
    self.samplesPerSecond = samplesPerSecond
    self.mouseSamples = mouseSamples
    self.coordinateSpace = coordinateSpace
  }
}
