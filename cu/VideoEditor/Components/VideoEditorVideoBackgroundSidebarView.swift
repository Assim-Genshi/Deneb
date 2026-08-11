//
//  VideoEditorVideoBackgroundSidebarView.swift
//  cu
//
//  Background customization sidebar for video editor with rich framing, corner radius,
//  shadow customization options, and compact 4-column wallpaper/gradient/solid grids.
//

import AppKit
import SwiftUI

struct VideoBackgroundSidebarView: View {
  @ObservedObject var state: VideoEditorState
  @ObservedObject private var accentManager = AccentColorManager.shared
  @Namespace private var tabAnimationNamespace

  // Sidebar Tab choices
  enum SidebarTab: String, CaseIterable, Identifiable {
    case framing = "Framing"
    case background = "Background"

    var id: String { rawValue }
    var icon: String {
      switch self {
      case .framing: return "square.on.square"
      case .background: return "paintpalette"
      }
    }
  }

  // Shadow preset choices for 1-click styling (4 options)
  enum ShadowPreset: String, CaseIterable, Identifiable {
    case none = "None"
    case soft = "Soft"
    case medium = "Medium"
    case heavy = "Heavy"

    var id: String { rawValue }
  }

  // Solid Color options grid
  enum SolidColorOption: String, CaseIterable, Identifiable {
    case black = "Black"
    case darkGray = "Dark"
    case slate = "Slate"
    case white = "White"

    var id: String { rawValue }

    var color: Color {
      switch self {
      case .black: return .black
      case .darkGray: return Color(white: 0.15)
      case .slate: return Color(red: 0.12, green: 0.16, blue: 0.22)
      case .white: return .white
      }
    }
  }

  @State private var activeTab: SidebarTab = .framing

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      // MARK: - Animated Tab Segmented Control
      tabControlHeader

      // MARK: - Tab Content Area
      switch activeTab {
      case .framing:
        framingTabContent
          .transition(.asymmetric(
            insertion: .opacity.combined(with: .move(edge: .leading)),
            removal: .opacity.combined(with: .move(edge: .trailing))
          ))

      case .background:
        backgroundTabContent
          .transition(.asymmetric(
            insertion: .opacity.combined(with: .move(edge: .trailing)),
            removal: .opacity.combined(with: .move(edge: .leading))
          ))
      }

      Spacer(minLength: 12)
    }
  }

  // MARK: - Animated Tab Segmented Header (Matching ToolbarCaptureAreaToggle)

  private var tabControlHeader: some View {
    HStack(spacing: 4) {
      ForEach(SidebarTab.allCases) { tab in
        let isSelected = activeTab == tab

        Button {
          withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            activeTab = tab
          }
        } label: {
          ZStack {
            if isSelected {
              RoundedRectangle(cornerRadius: 40, style: .continuous)
                .fill(Color.background)
                .matchedGeometryEffect(id: "activeSidebarTabPill", in: tabAnimationNamespace)
            }

            HStack(spacing: 6) {
              Image(systemName: tab.icon)
                .font(.system(size: 12, weight: .semibold))
              Text(tab.rawValue)
                .font(.system(size: 12, weight: .bold))
            }
            .foregroundStyle(isSelected ? accentManager.currentColor : Color("secondaryContent", bundle: .main).opacity(0.8))
          }
          .frame(maxWidth: .infinity)
          .frame(height: 36)
          .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
      }
    }
    .surfaceStyle(cornerRadius: 40)
  }

  // MARK: - TAB 1: Framing, Radius, & Shadow

  private var framingTabContent: some View {
    VStack(alignment: .leading, spacing: 20) {
      // 1. Border Style & Radius Section
      sidebarSection(title: "Border Style") {
        VStack(alignment: .leading, spacing: 14) {
          // 4-Column Compact Grid for Border Style options (None, Solid, Dashed, Depth)
          OptionThumbnailGrid(
            items: VideoBorderStyle.allCases.map { OptionItem(id: $0, label: $0.label) },
            selection: $state.borderStyle,
            columns: 4,
            showLabel: true,
            aspectRatio: 1.0,
            cornerRadius: 10
          ) { item in
            borderStyleThumbnailPreview(for: item.id)
          }

          // Corner Radius Slider (Moved back to Left Sidebar)
          CapsuleSlider(
            value: $state.backgroundCornerRadius,
            title: "Corner Radius",
            range: 0...48,
            step: 2,
            unit: "px",
            fadeMinThreshold: 22,
            fadeMaxThreshold: 38
          )

          // Border Controls (Width & Color) if Border Style != .none
          if state.borderStyle != .none {
            VStack(spacing: 10) {
              CapsuleSlider(
                value: $state.borderWidth,
                title: "Border Width",
                range: 1...12,
                step: 1,
                unit: "px",
                fadeMinThreshold: 3,
                fadeMaxThreshold: 10
              )

              HStack {
                Text("Border Color")
                  .font(.system(size: 11, weight: .medium))
                  .foregroundStyle(Color("secondaryContent", bundle: .main))

                Spacer()

                ColorPicker("", selection: $state.borderColor)
                  .labelsHidden()
              }
              .padding(.top, 2)
            }
          }
        }
      }

      // 2. Shadow Customization Section (4-Column Compact Grid + Opacity Slider + ColorPicker)
      sidebarSection(title: "Shadow & Glow") {
        VStack(alignment: .leading, spacing: 14) {
          // 4-Column Compact Grid with bottom-left corner shadow previews
          OptionThumbnailGrid(
            items: ShadowPreset.allCases.map { OptionItem(id: $0, label: $0.rawValue) },
            selection: currentShadowPresetSelection,
            columns: 4,
            showLabel: true,
            aspectRatio: 1.0,
            cornerRadius: 10
          ) { item in
            shadowThumbnailPreview(for: item.id)
          }

          // Opacity Slider & Shadow Color Picker
          VStack(spacing: 10) {
            CapsuleSlider(
              value: Binding(
                get: { state.backgroundShadowOpacity * 100 },
                set: { state.backgroundShadowOpacity = $0 / 100.0 }
              ),
              title: "Opacity",
              range: 0...100,
              step: 1,
              unit: "%",
              fadeMinThreshold: 31,
              fadeMaxThreshold: 82
            )

            // Shadow Tint Color Picker
            HStack {
              Text("Shadow Color")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color("secondaryContent", bundle: .main))

              Spacer()

              ColorPicker("", selection: $state.backgroundShadowColor)
                .labelsHidden()
            }
            .padding(.top, 2)
          }
        }
      }
    }
  }

  // MARK: - TAB 2: Background Canvas (Compact 4-Column Grids matching reference image)

  private var backgroundTabContent: some View {
    VStack(alignment: .leading, spacing: 18) {
      // 1. Solid Color Grid Options (4 Compact Columns)
      sidebarSection(title: "Solid") {
        VStack(alignment: .leading, spacing: 8) {
          OptionThumbnailGrid(
            items: SolidColorOption.allCases.map { OptionItem(id: $0, label: $0.rawValue) },
            selection: currentSolidColorSelection,
            columns: 4,
            showLabel: false,
            aspectRatio: 1.0,
            cornerRadius: 10
          ) { item in
            RoundedRectangle(cornerRadius: 10, style: .continuous)
              .fill(item.id.color)
          }

          // Custom Color Picker row
          HStack {
            Text("Custom Color")
              .font(.system(size: 11, weight: .medium))
              .foregroundStyle(Color("secondaryContent", bundle: .main))

            Spacer()

            ColorPicker("", selection: Binding(
              get: {
                if case .solidColor(let c) = state.backgroundStyle { return c }
                return .black
              },
              set: { state.backgroundStyle = .solidColor($0) }
            ))
            .labelsHidden()
          }
          .padding(.top, 2)
        }
      }

      // 2. Gradient Options Grid (4 Compact Columns)
      sidebarSection(title: "Gradient") {
        OptionThumbnailGrid(
          items: GradientPreset.allCases.map { OptionItem(id: $0, label: $0.rawValue) },
          selection: currentGradientPresetSelection,
          columns: 4,
          showLabel: false,
          aspectRatio: 1.0,
          cornerRadius: 10
        ) { item in
          LinearGradient(
            colors: item.id.colors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          )
        }
      }

      // 3. Wallpaper Images Grid (4 Compact Columns with 60fps in-memory cache)
      sidebarSection(title: "Wallpapers") {
        OptionThumbnailGrid(
          items: WallpaperPreset.allWallpapers.map { OptionItem(id: $0.id, label: $0.name) },
          selection: currentWallpaperPresetSelection,
          columns: 4,
          showLabel: false,
          aspectRatio: 1.0,
          cornerRadius: 10
        ) { item in
          wallpaperThumbnailContent(for: item.id)
        }
      }
    }
  }

  // MARK: - Lag-Free Wallpaper Thumbnail Renderer (WallpaperImageCache + 1:1 squircle)

  @ViewBuilder
  private func wallpaperThumbnailContent(for wallpaperID: String) -> some View {
    if let wallpaper = WallpaperPreset.allWallpapers.first(where: { $0.id == wallpaperID }),
       let url = wallpaper.fileURL,
       let cachedImage = WallpaperImageCache.shared.image(for: url, targetHeight: 120) {
      GeometryReader { geo in
        Image(nsImage: cachedImage)
          .resizable()
          .scaledToFill()
          .frame(width: geo.size.width, height: geo.size.height)
          .clipped()
      }
    } else {
      Color.gray.opacity(0.3)
    }
  }

  // MARK: - Centered Shadow Thumbnail Preview

  @ViewBuilder
  private func shadowThumbnailPreview(for preset: ShadowPreset) -> some View {
    let (shadowBlur, shadowOpacity, shadowX, shadowY): (CGFloat, Double, CGFloat, CGFloat) = {
      switch preset {
      case .none:
        return (0, 0, 0, 0)
      case .soft:
        return (4, 0.35, -2, 3)
      case .medium:
        return (8, 0.55, -4, 5)
      case .heavy:
        return (14, 0.75, -6, 8)
      }
    }()

    GeometryReader { geometry in
      let w = geometry.size.width
      let h = geometry.size.height
      let boxW = w * 0.70
      let boxH = h * 0.70

      ZStack {
          Color.background

        RoundedRectangle(cornerRadius: 6, style: .continuous)
              .fill(Color.background)
              .stroke(Color.secondaryContent.opacity(0.4), lineWidth: 2)
          .frame(width: boxW, height: boxH)
          .shadow(
            color: state.backgroundShadowColor.opacity(shadowOpacity),
            radius: shadowBlur,
            x: shadowX,
            y: shadowY
          )
          .offset(x: boxW / 3, y: -boxH / 3)
      }
      .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
  }

  // MARK: - Border Style Thumbnail Preview

  @ViewBuilder
  private func borderStyleThumbnailPreview(for style: VideoBorderStyle) -> some View {
    GeometryReader { geometry in
      let w = geometry.size.width
      let h = geometry.size.height
      let boxW = w * 0.70
      let boxH = h * 0.70

      ZStack {
        Color.background

        switch style {
        case .none:
          RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(Color("secondaryContent", bundle: .main).opacity(0.15))
            .frame(width: boxW, height: boxH)

        case .solid:
          RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(Color("secondaryContent", bundle: .main).opacity(0.15))
            .overlay(
              RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(accentManager.currentColor, lineWidth: 2)
            )
            .frame(width: boxW, height: boxH)

        case .dashed:
          RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(Color("secondaryContent", bundle: .main).opacity(0.15))
            .overlay(
              RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(accentManager.currentColor, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
            )
            .frame(width: boxW, height: boxH)

        case .depth:
          ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
              .fill(accentManager.currentColor.opacity(0.2))
              .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                  .strokeBorder(accentManager.currentColor, lineWidth: 1.5)
              )

            RoundedRectangle(cornerRadius: 5, style: .continuous)
              .fill(Color("background", bundle: .main))
              .padding(4)
          }
          .frame(width: boxW, height: boxH)
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
  }

  // MARK: - Section Helper

  private func sidebarSection<Content: View>(
    title: String,
    @ViewBuilder content: () -> Content
  ) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(title)
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(Color("secondaryContent", bundle: .main))

      content()
    }
  }

  // MARK: - Selection Bindings

  private var currentShadowPresetSelection: Binding<ShadowPreset> {
    Binding(
      get: {
        if state.backgroundShadowBlur == 0 {
          return .none
        } else if state.backgroundShadowBlur <= 18 {
          return .soft
        } else if state.backgroundShadowBlur <= 32 {
          return .medium
        } else {
          return .heavy
        }
      },
      set: { newPreset in
        applyShadowPreset(newPreset)
      }
    )
  }

  private var currentSolidColorSelection: Binding<SolidColorOption> {
    Binding(
      get: {
        if case .solidColor(let c) = state.backgroundStyle {
          return SolidColorOption.allCases.first { $0.color == c } ?? .black
        }
        return .black
      },
      set: { newOption in
        state.backgroundStyle = .solidColor(newOption.color)
      }
    )
  }

  private var currentGradientPresetSelection: Binding<GradientPreset> {
    Binding(
      get: {
        if case .gradient(let g) = state.backgroundStyle {
          return g
        }
        return .sunset
      },
      set: { newGradient in
        state.backgroundStyle = .gradient(newGradient)
      }
    )
  }

  private var currentWallpaperPresetSelection: Binding<String> {
    Binding(
      get: {
        if case .wallpaper(let activeURL) = state.backgroundStyle {
          let filename = activeURL.deletingPathExtension().lastPathComponent
          return WallpaperPreset.allWallpapers.first { $0.filename == filename }?.id ?? ""
        }
        return ""
      },
      set: { selectedID in
        if let wallpaper = WallpaperPreset.allWallpapers.first(where: { $0.id == selectedID }),
           let url = wallpaper.fileURL {
          state.backgroundStyle = .wallpaper(url)
        }
      }
    )
  }

  private func applyShadowPreset(_ preset: ShadowPreset) {
    switch preset {
    case .none:
      state.backgroundShadowBlur = 0
      state.backgroundShadowYOffset = 0
    case .soft:
      state.backgroundShadowBlur = 15
      state.backgroundShadowYOffset = 8
      if state.backgroundShadowOpacity == 0 { state.backgroundShadowOpacity = 0.35 }
    case .medium:
      state.backgroundShadowBlur = 25
      state.backgroundShadowYOffset = 12
      if state.backgroundShadowOpacity == 0 { state.backgroundShadowOpacity = 0.50 }
    case .heavy:
      state.backgroundShadowBlur = 40
      state.backgroundShadowYOffset = 20
      if state.backgroundShadowOpacity == 0 { state.backgroundShadowOpacity = 0.65 }
    }
  }
}

// MARK: - Xcode Canvas Preview

#Preview {
  VideoBackgroundSidebarView(
    state: VideoEditorState(url: URL(fileURLWithPath: "/tmp/sample.mp4"))
  )
  .padding(14)
  .frame(width: VideoEditorStyles.Heights.leftSidebarWidth)
  .background(VideoEditorStyles.Colors.panelBackground)
}
