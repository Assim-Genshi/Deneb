//
//  RecordingCoordinator.swift
//  cu
//
//  Coordinator managing user recording flow, toolbar window interactions,
//  and ScreenRecordingManager lifecycle
//

import AppKit
import Combine
import Foundation
import ScreenCaptureKit

@MainActor
public final class RecordingCoordinator: ObservableObject {
  public static let shared = RecordingCoordinator()

  @Published public private(set) var isRecordingActive = false
  private var cancellables = Set<AnyCancellable>()

  private init() {
    ScreenRecordingManager.shared.$state
      .receive(on: DispatchQueue.main)
      .sink { [weak self] state in
        self?.isRecordingActive = state.isRecordingOrPaused
      }
      .store(in: &cancellables)
  }

  public func startRecording(from window: RecordingToolbarWindow) {
    Task {
      do {
        let displays = try await SCShareableContent.current.displays
        guard let mainDisplay = displays.first else { return }

        let screenFrame = NSScreen.main?.frame ?? CGRect(x: 0, y: 0, width: 1920, height: 1080)

        let state = window.state
        try await ScreenRecordingManager.shared.prepareRecording(
          rect: screenFrame,
          display: mainDisplay,
          format: state.selectedFormat,
          quality: state.selectedQuality,
          fps: 60,
          captureMic: state.captureMicrophone,
          micDeviceID: state.microphoneDeviceID,
          captureSystemAudio: state.captureSystemAudio
        )

        try await ScreenRecordingManager.shared.startRecording()
        print("Screen recording started successfully!")
      } catch {
        print("Failed to start screen recording: \(error)")
      }
    }
  }

  public func pauseRecording() {
    ScreenRecordingManager.shared.pauseRecording()
  }

  public func resumeRecording() {
    ScreenRecordingManager.shared.resumeRecording()
  }

  public func stopRecording() {
    Task {
      if let outputURL = await ScreenRecordingManager.shared.stopRecording() {
        let mouseSamples = ScreenRecordingManager.shared.recordedMouseSamples
        print("Screen recording stopped! Opening in Video Editor with \(mouseSamples.count) mouse samples...")
        VideoEditorWindowController.shared.openEditor(with: outputURL, mouseSamples: mouseSamples)
      }
    }
  }
}
