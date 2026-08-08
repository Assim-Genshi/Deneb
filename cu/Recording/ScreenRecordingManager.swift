//
//  ScreenRecordingManager.swift
//  cu
//
//  Core ScreenCaptureKit manager handling screen recording, pause/resume,
//  audio pipeline, and cursor tracking metadata
//

import AVFoundation
import AppKit
import Combine
import CoreMedia
import Foundation
import ScreenCaptureKit

public enum RecordingState: Equatable, Sendable {
  case idle
  case preparing
  case recording
  case paused
  case stopping

  public var isRecordingOrPaused: Bool {
    self == .recording || self == .paused
  }
}

@MainActor
public final class ScreenRecordingManager: NSObject, ObservableObject {
  public static let shared = ScreenRecordingManager()

  @Published public private(set) var state: RecordingState = .idle
  @Published public private(set) var elapsedTime: TimeInterval = 0

  private var stream: SCStream?
  private let session = RecordingSession()
  private var mouseTracker: RecordingMouseTracker?
  private var micCapturer: MicrophoneAudioCapturer?

  private var timer: Timer?
  private var recordingStartTime: Date?
  private var pauseStartTime: Date?
  private var accumulatedPauseDuration: TimeInterval = 0
  private var lastPauseOffsetCMTime: CMTime = .zero

  private var outputURL: URL?
  private var recordingRect: CGRect = .zero
  private(set) public var recordedMouseSamples: [RecordedMouseSample] = []

  private override init() {
    super.init()
  }

  // MARK: - Prepare & Start

  public func prepareRecording(
    rect: CGRect,
    display: SCDisplay,
    format: VideoFormat = .mp4,
    quality: VideoQuality = .high,
    fps: Int = 60,
    captureMic: Bool = false,
    micDeviceID: String = "",
    captureSystemAudio: Bool = true
  ) async throws {
    guard state == .idle else { return }
    state = .preparing
    self.recordingRect = rect

    let tempDir = FileManager.default.temporaryDirectory
    let fileExtension = format.fileExtension
    let fileName = "cu_recording_\(Int(Date().timeIntervalSince1970)).\(fileExtension)"
    let fileURL = tempDir.appendingPathComponent(fileName)
    try? FileManager.default.removeItem(at: fileURL)
    self.outputURL = fileURL

    // Configure AVAssetWriter
    let writer = try AVAssetWriter(outputURL: fileURL, fileType: format.fileType)
    let pixelWidth = Int(rect.width * (NSScreen.main?.backingScaleFactor ?? 2.0))
    let pixelHeight = Int(rect.height * (NSScreen.main?.backingScaleFactor ?? 2.0))

    let videoSettings: [String: Any] = [
      AVVideoCodecKey: AVVideoCodecType.h264,
      AVVideoWidthKey: max(pixelWidth, 16),
      AVVideoHeightKey: max(pixelHeight, 16),
      AVVideoCompressionPropertiesKey: [
        AVVideoAverageBitRateKey: quality == .high ? 15_000_000 : 8_000_000,
        AVVideoExpectedSourceFrameRateKey: fps,
        AVVideoMaxKeyFrameIntervalKey: fps
      ]
    ]

    let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
    videoInput.expectsMediaDataInRealTime = true

    let adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: videoInput,
      sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: pixelWidth,
        kCVPixelBufferHeightKey as String: pixelHeight
      ]
    )

    if writer.canAdd(videoInput) {
      writer.add(videoInput)
    }

    // Add System Audio Input if enabled
    if captureSystemAudio {
      let audioSettings: [String: Any] = [
        AVFormatIDKey: kAudioFormatMPEG4AAC,
        AVSampleRateKey: 48000,
        AVNumberOfChannelsKey: 2,
        AVEncoderBitRateKey: 128000
      ]
      let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
      audioInput.expectsMediaDataInRealTime = true
      if writer.canAdd(audioInput) {
        writer.add(audioInput)
        session.audioInput = audioInput
      }
    }

    // Add Microphone Input if enabled
    if captureMic {
      let micSettings: [String: Any] = [
        AVFormatIDKey: kAudioFormatMPEG4AAC,
        AVSampleRateKey: 48000,
        AVNumberOfChannelsKey: 2,
        AVEncoderBitRateKey: 128000
      ]
      let micInput = AVAssetWriterInput(mediaType: .audio, outputSettings: micSettings)
      micInput.expectsMediaDataInRealTime = true
      if writer.canAdd(micInput) {
        writer.add(micInput)
        session.microphoneInput = micInput
      }

      let capturer = MicrophoneAudioCapturer()
      try capturer.configure(deviceID: micDeviceID) { [weak self] sampleBuffer in
        self?.session.appendMicrophoneSample(sampleBuffer)
      }
      self.micCapturer = capturer
    }

    writer.startWriting()

    session.reset()
    session.assetWriter = writer
    session.videoInput = videoInput
    session.pixelBufferAdaptor = adaptor

    // Configure ScreenCaptureKit Stream
    let filter = SCContentFilter(display: display, excludingApplications: [], exceptingWindows: [])
    let config = SCStreamConfiguration()
    config.width = pixelWidth
    config.height = pixelHeight
    config.minimumFrameInterval = CMTime(value: 1, timescale: CMTimeScale(fps))
    config.showsCursor = false // NATIVE CURSOR HIDDEN BY DEFAULT (for custom cursor scaling & smoothing)
    config.capturesAudio = captureSystemAudio
    config.sampleRate = 48000
    config.channelCount = 2

    let stream = SCStream(filter: filter, configuration: config, delegate: nil)
    try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: DispatchQueue(label: "com.yokai.cu.video.queue"))
    if captureSystemAudio {
      try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: DispatchQueue(label: "com.yokai.cu.audio.queue"))
    }

    self.stream = stream
    self.mouseTracker = RecordingMouseTracker(recordingRect: rect, fps: fps)
  }

  public func startRecording() async throws {
    guard state == .preparing, let stream = stream else { return }

    session.isCapturing = true
    try await stream.startCapture()
    micCapturer?.start()
    mouseTracker?.start()

    recordingStartTime = Date()
    accumulatedPauseDuration = 0
    state = .recording

    timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
      Task { @MainActor [weak self] in
        self?.updateTimer()
      }
    }
  }

  // MARK: - Pause & Resume

  public func pauseRecording() {
    guard state == .recording else { return }
    state = .paused
    session.isCapturing = false
    pauseStartTime = Date()
    mouseTracker?.pause()
  }

  public func resumeRecording() {
    guard state == .paused, let pauseStart = pauseStartTime else { return }
    let pausedDelta = Date().timeIntervalSince(pauseStart)
    accumulatedPauseDuration += pausedDelta
    self.pauseStartTime = nil

    let newOffset = CMTimeAdd(lastPauseOffsetCMTime, CMTime(seconds: pausedDelta, preferredTimescale: 1000000))
    lastPauseOffsetCMTime = newOffset
    session.setAccumulatedPauseOffset(newOffset)
    session.isCapturing = true
    mouseTracker?.resume()
    state = .recording
  }

  // MARK: - Stop Recording

  public func stopRecording() async -> URL? {
    guard state == .recording || state == .paused else { return nil }
    state = .stopping
    timer?.invalidate()
    timer = nil

    if let samples = mouseTracker?.stop() {
      self.recordedMouseSamples = samples
    }

    micCapturer?.stop()
    micCapturer = nil

    if let stream = stream {
      try? await stream.stopCapture()
      self.stream = nil
    }

    session.isCapturing = false
    session.finishInputs()
    await session.finishWriting()

    let finalURL = self.outputURL
    session.reset()
    state = .idle
    return finalURL
  }

  private func updateTimer() {
    guard state == .recording, let startTime = recordingStartTime else { return }
    elapsedTime = Date().timeIntervalSince(startTime) - accumulatedPauseDuration
  }
}

// MARK: - SCStreamOutput Delegate

extension ScreenRecordingManager: SCStreamOutput {
  nonisolated public func stream(
    _ stream: SCStream,
    didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
    of type: SCStreamOutputType
  ) {
    switch type {
    case .screen:
      session.appendVideoSample(sampleBuffer)
    case .audio:
      session.appendAudioSample(sampleBuffer)
    default:
      break
    }
  }
}
