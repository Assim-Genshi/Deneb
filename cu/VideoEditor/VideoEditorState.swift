//
//  VideoEditorState.swift
//  cu
//
//  Central state manager for the video editor: playback, timeline trim, zoom/speed tracks, and export settings
//

import AVFoundation
import Combine
import CoreGraphics
import Foundation
import SwiftUI

@MainActor
public final class VideoEditorState: ObservableObject {
  @Published public var videoURL: URL?
  @Published public var player: AVPlayer?

  // Playback state
  @Published public var currentTime: TimeInterval = 0
  @Published public var duration: TimeInterval = 0
  @Published public var isPlaying: Bool = false
  @Published public var isScrubbing: Bool = false

  // Trim range
  @Published public var trimStartTime: TimeInterval = 0
  @Published public var trimEndTime: TimeInterval = 0

  // Tracks & Settings
  @Published public var zoomSegments: [ZoomSegment] = []
  @Published public var speedSegments: [SpeedSegment] = []
  @Published public var exportSettings = VideoEditorExportSettings()
  @Published public var autoFocusSettings = VideoEditorAutoFocusSettings()

  // Recorded Mouse Metadata for Smart Camera
  @Published public var mouseSamples: [RecordedMouseSample] = []

  private nonisolated(unsafe) var timeObserverToken: Any?
  private nonisolated(unsafe) var timeObserverPlayer: AVPlayer?
  private var cancellables = Set<AnyCancellable>()

  public init(videoURL: URL? = nil, mouseSamples: [RecordedMouseSample] = []) {
    self.mouseSamples = mouseSamples
    if let videoURL = videoURL {
      loadVideo(url: videoURL)
    }
  }

  public func loadVideo(url: URL) {
    self.videoURL = url
    let asset = AVURLAsset(url: url)
    let playerItem = AVPlayerItem(asset: asset)
    let newPlayer = AVPlayer(playerItem: playerItem)

    self.player = newPlayer

    Task {
      do {
        let cmDuration = try await asset.load(.duration)
        let seconds = cmDuration.seconds
        guard seconds.isFinite && seconds > 0 else { return }

        self.duration = seconds
        self.trimStartTime = 0
        self.trimEndTime = seconds

        // Auto-generate Smart Camera zoom segments if mouse samples exist
        if !self.mouseSamples.isEmpty {
          self.zoomSegments = VideoEditorAutoFocusEngine.buildAutoZoomSegments(
            from: self.mouseSamples,
            settings: self.autoFocusSettings
          )
        }
      } catch {
        print("Error loading video duration: \(error)")
      }
    }

    setupTimeObserver(for: newPlayer)
  }

  private func setupTimeObserver(for player: AVPlayer) {
    if let token = timeObserverToken, let oldPlayer = timeObserverPlayer {
      oldPlayer.removeTimeObserver(token)
    }

    self.timeObserverPlayer = player
    let interval = CMTime(value: 1, timescale: 30) // 30 FPS playback observer
    timeObserverToken = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
      Task { @MainActor [weak self] in
        guard let self = self, !self.isScrubbing else { return }
        let secs = time.seconds
        if secs.isFinite {
          self.currentTime = secs

          // Loop playback within trim range
          if self.trimEndTime > self.trimStartTime && secs >= self.trimEndTime {
            self.seek(to: self.trimStartTime)
          }
        }
      }
    }
  }

  public func play() {
    guard let player = player else { return }
    if currentTime >= trimEndTime {
      seek(to: trimStartTime)
    }
    player.play()
    isPlaying = true
  }

  public func pause() {
    guard let player = player else { return }
    player.pause()
    isPlaying = false
  }

  public func togglePlayPause() {
    if isPlaying {
      pause()
    } else {
      play()
    }
  }

  public func seek(to time: TimeInterval) {
    guard let player = player else { return }
    let targetTime = min(max(time, trimStartTime), trimEndTime)
    self.currentTime = targetTime
    let cmTime = CMTime(seconds: targetTime, preferredTimescale: 600)
    player.seek(to: cmTime, toleranceBefore: .zero, toleranceAfter: .zero)
  }

  public func addZoomSegment(at time: TimeInterval) {
    let newSegment = ZoomSegment(
      startTime: max(time - 1.0, trimStartTime),
      duration: 2.0,
      zoomLevel: 2.0,
      zoomCenter: CGPoint(x: 0.5, y: 0.5),
      type: .manual
    )
    zoomSegments.append(newSegment)
  }

  public func removeZoomSegment(id: UUID) {
    zoomSegments.removeAll { $0.id == id }
  }

  deinit {
    if let token = timeObserverToken, let player = timeObserverPlayer {
      player.removeTimeObserver(token)
    }
  }
}
