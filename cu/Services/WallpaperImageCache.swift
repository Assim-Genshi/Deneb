//
//  WallpaperImageCache.swift
//  cu
//
//  In-memory downsampled image cache for background wallpapers to ensure 60fps lag-free scrolling.
//

import AppKit
import SwiftUI

public final class WallpaperImageCache: @unchecked Sendable {
  public static let shared = WallpaperImageCache()
  private let cache = NSCache<NSString, NSImage>()

  private init() {
    cache.countLimit = 50
  }

  public func image(for url: URL, targetHeight: CGFloat = 100) -> NSImage? {
    let key = "\(url.path)_\(Int(targetHeight))" as NSString
    if let cached = cache.object(forKey: key) {
      return cached
    }

    guard let original = NSImage(contentsOfFile: url.path) else { return nil }

    let aspectRatio = original.size.width / max(1, original.size.height)
    let targetWidth = targetHeight * aspectRatio
    let newSize = NSSize(width: targetWidth, height: targetHeight)

    let thumbnail = NSImage(size: newSize)
    thumbnail.lockFocus()
    original.draw(
      in: NSRect(origin: .zero, size: newSize),
      from: NSRect(origin: .zero, size: original.size),
      operation: .copy,
      fraction: 1.0
    )
    thumbnail.unlockFocus()

    cache.setObject(thumbnail, forKey: key)
    return thumbnail
  }
}
