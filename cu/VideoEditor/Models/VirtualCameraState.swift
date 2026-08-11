//
//  VirtualCameraState.swift
//  cu
//
//  Normalized virtual camera transform for video preview and export.
//  Zoom < 1.0 scales the video down (replaces old padding concept),
//  zoom = 1.0 fits the video to the canvas, zoom > 1.0 zooms in.
//

import Foundation

/// Normalized camera transform used by both preview and export.
///
/// - `zoom`: 1.0 = video fills canvas, < 1.0 = video appears smaller (background visible),
///   > 1.0 = video is zoomed in (cropped).
/// - `offsetX`/`offsetY`: Normalized offset in range -1...1 where 0 = centered.
///   At zoom > 1.0, offset pans the visible viewport.
///   At zoom < 1.0, offset positions the video within the canvas.
public struct VirtualCameraTransform: Equatable, Codable, Sendable {
  public static let defaultZoom: CGFloat = 1.0
  public static let minZoom: CGFloat = 0.1
  public static let maxZoom: CGFloat = 4.0

  public var zoom: CGFloat
  public var offsetX: CGFloat
  public var offsetY: CGFloat

  public init(zoom: CGFloat = Self.defaultZoom, offsetX: CGFloat = 0, offsetY: CGFloat = 0) {
    self.zoom = zoom
    self.offsetX = offsetX
    self.offsetY = offsetY
  }

  /// Whether this transform has any effect (non-identity).
  public var isIdentity: Bool {
    zoom == Self.defaultZoom && offsetX == 0 && offsetY == 0
  }

  /// Reset to default (fit, centered).
  public mutating func reset() {
    zoom = Self.defaultZoom
    offsetX = 0
    offsetY = 0
  }

  /// Clamp all values to valid ranges.
  public mutating func clamp() {
    zoom = min(max(zoom, Self.minZoom), Self.maxZoom)
    offsetX = min(max(offsetX, -1), 1)
    offsetY = min(max(offsetY, -1), 1)
  }

  /// The fraction of the video visible at the current zoom (1.0 = all visible).
  public var visibleFraction: CGFloat {
    1.0 / max(zoom, Self.minZoom)
  }

  /// Compute pixel offset for a given frame size.
  public func pixelOffset(for frameSize: CGSize) -> CGSize {
    if zoom < 1.0 {
      let maxOffsetX = frameSize.width * (1 - zoom) / 2
      let maxOffsetY = frameSize.height * (1 - zoom) / 2
      return CGSize(
        width: offsetX * maxOffsetX,
        height: -offsetY * maxOffsetY
      )
    } else {
      let maxOffsetX = frameSize.width * (zoom - 1) / 2
      let maxOffsetY = frameSize.height * (zoom - 1) / 2
      return CGSize(
        width: -offsetX * maxOffsetX,
        height: offsetY * maxOffsetY
      )
    }
  }
}
