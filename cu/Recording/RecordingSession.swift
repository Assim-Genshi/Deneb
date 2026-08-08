//
//  RecordingSession.swift
//  cu
//
//  Thread-safe session class for managing AVAssetWriter during screen recording
//

import AVFoundation
import CoreMedia
import Foundation
import ScreenCaptureKit

public final class RecordingSession: @unchecked Sendable {
  private let lock = NSLock()

  private var _assetWriter: AVAssetWriter?
  private var _videoInput: AVAssetWriterInput?
  private var _pixelBufferAdaptor: AVAssetWriterInputPixelBufferAdaptor?
  private var _audioInput: AVAssetWriterInput?
  private var _microphoneInput: AVAssetWriterInput?
  private var _sessionStarted = false
  private var _isCapturing = false
  private var _firstTimestamp: CMTime?
  private var _pauseOffsetAccumulator: CMTime = .zero
  private var _onFirstVideoFrame: (() -> Void)?

  public init() {}

  public var assetWriter: AVAssetWriter? {
    get { lock.withLock { _assetWriter } }
    set { lock.withLock { _assetWriter = newValue } }
  }

  public var videoInput: AVAssetWriterInput? {
    get { lock.withLock { _videoInput } }
    set { lock.withLock { _videoInput = newValue } }
  }

  public var pixelBufferAdaptor: AVAssetWriterInputPixelBufferAdaptor? {
    get { lock.withLock { _pixelBufferAdaptor } }
    set { lock.withLock { _pixelBufferAdaptor = newValue } }
  }

  public var audioInput: AVAssetWriterInput? {
    get { lock.withLock { _audioInput } }
    set { lock.withLock { _audioInput = newValue } }
  }

  public var microphoneInput: AVAssetWriterInput? {
    get { lock.withLock { _microphoneInput } }
    set { lock.withLock { _microphoneInput = newValue } }
  }

  public var sessionStarted: Bool {
    get { lock.withLock { _sessionStarted } }
    set { lock.withLock { _sessionStarted = newValue } }
  }

  public var isCapturing: Bool {
    get { lock.withLock { _isCapturing } }
    set { lock.withLock { _isCapturing = newValue } }
  }

  public func setOnFirstVideoFrame(_ callback: (() -> Void)?) {
    lock.withLock { _onFirstVideoFrame = callback }
  }

  public func setAccumulatedPauseOffset(_ offset: CMTime) {
    lock.withLock { _pauseOffsetAccumulator = offset }
  }

  private func adjustedAudioSampleBuffer(_ sampleBuffer: CMSampleBuffer, offset: CMTime) -> CMSampleBuffer? {
    guard offset.isNumeric, offset > .zero else { return sampleBuffer }
    var timingInfo = CMSampleTimingInfo()
    let status = CMSampleBufferGetSampleTimingInfo(sampleBuffer, at: 0, timingInfoOut: &timingInfo)
    guard status == noErr else { return nil }

    timingInfo.presentationTimeStamp = CMTimeSubtract(timingInfo.presentationTimeStamp, offset)
    if timingInfo.decodeTimeStamp.isValid {
      timingInfo.decodeTimeStamp = CMTimeSubtract(timingInfo.decodeTimeStamp, offset)
    }

    var adjustedBuffer: CMSampleBuffer?
    let copyStatus = CMSampleBufferCreateCopyWithNewTiming(
      allocator: kCFAllocatorDefault,
      sampleBuffer: sampleBuffer,
      sampleTimingEntryCount: 1,
      sampleTimingArray: &timingInfo,
      sampleBufferOut: &adjustedBuffer
    )
    return copyStatus == noErr ? adjustedBuffer : nil
  }

  public func appendVideoSample(_ sampleBuffer: CMSampleBuffer) {
    guard let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
          let statusRawValue = attachments.first?[.status] as? Int,
          let status = SCFrameStatus(rawValue: statusRawValue),
          status == .complete else {
      return
    }

    guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
    let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
    guard timestamp.isValid else { return }

    let (writer, videoInput, adaptor, shouldStartSession, onFirstVideoFrame, offset): (
      AVAssetWriter?, AVAssetWriterInput?, AVAssetWriterInputPixelBufferAdaptor?, Bool, (() -> Void)?, CMTime
    ) = lock.withLock {
      guard _isCapturing, let writer = _assetWriter, writer.status == .writing else {
        return (nil, nil, nil, false, nil, .zero)
      }

      let offset = _pauseOffsetAccumulator
      let adjustedTimestamp = offset.isNumeric && offset > .zero ? CMTimeSubtract(timestamp, offset) : timestamp

      var needsSessionStart = false
      if !_sessionStarted {
        _sessionStarted = true
        _firstTimestamp = adjustedTimestamp
        needsSessionStart = true
      }

      return (writer, _videoInput, _pixelBufferAdaptor, needsSessionStart, _onFirstVideoFrame, offset)
    }

    guard let writer = writer, let videoInput = videoInput, let adaptor = adaptor else { return }
    let adjustedTimestamp = offset.isNumeric && offset > .zero ? CMTimeSubtract(timestamp, offset) : timestamp

    if shouldStartSession {
      writer.startSession(atSourceTime: adjustedTimestamp)
      onFirstVideoFrame?()
    }

    if videoInput.isReadyForMoreMediaData {
      adaptor.append(pixelBuffer, withPresentationTime: adjustedTimestamp)
    }
  }

  public func appendAudioSample(_ sampleBuffer: CMSampleBuffer) {
    let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
    guard timestamp.isValid else { return }

    let (writer, audioInput, firstTs, offset): (AVAssetWriter?, AVAssetWriterInput?, CMTime?, CMTime) = lock.withLock {
      guard _isCapturing, let writer = _assetWriter, writer.status == .writing else {
        return (nil, nil, nil, .zero)
      }
      return (writer, _audioInput, _firstTimestamp, _pauseOffsetAccumulator)
    }

    guard let writer = writer, writer.status == .writing, let audioInput = audioInput, let firstTs = firstTs else { return }
    let adjustedTimestamp = offset.isNumeric && offset > .zero ? CMTimeSubtract(timestamp, offset) : timestamp
    guard CMTimeCompare(adjustedTimestamp, firstTs) >= 0 else { return }

    if audioInput.isReadyForMoreMediaData {
      if let bufferToAppend = adjustedAudioSampleBuffer(sampleBuffer, offset: offset) {
        audioInput.append(bufferToAppend)
      }
    }
  }

  public func appendMicrophoneSample(_ sampleBuffer: CMSampleBuffer) {
    let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
    guard timestamp.isValid else { return }

    let (writer, microphoneInput, firstTs, offset): (AVAssetWriter?, AVAssetWriterInput?, CMTime?, CMTime) = lock.withLock {
      guard _isCapturing, let writer = _assetWriter, writer.status == .writing else {
        return (nil, nil, nil, .zero)
      }
      return (writer, _microphoneInput, _firstTimestamp, _pauseOffsetAccumulator)
    }

    guard let writer = writer, writer.status == .writing, let microphoneInput = microphoneInput, let firstTs = firstTs else { return }
    let adjustedTimestamp = offset.isNumeric && offset > .zero ? CMTimeSubtract(timestamp, offset) : timestamp
    guard CMTimeCompare(adjustedTimestamp, firstTs) >= 0 else { return }

    if microphoneInput.isReadyForMoreMediaData {
      if let bufferToAppend = adjustedAudioSampleBuffer(sampleBuffer, offset: offset) {
        microphoneInput.append(bufferToAppend)
      }
    }
  }

  public func finishInputs() {
    lock.withLock {
      _videoInput?.markAsFinished()
      _audioInput?.markAsFinished()
      _microphoneInput?.markAsFinished()
    }
  }

  public func cancelWriting() {
    lock.withLock {
      _assetWriter?.cancelWriting()
    }
  }

  public func finishWriting() async {
    let writer = lock.withLock { _assetWriter }
    guard let writer = writer else { return }
    if writer.status == .writing {
      await writer.finishWriting()
    }
  }

  public func reset() {
    lock.withLock {
      _assetWriter = nil
      _videoInput = nil
      _pixelBufferAdaptor = nil
      _audioInput = nil
      _microphoneInput = nil
      _sessionStarted = false
      _isCapturing = false
      _firstTimestamp = nil
      _pauseOffsetAccumulator = .zero
      _onFirstVideoFrame = nil
    }
  }
}
