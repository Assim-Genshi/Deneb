//
//  ZoomableVideoPlayerSection.swift
//  cu
//
//  Fixed aspect-ratio canvas preview with virtual camera positioning.
//  The canvas maintains the output aspect ratio at all times.
//  The video is positioned "absolutely" within it via camera zoom + offset.
//  Timeline zoom effects compose on top of the camera transform.
//

import AVFoundation
import SwiftUI

public struct ZoomableVideoPlayerSection: View {
  @ObservedObject var state: VideoEditorState
  @ObservedObject private var playbackState: VideoEditorPlaybackState

  @State private var currentZoomLevel: CGFloat = 1.0
  @State private var currentZoomCenter: CGPoint = CGPoint(x: 0.5, y: 0.5)

  public init(state: VideoEditorState) {
    self._state = ObservedObject(wrappedValue: state)
    self._playbackState = ObservedObject(wrappedValue: state.playbackState)
  }

  public var body: some View {
    GeometryReader { geometry in
      let containerSize = geometry.size
      let canvasSize = calculateCanvasSize(in: containerSize)

      ZStack {
        // MARK: - Background Layer (fills full canvas)
        backgroundCanvasView
          .frame(width: canvasSize.width, height: canvasSize.height)

        // MARK: - Video Layer (positioned by virtual camera)
        videoContent(canvasSize: canvasSize)
      }
      .frame(width: canvasSize.width, height: canvasSize.height)
      .contentShape(Rectangle())
      .clipped()
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }
    .onReceive(playbackState.$currentTime) { time in
      updateZoomState(at: CMTimeGetSeconds(time))
    }
    .onChange(of: state.zoomSegments) {
      updateZoomState(at: CMTimeGetSeconds(playbackState.currentTime))
    }
  }

  // MARK: - Canvas Size (Fixed Aspect Ratio)

  /// The effective output video size based on export settings or natural size.
  private var effectiveVideoSize: CGSize {
    let size = state.exportSettings.exportSize(from: state.naturalSize)
    if size.width > 0 && size.height > 0 {
      return size
    }
    if state.naturalSize.width > 0 && state.naturalSize.height > 0 {
      return state.naturalSize
    }
    return CGSize(width: 1920, height: 1080)
  }

  /// The canvas aspect ratio — always matches the output video aspect ratio.
  private var canvasAspectRatio: CGFloat {
    let size = effectiveVideoSize
    guard size.height > 0 else { return 16.0 / 9.0 }
    return size.width / size.height
  }

  /// Fit the canvas into the available container while maintaining aspect ratio.
  private func calculateCanvasSize(in containerSize: CGSize) -> CGSize {
    guard containerSize.width > 0, containerSize.height > 0 else { return .zero }
    let containerAspect = containerSize.width / containerSize.height

    if containerAspect > canvasAspectRatio {
      // Container is wider — fit by height
      return CGSize(
        width: containerSize.height * canvasAspectRatio,
        height: containerSize.height
      )
    } else {
      // Container is taller — fit by width
      return CGSize(
        width: containerSize.width,
        height: containerSize.width / canvasAspectRatio
      )
    }
  }

  // MARK: - Background View

  @ViewBuilder
  private var backgroundCanvasView: some View {
    switch state.backgroundStyle {
    case .none:
      Color.clear
    case .gradient(let preset):
      LinearGradient(
        colors: preset.colors,
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )
    case .solidColor(let color):
      color
    case .wallpaper(let url):
      if let nsImage = NSImage(contentsOfFile: url.path) {
        Image(nsImage: nsImage)
          .resizable()
          .aspectRatio(contentMode: .fill)
      } else {
        Color.gray
      }
    case .blurred:
      Color.gray.opacity(0.8)
    }
  }

  // MARK: - Video Content (Virtual Camera Positioned)

  @ViewBuilder
  private func videoContent(canvasSize: CGSize) -> some View {
    if let player = state.player {
      let camera = state.cameraTransform
      let effectiveZoom = camera.zoom * currentZoomLevel
      let scaledCornerRadius = scaledCornerRadius(for: canvasSize)
      let scaledShadowRadius = state.backgroundShadowBlur * previewScale(for: canvasSize)
      let scaledShadowY = state.backgroundShadowYOffset * previewScale(for: canvasSize)
      let scaledBorderWidth = state.borderWidth * previewScale(for: canvasSize)

      Group {
        switch state.borderStyle {
        case .none:
          VideoPlayerSection(player: player)
            .frame(width: canvasSize.width, height: canvasSize.height)
            .clipShape(RoundedRectangle(cornerRadius: scaledCornerRadius, style: .continuous))

        case .solid:
          VideoPlayerSection(player: player)
            .frame(width: canvasSize.width, height: canvasSize.height)
            .clipShape(RoundedRectangle(cornerRadius: scaledCornerRadius, style: .continuous))
            .overlay(
              RoundedRectangle(cornerRadius: scaledCornerRadius, style: .continuous)
                .strokeBorder(state.borderColor, lineWidth: scaledBorderWidth)
            )

        case .dashed:
          VideoPlayerSection(player: player)
            .frame(width: canvasSize.width, height: canvasSize.height)
            .clipShape(RoundedRectangle(cornerRadius: scaledCornerRadius, style: .continuous))
            .overlay(
              RoundedRectangle(cornerRadius: scaledCornerRadius, style: .continuous)
                .strokeBorder(
                  state.borderColor,
                  style: StrokeStyle(
                    lineWidth: scaledBorderWidth,
                    dash: [6 * previewScale(for: canvasSize), 4 * previewScale(for: canvasSize)]
                  )
                )
            )

        case .depth: // Arc Browser Style Frame
          let depthPadding = 8 * previewScale(for: canvasSize)
          let innerCornerRadius = max(scaledCornerRadius - depthPadding, 2)

          ZStack {
            // Arc Outer Background Frame & Border
            RoundedRectangle(cornerRadius: scaledCornerRadius, style: .continuous)
              .fill(Color("foreground", bundle: .main).opacity(0.85))
              .overlay(
                RoundedRectangle(cornerRadius: scaledCornerRadius, style: .continuous)
                  .strokeBorder(state.borderColor, lineWidth: scaledBorderWidth)
              )

            // Inner Padded Video Container
            VideoPlayerSection(player: player)
              .padding(depthPadding)
              .clipShape(RoundedRectangle(cornerRadius: innerCornerRadius, style: .continuous))
          }
          .frame(width: canvasSize.width, height: canvasSize.height)
        }
      }
      .scaleEffect(effectiveZoom)
      .offset(effectiveOffset(canvasSize: canvasSize))
      .shadow(
        color: state.backgroundShadowColor.opacity(
          state.backgroundStyle.isNone ? 0 : state.backgroundShadowOpacity
        ),
        radius: scaledShadowRadius,
        x: 0,
        y: scaledShadowY
      )
    }
  }

  // MARK: - Effective Camera + Timeline Zoom Offset

  /// Combine camera offset with timeline zoom offset into a single pixel offset.
  private func effectiveOffset(canvasSize: CGSize) -> CGSize {
    let camera = state.cameraTransform

    // Camera offset: moves the video within the canvas
    let cameraPixelOffset = camera.pixelOffset(for: canvasSize)

    // Timeline zoom offset: pans within the zoomed view
    let timelineOffset = timelineZoomOffset(in: canvasSize)

    return CGSize(
      width: cameraPixelOffset.width + timelineOffset.width,
      height: cameraPixelOffset.height + timelineOffset.height
    )
  }

  /// Timeline zoom offset (from ZoomCalculator segments).
  private func timelineZoomOffset(in size: CGSize) -> CGSize {
    guard currentZoomLevel > 1.0 else { return .zero }
    let transform = ZoomCalculator.calculateTransform(
      zoomLevel: currentZoomLevel,
      center: currentZoomCenter,
      viewSize: size
    )
    return transform.offset
  }

  // MARK: - Scaling Helpers

  /// Scale factor from effective video size to preview canvas size.
  private func previewScale(for canvasSize: CGSize) -> CGFloat {
    guard effectiveVideoSize.width > 0 else { return 1.0 }
    return canvasSize.width / effectiveVideoSize.width
  }

  /// Corner radius scaled to preview dimensions.
  private func scaledCornerRadius(for canvasSize: CGSize) -> CGFloat {
    state.backgroundCornerRadius * previewScale(for: canvasSize)
  }

  // MARK: - Timeline Zoom State Update

  private func updateZoomState(at time: TimeInterval) {
    let frameState = ZoomCalculator.calculateZoomState(
      at: time,
      segments: state.zoomSegments,
      transitionDuration: state.zoomTransitionDuration
    )
    currentZoomLevel = frameState.zoomLevel
    currentZoomCenter = frameState.center
  }
}

// MARK: - Xcode Canvas Preview

#Preview {
  ZoomableVideoPlayerSection(
    state: VideoEditorState(url: URL(fileURLWithPath: "/tmp/sample.mp4"))
  )
  .frame(width: 800, height: 450)
  .background(Color.black.opacity(0.8))
}
