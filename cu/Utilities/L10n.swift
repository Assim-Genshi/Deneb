//
//  L10n.swift
//  cu
//
//  Localization and display string helper
//

import Foundation

public enum L10n {
  public enum Common {
    public static var low: String { "Low" }
    public static var medium: String { "Medium" }
    public static var high: String { "High" }
    public static var custom: String { "Custom" }
    public static var cancel: String { "Cancel" }
    public static var close: String { "Close" }
    public static var save: String { "Save" }
    public static var preferences: String { "Preferences..." }
    public static var openSystemSettings: String { "Open System Settings" }
  }

  public enum VideoEditor {
    public static var auto: String { "Auto" }
    public static var manual: String { "Manual" }
    public static var keepOriginal: String { "Keep Original" }
    public static var mute: String { "Mute" }
    public static var customVolume: String { "Custom Volume" }
    public static var audioVolume: String { "Audio Volume" }
    public static var systemAudio: String { "System Audio" }
    public static var microphoneAudio: String { "Microphone" }
    public static func additionalAudioTrack(_ index: Int) -> String { "Audio Track \(index)" }
    public static var systemAudioShort: String { "System" }
    public static var microphoneAudioShort: String { "Mic" }
    public static func additionalAudioTrackShort(_ index: Int) -> String { "Track \(index)" }
    public static func originalDimensionsLabel(_ w: Int, _ h: Int) -> String { "Original (\(w)×\(h))" }
  }

  public enum VideoExport {
    public static var sessionCreationFailed: String { "Failed to create export session." }
    public static var exportFailed: String { "Video export failed." }
  }

  public enum ZoomCompositor {
    public static var noVideoTrack: String { "Video track missing for zoom compositor." }
    public static var compositionFailed: String { "Zoom video composition failed." }
    public static func trackMismatch(_ expected: String, _ available: String) -> String {
      "Track mismatch: expected \(expected), available \(available)"
    }
  }

  public enum GIF {
    public static var cannotReadSource: String { "Cannot read source GIF file." }
    public static var noFramesInGIF: String { "GIF file contains no frames." }
    public static var cannotCreateOutputFile: String { "Cannot create output GIF file." }
    public static var finalizeResizedFailed: String { "Failed to save resized GIF." }
  }

  public enum RecordingToolbar {
    public static var cancelRecording: String { "Cancel Recording" }
    public static var captureScreenshot: String { "Capture Screenshot" }
    public static var fullscreenCapture: String { "Fullscreen Capture" }
    public static var areaSelection: String { "Area Selection" }
    public static var areaSelectionCapture: String { "Area Selection Capture" }
    public static var toolbarAccessibility: String { "Recording Toolbar" }
    public static var outputVideo: String { "Video" }
    public static var outputGIF: String { "GIF" }
    public static var options: String { "Options" }
    public static var record: String { "Record" }
    public static var recordingOptionsAccessibility: String { "Recording Options" }
    public static var recordingOptionsHint: String { "Opens recording options popover" }
    public static var settingsTitle: String { "Recording Options" }
    public static var formatSection: String { "Format" }
    public static var qualitySection: String { "Quality & Frame Rate" }
    public static var overlaysSection: String { "Overlays & Effects" }
    public static var showCursor: String { "Show Cursor" }
    public static var highlightClicks: String { "Highlight Clicks" }
    public static var showKeystrokes: String { "Show Keystrokes" }
    public static var dimNonSelectedArea: String { "Dim Unselected Area" }
    public static var qualityHigh: String { "High" }
    public static var qualityMedium: String { "Medium" }
    public static var qualityLow: String { "Low" }
  }

  public enum Microphone {
    public static var options: String { "Microphone Options" }
    public static var on: String { "Microphone On" }
    public static var off: String { "Microphone Off" }
    public static var doNotUse: String { "Off" }
    public static var chooseInput: String { "Choose audio input device" }
    public static var accessRequiredTitle: String { "Microphone Access Required" }
    public static var preferencesMessage: String { "Please grant microphone access in System Settings." }
  }
}
