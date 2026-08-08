//
//  ToolbarOptionsMenu.swift
//  cu
//
//  Gear button on recording toolbar that opens the Settings window
//

import SwiftUI

struct ToolbarOptionsMenu: View {
  @ObservedObject var state: RecordingToolbarState
  @State private var isHovered = false

  var body: some View {
    Button {
      PreferencesWindowController.shared.showPreferences()
    } label: {
      ToolbarIconButtonLabel(
        systemName: "gearshape",
        isHovered: isHovered,
        isActive: false
      )
    }
    .buttonStyle(ToolbarScaleButtonStyle())
    .onHover { isHovered = $0 }
    .help("Settings (⌘,)")
    .accessibilityLabel("Settings")
  }
}
