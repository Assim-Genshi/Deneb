//
//  VideoEditorExportSettings.swift
//  cu
//
//  Export settings, background canvas styling, and dimension presets
//

import CoreGraphics
import Foundation
import SwiftUI

public enum ExportPreset: String, CaseIterable, Identifiable, Codable {
  case k4 = "4K (2160p)"
  case k1080 = "Full HD (1080p)"
  case k720 = "HD (720p)"

  public var id: String { rawValue }

  public var dimensions: CGSize {
    switch self {
    case .k4: return CGSize(width: 3840, height: 2160)
    case .k1080: return CGSize(width: 1920, height: 1080)
    case .k720: return CGSize(width: 1280, height: 720)
    }
  }
}

public struct VideoEditorExportSettings: Codable, Equatable, Sendable {
  public var preset: ExportPreset = .k1080
  public var padding: CGFloat = 40.0 // Padding around video in exported frame
  public var cornerRadius: CGFloat = 16.0 // Video corner radius
  public var shadowRadius: CGFloat = 20.0 // Video drop shadow radius
  public var shadowOpacity: Double = 0.35 // Video drop shadow opacity

  public init() {}
}
