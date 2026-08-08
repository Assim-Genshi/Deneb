//
//  MicrophoneAudioCapturer.swift
//  cu
//
//  AVCaptureSession audio capturer for independent microphone input on macOS
//

import AVFoundation
import CoreMedia
import Foundation

public final class MicrophoneAudioCapturer: NSObject, @unchecked Sendable {
  private let captureSession = AVCaptureSession()
  private let audioOutput = AVCaptureAudioDataOutput()
  private let outputQueue = DispatchQueue(label: "com.yokai.cu.microphone.capture", qos: .userInitiated)

  private var onSampleBuffer: ((CMSampleBuffer) -> Void)?
  private var isConfigured = false
  public private(set) var isRunning = false

  public override init() {
    super.init()
  }

  public func configure(deviceID: String?, onSampleBuffer: @escaping (CMSampleBuffer) -> Void) throws {
    captureSession.beginConfiguration()
    defer { captureSession.commitConfiguration() }

    // Remove existing inputs
    for input in captureSession.inputs {
      captureSession.removeInput(input)
    }

    let device: AVCaptureDevice?
    if let deviceID = deviceID, !deviceID.isEmpty, let matchedDevice = AVCaptureDevice(uniqueID: deviceID) {
      device = matchedDevice
    } else {
      device = AVCaptureDevice.default(for: .audio)
    }

    guard let micDevice = device else {
      throw NSError(domain: "MicrophoneAudioCapturer", code: 1, userInfo: [NSLocalizedDescriptionKey: "No microphone device found"])
    }

    let input = try AVCaptureDeviceInput(device: micDevice)
    if captureSession.canAddInput(input) {
      captureSession.addInput(input)
    }

    if captureSession.canAddOutput(audioOutput) {
      captureSession.addOutput(audioOutput)
      audioOutput.setSampleBufferDelegate(self, queue: outputQueue)
      audioOutput.audioSettings = [
        AVFormatIDKey: kAudioFormatLinearPCM,
        AVSampleRateKey: 48000,
        AVLinearPCMBitDepthKey: 32,
        AVLinearPCMIsFloatKey: true,
        AVLinearPCMIsBigEndianKey: false,
        AVLinearPCMIsNonInterleaved: false
      ]
    }

    self.onSampleBuffer = onSampleBuffer
    self.isConfigured = true
  }

  public func start() {
    guard isConfigured, !isRunning else { return }
    captureSession.startRunning()
    isRunning = captureSession.isRunning
  }

  public func stop() {
    guard isRunning else { return }
    captureSession.stopRunning()
    isRunning = false
  }
}

extension MicrophoneAudioCapturer: AVCaptureAudioDataOutputSampleBufferDelegate {
  public func captureOutput(
    _ output: AVCaptureOutput,
    didOutput sampleBuffer: CMSampleBuffer,
    from connection: AVCaptureConnection
  ) {
    onSampleBuffer?(sampleBuffer)
  }
}
