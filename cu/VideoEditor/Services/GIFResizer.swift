//
//  GIFResizer.swift
//  cu
//
//  Resizes animated GIF files using ImageIO
//  Preserves frame delays, loop count, and animation metadata
//

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

@MainActor
public final class GIFResizer {
  public static func resize(
    sourceURL: URL,
    targetSize: CGSize,
    outputURL: URL,
    onProgress: @escaping (Double) -> Void
  ) throws {
    guard let source = CGImageSourceCreateWithURL(sourceURL as CFURL, nil) else {
      throw GIFResizeError.cannotReadSource
    }

    let frameCount = CGImageSourceGetCount(source)
    guard frameCount > 0 else {
      throw GIFResizeError.noFrames
    }

    let sourceProperties = CGImageSourceCopyProperties(source, nil) as? [String: Any]
    let gifProperties = sourceProperties?[kCGImagePropertyGIFDictionary as String] as? [String: Any]
    let loopCount = gifProperties?[kCGImagePropertyGIFLoopCount as String] as? Int ?? 0

    try? FileManager.default.removeItem(at: outputURL)

    try FileManager.default.createDirectory(
      at: outputURL.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )

    guard let destination = CGImageDestinationCreateWithURL(
      outputURL as CFURL,
      UTType.gif.identifier as CFString,
      frameCount,
      nil
    ) else {
      throw GIFResizeError.cannotCreateDestination
    }

    let destGIFProperties: [String: Any] = [
      kCGImagePropertyGIFDictionary as String: [
        kCGImagePropertyGIFLoopCount as String: loopCount,
        kCGImagePropertyGIFHasGlobalColorMap as String: true,
      ]
    ]
    CGImageDestinationSetProperties(destination, destGIFProperties as CFDictionary)

    let targetWidth = Int(targetSize.width)
    let targetHeight = Int(targetSize.height)

    for i in 0..<frameCount {
      guard let sourceImage = CGImageSourceCreateImageAtIndex(source, i, nil) else {
        continue
      }

      let frameProperties = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [String: Any]
      let frameGIFProps = frameProperties?[kCGImagePropertyGIFDictionary as String] as? [String: Any]

      let delayTime = frameGIFProps?[kCGImagePropertyGIFUnclampedDelayTime as String] as? Double
        ?? frameGIFProps?[kCGImagePropertyGIFDelayTime as String] as? Double
        ?? 0.1

      let colorSpace = sourceImage.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!
      guard let context = CGContext(
        data: nil,
        width: targetWidth,
        height: targetHeight,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      ) else {
        continue
      }

      context.interpolationQuality = .high
      context.setFillColor(CGColor(gray: 0, alpha: 1))
      context.fill(CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))

      let fittedRect = VideoEditorExportLayout.aspectFitRect(
        sourceSize: CGSize(width: sourceImage.width, height: sourceImage.height),
        in: CGSize(width: targetWidth, height: targetHeight)
      )
      context.draw(sourceImage, in: fittedRect)

      guard let resizedImage = context.makeImage() else {
        continue
      }

      let outputFrameProperties: [String: Any] = [
        kCGImagePropertyGIFDictionary as String: [
          kCGImagePropertyGIFDelayTime as String: delayTime,
          kCGImagePropertyGIFUnclampedDelayTime as String: delayTime,
        ]
      ]
      CGImageDestinationAddImage(destination, resizedImage, outputFrameProperties as CFDictionary)

      let progress = Double(i + 1) / Double(frameCount)
      onProgress(progress * 0.95)
    }

    guard CGImageDestinationFinalize(destination) else {
      throw GIFResizeError.finalizationFailed
    }

    onProgress(1.0)
  }

  public static func metadata(for url: URL) -> GIFMetadata? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
      return nil
    }

    let frameCount = CGImageSourceGetCount(source)
    guard frameCount > 0, let firstFrame = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
      return nil
    }

    var totalDuration: Double = 0
    for i in 0..<frameCount {
      let props = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [String: Any]
      let gifProps = props?[kCGImagePropertyGIFDictionary as String] as? [String: Any]
      let delay = gifProps?[kCGImagePropertyGIFUnclampedDelayTime as String] as? Double
        ?? gifProps?[kCGImagePropertyGIFDelayTime as String] as? Double
        ?? 0.1
      totalDuration += delay
    }

    return GIFMetadata(
      width: firstFrame.width,
      height: firstFrame.height,
      frameCount: frameCount,
      duration: totalDuration
    )
  }
}

public struct GIFMetadata: Sendable {
  public let width: Int
  public let height: Int
  public let frameCount: Int
  public let duration: Double

  public var size: CGSize {
    CGSize(width: width, height: height)
  }

  public var fps: Double {
    guard duration > 0 else { return 0 }
    return Double(frameCount) / duration
  }

  public init(width: Int, height: Int, frameCount: Int, duration: Double) {
    self.width = width
    self.height = height
    self.frameCount = frameCount
    self.duration = duration
  }
}

public enum GIFResizeError: Error, LocalizedError {
  case cannotReadSource
  case noFrames
  case cannotCreateDestination
  case finalizationFailed

  public var errorDescription: String? {
    switch self {
    case .cannotReadSource: return L10n.GIF.cannotReadSource
    case .noFrames: return L10n.GIF.noFramesInGIF
    case .cannotCreateDestination: return L10n.GIF.cannotCreateOutputFile
    case .finalizationFailed: return L10n.GIF.finalizeResizedFailed
    }
  }
}
