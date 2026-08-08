//
//  ToolbarCaptureAreaToggle.swift
//  cu
//
//  Segmented tab container for switching between Fullscreen, Area, and Window capture
//  Features animated sliding island background & plain white active styling
//

import SwiftUI

struct ToolbarCaptureAreaToggle: View {
  @ObservedObject var state: RecordingToolbarState
  @ObservedObject var accentManager = AccentColorManager.shared
  @Namespace private var animationNamespace
  @State private var hoveredMode: RecordingCaptureMode? = nil

  private let modes: [(mode: RecordingCaptureMode, icon: String, label: String)] = [
    (.fullscreen, "rectangle.inset.filled", "Fullscreen Capture"),
    (.area, "rectangle.dashed", "Area Selection"),
    (.application, "square.on.square", "Window Capture")
  ]

  var body: some View {
    HStack(spacing: 0) {
      ForEach(modes, id: \.mode) { item in
        let isSelected = state.captureMode == item.mode
        let isHovered = hoveredMode == item.mode

        Button {
          withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            state.captureMode = item.mode
            state.onCaptureModeChanged?(item.mode)
          }
        } label: {
          ZStack {
            if isSelected {
              RoundedRectangle(cornerRadius: ToolbarConstants.buttonCornerRadius, style: .continuous)
                .fill(Color.white) // Plain white active island background
                .matchedGeometryEffect(id: "activeCaptureModePill", in: animationNamespace)
            }

            Image(systemName: item.icon)
              .font(.system(size: ToolbarConstants.iconSize, weight: .semibold))
              .foregroundColor(isSelected ? accentManager.currentColor : Color.primary.opacity(isHovered ? 1.0 : 0.6))
              .animation(ToolbarConstants.springAnimation, value: isHovered)
          }
          .frame(
            width: ToolbarConstants.iconButtonSize,
            height: ToolbarConstants.iconButtonSize
          )
        }
        .buttonStyle(ToolbarScaleButtonStyle(isEnabled: !isSelected))
        .onHover { hovering in
          guard !isSelected else { return }
          withAnimation(ToolbarConstants.springAnimation) {
            hoveredMode = hovering ? item.mode : nil
          }
        }
        .help(item.label)
        .accessibilityLabel(item.label)
      }
    }
    .background(
      RoundedRectangle(cornerRadius: ToolbarConstants.buttonCornerRadius, style: .continuous)
        .fill(Color.primary.opacity(0.08))
    )
    .overlay(
      RoundedRectangle(cornerRadius: ToolbarConstants.buttonCornerRadius, style: .continuous)
        .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
    )
    .clipShape(RoundedRectangle(cornerRadius: ToolbarConstants.buttonCornerRadius, style: .continuous))
  }
}
