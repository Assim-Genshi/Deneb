//
//  ToolbarIconButton.swift
//  cu
//
//  Reusable icon button for the recording toolbar with hover state
//

import SwiftUI

struct ToolbarIconButton: View {
  let systemName: String
  let action: () -> Void
  let accessibilityLabel: String
  var isActive: Bool = false

  @State private var isHovered = false

  var body: some View {
    Button(action: action) {
      ToolbarIconButtonLabel(
        systemName: systemName,
        isHovered: isHovered,
        isActive: isActive
      )
    }
    .buttonStyle(ToolbarScaleButtonStyle())
    .onHover { isHovered = $0 }
    .accessibilityLabel(accessibilityLabel)
  }
}
