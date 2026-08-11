//
//  VideoEditorState.swift
//  cu
//
//  Central state management for video editor
//

import AVFoundation
import AppKit
import Combine
import SwiftUI

public enum EditorAction: Equatable {
  case trimStart(old: CMTime, new: CMTime)
  case trimEnd(old: CMTime, new: CMTime)
  case addZoom(segment: ZoomSegment)
  case removeZoom(segment: ZoomSegment)
  case updateZoom(old: ZoomSegment, new: ZoomSegment)
  case addSpeed(segment: SpeedSegment)
  case removeSpeed(segment: SpeedSegment)
  case updateSpeed(old: SpeedSegment, new: SpeedSegment)
  case toggleMute(old: Bool, new: Bool)
  case updateBackground(
    oldStyle: BackgroundStyle, newStyle: BackgroundStyle,
    oldShadow: CGFloat, newShadow: CGFloat,
    oldCorner: CGFloat, newCorner: CGFloat
  )
  case updateCamera(old: VirtualCameraTransform, new: VirtualCameraTransform)

  public static func == (lhs: EditorAction, rhs: EditorAction) -> Bool {
    switch (lhs, rhs) {
    case (.trimStart(let lOld, let lNew), .trimStart(let rOld, let rNew)):
      return CMTimeCompare(lOld, rOld) == 0 && CMTimeCompare(lNew, rNew) == 0
    case (.trimEnd(let lOld, let lNew), .trimEnd(let rOld, let rNew)):
      return CMTimeCompare(lOld, rOld) == 0 && CMTimeCompare(lNew, rNew) == 0
    case (.addZoom(let l), .addZoom(let r)):
      return l == r
    case (.removeZoom(let l), .removeZoom(let r)):
      return l == r
    case (.updateZoom(let lOld, let lNew), .updateZoom(let rOld, let rNew)):
      return lOld == rOld && lNew == rNew
    case (.addSpeed(let l), .addSpeed(let r)):
      return l == r
    case (.removeSpeed(let l), .removeSpeed(let r)):
      return l == r
    case (.updateSpeed(let lOld, let lNew), .updateSpeed(let rOld, let rNew)):
      return lOld == rOld && lNew == rNew
    case (.toggleMute(let lOld, let lNew), .toggleMute(let rOld, let rNew)):
      return lOld == rOld && lNew == rNew
    case (.updateBackground(let l1, let l2, let l3, let l4, let l5, let l6),
          .updateBackground(let r1, let r2, let r3, let r4, let r5, let r6)):
      return l1 == r1 && l2 == r2 && l3 == r3 && l4 == r4 && l5 == r5 && l6 == r6
    case (.updateCamera(let lOld, let lNew), .updateCamera(let rOld, let rNew)):
      return lOld == rOld && lNew == rNew
    default:
      return false
    }
  }
}

@MainActor
public final class VideoEditorPlaybackState: ObservableObject {
  @Published public private(set) var currentTime: CMTime = .zero
  @Published public private(set) var isPlaying: Bool = false
  @Published public private(set) var isScrubbing: Bool = false

  public var formattedCurrentTime: String {
    Self.formatTime(currentTime)
  }

  public func setCurrentTime(_ time: CMTime) {
    guard CMTimeCompare(currentTime, time) != 0 else { return }
    currentTime = time
  }

  public func setPlaying(_ value: Bool) {
    guard isPlaying != value else { return }
    isPlaying = value
  }

  public func setScrubbing(_ value: Bool) {
    guard isScrubbing != value else { return }
    isScrubbing = value
  }

  private static func formatTime(_ time: CMTime) -> String {
    let totalSeconds = Int(CMTimeGetSeconds(time))
    let hours = totalSeconds / 3600
    let minutes = (totalSeconds % 3600) / 60
    let seconds = totalSeconds % 60

    if hours > 0 {
      return String(format: "%d:%02d:%02d", hours, minutes, seconds)
    }

    return String(format: "%02d:%02d", minutes, seconds)
  }
}

@MainActor
public final class VideoEditorState: ObservableObject {
  public private(set) var sourceURL: URL
  public private(set) var originalURL: URL
  public var videoURL: URL? { sourceURL }
  public var asset: AVAsset?
  public var player: AVPlayer?
  public let playbackState = VideoEditorPlaybackState()

  @Published public private(set) var duration: CMTime = .zero
  @Published public private(set) var naturalSize: CGSize = .zero
  @Published public private(set) var audioTrackRoles: [VideoEditorAudioTrackRole] = []

  @Published public var trimStart: CMTime = .zero {
    didSet { invalidateSpeedMap() }
  }
  @Published public var trimEnd: CMTime = .zero {
    didSet { invalidateSpeedMap() }
  }

  @Published public var speedSegments: [SpeedSegment] = [] {
    didSet { invalidateSpeedMap() }
  }
  @Published public var selectedSpeedId: UUID? = nil

  private var cachedSpeedTimeMap: SpeedTimeMap?

  public var speedTimeMap: SpeedTimeMap {
    if let cached = cachedSpeedTimeMap { return cached }
    let map = SpeedTimeMap(
      speedSegments: speedSegments,
      trimStart: CMTimeGetSeconds(trimStart),
      trimEnd: CMTimeGetSeconds(trimEnd)
    )
    cachedSpeedTimeMap = map
    return map
  }

  private func invalidateSpeedMap() { cachedSpeedTimeMap = nil }

  public var hasSpeedSegments: Bool {
    speedSegments.contains { $0.isEnabled && $0.rate != 1.0 }
  }

  public var effectiveOutputDuration: CMTime {
    hasSpeedSegments ? speedTimeMap.scaledCMDuration() : trimmedDuration
  }

  @Published public var isMuted: Bool = false {
    didSet {
      player?.isMuted = isMuted
    }
  }
  @Published public var isLooping: Bool = true

  @Published public private(set) var frameThumbnails: [NSImage] = []
  @Published public private(set) var isExtractingFrames: Bool = false

  @Published public var zoomSegments: [ZoomSegment] = []
  @Published public var selectedZoomId: UUID? = nil
  @Published public var isZoomTrackVisible: Bool = true
  @Published public var isSpeedTrackVisible: Bool = true
  @Published public var isVideoInfoSidebarVisible: Bool = false
  @Published public var isLeftSidebarVisible: Bool = true
  @Published public var isRightSidebarVisible: Bool = true
  @Published public var zoomTransitionDuration: TimeInterval = ZoomCalculator.defaultTransitionDuration

  @Published public private(set) var recordingMetadata: RecordingMetadata?
  @Published public private(set) var autoFocusPaths: [UUID: [AutoFocusCameraSample]] = [:]

  @Published public var backgroundStyle: BackgroundStyle = .none
  @Published public var cameraTransform = VirtualCameraTransform()
  @Published public var borderStyle: VideoBorderStyle = .none
  @Published public var borderWidth: CGFloat = 3
  @Published public var borderColor: Color = .white.opacity(0.4)
  @Published public var backgroundCornerRadius: CGFloat = 16
  @Published public var backgroundShadowIntensity: CGFloat = 0.5
  @Published public var backgroundShadowBlur: CGFloat = 20
  @Published public var backgroundShadowOpacity: Double = 0.4
  @Published public var backgroundShadowYOffset: CGFloat = 10
  @Published public var backgroundShadowColor: Color = .black

  @Published public var isExporting: Bool = false
  @Published public var exportProgress: Float = 0
  @Published public var exportStatusMessage: String = "Preparing..."

  @Published public var exportSettings: ExportSettings = ExportSettings()
  @Published public var hasUnsavedChanges: Bool = false

  @Published public private(set) var canUndo: Bool = false
  @Published public private(set) var canRedo: Bool = false
  private var undoStack: [EditorAction] = []
  private var redoStack: [EditorAction] = []

  private nonisolated(unsafe) var timeObserverToken: Any?
  private nonisolated(unsafe) var timeObserverPlayer: AVPlayer?
  private var cancellables = Set<AnyCancellable>()

  public var trimmedDuration: CMTime {
    CMTimeSubtract(trimEnd, trimStart)
  }

  public var filename: String {
    sourceURL.lastPathComponent
  }

  public var fileExtension: String {
    sourceURL.pathExtension.lowercased()
  }

  public var isGIF: Bool {
    fileExtension == "gif"
  }

  public var formattedDuration: String {
    formatTime(duration)
  }

  public var formattedCurrentTime: String {
    formatTime(playbackState.currentTime)
  }

  public var formattedTrimmedDuration: String {
    formatTime(trimmedDuration)
  }

  public var formattedOutputDuration: String {
    formatTime(effectiveOutputDuration)
  }

  public var resolutionString: String {
    guard naturalSize.width > 0 && naturalSize.height > 0 else { return "—" }
    return "\(Int(naturalSize.width)) × \(Int(naturalSize.height))"
  }

  public init(url: URL, originalURL: URL? = nil, mouseSamples: [RecordedMouseSample] = []) {
    self.sourceURL = url
    self.originalURL = originalURL ?? url
    let initialMetadata = RecordingMetadata(mouseSamples: mouseSamples)
    self.recordingMetadata = initialMetadata

    loadVideo(url: url)
  }

  public func loadVideo(url: URL) {
    self.sourceURL = url
    let asset = AVURLAsset(url: url)
    let playerItem = AVPlayerItem(asset: asset)
    let newPlayer = AVPlayer(playerItem: playerItem)

    self.asset = asset
    self.player = newPlayer

    Task {
      do {
        let cmDuration = try await asset.load(.duration)
        let seconds = cmDuration.seconds
        guard seconds.isFinite && seconds > 0 else { return }

        self.duration = cmDuration
        self.trimStart = .zero
        self.trimEnd = cmDuration

        if let track = try await asset.loadTracks(withMediaType: .video).first {
          let size = try await track.load(.naturalSize)
          let transform = try await track.load(.preferredTransform)
          let transformedSize = size.applying(transform)
          self.naturalSize = CGSize(width: abs(transformedSize.width), height: abs(transformedSize.height))
        }

        if let samples = self.recordingMetadata?.mouseSamples, !samples.isEmpty {
          self.rebuildAutoFocusPaths()
        }

        await self.extractFrames()
      } catch {
        print("Error loading video duration: \(error)")
      }
    }

    setupTimeObserver(for: newPlayer)
  }

  public func extractFrames() async {
    guard !isGIF else { return }
    let totalSeconds = CMTimeGetSeconds(duration)
    guard totalSeconds > 0 else { return }

    isExtractingFrames = true
    defer { isExtractingFrames = false }

    let frameCount = 25
    let targetSize = CGSize(width: 120, height: 68)
    let inputURL = sourceURL

    let cgImages: [CGImage] = await withCheckedContinuation { continuation in
      DispatchQueue.global(qos: .userInitiated).async {
        autoreleasepool {
          let asset = AVAsset(url: inputURL)
          let generator = AVAssetImageGenerator(asset: asset)
          generator.appliesPreferredTrackTransform = true
          generator.maximumSize = targetSize
          generator.requestedTimeToleranceBefore = .zero
          generator.requestedTimeToleranceAfter = .zero

          var images: [CGImage] = []
          images.reserveCapacity(frameCount)

          for i in 0..<frameCount {
            let progress = frameCount > 1 ? Double(i) / Double(frameCount - 1) : 0
            let time = CMTime(seconds: totalSeconds * progress, preferredTimescale: 600)
            if let cgImage = try? generator.copyCGImage(at: time, actualTime: nil) {
              images.append(cgImage)
            }
          }

          continuation.resume(returning: images)
        }
      }
    }

    self.frameThumbnails = cgImages.map { image in
      NSImage(cgImage: image, size: NSSize(width: 120, height: 68))
    }
  }

  public func loadMetadata() async {
    if CMTimeGetSeconds(duration) > 0 && frameThumbnails.isEmpty {
      await extractFrames()
    }
  }

  private func setupTimeObserver(for player: AVPlayer) {
    if let token = timeObserverToken, let oldPlayer = timeObserverPlayer {
      oldPlayer.removeTimeObserver(token)
    }

    self.timeObserverPlayer = player
    let interval = CMTime(value: 1, timescale: 30)
    timeObserverToken = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
      Task { @MainActor [weak self] in
        guard let self = self, !self.playbackState.isScrubbing else { return }
        self.playbackState.setCurrentTime(time)

        if self.trimEnd > self.trimStart && CMTimeCompare(time, self.trimEnd) >= 0 {
          if self.isLooping {
            self.seek(to: self.trimStart)
            self.play()
          } else {
            self.pause()
            self.seek(to: self.trimStart)
          }
        }
      }
    }
  }

  public func play() {
    guard let player = player else { return }
    if CMTimeCompare(playbackState.currentTime, trimEnd) >= 0 {
      seek(to: trimStart)
    }
    player.play()
    playbackState.setPlaying(true)
  }

  public func pause() {
    guard let player = player else { return }
    player.pause()
    playbackState.setPlaying(false)
  }

  public func togglePlayPause() {
    if playbackState.isPlaying {
      pause()
    } else {
      play()
    }
  }

  public func seek(to time: CMTime, isScrubbing: Bool = false) {
    playbackState.setCurrentTime(time)
    guard let player = player else { return }
    if isScrubbing {
      player.seek(to: time, toleranceBefore: .positiveInfinity, toleranceAfter: .positiveInfinity)
    } else {
      player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
    }
  }

  public func autoFocusPath(for segment: ZoomSegment) -> [AutoFocusCameraSample] {
    autoFocusPaths[segment.id] ?? []
  }

  public func rebuildAutoFocusPaths() {
    guard let metadata = recordingMetadata else { return }
    var paths: [UUID: [AutoFocusCameraSample]] = [:]
    for segment in zoomSegments where segment.isAutoMode {
      paths[segment.id] = VideoEditorAutoFocusEngine.buildPath(from: metadata, segment: segment)
    }
    self.autoFocusPaths = paths
  }

  public func addZoomSegment(at timeSeconds: TimeInterval) {
    let newSegment = ZoomSegment(
      startTime: max(timeSeconds - 1.0, 0),
      duration: 2.0,
      zoomLevel: 2.0,
      zoomCenter: CGPoint(x: 0.5, y: 0.5),
      zoomType: .manual
    )
    zoomSegments.append(newSegment)
    hasUnsavedChanges = true
  }

  public func removeZoomSegment(id: UUID) {
    zoomSegments.removeAll { $0.id == id }
    autoFocusPaths.removeValue(forKey: id)
    hasUnsavedChanges = true
  }

  public func markAsSaved() {
    hasUnsavedChanges = false
  }

  private func formatTime(_ time: CMTime) -> String {
    let totalSeconds = Int(CMTimeGetSeconds(time))
    let minutes = (totalSeconds % 3600) / 60
    let seconds = totalSeconds % 60
    return String(format: "%02d:%02d", minutes, seconds)
  }

  deinit {
    if let token = timeObserverToken, let player = timeObserverPlayer {
      player.removeTimeObserver(token)
    }
  }
}
