//
//  SpeedTimeMap.swift
//  cu
//
//  Pure time-math for per-segment speed (timelapse). Single source of truth reused by
//  export, preview, playhead, thumbnails, and GIF generation.
//

import CoreMedia
import Foundation

public struct SpeedTimeMap: Equatable, Sendable {
  public struct Span: Equatable, Sendable {
    public let origStart: TimeInterval
    public let origDuration: TimeInterval
    public let rate: Double

    public var origEnd: TimeInterval { origStart + origDuration }
    public var scaledDuration: TimeInterval { origDuration / rate }

    public init(origStart: TimeInterval, origDuration: TimeInterval, rate: Double) {
      self.origStart = origStart
      self.origDuration = origDuration
      self.rate = rate
    }
  }

  public let spans: [Span]
  public let originalDuration: TimeInterval
  public let scaledDuration: TimeInterval

  public var isIdentity: Bool {
    spans.allSatisfy { $0.rate == 1.0 }
  }

  public init(speedSegments: [SpeedSegment], trimStart: TimeInterval, trimEnd: TimeInterval) {
    let originalDuration = max(0, trimEnd - trimStart)
    self.originalDuration = originalDuration

    let effective: [(start: TimeInterval, end: TimeInterval, rate: Double)] = speedSegments
      .filter { $0.isEnabled && $0.rate != 1.0 }
      .map { seg -> (TimeInterval, TimeInterval, Double) in
        let s = max(trimStart, min(seg.startTime, trimEnd))
        let e = max(trimStart, min(seg.endTime, trimEnd))
        return (s - trimStart, e - trimStart, SpeedSegment.clampRate(seg.rate))
      }
      .filter { $0.1 - $0.0 > 0.0001 }
      .sorted { $0.0 < $1.0 }

    var spans: [Span] = []
    var cursor: TimeInterval = 0
    for seg in effective {
      let start = max(seg.start, cursor)
      if start >= seg.end { continue }
      if start > cursor + 0.0001 {
        spans.append(Span(origStart: cursor, origDuration: start - cursor, rate: 1.0))
      }
      spans.append(Span(origStart: start, origDuration: seg.end - start, rate: seg.rate))
      cursor = seg.end
    }
    if cursor < originalDuration - 0.0001 {
      spans.append(Span(origStart: cursor, origDuration: originalDuration - cursor, rate: 1.0))
    }
    if spans.isEmpty && originalDuration > 0 {
      spans.append(Span(origStart: 0, origDuration: originalDuration, rate: 1.0))
    }

    self.spans = spans
    self.scaledDuration = spans.reduce(0) { $0 + $1.scaledDuration }
  }

  public func toScaled(_ original: TimeInterval) -> TimeInterval {
    guard original > 0 else { return 0 }
    var acc: TimeInterval = 0
    for span in spans {
      if original < span.origEnd {
        let into = max(0, original - span.origStart)
        return acc + into / span.rate
      }
      acc += span.scaledDuration
    }
    return scaledDuration
  }

  public func toOriginal(_ scaled: TimeInterval) -> TimeInterval {
    guard scaled > 0 else { return 0 }
    var accScaled: TimeInterval = 0
    for span in spans {
      let spanScaled = span.scaledDuration
      if scaled < accScaled + spanScaled {
        let into = scaled - accScaled
        return span.origStart + into * span.rate
      }
      accScaled += spanScaled
    }
    return originalDuration
  }

  public func rate(atOriginal t: TimeInterval) -> Double {
    for span in spans where t >= span.origStart && t < span.origEnd {
      return span.rate
    }
    return spans.last?.rate ?? 1.0
  }

  public func scaledCMDuration() -> CMTime {
    CMTime(seconds: scaledDuration, preferredTimescale: 600)
  }
}
