//
//  CapsuleSlider.swift
//  cu
//
//  Custom, highly interactive capsule slider designed for premium UI tracking across the app.
//

import SwiftUI
#if os(macOS)
import AppKit
#endif

/// A custom, highly interactive capsule slider designed for premium UI tracking.
public struct CapsuleSlider: View {
  @Binding public var value: Double
  public let title: String
  public let range: ClosedRange<Double>
  public let step: Double?
  public let unit: String
  public let valueString: String?
  public let formatter: ((Double) -> String)?

  // Custom handle fade-out threshold settings
  public let fadeMinThreshold: Double?
  public let fadeMaxThreshold: Double?
  public let fadeMinProgress: Double
  public let fadeMaxProgress: Double

  @ObservedObject private var accentManager = AccentColorManager.shared

  @State private var isDragging = false
  @State private var hasTriggeredMinBoundary = false
  @State private var hasTriggeredMaxBoundary = false

  public init(
    value: Binding<Double>,
    title: String,
    range: ClosedRange<Double> = 0...100,
    step: Double? = nil,
    unit: String = "",
    valueString: String? = nil,
    formatter: ((Double) -> String)? = nil,
    fadeMinThreshold: Double? = nil,
    fadeMaxThreshold: Double? = nil,
    fadeMinProgress: Double = 0.15,
    fadeMaxProgress: Double = 0.88
  ) {
    self._value = value
    self.title = title
    self.range = range
    self.step = step
    self.unit = unit
    self.valueString = valueString
    self.formatter = formatter
    self.fadeMinThreshold = fadeMinThreshold
    self.fadeMaxThreshold = fadeMaxThreshold
    self.fadeMinProgress = fadeMinProgress
    self.fadeMaxProgress = fadeMaxProgress
  }

  /// Convenient initializer for `CGFloat` bindings
  @_disfavoredOverload
  public init(
    value: Binding<CGFloat>,
    title: String,
    range: ClosedRange<Double> = 0...100,
    step: Double? = nil,
    unit: String = "",
    valueString: String? = nil,
    formatter: ((Double) -> String)? = nil,
    fadeMinThreshold: Double? = nil,
    fadeMaxThreshold: Double? = nil,
    fadeMinProgress: Double = 0.15,
    fadeMaxProgress: Double = 0.88
  ) {
    self._value = Binding<Double>(
      get: { Double(value.wrappedValue) },
      set: { value.wrappedValue = CGFloat($0) }
    )
    self.title = title
    self.range = range
    self.step = step
    self.unit = unit
    self.valueString = valueString
    self.formatter = formatter
    self.fadeMinThreshold = fadeMinThreshold
    self.fadeMaxThreshold = fadeMaxThreshold
    self.fadeMinProgress = fadeMinProgress
    self.fadeMaxProgress = fadeMaxProgress
  }

  /// Normalized value from 0.0 to 1.0 based on `range`
  private var normalizedProgress: Double {
    let span = range.upperBound - range.lowerBound
    guard span > 0 else { return 0 }
    return max(0.0, min(1.0, (value - range.lowerBound) / span))
  }

  private var formattedValueString: String {
    if let explicitString = valueString {
      return explicitString
    }
    if let customFormatter = formatter {
      return customFormatter(value)
    }
    let intVal = Int(round(value))
    if unit.isEmpty {
      return "\(intVal)"
    } else {
      return "\(intVal)\(unit)"
    }
  }

  public var body: some View {
    GeometryReader { geometry in
      let width = geometry.size.width
      let height = geometry.size.height

      let handleWidth: CGFloat = 3.0
      let baseHandleHeight: CGFloat = isDragging ? height * 0.55 : height * 0.42
      let progress = normalizedProgress
      let activeWidth = max(0, width * CGFloat(progress))

      // Calculate disappearing progress near extreme left/right bounds
      let disappearProgress: Double = {
        if let minThresh = fadeMinThreshold, value < minThresh {
          let span = max(0.001, minThresh - range.lowerBound)
          return max(0.0, min(1.0, (minThresh - value) / span))
        } else if let maxThresh = fadeMaxThreshold, value > maxThresh {
          let span = max(0.001, range.upperBound - maxThresh)
          return max(0.0, min(1.0, (value - maxThresh) / span))
        } else if progress < fadeMinProgress {
          let span = max(0.001, fadeMinProgress)
          return max(0.0, min(1.0, (fadeMinProgress - progress) / span))
        } else if progress > fadeMaxProgress {
          let span = max(0.001, 1.0 - fadeMaxProgress)
          return max(0.0, min(1.0, (progress - fadeMaxProgress) / span))
        } else {
          return 0.0
        }
      }()

      let handleOpacity = 1.0 - disappearProgress
      let handleHeight = baseHandleHeight * CGFloat(1.0 - disappearProgress)

      // Handle offset shifted slightly left to sit cleanly inside active fill area
      let handleXOffset = max(4, min(width - handleWidth - 4, activeWidth - handleWidth - 3))

      ZStack(alignment: .leading) {
        // 1. Base Track Background
        Color.clear
          .surfaceStyle(cornerRadius: 10)

        // 2. Base Label Layer (Visible when NOT covered by active fill)
        HStack {
          Text(title)
            .foregroundStyle(Color("secondaryContent", bundle: .main).opacity(isDragging ? 0.9 : 0.7))
            .font(.system(size: 12, weight: .bold))
            .tracking(0.3)

          Spacer()

          Text(formattedValueString)
            .foregroundStyle(Color("secondaryContent", bundle: .main).opacity(isDragging ? 0.9 : 0.75))
            .font(.system(size: 12, weight: .bold))
            .monospacedDigit()
        }
        .padding(.horizontal, 14)

        // 3. Active Fill Level Layer (Color "background", NO borders)
        RoundedRectangle(cornerRadius: 10, style: .continuous)
          .fill(Color("background", bundle: .main))
          .frame(width: activeWidth)
          .frame(maxWidth: .infinity, alignment: .leading)
          .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

        // 4. Overlaid Label Layer (Contrast text masked to active fill)
        HStack {
          Text(title)
            .foregroundStyle(Color("content", bundle: .main))
            .font(.system(size: 12, weight: .bold))
            .tracking(0.3)

          Spacer()

          Text(formattedValueString)
            .foregroundStyle(Color("content", bundle: .main))
            .font(.system(size: 12, weight: .bold))
            .monospacedDigit()
        }
        .padding(.horizontal, 14)
        .mask(
          Color.black
            .frame(width: activeWidth)
            .frame(maxWidth: .infinity, alignment: .leading)
        )

        // 5. Tactile Handle Indicator (Accent Color ONLY on handle, inset left inside active fill)
        if activeWidth > 6 {
          RoundedRectangle(cornerRadius: 2, style: .continuous)
            .fill(accentManager.currentColor)
            .frame(width: handleWidth, height: handleHeight)
            .offset(x: handleXOffset)
            .opacity(max(0, handleOpacity))
        }
      }
      .gesture(
        DragGesture(minimumDistance: 0)
          .onChanged { gesture in
            if !isDragging {
              isDragging = true
            }
            let dragLocation = gesture.location.x
            let rawProgress = Double(dragLocation / width)
            let clampedProgress = max(0.0, min(1.0, rawProgress))
            var rawValue = range.lowerBound + (clampedProgress * (range.upperBound - range.lowerBound))

            if let step = step, step > 0 {
              rawValue = round(rawValue / step) * step
            }

            let finalValue = max(range.lowerBound, min(range.upperBound, rawValue))
            if finalValue != self.value {
              self.value = finalValue
              triggerHapticFeedback(for: clampedProgress)
            }
          }
          .onEnded { _ in
            isDragging = false
            hasTriggeredMinBoundary = false
            hasTriggeredMaxBoundary = false
          }
      )
    }
    .frame(height: 36)
    #if os(macOS)
    .background(PreventWindowDragView())
    #endif
  }

  private func triggerHapticFeedback(for clampedProgress: Double) {
    #if os(macOS)
    if clampedProgress <= 0.0 {
      if !hasTriggeredMinBoundary {
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .default)
        hasTriggeredMinBoundary = true
      }
    } else {
      hasTriggeredMinBoundary = false
    }

    if clampedProgress >= 1.0 {
      if !hasTriggeredMaxBoundary {
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .default)
        hasTriggeredMaxBoundary = true
      }
    } else {
      hasTriggeredMaxBoundary = false
    }
    #endif
  }
}

#if os(macOS)
/// Helper to prevent AppKit window drag on specific SwiftUI views.
public struct PreventWindowDragView: NSViewRepresentable {
  public init() {}
  public func makeNSView(context: Context) -> NSView {
    NonDraggableNSView()
  }

  public func updateNSView(_ nsView: NSView, context: Context) {}

  private class NonDraggableNSView: NSView {
    override var mouseDownCanMoveWindow: Bool { false }
  }
}
#endif

// MARK: - Xcode Canvas Preview

#Preview {
  VStack(spacing: 12) {
    CapsuleSlider(
      value: .constant(24.0),
      title: "Padding",
      range: 0...120,
      unit: "px"
    )
    CapsuleSlider(
      value: .constant(16.0),
      title: "Corner Radius",
      range: 0...48,
      unit: "px"
    )
  }
  .padding(16)
  .frame(width: 260)
  .background(Color("foreground", bundle: .main))
}
