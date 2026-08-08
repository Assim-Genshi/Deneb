//
//  VideoEditorAutoFocusEngine.swift
//  cu
//
//  Smart Camera / Follow Mouse engine reconstructing smooth camera paths from recorded mouse samples
//

import CoreGraphics
import Foundation

public enum VideoEditorAutoFocusEngine {
  public static func buildAutoZoomSegments(
    from mouseSamples: [RecordedMouseSample],
    settings: VideoEditorAutoFocusSettings = VideoEditorAutoFocusSettings()
  ) -> [ZoomSegment] {
    guard !mouseSamples.isEmpty else { return [] }

    var segments: [ZoomSegment] = []
    let sortedSamples = mouseSamples.sorted { $0.time < $1.time }
    let maxTime = sortedSamples.last?.time ?? 0

    // Group samples into active interaction clusters
    var currentCluster: [RecordedMouseSample] = []
    var lastTime: TimeInterval = 0

    for sample in sortedSamples {
      if sample.isInsideCapture {
        if currentCluster.isEmpty {
          currentCluster.append(sample)
          lastTime = sample.time
        } else if sample.time - lastTime <= 2.5 {
          currentCluster.append(sample)
          lastTime = sample.time
        } else {
          if let seg = makeSegment(from: currentCluster, settings: settings) {
            segments.append(seg)
          }
          currentCluster = [sample]
          lastTime = sample.time
        }
      }
    }

    if let seg = makeSegment(from: currentCluster, settings: settings) {
      segments.append(seg)
    }

    return segments
  }

  private static func makeSegment(
    from samples: [RecordedMouseSample],
    settings: VideoEditorAutoFocusSettings
  ) -> ZoomSegment? {
    guard let first = samples.first, let last = samples.last else { return nil }
    let startTime = first.time
    let duration = max(last.time - first.time, 1.5)

    // Compute exponentially smoothed average position
    var avgX: CGFloat = 0
    var avgY: CGFloat = 0
    let alpha: CGFloat = 0.3

    for (idx, sample) in samples.enumerated() {
      if idx == 0 {
        avgX = sample.normalizedX
        avgY = sample.normalizedY
      } else {
        avgX = avgX * (1 - alpha) + sample.normalizedX * alpha
        avgY = avgY * (1 - alpha) + sample.normalizedY * alpha
      }
    }

    return ZoomSegment(
      startTime: startTime,
      duration: duration,
      zoomLevel: settings.defaultZoomLevel,
      zoomCenter: CGPoint(x: avgX, y: avgY),
      type: .auto
    )
  }
}
