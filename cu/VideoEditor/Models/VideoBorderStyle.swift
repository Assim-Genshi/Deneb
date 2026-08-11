//
//  VideoBorderStyle.swift
//  cu
//
//  Border style options for video frame customization (Solid, Dashed, Depth/Arc-style)
//

import Foundation
import SwiftUI

public enum VideoBorderStyle: String, CaseIterable, Identifiable, Codable, Sendable {
  case none = "None"
  case solid = "Solid"
  case dashed = "Dashed"
  case depth = "Depth"

  public var id: String { rawValue }

  public var label: String {
    switch self {
    case .none: return "None"
    case .solid: return "Solid"
    case .dashed: return "Dashed"
    case .depth: return "Depth"
    }
  }
}
