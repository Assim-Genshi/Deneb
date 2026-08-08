//
//  ToolbarSystemAudioToggleButton.swift
//  cu
//
//  System audio recording toggle button
//

import SwiftUI

struct ToolbarSystemAudioToggleButton: View {
  @ObservedObject var state: RecordingToolbarState
  @State private var isHovered = false

  private var systemName: String {
    state.captureSystemAudio ? "speaker.wave.2.fill" : "speaker.slash.fill"
  }

  var body: some View {
    Button {
      state.captureSystemAudio.toggle()
    } label: {
      ToolbarIconButtonLabel(
        systemName: systemName,
        isHovered: isHovered,
        isActive: state.captureSystemAudio
      )
    }
    .buttonStyle(ToolbarScaleButtonStyle())
    .onHover { isHovered = $0 }
    .help(state.captureSystemAudio ? "System Audio: On" : "System Audio: Off")
    .accessibilityLabel("System Audio Toggle")
  }
}
