//
//  RecordingMouseTracker.swift
//  cu
//
//  Polls and records global mouse coordinates during recording at 60-120 Hz
//  Stores normalized top-left coordinates for cursor replacement, scaling, and smoothing
//

import AppKit
import Foundation

@MainActor
public final class RecordingMouseTracker {
  private let recordingRect: CGRect
  private let sampleInterval: TimeInterval
  private var timer: Timer?
  private var globalMouseMonitor: Any?
  private var samples: [RecordedMouseSample] = []
  private var startUptime: TimeInterval?
  private var pausedAtUptime: TimeInterval?
  private var accumulatedPausedDuration: TimeInterval = 0

  public static func resolvedSamplesPerSecond(for fps: Int) -> Int {
    min(max(fps * 2, 60), 120)
  }

  public init(recordingRect: CGRect, fps: Int) {
    self.recordingRect = recordingRect
    let samplesPerSecond = Self.resolvedSamplesPerSecond(for: fps)
    self.sampleInterval = 1.0 / Double(samplesPerSecond)
  }

  public func start() {
    reset()
    startUptime = ProcessInfo.processInfo.systemUptime
    appendCurrentSample(force: true)

    globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(
      matching: [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
    ) { [weak self] _ in
      Task { @MainActor [weak self] in
        self?.appendCurrentSample(force: false)
      }
    }

    let timer = Timer(timeInterval: sampleInterval, repeats: true) { [weak self] _ in
      Task { @MainActor [weak self] in
        self?.appendCurrentSample(force: false)
      }
    }
    self.timer = timer
    RunLoop.main.add(timer, forMode: .common)
  }

  public func pause() {
    guard startUptime != nil, pausedAtUptime == nil else { return }
    appendCurrentSample(force: true)
    pausedAtUptime = ProcessInfo.processInfo.systemUptime
  }

  public func resume() {
    guard let pausedAtUptime else { return }
    accumulatedPausedDuration += ProcessInfo.processInfo.systemUptime - pausedAtUptime
    self.pausedAtUptime = nil
    appendCurrentSample(force: true)
  }

  public func stop() -> [RecordedMouseSample] {
    appendCurrentSample(force: true)
    timer?.invalidate()
    timer = nil
    if let monitor = globalMouseMonitor {
      NSEvent.removeMonitor(monitor)
      globalMouseMonitor = nil
    }
    pausedAtUptime = nil
    return samples
  }

  public func reset() {
    timer?.invalidate()
    timer = nil
    if let monitor = globalMouseMonitor {
      NSEvent.removeMonitor(monitor)
      globalMouseMonitor = nil
    }
    samples.removeAll(keepingCapacity: true)
    startUptime = nil
    pausedAtUptime = nil
    accumulatedPausedDuration = 0
  }

  private func appendCurrentSample(force: Bool) {
    if pausedAtUptime != nil && !force { return }
    guard let elapsedTime = currentElapsedTime(), recordingRect.width > 0, recordingRect.height > 0 else { return }

    let mouseLocation = NSEvent.mouseLocation
    let rawX = (mouseLocation.x - recordingRect.minX) / recordingRect.width
    let rawY = (mouseLocation.y - recordingRect.minY) / recordingRect.height
    let topLeftY = 1.0 - rawY // Convert to top-left coordinate space

    let sample = RecordedMouseSample(
      time: elapsedTime,
      normalizedX: min(max(rawX, 0), 1),
      normalizedY: min(max(topLeftY, 0), 1),
      isInsideCapture: recordingRect.contains(mouseLocation)
    )

    if !force, let last = samples.last {
      let minDelta = min(sampleInterval * 0.5, 1.0 / 240.0)
      if sample.time - last.time < minDelta,
         sample.normalizedX == last.normalizedX,
         sample.normalizedY == last.normalizedY,
         sample.isInsideCapture == last.isInsideCapture {
        return
      }
    }

    samples.append(sample)
  }

  private func currentElapsedTime() -> TimeInterval? {
    guard let startUptime else { return nil }
    let refUptime = pausedAtUptime ?? ProcessInfo.processInfo.systemUptime
    return max(0, refUptime - startUptime - accumulatedPausedDuration)
  }
}
