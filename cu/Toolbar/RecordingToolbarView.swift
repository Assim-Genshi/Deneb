//
//  RecordingToolbarView.swift
//  cu
//
//  Pre-record toolbar with capture controls, audio toggles, options menu, and cancel/record buttons
//  Custom visual container constructed inside SwiftUI using NSVisualEffectView
//

import SwiftUI
import AppKit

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
    .foregroundColor(.primary.opacity(isHovered ? 0.75 : 0.4))
    .padding(.horizontal, 4)
    .frame(height: ToolbarConstants.iconButtonSize)
    .contentShape(Rectangle())
    .onHover { isHovered = $0 }
    .help("Drag to move toolbar")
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
      // Drag handle at the start of toolbar (6 dots in 2 columns of 3)
      ToolbarDragHandle()

      // Capture mode toggle (Area / Fullscreen / Window)
      ToolbarCaptureAreaToggle(state: state)

      RecordingToolbarDivider()

      // Audio quick controls
      HStack(spacing: ToolbarConstants.groupSpacing) {
        ToolbarMicToggleButton(state: state)
        ToolbarSystemAudioToggleButton(state: state)
      }

      RecordingToolbarDivider()

      // Options menu (gearshape symbol only)
      ToolbarOptionsMenu(state: state)

      RecordingToolbarDivider()

      // Action buttons: Cancel (left) & Record (right) text buttons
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
  }
}

#Preview {
  RecordingToolbarView(
    state: RecordingToolbarState(),
    onRecord: {},
    onCancel: {}
  )
}
