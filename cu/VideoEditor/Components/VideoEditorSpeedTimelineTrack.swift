//
//  VideoEditorSpeedTimelineTrack.swift
//  cu
//
//  Timeline track displaying speed (timelapse) segments with interactive blocks.
//

import AVFoundation
import SwiftUI

public struct VideoEditorSpeedTimelineTrack: View {
  @ObservedObject var state: VideoEditorState
  let timelineWidth: CGFloat
  let trackHeight: CGFloat

  public init(state: VideoEditorState, timelineWidth: CGFloat, trackHeight: CGFloat = 32) {
    self.state = state
    self.timelineWidth = timelineWidth
    self.trackHeight = trackHeight
  }

  private var videoDuration: TimeInterval {
    CMTimeGetSeconds(state.duration)
  }

  public var body: some View {
    ZStack(alignment: .leading) {
      if videoDuration > 0 {
        ForEach(state.speedSegments) { segment in
          let left = (segment.startTime / videoDuration) * timelineWidth
          let segWidth = (segment.duration / videoDuration) * timelineWidth

          HStack(spacing: 4) {
            Image(systemName: "speedometer")
              .font(.system(size: 9, weight: .bold))
            Text(segment.formattedRate)
              .font(.system(size: 9, weight: .bold, design: .monospaced))
          }
          .foregroundStyle(.white)
          .padding(.horizontal, 6)
          .frame(width: max(segWidth, 24), height: trackHeight - 8)
          .background(Color.orange.opacity(0.85))
          .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
          .offset(x: left, y: 0)
        }
      }
    }
    .frame(height: trackHeight)
  }
}
