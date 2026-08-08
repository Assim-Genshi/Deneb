//
//  VideoEditorTimelineView.swift
//  cu
//
//  Visual timeline view with playhead scrubber, trim handles, and zoom track blocks
//

import SwiftUI

struct VideoEditorTimelineView: View {
  @ObservedObject var state: VideoEditorState
  @ObservedObject var accentManager = AccentColorManager.shared

  var body: some View {
    VStack(spacing: 8) {
      // Zoom Track Blocks
      ZStack(alignment: .leading) {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
          .fill(Color.primary.opacity(0.06))
          .frame(height: 24)

        if state.duration > 0 {
          GeometryReader { geometry in
            let width = geometry.size.width
            ForEach(state.zoomSegments) { segment in
              let left = (segment.startTime / state.duration) * width
              let segWidth = (segment.duration / state.duration) * width

              HStack(spacing: 4) {
                Image(systemName: "magnifyingglass")
                  .font(.system(size: 10, weight: .bold))
                Text("\(String(format: "%.1fx", segment.zoomLevel))")
                  .font(.system(size: 10, weight: .bold))
              }
              .foregroundColor(.white)
              .frame(width: max(segWidth, 20), height: 20)
              .background(accentManager.currentColor)
              .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
              .offset(x: left, y: 2)
            }
          }
        }
      }
      .frame(height: 24)

      // Main Video Timeline Track with Playhead & Trimming
      ZStack(alignment: .leading) {
        // Full Track Background
        RoundedRectangle(cornerRadius: 6, style: .continuous)
          .fill(Color.primary.opacity(0.1))
          .frame(height: 36)

        GeometryReader { geometry in
          let width = geometry.size.width
          let duration = max(state.duration, 0.001)

          // Active Trimmed Selection Region
          let trimLeft = (state.trimStartTime / duration) * width
          let trimRight = (state.trimEndTime / duration) * width
          let trimWidth = max(trimRight - trimLeft, 0)

          Rectangle()
            .fill(accentManager.currentColor.opacity(0.2))
            .overlay(
              Rectangle()
                .stroke(accentManager.currentColor, lineWidth: 2)
            )
            .frame(width: trimWidth, height: 36)
            .offset(x: trimLeft)

          // Trim Left Handle
          Circle()
            .fill(accentManager.currentColor)
            .frame(width: 14, height: 36)
            .offset(x: max(trimLeft - 7, 0))
            .gesture(
              DragGesture()
                .onChanged { value in
                  let newTime = (value.location.x / width) * duration
                  state.trimStartTime = min(max(newTime, 0), state.trimEndTime - 0.5)
                }
            )

          // Trim Right Handle
          Circle()
            .fill(accentManager.currentColor)
            .frame(width: 14, height: 36)
            .offset(x: min(trimRight - 7, width - 14))
            .gesture(
              DragGesture()
                .onChanged { value in
                  let newTime = (value.location.x / width) * duration
                  state.trimEndTime = max(min(newTime, duration), state.trimStartTime + 0.5)
                }
            )

          // Playhead Cursor
          let playheadX = (state.currentTime / duration) * width
          Rectangle()
            .fill(Color.white)
            .frame(width: 2.5, height: 44)
            .shadow(color: .black.opacity(0.5), radius: 2)
            .offset(x: min(max(playheadX, 0), width), y: -4)
            .gesture(
              DragGesture()
                .onChanged { value in
                  state.isScrubbing = true
                  let newTime = (value.location.x / width) * duration
                  state.seek(to: newTime)
                }
                .onEnded { _ in
                  state.isScrubbing = false
                }
            )
        }
      }
      .frame(height: 36)
    }
    .padding(.horizontal, 16)
  }
}
