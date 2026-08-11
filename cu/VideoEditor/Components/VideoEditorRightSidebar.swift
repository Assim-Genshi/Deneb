//
//  VideoEditorRightSidebar.swift
//  cu
//
//  Right sidebar containing virtual camera controls:
//  minimap for position and zoom slider for scale.
//

import SwiftUI

public struct VideoEditorRightSidebar: View {
  @ObservedObject var state: VideoEditorState
  let previewImage: NSImage?

  public init(state: VideoEditorState, previewImage: NSImage? = nil) {
    self.state = state
    self.previewImage = previewImage
  }

  public var body: some View {
    ScrollView(.vertical, showsIndicators: false) {
      CameraControlsSidebarView(state: state)
    }
    .background(VideoEditorStyles.Colors.panelBackground)
    .clipShape(RoundedRectangle(cornerRadius: VideoEditorStyles.Radii.panelsBorderRadius, style: .continuous))
    .overlay(
      RoundedRectangle(cornerRadius: VideoEditorStyles.Radii.panelsBorderRadius, style: .continuous)
        .stroke(VideoEditorStyles.Colors.panelBorder, lineWidth: 1)
    )
    .frame(width: VideoEditorStyles.Heights.rightSidebarWidth)
    .frame(maxHeight: .infinity)
  }
}

// MARK: - Camera Controls Sidebar

struct CameraControlsSidebarView: View {
  @ObservedObject var state: VideoEditorState
  @ObservedObject private var accentManager = AccentColorManager.shared

  var body: some View {
    VStack(alignment: .leading, spacing: 20) {
      // MARK: - Section Header
      HStack {
        Text("Camera")
          .font(.system(size: 13, weight: .bold))
          .foregroundStyle(.content)
        Spacer()
        if !state.cameraTransform.isIdentity {
          Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
              state.cameraTransform.reset()
            }
          } label: {
            Text("Reset")
              .font(.system(size: 11, weight: .medium))
              .foregroundStyle(accentManager.currentColor)
          }
          .buttonStyle(.plain)
        }
      }

      // MARK: - Minimap Position Control
      CameraMinimap(state: state)

      // MARK: - Zoom Slider
      CapsuleSlider(
        value: $state.cameraTransform.zoom,
        title: "Zoom",
        range: Double(VirtualCameraTransform.minZoom)...Double(VirtualCameraTransform.maxZoom),
        step: 0.05,
        unit: "×",
        formatter: { String(format: "%.1f×", $0) },
        fadeMinThreshold: 0.6,
        fadeMaxThreshold: 3.5
      )

      Spacer(minLength: 12)
    }
    .padding(.horizontal, 14)
    .padding(.top, 14)
  }
}

// MARK: - Camera Minimap

/// Interactive minimap showing the canvas with a draggable viewport indicator.
/// Dragging moves `cameraTransform.offsetX/Y` in real-time.
struct CameraMinimap: View {
  @ObservedObject var state: VideoEditorState
  @ObservedObject private var accentManager = AccentColorManager.shared
  @State private var isDragging = false

  /// The aspect ratio of the output canvas.
  private var canvasAspectRatio: CGFloat {
    let size = state.exportSettings.exportSize(from: state.naturalSize)
    let w = size.width > 0 ? size.width : (state.naturalSize.width > 0 ? state.naturalSize.width : 1920)
    let h = size.height > 0 ? size.height : (state.naturalSize.height > 0 ? state.naturalSize.height : 1080)
    return w / h
  }

  var body: some View {
    GeometryReader { geometry in
      let minimapWidth = geometry.size.width
      let minimapHeight = minimapWidth / canvasAspectRatio
      let camera = state.cameraTransform

      ZStack {
        // MARK: - Video Preview (Background color, capped at map container size)
        videoRectangle(
          minimapSize: CGSize(width: minimapWidth, height: minimapHeight),
          camera: camera
        )

        // MARK: - Viewport Indicator (when zoomed in, dashed box showing visible camera area)
        if camera.zoom > 1.0 {
          viewportIndicator(
            minimapSize: CGSize(width: minimapWidth, height: minimapHeight),
            camera: camera
          )
        }
      }
      .frame(width: minimapWidth, height: minimapHeight)
      .surfaceStyle(cornerRadius: 10)
      .contentShape(Rectangle())
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged { value in
            isDragging = true
            updateOffsetFromDrag(
              location: value.location,
              minimapSize: CGSize(width: minimapWidth, height: minimapHeight)
            )
          }
          .onEnded { _ in
            isDragging = false
          }
      )
    }
    .aspectRatio(canvasAspectRatio, contentMode: .fit)
  }

  // MARK: - Video Rectangle

  /// Shows the video in background color within the minimap canvas.
  /// At zoom < 1.0, scales down inside the container and moves with drag.
  /// At zoom >= 1.0, fills the minimap container completely without scaling further.
  @ViewBuilder
  private func videoRectangle(minimapSize: CGSize, camera: VirtualCameraTransform) -> some View {
    let clampedZoom = min(camera.zoom, 1.0)
    let videoWidth = minimapSize.width * clampedZoom
    let videoHeight = minimapSize.height * clampedZoom

    let maxOffsetX = (minimapSize.width - videoWidth) / 2
    let maxOffsetY = (minimapSize.height - videoHeight) / 2
    let offsetX = camera.offsetX * maxOffsetX
    let offsetY = -camera.offsetY * maxOffsetY

    RoundedRectangle(cornerRadius: 6, style: .continuous)
      .fill(Color("background", bundle: .main))
      .frame(width: videoWidth, height: videoHeight)
      .offset(x: offsetX, y: offsetY)
  }

  // MARK: - Viewport Indicator

  /// When zoomed in (> 1.0), shows a dashed rectangle indicating the visible camera viewport,
  /// moving in sync with the cursor when dragged.
  @ViewBuilder
  private func viewportIndicator(minimapSize: CGSize, camera: VirtualCameraTransform) -> some View {
    let viewportWidth = minimapSize.width / camera.zoom
    let viewportHeight = minimapSize.height / camera.zoom
    let maxOffsetX = (minimapSize.width - viewportWidth) / 2
    let maxOffsetY = (minimapSize.height - viewportHeight) / 2

    let offsetX = camera.offsetX * maxOffsetX
    let offsetY = -camera.offsetY * maxOffsetY

    RoundedRectangle(cornerRadius: 4, style: .continuous)
      .stroke(
        accentManager.currentColor,
        style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])
      )
      .frame(width: viewportWidth, height: viewportHeight)
      .offset(x: offsetX, y: offsetY)
  }

  // MARK: - Drag Handling

  /// Convert a drag location within the minimap to a normalized camera offset.
  private func updateOffsetFromDrag(location: CGPoint, minimapSize: CGSize) {
    guard minimapSize.width > 0, minimapSize.height > 0 else { return }

    // Convert location to normalized coordinates (-1...1) relative to center
    let normalizedX = ((location.x / minimapSize.width) - 0.5) * 2
    let normalizedY = ((location.y / minimapSize.height) - 0.5) * 2

    var transform = state.cameraTransform
    transform.offsetX = min(max(normalizedX, -1), 1)
    transform.offsetY = min(max(-normalizedY, -1), 1)
    transform.clamp()

    state.cameraTransform = transform
  }
}

// MARK: - Xcode Canvas Preview

#Preview {
  VideoEditorRightSidebar(
    state: VideoEditorState(url: URL(fileURLWithPath: "/tmp/sample.mp4"))
  )
  .frame(height: 600)
  .background(VideoEditorStyles.Colors.panelBackground)
}
