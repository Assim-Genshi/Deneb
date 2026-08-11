//
//  VideoEditorLeftSidebar.swift
//  cu
//
//  Left inspector sidebar for video editor background & canvas controls
//

import SwiftUI

public struct VideoEditorLeftSidebar: View {
  @ObservedObject var state: VideoEditorState

  public init(state: VideoEditorState) {
    self.state = state
  }

  public var body: some View {
    ScrollView(.vertical, showsIndicators: false) {
      VideoBackgroundSidebarView(state: state)
            .padding(.horizontal, 14)
            .padding(.top, 14)
    }
    .background(VideoEditorStyles.Colors.panelBackground)
    .clipShape(RoundedRectangle(cornerRadius: VideoEditorStyles.Radii.panelsBorderRadius, style: .continuous))
    .overlay(
      RoundedRectangle(cornerRadius: VideoEditorStyles.Radii.panelsBorderRadius, style: .continuous)
        .stroke(VideoEditorStyles.Colors.panelBorder, lineWidth: 1)
    )
    .frame(width: VideoEditorStyles.Heights.leftSidebarWidth)
    .frame(maxHeight: .infinity)
  }
}

// MARK: - Xcode Canvas Preview

#Preview {
  VideoEditorLeftSidebar(
    state: VideoEditorState(url: URL(fileURLWithPath: "/tmp/sample.mp4"))
  )
  .frame(height: 700)
  .padding()
  .background(VideoEditorStyles.Colors.windowBackground)
}
