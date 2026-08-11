//
//  GlobalStyles.swift
//  cu
//
//  App-wide global styles, animation constants, surface styles, and button styles.
//

import SwiftUI

// MARK: - Global Constants & Animations

public enum GlobalConstants {
  public static let buttonCornerRadius: CGFloat = 10
  public static let hoverScale: CGFloat = 1.04
  public static let pressScale: CGFloat = 0.94
  public static let springAnimation: Animation = .spring(response: 0.25, dampingFraction: 0.7)
}

// MARK: - Global Scale Button Style

public struct GlobalScaleButtonStyle: ButtonStyle {
  public var isEnabled: Bool = true
  @State private var isHovered = false

  public init(isEnabled: Bool = true) {
    self.isEnabled = isEnabled
  }

  public func makeBody(configuration: Configuration) -> some View {
    let activeScale: CGFloat = isEnabled
      ? (configuration.isPressed ? GlobalConstants.pressScale : (isHovered ? GlobalConstants.hoverScale : 1.0))
      : 1.0

    configuration.label
      .scaleEffect(activeScale)
      .animation(GlobalConstants.springAnimation, value: configuration.isPressed)
      .animation(GlobalConstants.springAnimation, value: isHovered)
      .onHover { hovering in
        isHovered = isEnabled && hovering
      }
  }
}

// MARK: - Surface Style

public struct SurfaceStyleModifier: ViewModifier {
  public var cornerRadius: CGFloat

  public init(cornerRadius: CGFloat = GlobalConstants.buttonCornerRadius) {
    self.cornerRadius = cornerRadius
  }

  public func body(content: Content) -> some View {
    content
      .background(
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
          .fill(Color.background.opacity(0.4))
      )
      .overlay(
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .strokeBorder(Color.background.opacity(0.5), lineWidth: 1)
      )
      .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
  }
}

extension View {
  public func surfaceStyle(cornerRadius: CGFloat = GlobalConstants.buttonCornerRadius) -> some View {
    self.modifier(SurfaceStyleModifier(cornerRadius: cornerRadius))
  }
}

// MARK: - Main Button Style (Accent Background + White Text/Foreground)

public struct MainButtonStyle: ButtonStyle {
  public var cornerRadius: CGFloat
  public var height: CGFloat?
  @ObservedObject private var accentManager = AccentColorManager.shared
  @State private var isHovered = false

  public init(
    cornerRadius: CGFloat = GlobalConstants.buttonCornerRadius,
    height: CGFloat? = nil
  ) {
    self.cornerRadius = cornerRadius
    self.height = height
  }

  public func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.system(size: 13, weight: .bold))
      .foregroundStyle(.white)
      .padding(.horizontal, height == nil ? 14 : 0)
      .frame(height: height ?? ToolbarConstants.iconButtonSize)
      .frame(width: height)
      .background(accentManager.currentColor)
      .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
          .fill(
            LinearGradient(
              colors: [
                Color.white.opacity(0.35),
                Color.clear
              ],
              startPoint: .top,
              endPoint: .bottom
            )
          )
          .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
              .strokeBorder(
                LinearGradient(
                  colors: [
                    Color.white.opacity(0.3),
                    Color.white.opacity(0.05)
                  ],
                  startPoint: .top,
                  endPoint: .bottom
                ),
                lineWidth: 1
              )
          )
          .allowsHitTesting(false)
      )
      .scaleEffect(configuration.isPressed ? GlobalConstants.pressScale : (isHovered ? GlobalConstants.hoverScale : 1.0))
      .animation(GlobalConstants.springAnimation, value: configuration.isPressed)
      .animation(GlobalConstants.springAnimation, value: isHovered)
      .onHover { isHovered = $0 }
  }
}

// MARK: - Secondary Button Style (Surface Background + Primary/Content Text)

public struct SecondaryButtonStyle: ButtonStyle {
  public var cornerRadius: CGFloat
  public var height: CGFloat?
  @State private var isHovered = false

  public init(
    cornerRadius: CGFloat = GlobalConstants.buttonCornerRadius,
    height: CGFloat? = nil
  ) {
    self.cornerRadius = cornerRadius
    self.height = height
  }

  public func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.system(size: 13, weight: .semibold))
      .foregroundStyle(Color.content.opacity(isHovered ? 1.0 : 0.7))
      .padding(.horizontal, height == nil ? 14 : 0)
      .frame(height: height ?? ToolbarConstants.iconButtonSize)
      .frame(width: height)
      .surfaceStyle(cornerRadius: cornerRadius)
      .scaleEffect(configuration.isPressed ? GlobalConstants.pressScale : (isHovered ? GlobalConstants.hoverScale : 1.0))
      .animation(GlobalConstants.springAnimation, value: configuration.isPressed)
      .animation(GlobalConstants.springAnimation, value: isHovered)
      .onHover { isHovered = $0 }
  }
}
