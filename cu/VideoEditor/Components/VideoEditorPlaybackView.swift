//
//  VideoEditorTimelineHeaderView.swift
//  cu
//
//  Under-preview action bar containing loop toggle, pill play/pause button,
//  and timecode display matching the reference design.
//

import AVFoundation
import SwiftUI

public struct VideoEditorTimelineHeaderView: View {
  @ObservedObject var state: VideoEditorState
  @ObservedObject private var playbackState: VideoEditorPlaybackState

  public init(state: VideoEditorState) {
    self.state = state
    self._playbackState = ObservedObject(wrappedValue: state.playbackState)
  }

  public var body: some View {
    HStack(spacing: 12) {
      // MARK: - 1. Circular Loop Toggle Button
      Button {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
          state.isLooping.toggle()
        }
      } label: {
        ZStack {
          Circle()
                .stroke(Color.secondaryContent.opacity(0.2), lineWidth: 1)
                .fill(state.isLooping ? Color.foreground.opacity(0.6) : Color.foreground.opacity(0.8))
            .frame(width: 36, height: 36)
            

          Image(systemName: "arrow.2.squarepath")
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(state.isLooping ? Color.content : Color.content.opacity(0.85))
        }
      }
      .buttonStyle(GlobalScaleButtonStyle())
      .help(state.isLooping ? "Loop On" : "Loop Off")
      .padding(.leading, 44)

      // MARK: - 2. Capsule Pill Play / Pause Button
      Button {
        state.togglePlayPause()
      } label: {
        ZStack {
          Capsule()
                .fill(Color.content)
            .frame(width: 80, height: 36)

          Image(systemName: playbackState.isPlaying ? "pause.fill" : "play.fill")
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(Color.background)
        }
      }
      .buttonStyle(GlobalScaleButtonStyle())
      .help(playbackState.isPlaying ? "Pause" : "Play")

      // MARK: - 3. Timecode Display
      HStack(spacing: 4) {
        Text(playbackState.formattedCurrentTime)
          .font(.system(size: 14, weight: .semibold, design: .rounded))
          .monospacedDigit()
          .foregroundStyle(Color.content)

        Text("/")
          .font(.system(size: 14, weight: .medium, design: .rounded))
          .foregroundStyle(Color.secondaryContent)

        Text(state.formattedTrimmedDuration)
          .font(.system(size: 14, weight: .medium, design: .rounded))
          .monospacedDigit()
          .foregroundStyle(Color.secondaryContent)
      }
      .padding(.leading, 4)
    }
  }
}

// MARK: - Xcode Canvas Preview

#Preview {
  VideoEditorTimelineHeaderView(
    state: VideoEditorState(url: URL(fileURLWithPath: "/tmp/sample.mp4"))
  )
  .padding()
  .background(Color.black.opacity(0.8))
}
