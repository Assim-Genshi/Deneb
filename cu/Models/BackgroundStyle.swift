//
//  BackgroundStyle.swift
//  cu
//
//  Background canvas styles for video background customization
//

import Foundation
import SwiftUI

public enum GradientPreset: String, CaseIterable, Identifiable, Codable, Sendable {
  case sunset = "Sunset"
  case ocean = "Ocean"
  case midnight = "Midnight"
  case neon = "Neon"

  public var id: String { rawValue }

  public var colors: [Color] {
    switch self {
    case .sunset: return [Color.orange, Color.purple]
    case .ocean: return [Color.blue, Color.teal]
    case .midnight: return [Color.indigo, Color.black]
    case .neon: return [Color.purple, Color.pink]
    }
  }
}

public enum BackgroundStyle: Equatable, Codable, Sendable {
  case none
  case gradient(GradientPreset)
  case solidColor(Color)
  case wallpaper(URL)
  case blurred(URL)

  public var isNone: Bool {
    if case .none = self { return true }
    return false
  }

  public enum CodingKeys: String, CodingKey {
    case type, preset, colorData, url
  }

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let type = try container.decode(String.self, forKey: .type)
    switch type {
    case "none":
      self = .none
    case "gradient":
      let preset = try container.decode(GradientPreset.self, forKey: .preset)
      self = .gradient(preset)
    case "wallpaper":
      let url = try container.decode(URL.self, forKey: .url)
      self = .wallpaper(url)
    case "blurred":
      let url = try container.decode(URL.self, forKey: .url)
      self = .blurred(url)
    default:
      self = .none
    }
  }

  public func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case .none:
      try container.encode("none", forKey: .type)
    case .gradient(let preset):
      try container.encode("gradient", forKey: .type)
      try container.encode(preset, forKey: .preset)
    case .solidColor:
      try container.encode("solidColor", forKey: .type)
    case .wallpaper(let url):
      try container.encode("wallpaper", forKey: .type)
      try container.encode(url, forKey: .url)
    case .blurred(let url):
      try container.encode("blurred", forKey: .type)
      try container.encode(url, forKey: .url)
    }
  }
}
