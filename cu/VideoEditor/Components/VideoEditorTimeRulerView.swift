//
//  VideoEditorTimeRulerView.swift
//  cu
//
//  Top timing ruler row displaying dynamic timecodes, dots, and interactive scrubbing.
//

import AVFoundation
import SwiftUI

public struct VideoEditorTimeRulerView: View {
  @ObservedObject var state: VideoEditorState
  let timelineWidth: CGFloat
  let height: CGFloat

  public init(
    state: VideoEditorState,
    timelineWidth: CGFloat,
    height: CGFloat = VideoEditorStyles.Heights.timeRulerHeight
  ) {
    self.state = state
    self.timelineWidth = timelineWidth
    self.height = height
  }

  private var durationSeconds: TimeInterval {
    CMTimeGetSeconds(state.duration)
  }

  public var body: some View {
    ZStack(alignment: .leading) {
      if durationSeconds > 0 && timelineWidth > 0 {
        let ticks = VideoEditorTimelineLogic.calculateTicks(
          duration: durationSeconds,
          width: timelineWidth
        )

        ForEach(ticks) { tick in
          let xOffset = tick.normalizedPosition * timelineWidth

          Group {
            if let label = tick.label {
              Text(label)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(Color.content.opacity(0.75))
            } else {
              Circle()
                .fill(Color.content.opacity(0.35))
                .frame(width: 3.5, height: 3.5)
            }
          }
          .position(x: xOffset, y: height / 2)
          .allowsHitTesting(false)
        }
      }
    }
    .frame(width: timelineWidth, height: height, alignment: .leading)
    .contentShape(Rectangle())
    .gesture(scrubGesture)
  }

  private var scrubGesture: some Gesture {
    DragGesture(minimumDistance: 0)
      .onChanged { value in
        if !state.playbackState.isScrubbing {
          state.playbackState.setScrubbing(true)
        }
        let newTime = VideoEditorTimelineLogic.xToTime(
          x: value.location.x,
          timelineWidth: timelineWidth,
          duration: state.duration
        )
        state.seek(to: newTime, isScrubbing: true)
      }
      .onEnded { _ in
        state.playbackState.setScrubbing(false)
        state.seek(to: state.playbackState.currentTime, isScrubbing: false)
      }
  }
}
