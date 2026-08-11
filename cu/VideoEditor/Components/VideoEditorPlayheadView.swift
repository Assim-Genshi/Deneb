//
//  VideoEditorPlayheadView.swift
//  cu
//
//  Playhead indicator spanning top-to-bottom across the time ruler and tracks with bookmark grip handle cap.
//

import AVFoundation
import SwiftUI

public struct VideoEditorPlayheadView: View {
  @ObservedObject var playbackState: VideoEditorPlaybackState
  let duration: CMTime
  let timelineWidth: CGFloat
  let totalHeight: CGFloat
  
  @ObservedObject var accentManager = AccentColorManager.shared
  @State private var isHovered = false

  private let rulerHeight = VideoEditorStyles.Heights.timeRulerHeight
  private let capWidth: CGFloat = 14
  private let bodyHeight: CGFloat = 16
  private let tipHeight: CGFloat = 4
  
  private var totalCapHeight: CGFloat { bodyHeight + tipHeight }
  private var topYOffset: CGFloat { (rulerHeight - bodyHeight) / 2 }
  private var lineStartY: CGFloat { topYOffset + totalCapHeight - 1 }

  public init(
    playbackState: VideoEditorPlaybackState,
    duration: CMTime,
    timelineWidth: CGFloat,
    totalHeight: CGFloat
  ) {
    self.playbackState = playbackState
    self.duration = duration
    self.timelineWidth = timelineWidth
    self.totalHeight = totalHeight
  }

  public var body: some View {
    let offset = playheadOffset

    ZStack(alignment: .topLeading) {
      // Playhead vertical line starting directly underneath the Bookmark Triangle Tip
      Rectangle()
        .fill(VideoEditorStyles.Colors.playheadLine)
        .frame(width: VideoEditorStyles.Scales.playheadLineWidth, height: max(totalHeight - lineStartY, 0))
        .shadow(color: Color.black.opacity(0.4), radius: 1, x: 0, y: 0)
        .offset(x: -1, y: lineStartY)

      // Playhead Top Bookmark Handle Cap (Slimmer body with smooth rounded pointer tip)
      ZStack {
        BookmarkCapShape(tipHeight: tipHeight, cornerRadius: 3)
          .fill(VideoEditorStyles.Colors.playheadLine)
          .shadow(color: Color.black.opacity(0.35), radius: 2, x: 0, y: 1)

        // 6-Dot Grip Matrix
        HStack(spacing: 2) {
          VStack(spacing: 2) {
            Circle().frame(width: 2, height: 2)
            Circle().frame(width: 2, height: 2)
            Circle().frame(width: 2, height: 2)
          }
          VStack(spacing: 2) {
            Circle().frame(width: 2, height: 2)
            Circle().frame(width: 2, height: 2)
            Circle().frame(width: 2, height: 2)
          }
        }
        .foregroundStyle(Color.white.opacity(isHovered ? 0.95 : 0.7))
        .offset(y: -tipHeight / 2)
      }
      .frame(width: capWidth, height: totalCapHeight)
      .offset(x: -capWidth / 2, y: topYOffset)
      .onHover { isHovered = $0 }
      .help("Drag to move playhead")
    }
    .offset(x: min(max(offset, 0), timelineWidth))
    .allowsHitTesting(false)
  }

  private var playheadOffset: CGFloat {
    VideoEditorTimelineLogic.timeToX(
      time: playbackState.currentTime,
      duration: duration,
      timelineWidth: timelineWidth
    )
  }
}

// MARK: - Bookmark Cap Shape with Smooth Soft-Rounded Pointer Tip

private struct BookmarkCapShape: Shape {
  var tipHeight: CGFloat = 4
  var cornerRadius: CGFloat = 3

  func path(in rect: CGRect) -> Path {
    let bodyHeight = rect.height - tipHeight
    var path = Path()

    // Top-left start
    path.move(to: CGPoint(x: rect.minX + cornerRadius, y: rect.minY))
    
    // Top edge & Top-right corner
    path.addLine(to: CGPoint(x: rect.maxX - cornerRadius, y: rect.minY))
    path.addQuadCurve(
      to: CGPoint(x: rect.maxX, y: rect.minY + cornerRadius),
      control: CGPoint(x: rect.maxX, y: rect.minY)
    )
    
    // Right edge down towards shoulder
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + bodyHeight - 2))
    
    // Smooth rounded shoulder to tip
    path.addQuadCurve(
      to: CGPoint(x: rect.midX + 1.5, y: rect.maxY - 1),
      control: CGPoint(x: rect.maxX, y: rect.minY + bodyHeight)
    )
    
    // Soft rounded tip point
    path.addQuadCurve(
      to: CGPoint(x: rect.midX - 1.5, y: rect.maxY - 1),
      control: CGPoint(x: rect.midX, y: rect.maxY)
    )
    
    // Smooth rounded shoulder back to left edge
    path.addQuadCurve(
      to: CGPoint(x: rect.minX, y: rect.minY + bodyHeight - 2),
      control: CGPoint(x: rect.minX, y: rect.minY + bodyHeight)
    )
    
    // Left edge & Top-left corner
    path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + cornerRadius))
    path.addQuadCurve(
      to: CGPoint(x: rect.minX + cornerRadius, y: rect.minY),
      control: CGPoint(x: rect.minX, y: rect.minY)
    )
    
    path.closeSubpath()
    return path
  }
}
