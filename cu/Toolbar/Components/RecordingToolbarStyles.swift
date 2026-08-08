//
//  RecordingToolbarStyles.swift
//  cu
//
//  Design constants and button styles for the recording toolbar
//  Styled to match Screen Studio & Apple native toolbar aesthetics
//

import SwiftUI

// MARK: - Toolbar Constants

enum ToolbarConstants {
  static let iconButtonSize: CGFloat = 44
  static let iconSize: CGFloat = 16
  static let buttonCornerRadius: CGFloat = 14
  static let toolbarCornerRadius: CGFloat = 20
  static let dividerHeight: CGFloat = 18
  static let itemSpacing: CGFloat = 6
  static let groupSpacing: CGFloat = 3
  static let horizontalPadding: CGFloat = 6
  static let verticalPadding: CGFloat = 6

  // Smooth spring animations matching Apple & Screen Studio feel
  static let springAnimation: Animation = .spring(response: 0.25, dampingFraction: 0.7)
  static let hoverScale: CGFloat = 1.04
  static let pressScale: CGFloat = 0.94
}

// MARK: - Toolbar Divider

struct RecordingToolbarDivider: View {
  var body: some View {
    Rectangle()
      .fill(Color.primary.opacity(0.12))
      .frame(width: 1, height: ToolbarConstants.dividerHeight)
      .padding(.horizontal, 2)
  }
}

// MARK: - Toolbar Scale Button Style

struct ToolbarScaleButtonStyle: ButtonStyle {
  var isEnabled: Bool = true
  @State private var isHovered = false

  func makeBody(configuration: Configuration) -> some View {
    let activeScale: CGFloat = isEnabled
      ? (configuration.isPressed ? ToolbarConstants.pressScale : (isHovered ? ToolbarConstants.hoverScale : 1.0))
      : 1.0

    configuration.label
      .scaleEffect(activeScale)
      .animation(ToolbarConstants.springAnimation, value: configuration.isPressed)
      .animation(ToolbarConstants.springAnimation, value: isHovered)
      .onHover { hovering in
        isHovered = isEnabled && hovering
      }
  }
}

// MARK: - View Extension for Symbol Replace Transition

extension View {
  @ViewBuilder
  func symbolReplaceTransition() -> some View {
    if #available(macOS 15.0, *) {
      self.contentTransition(.symbolEffect(.replace.magic(fallback: .downUp.wholeSymbol), options: .nonRepeating))
    } else if #available(macOS 14.0, *) {
      self.contentTransition(.symbolEffect(.replace, options: .nonRepeating))
    } else {
      self
    }
  }
}

// MARK: - Toolbar Icon Button Label

struct ToolbarIconButtonLabel: View {
  let systemName: String
  var iconSize: CGFloat = ToolbarConstants.iconSize
  let isHovered: Bool
  var isActive: Bool = false
  @ObservedObject var accentManager = AccentColorManager.shared

  private var resolvedBgColor: Color {
    if isActive {
      return Color.white // Clean white active background for all toolbar icon buttons
    }
    return Color.clear // Transparent background when inactive; no background color change on hover
  }

  private var resolvedFgColor: Color {
    if isActive {
      return accentManager.currentColor // Dynamic accent color icon when active
    }
    return Color.primary.opacity(isHovered ? 1.0 : 0.6) // Only icon opacity changes on hover
  }

  var body: some View {
    Image(systemName: systemName)
      .font(.system(size: iconSize, weight: .semibold))
      .foregroundColor(resolvedFgColor)
      .symbolReplaceTransition()
      .animation(ToolbarConstants.springAnimation, value: systemName)
      .animation(ToolbarConstants.springAnimation, value: isHovered)
      .animation(ToolbarConstants.springAnimation, value: isActive)
      .frame(
        width: ToolbarConstants.iconButtonSize,
        height: ToolbarConstants.iconButtonSize
      )
      .background(
        RoundedRectangle(cornerRadius: ToolbarConstants.buttonCornerRadius, style: .continuous)
          .fill(resolvedBgColor)
      )
      .contentShape(RoundedRectangle(cornerRadius: ToolbarConstants.buttonCornerRadius, style: .continuous))
  }
}

// MARK: - Record Button Style

struct RecordButtonStyle: ButtonStyle {
  @ObservedObject var accentManager = AccentColorManager.shared
  @State private var isHovered = false

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.system(size: 13, weight: .bold))
      .foregroundColor(.white)
      .padding(.horizontal, 14)
      .frame(height: ToolbarConstants.iconButtonSize)
      .background(
        accentManager.currentColor
      )
      .clipShape(RoundedRectangle(cornerRadius: ToolbarConstants.buttonCornerRadius, style: .continuous))
      .shadow(color: .primary.opacity(0.35), radius: 5, x: 0, y: 2)
      .scaleEffect(configuration.isPressed ? ToolbarConstants.pressScale : (isHovered ? ToolbarConstants.hoverScale : 1.0))
      .animation(ToolbarConstants.springAnimation, value: configuration.isPressed)
      .animation(ToolbarConstants.springAnimation, value: isHovered)
      .onHover { isHovered = $0 }
  }
}

// MARK: - Cancel Button Style

struct CancelButtonStyle: ButtonStyle {
  @State private var isHovered = false

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.system(size: 13, weight: .semibold))
      .foregroundColor(.primary.opacity(0.7))
      .animation(ToolbarConstants.springAnimation, value: isHovered)
      .padding(.horizontal, 14)
      .frame(height: ToolbarConstants.iconButtonSize)
      .background(
        RoundedRectangle(cornerRadius: ToolbarConstants.buttonCornerRadius, style: .continuous)
            .fill(Color.primary.opacity(0.08))
      )
      .overlay(
        RoundedRectangle(cornerRadius: ToolbarConstants.buttonCornerRadius, style: .continuous)
            .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
      )
      .contentShape(RoundedRectangle(cornerRadius: ToolbarConstants.buttonCornerRadius, style: .continuous))
      .scaleEffect(configuration.isPressed ? ToolbarConstants.pressScale : (isHovered ? ToolbarConstants.hoverScale : 1.0))
      .animation(ToolbarConstants.springAnimation, value: configuration.isPressed)
      .animation(ToolbarConstants.springAnimation, value: isHovered)
      .onHover { isHovered = $0 }
  }
}
