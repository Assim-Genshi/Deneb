//
//  RecordingToolbarView.swift
//  cu
//
//  Pre-record & active recording toolbar states matching Screen Studio aesthetics
//

import AppKit
import SwiftUI

// MARK: - NSVisualEffectView Representable

struct VisualEffectBackground: NSViewRepresentable {
  var material: NSVisualEffectView.Material = .hudWindow
  var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

  func makeNSView(context: Context) -> NSVisualEffectView {
    let view = NSVisualEffectView()
    view.material = material
    view.blendingMode = blendingMode
    view.state = .active
    return view
  }

  func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
    nsView.material = material
    nsView.blendingMode = blendingMode
  }
}

// MARK: - Drag Handle Component

struct ToolbarDragHandle: View {
  @State private var isHovered = false

  var body: some View {
    HStack(spacing: 2.5) {
      VStack(spacing: 2.5) {
        Circle().frame(width: 2.5, height: 2.5)
        Circle().frame(width: 2.5, height: 2.5)
        Circle().frame(width: 2.5, height: 2.5)
      }
      VStack(spacing: 2.5) {
        Circle().frame(width: 2.5, height: 2.5)
        Circle().frame(width: 2.5, height: 2.5)
        Circle().frame(width: 2.5, height: 2.5)
      }
    }
    .foregroundStyle(.content.opacity(isHovered ? 0.75 : 0.4))
    .padding(.horizontal, 4)
    .frame(height: ToolbarConstants.iconButtonSize)
    .contentShape(Rectangle())
    .onHover { isHovered = $0 }
    .help("Drag to move toolbar")
  }
}

// MARK: - Pulsing Red Dot Indicator

struct PulsingRedDot: View {
  @State private var isPulsing = false

  var body: some View {
    Circle()
      .fill(Color.red)
      .frame(width: 9, height: 9)
      .scaleEffect(isPulsing ? 1.25 : 0.9)
      .opacity(isPulsing ? 1.0 : 0.5)
      .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: isPulsing)
      .onAppear { isPulsing = true }
  }
}

// MARK: - Toolbar View

struct RecordingToolbarView: View {
  @ObservedObject var state: RecordingToolbarState
  @ObservedObject var accentManager = AccentColorManager.shared
  let onRecord: () -> Void
  let onCancel: () -> Void

  var body: some View {
    HStack(spacing: ToolbarConstants.itemSpacing) {
      // Drag handle at the start of toolbar
      ToolbarDragHandle()

      Group {
        if state.isRecording {
          // MARK: - Active Recording HUD State
          activeRecordingContent
            .transition(
              .asymmetric(
                insertion: .opacity
                  .combined(with: .scale(scale: 0.95, anchor: .center))
                  .animation(.smooth(duration: 0.35)),
                removal: .opacity
                  .combined(with: .scale(scale: 0.95, anchor: .center))
                  .animation(.smooth(duration: 0.2))
              )
            )
        } else {
          // MARK: - Pre-Recording Configuration State
          preRecordingContent
            .transition(
              .asymmetric(
                insertion: .opacity
                  .combined(with: .scale(scale: 0.95, anchor: .center))
                  .animation(.smooth(duration: 0.35)),
                removal: .opacity
                  .combined(with: .scale(scale: 0.95, anchor: .center))
                  .animation(.smooth(duration: 0.2))
              )
            )
        }
      }
    }
    .padding(.horizontal, ToolbarConstants.horizontalPadding)
    .padding(.vertical, ToolbarConstants.verticalPadding)
    .background(
      VisualEffectBackground(material: .hudWindow, blendingMode: .behindWindow)
    )
    .overlay(
      RoundedRectangle(cornerRadius: ToolbarConstants.toolbarCornerRadius, style: .continuous)
        .strokeBorder(Color.white.opacity(0.16), lineWidth: 1.5)
    )
    .overlay(
      RoundedRectangle(cornerRadius: ToolbarConstants.toolbarCornerRadius, style: .continuous)
        .stroke(Color.black.opacity(0.35), lineWidth: 1)
    )
    .clipShape(RoundedRectangle(cornerRadius: ToolbarConstants.toolbarCornerRadius, style: .continuous))
    .shadow(color: Color.black.opacity(0.4), radius: 6, x: 0, y: 0)
    .padding(16) // Outer canvas padding for shadow rendering inside borderless NSPanel
    .animation(ToolbarConstants.stateTransitionAnimation, value: state.isRecording)
  }

  // MARK: - Active Recording Content

  @ViewBuilder
  private var activeRecordingContent: some View {
    HStack(spacing: ToolbarConstants.itemSpacing) {
      HStack(spacing: 8) {
        PulsingRedDot()

        Text(state.formattedElapsedTime)
          .font(.system(size: 14, weight: .bold, design: .monospaced))
          .foregroundStyle(.content)
          .contentTransition(.numericText())
          .animation(.snappy, value: state.formattedElapsedTime)
      }
      .padding(.horizontal, 10)
      .frame(height: ToolbarConstants.iconButtonSize)
      .surfaceStyle(cornerRadius: ToolbarConstants.buttonCornerRadius)

      RecordingToolbarDivider()

      // Pause / Resume toggle button
      Button {
        RecordingCoordinator.shared.togglePauseResume()
      } label: {
        ToolbarIconButtonLabel(
          systemName: state.isPaused ? "play.fill" : "pause.fill",
          isHovered: false,
          isActive: state.isPaused
        )
      }
      .buttonStyle(ToolbarScaleButtonStyle())
      .help(state.isPaused ? "Resume Recording" : "Pause Recording")

      RecordingToolbarDivider()

      // Stop Recording Button
      Button {
        RecordingCoordinator.shared.stopRecording()
      } label: {
        HStack(spacing: 6) {
          Image(systemName: "square.fill")
            .font(.system(size: 10, weight: .bold))
          Text("Stop Recording")
        }
      }
      .buttonStyle(StopButtonStyle())
    }
  }

  // MARK: - Pre-Recording Content

  @ViewBuilder
  private var preRecordingContent: some View {
    HStack(spacing: ToolbarConstants.itemSpacing) {
      ToolbarCaptureAreaToggle(state: state)

      RecordingToolbarDivider()

      HStack(spacing: ToolbarConstants.groupSpacing) {
        ToolbarMicToggleButton(state: state)
        ToolbarSystemAudioToggleButton(state: state)
      }

      RecordingToolbarDivider()

      ToolbarOptionsMenu(state: state)

      RecordingToolbarDivider()

      HStack(spacing: 6) {
        Button(action: onCancel) {
          Text("Cancel")
        }
        .buttonStyle(CancelButtonStyle())

        Button(action: onRecord) {
          HStack(spacing: 6) {
            Text("Start Recording")
          }
        }
        .buttonStyle(RecordButtonStyle())
      }
    }
  }
}

#Preview {
  RecordingToolbarView(
    state: RecordingToolbarState(),
    onRecord: {},
    onCancel: {}
  )
}
