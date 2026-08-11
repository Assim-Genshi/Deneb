//
//  VideoEditorZoomTimelineTrack.swift
//  cu
//
//  Timeline track displaying zoom segments with interactive blocks
//

import AVFoundation
import SwiftUI

public struct ZoomTimelineTrack: View {
  @ObservedObject var state: VideoEditorState
  let timelineWidth: CGFloat
  let trackHeight: CGFloat
  @ObservedObject var accentManager = AccentColorManager.shared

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
        ForEach(state.zoomSegments) { segment in
          let left = (segment.startTime / videoDuration) * timelineWidth
          let segWidth = (segment.duration / videoDuration) * timelineWidth

          HStack(spacing: 4) {
            Image(systemName: "magnifyingglass")
              .font(.system(size: 9, weight: .bold))
            Text(segment.formattedZoomLevel)
              .font(.system(size: 9, weight: .bold, design: .monospaced))
          }
          .foregroundStyle(.white)
          .padding(.horizontal, 6)
          .frame(width: max(segWidth, 24), height: trackHeight - 8)
          .background(accentManager.currentColor)
          .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
          .offset(x: left, y: 0)
        }
      }
    }
    .frame(height: trackHeight)
  }
}
