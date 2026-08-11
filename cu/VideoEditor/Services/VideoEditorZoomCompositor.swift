//
//  VideoEditorZoomCompositor.swift
//  cu
//
//  Applies zoom effects to video during export using AVVideoComposition
//

import AVFoundation
import CoreImage
import CoreVideo
import SwiftUI

public class ZoomCompositor {
  private let zooms: [ZoomSegment]
  private let autoFocusPaths: [UUID: [AutoFocusCameraSample]]
  private let renderSize: CGSize
  private let frameDuration: CMTime
  private let transitionDuration: TimeInterval

  private let backgroundStyle: BackgroundStyle
  private let cameraTransform: VirtualCameraTransform
  private let borderStyle: VideoBorderStyle
  private let borderWidth: CGFloat
  private let borderColor: Color
  private let cornerRadius: CGFloat

  public init(
    zooms: [ZoomSegment],
    autoFocusPaths: [UUID: [AutoFocusCameraSample]] = [:],
    renderSize: CGSize,
    frameDuration: CMTime = CMTime(value: 1, timescale: 30),
    transitionDuration: TimeInterval = ZoomCalculator.defaultTransitionDuration,
    backgroundStyle: BackgroundStyle = .none,
    cameraTransform: VirtualCameraTransform = VirtualCameraTransform(),
    borderStyle: VideoBorderStyle = .none,
    borderWidth: CGFloat = 3,
    borderColor: Color = .white,
    cornerRadius: CGFloat = 0
  ) {
    self.zooms = zooms.filter(\.isEnabled)
    self.autoFocusPaths = autoFocusPaths
    self.renderSize = renderSize
    self.frameDuration = frameDuration
    self.transitionDuration = ZoomCalculator.clampTransitionDuration(transitionDuration)
    self.backgroundStyle = backgroundStyle
    self.cameraTransform = cameraTransform
    self.borderStyle = borderStyle
    self.borderWidth = borderWidth
    self.borderColor = borderColor
    self.cornerRadius = cornerRadius
  }

  public func createVideoComposition(
    for asset: AVAsset,
    timeRange: CMTimeRange
  ) async throws -> AVMutableVideoComposition {
    let videoComposition = AVMutableVideoComposition()
    videoComposition.renderSize = renderSize
    videoComposition.frameDuration = frameDuration

    guard let videoTrack = try await asset.loadTracks(withMediaType: .video).first else {
      throw ZoomCompositorError.noVideoTrack
    }

    let instruction = ZoomVideoCompositionInstruction(
      timeRange: timeRange,
      zooms: zooms,
      autoFocusPaths: autoFocusPaths,
      trackID: videoTrack.trackID,
      renderSize: renderSize,
      transitionDuration: transitionDuration,
      backgroundStyle: backgroundStyle,
      cameraTransform: cameraTransform,
      borderStyle: borderStyle,
      borderWidth: borderWidth,
      borderColor: borderColor,
      cornerRadius: cornerRadius
    )

    videoComposition.instructions = [instruction]
    videoComposition.customVideoCompositorClass = ZoomVideoCompositorClass.self

    return videoComposition
  }

  public enum ZoomCompositorError: Error, LocalizedError {
    case noVideoTrack
    case compositionFailed
    case trackMismatch(expected: CMPersistentTrackID, available: [CMPersistentTrackID])

    public var errorDescription: String? {
      switch self {
      case .noVideoTrack: return L10n.ZoomCompositor.noVideoTrack
      case .compositionFailed: return L10n.ZoomCompositor.compositionFailed
      case .trackMismatch(let expected, let available):
        return L10n.ZoomCompositor.trackMismatch(
          String(expected),
          available.map(String.init(describing:)).joined(separator: ", ")
        )
      }
    }
  }
}

public class ZoomVideoCompositionInstruction: NSObject, AVVideoCompositionInstructionProtocol {
  public let timeRange: CMTimeRange
  public let zooms: [ZoomSegment]
  public let autoFocusPaths: [UUID: [AutoFocusCameraSample]]
  public let trackID: CMPersistentTrackID
  public let renderSize: CGSize
  public let transitionDuration: TimeInterval
  public let backgroundStyle: BackgroundStyle
  public let hasBackground: Bool
  public let cameraTransform: VirtualCameraTransform
  public let borderStyle: VideoBorderStyle
  public let borderWidth: CGFloat
  public let borderColor: Color
  public let cornerRadius: CGFloat

  public var enablePostProcessing: Bool { true }
  public var containsTweening: Bool { true }

  public var requiredSourceTrackIDs: [NSValue]? {
    [NSNumber(value: trackID)]
  }

  public var passthroughTrackID: CMPersistentTrackID {
    kCMPersistentTrackID_Invalid
  }

  public init(
    timeRange: CMTimeRange,
    zooms: [ZoomSegment],
    autoFocusPaths: [UUID: [AutoFocusCameraSample]],
    trackID: CMPersistentTrackID,
    renderSize: CGSize,
    transitionDuration: TimeInterval,
    backgroundStyle: BackgroundStyle = .none,
    cameraTransform: VirtualCameraTransform = VirtualCameraTransform(),
    borderStyle: VideoBorderStyle = .none,
    borderWidth: CGFloat = 3,
    borderColor: Color = .white,
    cornerRadius: CGFloat = 0
  ) {
    self.timeRange = timeRange
    self.zooms = zooms
    self.autoFocusPaths = autoFocusPaths
    self.trackID = trackID
    self.renderSize = renderSize
    self.transitionDuration = transitionDuration
    self.backgroundStyle = backgroundStyle
    self.hasBackground = !backgroundStyle.isNone
    self.cameraTransform = cameraTransform
    self.borderStyle = borderStyle
    self.borderWidth = borderWidth
    self.borderColor = borderColor
    self.cornerRadius = cornerRadius
    super.init()
  }
}

public class ZoomVideoCompositorClass: NSObject, AVVideoCompositing {
  private let minimumRenderableZoomLevel: CGFloat = 1.0001

  public var sourcePixelBufferAttributes: [String: any Sendable]? {
    [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
      kCVPixelBufferMetalCompatibilityKey as String: true,
    ]
  }

  public var requiredPixelBufferAttributesForRenderContext: [String: any Sendable] {
    [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
      kCVPixelBufferMetalCompatibilityKey as String: true,
    ]
  }

  public var supportsWideColorSourceFrames: Bool { false }
  public var supportsHDRSourceFrames: Bool { false }

  private var renderContext: AVVideoCompositionRenderContext?
  private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
  private let queue = DispatchQueue(label: "com.yokai.cu.zoomcompositor")

  public func renderContextChanged(_ newRenderContext: AVVideoCompositionRenderContext) {
    queue.sync {
      renderContext = newRenderContext
    }
  }

  public func startRequest(_ request: AVAsynchronousVideoCompositionRequest) {
    queue.async { [weak self] in
      self?.processRequest(request)
    }
  }

  public func cancelAllPendingVideoCompositionRequests() {}

  private func processRequest(_ request: AVAsynchronousVideoCompositionRequest) {
    let currentTime = CMTimeGetSeconds(request.compositionTime)

    guard let instruction = request.videoCompositionInstruction as? ZoomVideoCompositionInstruction else {
      request.finish(with: ZoomCompositor.ZoomCompositorError.compositionFailed)
      return
    }

    guard let sourceBuffer = request.sourceFrame(byTrackID: instruction.trackID) else {
      let availableTrackIDs = request.sourceTrackIDs.map(\.int32Value)
      if let firstTrackID = availableTrackIDs.first,
         let fallbackBuffer = request.sourceFrame(byTrackID: firstTrackID) {
        request.finish(withComposedVideoFrame: fallbackBuffer)
        return
      }
      request.finish(with: ZoomCompositor.ZoomCompositorError.trackMismatch(
        expected: instruction.trackID,
        available: availableTrackIDs
      ))
      return
    }

    let cameraState = VideoEditorAutoFocusEngine.resolvedCameraState(
      at: currentTime,
      segments: instruction.zooms,
      autoFocusPaths: instruction.autoFocusPaths,
      transitionDuration: instruction.transitionDuration
    )
    let zoomLevel = cameraState.zoomLevel
    let zoomCenter = cameraState.center
    let sourceSize = CGSize(
      width: CVPixelBufferGetWidth(sourceBuffer),
      height: CVPixelBufferGetHeight(sourceBuffer)
    )
    let needsCanvasFit = abs(sourceSize.width - instruction.renderSize.width) > 0.5
      || abs(sourceSize.height - instruction.renderSize.height) > 0.5
    let hasCameraEffect = !instruction.cameraTransform.isIdentity

    if zoomLevel <= minimumRenderableZoomLevel, !instruction.hasBackground, !needsCanvasFit, !hasCameraEffect, instruction.cornerRadius <= 0 {
      request.finish(withComposedVideoFrame: sourceBuffer)
      return
    }

    guard let outputBuffer = applyEffects(
      to: sourceBuffer,
      zoomLevel: zoomLevel,
      center: zoomCenter,
      instruction: instruction
    ) else {
      request.finish(withComposedVideoFrame: sourceBuffer)
      return
    }

    request.finish(withComposedVideoFrame: outputBuffer)
  }

  private func applyEffects(
    to sourceBuffer: CVPixelBuffer,
    zoomLevel: CGFloat,
    center: CGPoint,
    instruction: ZoomVideoCompositionInstruction
  ) -> CVPixelBuffer? {
    var processedImage = CIImage(cvPixelBuffer: sourceBuffer)
    let sourceExtent = processedImage.extent
    let camera = instruction.cameraTransform

    // Combine camera zoom with timeline zoom
    let effectiveZoom = camera.zoom * zoomLevel

    if effectiveZoom > minimumRenderableZoomLevel {
      let cropRect = ZoomCalculator.calculateCropRect(
        center: center,
        zoomLevel: effectiveZoom,
        frameSize: CGSize(width: sourceExtent.width, height: sourceExtent.height)
      )

      // Apply camera offset to the crop rect
      var adjustedCrop = cropRect
      if !camera.isIdentity {
        let maxOffsetX = (sourceExtent.width - cropRect.width) / 2
        let maxOffsetY = (sourceExtent.height - cropRect.height) / 2
        adjustedCrop.origin.x += camera.offsetX * maxOffsetX
        adjustedCrop.origin.y -= camera.offsetY * maxOffsetY
        // Clamp to source bounds
        adjustedCrop.origin.x = min(max(adjustedCrop.origin.x, 0), sourceExtent.width - adjustedCrop.width)
        adjustedCrop.origin.y = min(max(adjustedCrop.origin.y, 0), sourceExtent.height - adjustedCrop.height)
      }

      let croppedImage = processedImage.cropped(to: adjustedCrop)
      let scaleX = sourceExtent.width / adjustedCrop.width
      let scaleY = sourceExtent.height / adjustedCrop.height
      processedImage = croppedImage
        .transformed(by: CGAffineTransform(translationX: -adjustedCrop.origin.x, y: -adjustedCrop.origin.y))
        .transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
    }

    let canvasSize = instruction.renderSize
    let fittedRect = VideoEditorExportLayout.aspectFitRect(
      sourceSize: processedImage.extent.size,
      in: canvasSize
    )

    // When camera zoom < 1.0, scale the video down within the canvas
    var videoRect = fittedRect
    if camera.zoom < 1.0 {
      let scaledWidth = fittedRect.width * camera.zoom
      let scaledHeight = fittedRect.height * camera.zoom
      let offsetX = camera.offsetX * (canvasSize.width - scaledWidth) / 2
      let offsetY = camera.offsetY * (canvasSize.height - scaledHeight) / 2
      videoRect = CGRect(
        x: (canvasSize.width - scaledWidth) / 2 + offsetX,
        y: (canvasSize.height - scaledHeight) / 2 - offsetY,
        width: scaledWidth,
        height: scaledHeight
      )
    }

    let needsCanvasFit = abs(videoRect.origin.x - processedImage.extent.origin.x) > 0.5
      || abs(videoRect.origin.y - processedImage.extent.origin.y) > 0.5
      || abs(videoRect.width - processedImage.extent.width) > 0.5
      || abs(videoRect.height - processedImage.extent.height) > 0.5

    if needsCanvasFit || instruction.cornerRadius > 0 || camera.zoom < 1.0 {
      processedImage = placeImageOnCanvas(
        processedImage,
        canvasSize: canvasSize,
        fittedRect: videoRect
      )
    }

    // Apply corner radius & border styles
    if instruction.cornerRadius > 0 || instruction.borderStyle != .none {
      processedImage = applyCornerRadiusAndBorder(
        to: processedImage,
        cornerRadius: instruction.cornerRadius,
        borderStyle: instruction.borderStyle,
        borderWidth: instruction.borderWidth,
        borderColor: instruction.borderColor,
        roundedRect: videoRect,
        canvasSize: canvasSize
      )
    }

    // Composite over background
    if instruction.hasBackground {
      let background = createBackgroundImage(
        style: instruction.backgroundStyle,
        size: canvasSize
      )
      processedImage = processedImage.composited(over: background)
    }

    guard let renderContext else { return nil }
    guard let outputBuffer = renderContext.newPixelBuffer() else { return nil }

    ciContext.render(processedImage, to: outputBuffer)
    return outputBuffer
  }

  private func applyCornerRadiusAndBorder(
    to image: CIImage,
    cornerRadius: CGFloat,
    borderStyle: VideoBorderStyle,
    borderWidth: CGFloat,
    borderColor: Color,
    roundedRect: CGRect,
    canvasSize: CGSize
  ) -> CIImage {
    let extent = CGRect(origin: .zero, size: canvasSize)
    let maskSize = canvasSize

    guard let cgContext = CGContext(
      data: nil,
      width: Int(maskSize.width),
      height: Int(maskSize.height),
      bitsPerComponent: 8,
      bytesPerRow: Int(maskSize.width) * 4,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
      return image
    }

    let scaleFactor = min(roundedRect.width, roundedRect.height) / min(canvasSize.width, canvasSize.height)
    let scaledCornerRadius = cornerRadius * scaleFactor
    let scaledBorderWidth = borderWidth * scaleFactor
    let maxRadius = min(roundedRect.width, roundedRect.height) / 2
    let clampedCornerRadius = min(scaledCornerRadius, maxRadius)

    var resultImage = image

    // 1. Apply Corner Radius Mask if cornerRadius > 0 or style == .depth
    if cornerRadius > 0 || borderStyle == .depth {
      let depthPadding = borderStyle == .depth ? 8 * scaleFactor : 0
      let videoRect = roundedRect.insetBy(dx: depthPadding, dy: depthPadding)
      let innerCornerRadius = max(clampedCornerRadius - depthPadding, 2)

      cgContext.setFillColor(CGColor.white)
      let path = CGPath(
        roundedRect: videoRect,
        cornerWidth: innerCornerRadius,
        cornerHeight: innerCornerRadius,
        transform: nil
      )
      cgContext.addPath(path)
      cgContext.fillPath()

      if let maskCGImage = cgContext.makeImage() {
        let maskImage = CIImage(cgImage: maskCGImage)
        if let blendFilter = CIFilter(name: "CIBlendWithAlphaMask") {
          let transparentBackground = CIImage(color: .clear).cropped(to: extent)
          blendFilter.setValue(image, forKey: kCIInputImageKey)
          blendFilter.setValue(transparentBackground, forKey: kCIInputBackgroundImageKey)
          blendFilter.setValue(maskImage, forKey: kCIInputMaskImageKey)
          resultImage = blendFilter.outputImage ?? image
        }
      }
    }

    // 2. Render Border Overlay (solid, dashed, depth frame)
    guard borderStyle != .none else { return resultImage }

    guard let strokeContext = CGContext(
      data: nil,
      width: Int(maskSize.width),
      height: Int(maskSize.height),
      bitsPerComponent: 8,
      bytesPerRow: Int(maskSize.width) * 4,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
      return resultImage
    }

    let nsColor = NSColor(borderColor)

    switch borderStyle {
    case .solid:
      strokeContext.setStrokeColor(nsColor.cgColor)
      strokeContext.setLineWidth(scaledBorderWidth)
      let strokePath = CGPath(
        roundedRect: roundedRect.insetBy(dx: scaledBorderWidth / 2, dy: scaledBorderWidth / 2),
        cornerWidth: max(clampedCornerRadius - scaledBorderWidth / 2, 0),
        cornerHeight: max(clampedCornerRadius - scaledBorderWidth / 2, 0),
        transform: nil
      )
      strokeContext.addPath(strokePath)
      strokeContext.strokePath()

    case .dashed:
      strokeContext.setStrokeColor(nsColor.cgColor)
      strokeContext.setLineWidth(scaledBorderWidth)
      let dashLengths: [CGFloat] = [6 * scaleFactor, 4 * scaleFactor]
      strokeContext.setLineDash(phase: 0, lengths: dashLengths)
      let strokePath = CGPath(
        roundedRect: roundedRect.insetBy(dx: scaledBorderWidth / 2, dy: scaledBorderWidth / 2),
        cornerWidth: max(clampedCornerRadius - scaledBorderWidth / 2, 0),
        cornerHeight: max(clampedCornerRadius - scaledBorderWidth / 2, 0),
        transform: nil
      )
      strokeContext.addPath(strokePath)
      strokeContext.strokePath()

    case .depth: // Arc Style Container Frame
      let framePath = CGPath(
        roundedRect: roundedRect,
        cornerWidth: clampedCornerRadius,
        cornerHeight: clampedCornerRadius,
        transform: nil
      )
      strokeContext.setFillColor(NSColor.windowBackgroundColor.withAlphaComponent(0.85).cgColor)
      strokeContext.addPath(framePath)
      strokeContext.fillPath()

      strokeContext.setStrokeColor(nsColor.cgColor)
      strokeContext.setLineWidth(scaledBorderWidth)
      strokeContext.addPath(framePath)
      strokeContext.strokePath()

    case .none:
      break
    }

    if let strokeCGImage = strokeContext.makeImage() {
      let strokeCIImage = CIImage(cgImage: strokeCGImage)
      if borderStyle == .depth {
        // For depth style, place stroke frame under inner video resultImage
        resultImage = resultImage.composited(over: strokeCIImage)
      } else {
        resultImage = strokeCIImage.composited(over: resultImage)
      }
    }

    return resultImage
  }

  private func placeImageOnCanvas(_ image: CIImage, canvasSize: CGSize, fittedRect: CGRect) -> CIImage {
    let normalized = image.transformed(
      by: CGAffineTransform(translationX: -image.extent.origin.x, y: -image.extent.origin.y)
    )
    let scale = min(
      fittedRect.width / max(image.extent.width, 1),
      fittedRect.height / max(image.extent.height, 1)
    )
    let transformed = normalized
      .transformed(by: CGAffineTransform(scaleX: scale, y: scale))
      .transformed(by: CGAffineTransform(translationX: fittedRect.origin.x, y: fittedRect.origin.y))

    let canvasRect = CGRect(origin: .zero, size: canvasSize)
    let clearCanvas = CIImage(color: .clear).cropped(to: canvasRect)
    return transformed.composited(over: clearCanvas).cropped(to: canvasRect)
  }

  private func createBackgroundImage(style: BackgroundStyle, size: CGSize) -> CIImage {
    let rect = CGRect(origin: .zero, size: size)

    switch style {
    case .none:
      return CIImage(color: .clear).cropped(to: rect)

    case .gradient(let preset):
      guard let filter = CIFilter(name: "CILinearGradient") else {
        return CIImage(color: .black).cropped(to: rect)
      }
      filter.setValue(CIVector(x: 0, y: size.height), forKey: "inputPoint0")
      filter.setValue(CIVector(x: size.width, y: 0), forKey: "inputPoint1")

      let color0 = CIColor(color: NSColor(preset.colors[0])) ?? CIColor.black
      let color1 = CIColor(color: NSColor(preset.colors[1])) ?? CIColor.white
      filter.setValue(color0, forKey: "inputColor0")
      filter.setValue(color1, forKey: "inputColor1")

      return filter.outputImage?.cropped(to: rect) ?? CIImage(color: .black).cropped(to: rect)

    case .solidColor(let color):
      let ciColor = CIColor(color: NSColor(color)) ?? CIColor.white
      return CIImage(color: ciColor).cropped(to: rect)

    case .wallpaper(let url):
      guard let image = loadWallpaperImage(from: url) else {
        return CIImage(color: .black).cropped(to: rect)
      }
      return scaleToFill(image: image, targetSize: size)

    case .blurred(let url):
      guard let image = loadWallpaperImage(from: url) else {
        return CIImage(color: .black).cropped(to: rect)
      }
      let scaled = scaleToFill(image: image, targetSize: size)
      return scaled.applyingGaussianBlur(sigma: 20).cropped(to: rect)
    }
  }

  private func loadWallpaperImage(from url: URL) -> CIImage? {
    let didStartAccessing = url.startAccessingSecurityScopedResource()
    defer {
      if didStartAccessing {
        url.stopAccessingSecurityScopedResource()
      }
    }
    return CIImage(contentsOf: url)
  }

  private func scaleToFill(image: CIImage, targetSize: CGSize) -> CIImage {
    let scaleX = targetSize.width / image.extent.width
    let scaleY = targetSize.height / image.extent.height
    let scale = max(scaleX, scaleY)
    let scaled = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    let offsetX = (scaled.extent.width - targetSize.width) / 2
    let offsetY = (scaled.extent.height - targetSize.height) / 2
    return scaled.cropped(to: CGRect(x: offsetX, y: offsetY, width: targetSize.width, height: targetSize.height))
      .transformed(by: CGAffineTransform(translationX: -offsetX, y: -offsetY))
  }
}
