//
//  VideoEditorTimelineLogic.swift
//  cu
//
//  Dedicated logic and math calculations for video timeline ticks, timing, and coordinate mappings.
//

import AVFoundation
import CoreGraphics
import Foundation

public struct TimeRulerTick: Identifiable, Equatable {
  public var id: String { "\(time)-\(isMajor)" }
  public let time: TimeInterval
  public let label: String?
  public let isMajor: Bool
  public let normalizedPosition: CGFloat
}

public enum VideoEditorTimelineLogic {
  
  /// Standard ruler tick steps in seconds
  private static let tickSteps: [TimeInterval] = [
    0.2, 0.5, 1.0, 2.0, 5.0, 10.0, 15.0, 30.0, 60.0, 120.0, 300.0, 600.0
  ]
  
  /// Calculates adaptive ruler ticks given total duration and timeline width.
  public static func calculateTicks(duration: TimeInterval, width: CGFloat) -> [TimeRulerTick] {
    guard duration > 0, width > 0 else { return [] }
    
    // Determine major tick step: target roughly 1 label every 75-100 pixels
    let maxLabels = max(2, Int(width / 80.0))
    let rawStep = duration / Double(maxLabels)
    
    let majorStep = tickSteps.first { $0 >= rawStep } ?? (ceil(rawStep / 60.0) * 60.0)
    let minorSubdivisions = majorStep >= 5.0 ? 5 : (majorStep >= 1.0 ? 4 : 2)
    let minorStep = majorStep / Double(minorSubdivisions)
    
    var ticks: [TimeRulerTick] = []
    var currentTime: TimeInterval = 0.0
    let epsilon: TimeInterval = 0.0001
    
    while currentTime <= duration + epsilon {
      let normPos = CGFloat(currentTime / duration)
      
      // Determine if major (matches majorStep interval)
      let remainder = currentTime.truncatingRemainder(dividingBy: majorStep)
      let isMajor = remainder < epsilon || abs(remainder - majorStep) < epsilon || currentTime == 0
      
      let label: String? = isMajor ? formatRulerLabel(currentTime, totalDuration: duration) : nil
      
      ticks.append(
        TimeRulerTick(
          time: currentTime,
          label: label,
          isMajor: isMajor,
          normalizedPosition: max(0, min(1, normPos))
        )
      )
      
      currentTime += minorStep
    }
    
    return ticks
  }
  
  /// Converts timeline X coordinate into CMTime
  public static func xToTime(x: CGFloat, timelineWidth: CGFloat, duration: CMTime) -> CMTime {
    guard timelineWidth > 0 else { return .zero }
    let totalSecs = CMTimeGetSeconds(duration)
    guard totalSecs > 0 else { return .zero }
    
    let progress = max(0, min(x / timelineWidth, 1.0))
    return CMTime(seconds: Double(progress) * totalSecs, preferredTimescale: 600)
  }
  
  /// Converts CMTime into timeline X offset
  public static func timeToX(time: CMTime, duration: CMTime, timelineWidth: CGFloat) -> CGFloat {
    let totalSecs = CMTimeGetSeconds(duration)
    guard totalSecs > 0, timelineWidth > 0 else { return 0 }
    let currentSecs = CMTimeGetSeconds(time)
    let progress = max(0, min(currentSecs / totalSecs, 1.0))
    return CGFloat(progress) * timelineWidth
  }
  
  /// Formats tick labels dynamically depending on video scale (returns nil for 0s)
  public static func formatRulerLabel(_ time: TimeInterval, totalDuration: TimeInterval) -> String? {
    if time <= 0.001 { return nil } // Hide 0s label
    let secs = Int(round(time))
    if totalDuration >= 3600 {
      let h = secs / 3600
      let m = (secs % 3600) / 60
      let s = secs % 60
      return String(format: "%d:%02d:%02d", h, m, s)
    } else if totalDuration >= 60 {
      let m = secs / 60
      let s = secs % 60
      return String(format: "%d:%02d", m, s)
    } else {
      let fraction = time.truncatingRemainder(dividingBy: 1.0)
      if fraction > 0.05 && totalDuration < 5 {
        return String(format: "%.1fs", time)
      }
      return "\(secs)s"
    }
  }
}
