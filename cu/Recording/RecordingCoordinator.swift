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
  public weak var activeToolbarWindow: RecordingToolbarWindow?
  private var cancellables = Set<AnyCancellable>()

  private init() {
    ScreenRecordingManager.shared.$state
      .receive(on: DispatchQueue.main)
      .sink { [weak self] state in
        guard let self = self else { return }
        self.isRecordingActive = state.isRecordingOrPaused
        if let window = self.activeToolbarWindow {
          window.state.isRecording = state.isRecordingOrPaused
          window.state.isPaused = (state == .paused)
        }
      }
      .store(in: &cancellables)

    ScreenRecordingManager.shared.$elapsedTime
      .receive(on: DispatchQueue.main)
      .sink { [weak self] time in
        self?.activeToolbarWindow?.state.elapsedTime = time
      }
      .store(in: &cancellables)
  }

  public func startRecording(from window: RecordingToolbarWindow) {
    self.activeToolbarWindow = window
    Task {
      // Let the toolbar transition animation finish before heavy setup
      // (AVAssetWriter init, SCStream config) to avoid frame drops.
      try? await Task.sleep(for: .milliseconds(400))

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

  public func togglePauseResume() {
    if ScreenRecordingManager.shared.state == .paused {
      resumeRecording()
    } else if ScreenRecordingManager.shared.state == .recording {
      pauseRecording()
    }
  }

  public func stopRecording() {
    Task {
      if let outputURL = await ScreenRecordingManager.shared.stopRecording() {
        let mouseSamples = ScreenRecordingManager.shared.recordedMouseSamples
        print("Screen recording stopped! Opening in Video Editor with \(mouseSamples.count) mouse samples...")

        // Automatically hide and reset the recording toolbar window
        if let window = activeToolbarWindow {
          window.orderOut(nil)
          window.state.isRecording = false
          window.state.isPaused = false
          window.state.elapsedTime = 0
        }

        // Open the Video Editor window
        VideoEditorWindowController.shared.openEditor(with: outputURL, mouseSamples: mouseSamples)
      }
    }
  }
}
