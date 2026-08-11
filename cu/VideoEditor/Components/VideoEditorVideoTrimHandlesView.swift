//
//  VideoTrimHandlesView.swift
//  cu
//
//  Video trim handles styled in videoTrackAccent spanning full track height at the boundary edges of the track.
//

import AVFoundation
import SwiftUI

public struct VideoTrimHandlesView: View {
  @ObservedObject var state: VideoEditorState
  @ObservedObject var accentManager = AccentColorManager.shared
  let timelineWidth: CGFloat
  let height: CGFloat

  @State private var isDraggingStart = false
  @State private var isDraggingEnd = false

  private let handleWidth: CGFloat = 10
  private let touchContainerWidth: CGFloat = 20

  public init(state: VideoEditorState, timelineWidth: CGFloat, height: CGFloat = VideoEditorStyles.Heights.videoTrackHeight) {
    self.state = state
    self.timelineWidth = timelineWidth
    self.height = height
  }

  private var accentColor: Color {
    VideoEditorStyles.Colors.videoTrackAccent
  }

  public var body: some View {
    ZStack(alignment: .leading) {
      // Dimmed unselected region before trim start
      Rectangle()
        .fill(VideoEditorStyles.Colors.trimDimmedOverlay)
        .frame(width: max(startHandleOffset, 0))

      // Dimmed unselected region after trim end
      Rectangle()
        .fill(VideoEditorStyles.Colors.trimDimmedOverlay)
        .frame(width: max(timelineWidth - endHandleOffset, 0))
        .offset(x: endHandleOffset)

      // MARK: - Left Trim Handle (Spans full track height at trim start boundary)
      HStack(spacing: 0) {
        TrimHandlePill(
          isDragging: isDraggingStart,
          accentColor: accentColor,
          width: handleWidth,
          height: height
        )
      }
      .frame(width: touchContainerWidth, height: height, alignment: .leading)
      .contentShape(Rectangle())
      .offset(x: max(0, min(startHandleOffset, timelineWidth - touchContainerWidth)))
      .gesture(
        DragGesture(coordinateSpace: .named("TimelineSpace"))
          .onChanged { value in
            isDraggingStart = true
            let progress = max(0, min(value.location.x / timelineWidth, 1.0))
            let newTime = CMTime(seconds: progress * CMTimeGetSeconds(state.duration), preferredTimescale: 600)
            state.trimStart = min(newTime, state.trimEnd)
            state.hasUnsavedChanges = true
          }
          .onEnded { _ in isDraggingStart = false }
      )

      // MARK: - Right Trim Handle (Spans full track height at trim end boundary)
      HStack(spacing: 0) {
        TrimHandlePill(
          isDragging: isDraggingEnd,
          accentColor: accentColor,
          width: handleWidth,
          height: height
        )
      }
      .frame(width: touchContainerWidth, height: height, alignment: .trailing)
      .contentShape(Rectangle())
      .offset(x: max(0, min(endHandleOffset - touchContainerWidth, timelineWidth - touchContainerWidth)))
      .gesture(
        DragGesture(coordinateSpace: .named("TimelineSpace"))
          .onChanged { value in
            isDraggingEnd = true
            let progress = max(0, min(value.location.x / timelineWidth, 1.0))
            let newTime = CMTime(seconds: progress * CMTimeGetSeconds(state.duration), preferredTimescale: 600)
            state.trimEnd = max(newTime, state.trimStart)
            state.hasUnsavedChanges = true
          }
          .onEnded { _ in isDraggingEnd = false }
      )
    }
    .frame(height: height)
    .coordinateSpace(name: "TimelineSpace")
  }

  private var startHandleOffset: CGFloat {
    let dur = CMTimeGetSeconds(state.duration)
    guard dur > 0 else { return 0 }
    return CGFloat(CMTimeGetSeconds(state.trimStart) / dur) * timelineWidth
  }

  private var endHandleOffset: CGFloat {
    let dur = CMTimeGetSeconds(state.duration)
    guard dur > 0 else { return timelineWidth }
    return CGFloat(CMTimeGetSeconds(state.trimEnd) / dur) * timelineWidth
  }
}

// MARK: - Full Height Video Accent Trim Handle Pill

private struct TrimHandlePill: View {
  let isDragging: Bool
  let accentColor: Color
  let width: CGFloat
  let height: CGFloat

  var body: some View {
    RoundedRectangle(cornerRadius: 6, style: .continuous)
      .fill(accentColor)
      .overlay(
        VStack(spacing: 3) {
          Capsule()
            .fill(Color.white.opacity(0.85))
            .frame(width: 2, height: 14)
        }
      )
      .shadow(color: Color.black.opacity(0.3), radius: 2, x: 0, y: 0)
      .frame(width: width, height: height)
  }
}
