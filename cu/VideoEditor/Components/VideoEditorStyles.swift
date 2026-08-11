//
//  VideoEditorStyles.swift
//  cu
//
//  Centralized design system for video editor UI, dimensions, colors, spacing, and border radii.
//

import SwiftUI

public enum VideoEditorStyles {
  
  // MARK: - Heights & Dimensions
  public enum Heights {
    public static let timelineHeaderHeight: CGFloat = 30
    public static let timeRulerHeight: CGFloat = 28
    public static let videoTrackHeight: CGFloat = 54
    public static let zoomTrackHeight: CGFloat = 32
    public static let speedTrackHeight: CGFloat = 32
    public static let trackLabelsWidth: CGFloat = 40
    public static let leftSidebarWidth: CGFloat = 275
    public static let rightSidebarWidth: CGFloat = 320
  }

  // MARK: - Radii & Rounded Corners
  public enum Radii {
    public static let panelsBorderRadius: CGFloat = 16
    public static let tracksBorderRadius: CGFloat = 8
    public static let pillsBorderRadius: CGFloat = 4
    public static let capsuleBorderRadius: CGFloat = 6
    public static let buttonsBorderRadius: CGFloat = 6
  }

  // MARK: - Gaps & Spacing
  public enum Spacing {
    public static let trackSpacing: CGFloat = 12
    public static let containerPadding: CGFloat = 10
    public static let timelineBottomPadding: CGFloat = 12
    public static let outerPaddingHorizontal: CGFloat = 12
    public static let outerPaddingVertical: CGFloat = 8
    public static let elementGapSmall: CGFloat = 4
    public static let elementGapMedium: CGFloat = 8
  }

  // MARK: - Colors & Palettes
  public enum Colors {
    public static let windowBackground: Color = Color("background", bundle: .main)
    public static let panelBackground: Color = Color("foreground", bundle: .main)
    @available(*, deprecated, renamed: "panelBackground")
    public static let timelineBackground: Color = panelBackground
    public static let trackBackgroundClear: Color = Color.clear
    public static let timeRulerTickMajor: Color = Color("content", bundle: .main).opacity(0.4)
    public static let timeRulerTickMinor: Color = Color("secondaryContent", bundle: .main).opacity(0.25)
    @MainActor public static var playheadLine: Color { Color.cuAccent }
    public static let videoTrackAccent: Color = Color.blue
    public static let videoTrackBorder: Color = Color.blue
    public static let zoomTrackAccent: Color = Color.blue
    public static let speedTrackAccent: Color = Color.orange
    public static let panelBorder: Color = Color.white.opacity(0.08)
    public static let trimHandlePill: Color = Color.white
    public static let trimDimmedOverlay: Color = Color.black.opacity(0.6)
  }

  // MARK: - Geometry & Handle Scales
  public enum Scales {
    public static let trimHandleContainerWidth: CGFloat = 20
    public static let trimPillWidth: CGFloat = 5
    public static let videoTrackBorderWidth: CGFloat = 2
    public static let playheadLineWidth: CGFloat = 2
    public static let playheadCapSize: CGFloat = 14
  }
}

// MARK: - Custom View Modifiers

public struct VideoEditorPanelStyle: ViewModifier {
  public func body(content: Content) -> some View {
    content
      .padding(VideoEditorStyles.Spacing.containerPadding)
      .background(VideoEditorStyles.Colors.panelBackground)
      .clipShape(RoundedRectangle(cornerRadius: VideoEditorStyles.Radii.panelsBorderRadius, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: VideoEditorStyles.Radii.panelsBorderRadius, style: .continuous)
          .stroke(VideoEditorStyles.Colors.panelBorder, lineWidth: 1)
      )
  }
}

extension View {
  public func videoEditorPanelStyle() -> some View {
    self.modifier(VideoEditorPanelStyle())
  }
}
