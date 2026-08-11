//
//  VideoEditorMainView.swift
//  cu
//
//  Complete Video Editor UI matching Screen Studio layout & workflow
//

import AVKit
import SwiftUI

public struct VideoEditorMainView: View {
  @ObservedObject var state: VideoEditorState
  @ObservedObject var accentManager = AccentColorManager.shared
  @ObservedObject var themeManager = ThemeManager.shared

  public init(state: VideoEditorState) {
    self.state = state
  }

  public var body: some View {
    VStack(spacing: 0) {
      // MARK: - Top Navigation Toolbar
      VideoEditorToolbarView(state: state)

      // MARK: - Center Canvas & Inspector Sidebars (top only so it's not so far from the timeline)
      HStack(spacing: 0) {
        if state.isLeftSidebarVisible {
          VideoEditorLeftSidebar(state: state)
            .padding(.leading, 8)
            .zIndex(10)
        }

        // Center Video Canvas Preview & Playback Controls Area
        VStack(spacing: 8) {
          ZStack {
            VideoEditorStyles.Colors.windowBackground
              .ignoresSafeArea()

            if state.player != nil {
              ZoomableVideoPlayerSection(state: state)
                .padding(20)
            } else {
              VStack(spacing: 8) {
                Image(systemName: "film")
                  .font(.system(size: 36))
                  .foregroundStyle(.secondaryContent)
                Text("No Video Loaded")
                  .font(.system(size: 13, weight: .medium))
                  .foregroundStyle(.secondaryContent)
              }
            }
          }
          .clipped()

          if state.player != nil {
            VideoEditorTimelineHeaderView(state: state)
          }
        }
        .zIndex(1)

        if state.isRightSidebarVisible {
          VideoEditorRightSidebar(state: state, previewImage: nil)
            .padding(.trailing, 8)
            .zIndex(10)
        }
      }

      // MARK: - Floating Bottom Timeline
      VideoTimelineView(state: state)
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
    }
    .frame(minWidth: 1100, minHeight: 750)
    .background(VideoEditorStyles.Colors.windowBackground)
    .preferredColorScheme(themeManager.systemAppearance)
    .task {
      await state.loadMetadata()
      await state.extractFrames()
    }
  }
}

// MARK: - Xcode Canvas Preview

#Preview {
  VideoEditorMainView(
    state: VideoEditorState(url: URL(fileURLWithPath: "/tmp/sample.mp4"))
  )
}
