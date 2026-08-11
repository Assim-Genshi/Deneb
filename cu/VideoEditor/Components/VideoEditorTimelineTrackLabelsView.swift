//
//  VideoEditorTimelineTrackLabelsView.swift
//  cu
//
//  Left sidebar container labeling each track in the timeline (Video, Zoom keyframes, Speed).
//

import SwiftUI

public struct VideoEditorTimelineTrackLabelsView: View {
  @ObservedObject var state: VideoEditorState
  let headerHeight: CGFloat
  let frameStripHeight: CGFloat
  let trackHeight: CGFloat
  let spacing: CGFloat
  
  @ObservedObject var accentManager = AccentColorManager.shared

  @State private var showVideoPopover = false
  @State private var showZoomPopover = false
  @State private var showSpeedPopover = false

  public init(
    state: VideoEditorState,
    headerHeight: CGFloat = VideoEditorStyles.Heights.timeRulerHeight,
    frameStripHeight: CGFloat = VideoEditorStyles.Heights.videoTrackHeight,
    trackHeight: CGFloat = VideoEditorStyles.Heights.zoomTrackHeight,
    spacing: CGFloat = VideoEditorStyles.Spacing.trackSpacing
  ) {
    self.state = state
    self.headerHeight = headerHeight
    self.frameStripHeight = frameStripHeight
    self.trackHeight = trackHeight
    self.spacing = spacing
  }

  public var body: some View {
    VStack(alignment: .center, spacing: spacing) {
      // MARK: - Top Header (Aligned with Time Ruler)
      HStack(spacing: 6) {
        Spacer()
      }
      .frame(height: headerHeight)

      // MARK: - Video Track Label
      HStack(alignment: .center) {
        Button {
          showVideoPopover.toggle()
        } label: {
          Image(systemName: "video")
            .font(.system(size: 16, weight: .medium))
            .foregroundStyle(Color.content)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showVideoPopover, arrowEdge: .trailing) {
          VStack(alignment: .leading, spacing: 6) {
            Text("Video Track")
              .font(.system(size: 12, weight: .bold))
            Text("Duration: \(state.formattedTrimmedDuration)")
              .font(.system(size: 11))
              .foregroundStyle(.secondaryContent)
            Text("Resolution: \(state.resolutionString)")
              .font(.system(size: 11))
              .foregroundStyle(.secondaryContent)
          }
          .padding(10)
        }
      }
      .frame(height: frameStripHeight)

      // MARK: - Zoom Keyframes Track Label
      if state.isZoomTrackVisible {
        HStack(alignment: .center) {
          Button {
            showZoomPopover.toggle()
          } label: {
            Image(systemName: "square.arrowtriangle.4.outward")
              .font(.system(size: 16, weight: .medium))
              .foregroundStyle(Color.content)
          }
          .buttonStyle(.plain)
          .popover(isPresented: $showZoomPopover, arrowEdge: .trailing) {
            VStack(alignment: .leading, spacing: 6) {
              Text("Zoom Keyframes Track")
                .font(.system(size: 12, weight: .bold))
              Text("Keyframes: \(state.zoomSegments.count)")
                .font(.system(size: 11))
                .foregroundStyle(.secondaryContent)
            }
            .padding(10)
          }
        }
        .frame(height: trackHeight)
      }

      // MARK: - Speed Track Label
      if state.isSpeedTrackVisible && !state.isGIF {
        HStack(alignment: .center) {
          Button {
            showSpeedPopover.toggle()
          } label: {
            Image(systemName: "speedometer")
              .font(.system(size: 16, weight: .medium))
              .foregroundStyle(Color.content)
          }
          .buttonStyle(.plain)
          .popover(isPresented: $showSpeedPopover, arrowEdge: .trailing) {
            VStack(alignment: .leading, spacing: 6) {
              Text("Speed Track")
                .font(.system(size: 12, weight: .bold))
              Text("Segments: \(state.speedSegments.count)")
                .font(.system(size: 11))
                .foregroundStyle(.secondaryContent)
            }
            .padding(10)
          }
        }
        .frame(height: trackHeight)
      }
    }
    .frame(width: VideoEditorStyles.Heights.trackLabelsWidth)
  }
}

// MARK: - Xcode Canvas Preview

#Preview {
  VideoEditorTimelineTrackLabelsView(
    state: VideoEditorState(url: URL(fileURLWithPath: "/tmp/sample.mp4"))
  )
  .padding()
}
