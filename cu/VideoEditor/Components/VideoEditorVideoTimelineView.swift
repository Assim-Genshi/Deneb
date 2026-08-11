//
//  VideoTimelineView.swift
//  cu
//
//  Unified video editor timeline container with top action panel, left track labels, time ruler, tracks, and playhead.
//

import AVFoundation
import SwiftUI

public struct VideoTimelineView: View {
  @ObservedObject var state: VideoEditorState

  private let actionHeaderHeight: CGFloat = VideoEditorStyles.Heights.timelineHeaderHeight
  private let headerHeight: CGFloat = VideoEditorStyles.Heights.timeRulerHeight
  private let frameStripHeight: CGFloat = VideoEditorStyles.Heights.videoTrackHeight
  private let trackHeight: CGFloat = VideoEditorStyles.Heights.zoomTrackHeight
  private let spacing: CGFloat = VideoEditorStyles.Spacing.trackSpacing

  public init(state: VideoEditorState) {
    self.state = state
  }

  private var tracksAreaHeight: CGFloat {
    var height = headerHeight + spacing + frameStripHeight
    if state.isZoomTrackVisible { height += spacing + trackHeight }
    if state.isSpeedTrackVisible && !state.isGIF { height += spacing + trackHeight }
    return height
  }

  private var totalHeight: CGFloat {
    tracksAreaHeight
  }

  public var body: some View {
    VStack(spacing: spacing) {
      HStack(alignment: .top, spacing: 10) {
        // MARK: - Left Track Labels Column
        VideoEditorTimelineTrackLabelsView(
          state: state,
          headerHeight: headerHeight,
          frameStripHeight: frameStripHeight,
          trackHeight: trackHeight,
          spacing: spacing
        )

        // MARK: - Right Main Timeline Canvas (Time Ruler + Tracks + Playhead)
        GeometryReader { geometry in
          let timelineWidth = geometry.size.width

          ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: spacing) {
              // Top Timing Ruler Row
              VideoEditorTimeRulerView(
                state: state,
                timelineWidth: timelineWidth,
                height: headerHeight
              )

              // Video Frame Strip & Trim Handles with Rounded Continuous Border
              ZStack(alignment: .leading) {
                VideoTimelineFrameStrip(
                  thumbnails: state.frameThumbnails,
                  isLoading: state.isExtractingFrames,
                  height: frameStripHeight
                )

                VideoTrimHandlesView(
                  state: state,
                  timelineWidth: timelineWidth,
                  height: frameStripHeight
                )
              }
              .frame(height: frameStripHeight)
              .clipShape(RoundedRectangle(cornerRadius: VideoEditorStyles.Radii.tracksBorderRadius, style: .continuous))
              .overlay(
                RoundedRectangle(cornerRadius: VideoEditorStyles.Radii.tracksBorderRadius, style: .continuous)
                  .stroke(VideoEditorStyles.Colors.videoTrackBorder, lineWidth: VideoEditorStyles.Scales.videoTrackBorderWidth)
              )

              // Zoom Keyframes Track
              if state.isZoomTrackVisible {
                ZoomTimelineTrack(
                  state: state,
                  timelineWidth: timelineWidth,
                  trackHeight: trackHeight
                )
              }

              // Speed Track
              if state.isSpeedTrackVisible && !state.isGIF {
                VideoEditorSpeedTimelineTrack(
                  state: state,
                  timelineWidth: timelineWidth,
                  trackHeight: trackHeight
                )
              }
            }

            // Top-to-Bottom Vertical Playhead Indicator Line & Cap
            VideoEditorPlayheadView(
              playbackState: state.playbackState,
              duration: state.duration,
              timelineWidth: timelineWidth,
              totalHeight: tracksAreaHeight
            )
          }
          .coordinateSpace(name: "TimelineCanvas")
        }
      }
    }
    .videoEditorPanelStyle()
    .frame(height: totalHeight + 20 + VideoEditorStyles.Spacing.timelineBottomPadding)
  }
}

// MARK: - Xcode Canvas Preview

#Preview {
  VideoTimelineView(
    state: VideoEditorState(url: URL(fileURLWithPath: "/tmp/sample.mp4"))
  )
  .padding()
  .background(Color(NSColor.windowBackgroundColor))
}
