//
//  WallpaperPreset.swift
//  cu
//
//  Wallpaper preset definitions and asset resolvers for video background customization.
//

import Foundation
import SwiftUI

public struct WallpaperPreset: Identifiable, Equatable, Sendable {
  public let id: String
  public let name: String
  public let filename: String

  public init(id: String, name: String, filename: String) {
    self.id = id
    self.name = name
    self.filename = filename
  }

  public var fileURL: URL? {
    if let bundleURL = Bundle.main.url(forResource: filename, withExtension: "jpg", subdirectory: "Wallpapers") {
      return bundleURL
    }
    if let directURL = Bundle.main.url(forResource: filename, withExtension: "jpg") {
      return directURL
    }
    let localPath = "/Users/assimgenshi/Documents/2.coding project/cu/cu/Preview Content/Wallpapers/\(filename).jpg"
    if FileManager.default.fileExists(atPath: localPath) {
      return URL(fileURLWithPath: localPath)
    }
    return nil
  }

  public static let allWallpapers: [WallpaperPreset] = [
    WallpaperPreset(id: "abstract-amber", name: "Amber", filename: "default-abstract-amber"),
    WallpaperPreset(id: "abstract-blue", name: "Blue Abstract", filename: "default-abstract-blue"),
    WallpaperPreset(id: "abstract-cyan", name: "Cyan", filename: "default-abstract-cyan"),
    WallpaperPreset(id: "abstract-magenta", name: "Magenta", filename: "default-abstract-magenta"),
    WallpaperPreset(id: "abstract-violet", name: "Violet", filename: "default-abstract-violet"),
    WallpaperPreset(id: "helios-dark", name: "Helios", filename: "default-helios-dark"),
    WallpaperPreset(id: "macbook-pro-blue", name: "MacBook Blue", filename: "default-macbook-pro-blue"),
    WallpaperPreset(id: "macbook-pro-m3", name: "MacBook M3", filename: "default-macbook-pro-m3"),
    WallpaperPreset(id: "macintosh-dark", name: "Macintosh Dark", filename: "default-macintosh-dark"),
    WallpaperPreset(id: "macintosh-light", name: "Macintosh Light", filename: "default-macintosh-light"),
    WallpaperPreset(id: "tahoe-dark", name: "Tahoe Dark", filename: "default-tahoe-dark"),
    WallpaperPreset(id: "tahoe-light", name: "Tahoe Light", filename: "default-tahoe-light")
  ]
}
