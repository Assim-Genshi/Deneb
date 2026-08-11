//
//  VideoEditorToolbarView.swift
//  cu
//
//  Top toolbar for video editor with undo/redo, filename, and save actions
//

import SwiftUI

public struct ToolbarButton: View {
  public let icon: String
  public var selectedIcon: String? = nil
  public var isSelected: Bool = false
  public var highlightColor: Color = .blue
  public let action: () -> Void

  public init(
    icon: String,
    selectedIcon: String? = nil,
    isSelected: Bool = false,
    highlightColor: Color = .blue,
    action: @escaping () -> Void
  ) {
    self.icon = icon
    self.selectedIcon = selectedIcon
    self.isSelected = isSelected
    self.highlightColor = highlightColor
    self.action = action
  }

  public var body: some View {
    Button(action: action) {
      Image(systemName: isSelected ? (selectedIcon ?? icon) : icon)
        .font(.system(size: 13, weight: .medium))
        .foregroundColor(isSelected ? highlightColor : .content)
        .frame(width: 28, height: 28)
        .background(isSelected ? highlightColor.opacity(0.15) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
    .buttonStyle(.plain)
  }
}

public struct ToolbarDivider: View {
  public init() {}
  public var body: some View {
    Rectangle()
      .fill(Color.content.opacity(0.12))
      .frame(width: 1, height: 16)
  }
}

struct VideoEditorToolbarView: View {
  @ObservedObject var state: VideoEditorState
  @ObservedObject var accentManager = AccentColorManager.shared

  var body: some View {
    HStack(spacing: 12) {
      HStack(spacing: 4) {
        ToolbarButton(icon: "arrow.uturn.backward", isSelected: false) {
          // Undo action
        }
        .disabled(!state.canUndo)
        .opacity(state.canUndo ? 1 : 0.4)

        ToolbarButton(icon: "arrow.uturn.forward", isSelected: false) {
          // Redo action
        }
        .disabled(!state.canRedo)
        .opacity(state.canRedo ? 1 : 0.4)
      }

      ToolbarDivider()

      HStack(spacing: 4) {
        ToolbarButton(
          icon: "sidebar.left",
          isSelected: state.isLeftSidebarVisible,
          highlightColor: accentManager.currentColor
        ) {
          state.isLeftSidebarVisible.toggle()
        }

        ToolbarButton(
          icon: "sidebar.right",
          isSelected: state.isRightSidebarVisible,
          highlightColor: accentManager.currentColor
        ) {
          state.isRightSidebarVisible.toggle()
        }
      }

      Spacer()

      Text(state.filename)
        .font(.system(size: 13, weight: .semibold))
        .lineLimit(1)
        .truncationMode(.middle)

      Spacer()

      Button {
        // Export action
      } label: {
        HStack(spacing: 4) {
          Image(systemName: "square.and.arrow.up")
          Text("Export")
        }
        .font(.system(size: 12, weight: .bold))
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(accentManager.currentColor)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
      }
      .buttonStyle(.plain)
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 8)
  }
}
