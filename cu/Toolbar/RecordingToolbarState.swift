//
//  RecordingToolbarState.swift
//  cu
//

import Foundation
import Combine
import SwiftUI
import AVFoundation

public enum RecordingCaptureMode: String, CaseIterable, Identifiable {
  case area
  case fullscreen
  case application

  public var id: String { rawValue }
}

public enum VideoFormat: String, CaseIterable, Identifiable {
  case mp4
  case mov
  case gif

  public var id: String { rawValue }

  public var fileExtension: String { rawValue }

  public var fileType: AVFileType {
    switch self {
    case .mov: return .mov
    case .mp4: return .mp4
    case .gif: return .mov
    }
  }

  public var displayName: String {
    switch self {
    case .mp4: return "MP4"
    case .mov: return "MOV"
    case .gif: return "GIF"
    }
  }
}

public enum VideoQuality: String, CaseIterable, Identifiable {
  case high
  case medium

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .high: return "60 FPS"
    case .medium: return "30 FPS"
    }
  }
}

public struct RecordingMicrophoneDevice: Identifiable, Hashable {
  public let id: String
  public let displayName: String

  public init(id: String, displayName: String) {
    self.id = id
    self.displayName = displayName
  }
}

@MainActor
public final class RecordingToolbarState: ObservableObject {
  @Published public var captureMode: RecordingCaptureMode = .fullscreen
  @Published public var selectedFormat: VideoFormat = .mp4
  @Published public var selectedQuality: VideoQuality = .high
  @Published public var captureMicrophone: Bool = false
  @Published public var microphoneDeviceID: String = ""
  @Published public var captureSystemAudio: Bool = true
  @Published public var showCursor: Bool = true
  @Published public var highlightClicks: Bool = false
  @Published public var showKeystrokes: Bool = false
  @Published public var dimNonSelectedArea: Bool = true
  @Published public var isRecording: Bool = false

  public var onCaptureModeChanged: ((RecordingCaptureMode) -> Void)?

  public init() {}
}
