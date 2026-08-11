//
//  OptionThumbnailGrid.swift
//  cu
//
//  Visual option thumbnail grid component styled after macOS system preferences
//  and reference compact cards, supporting custom thumbnail preview elements.
//

import SwiftUI

/// Option item data model for thumbnail options grid
public struct OptionItem<ID: Hashable>: Identifiable {
  public let id: ID
  public let label: String
  public let subtitle: String?

  public init(id: ID, label: String, subtitle: String? = nil) {
    self.id = id
    self.label = label
    self.subtitle = subtitle
  }
}

/// Single option thumbnail card view with continuous corner radius & dynamic accent selection border
public struct OptionThumbnailView<Content: View>: View {
  public let isSelected: Bool
  public let label: String
  public let showLabel: Bool
  public let aspectRatio: CGFloat
  public let cornerRadius: CGFloat
  public let action: () -> Void
  public let content: () -> Content

  @ObservedObject private var accentManager = AccentColorManager.shared
  @State private var isHovered = false

  public init(
    isSelected: Bool,
    label: String,
    showLabel: Bool = true,
    aspectRatio: CGFloat = 1.0,
    cornerRadius: CGFloat = 10,
    action: @escaping () -> Void,
    @ViewBuilder content: @escaping () -> Content
  ) {
    self.isSelected = isSelected
    self.label = label
    self.showLabel = showLabel
    self.aspectRatio = aspectRatio
    self.cornerRadius = cornerRadius
    self.action = action
    self.content = content
  }

  public var body: some View {
    Button(action: action) {
      VStack(spacing: 4) {
        ZStack {
          // Thumbnail canvas background
          content()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .background(Color("background", bundle: .main))
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))

          // Selection border highlight
          RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .stroke(
              isSelected ? accentManager.currentColor : (isHovered ? Color.white.opacity(0.22) : Color.white.opacity(0.08)),
              lineWidth: isSelected ? 2.5 : 1
            )
        }
        .aspectRatio(aspectRatio, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .scaleEffect(isHovered ? 1.03 : 1.0)
        .animation(.spring(response: 0.2, dampingFraction: 0.75), value: isHovered)
        .onHover { isHovered = $0 }
        .help(label)

        if showLabel {
          Text(label)
            .font(.system(size: 10, weight: isSelected ? .bold : .medium))
            .foregroundStyle(isSelected ? accentManager.currentColor : Color("secondaryContent", bundle: .main))
            .lineLimit(1)
        }
      }
    }
    .buttonStyle(PlainButtonStyle())
  }
}

/// Grid container displaying a grid of option thumbnails (defaults to 4 columns)
public struct OptionThumbnailGrid<ID: Hashable, ThumbnailContent: View>: View {
  public let items: [OptionItem<ID>]
  @Binding public var selection: ID
  public let columns: Int
  public let showLabel: Bool
  public let aspectRatio: CGFloat
  public let cornerRadius: CGFloat
  public let thumbnailBuilder: (OptionItem<ID>) -> ThumbnailContent

  public init(
    items: [OptionItem<ID>],
    selection: Binding<ID>,
    columns: Int = 4,
    showLabel: Bool = true,
    aspectRatio: CGFloat = 1.0,
    cornerRadius: CGFloat = 10,
    @ViewBuilder thumbnailBuilder: @escaping (OptionItem<ID>) -> ThumbnailContent
  ) {
    self.items = items
    self._selection = selection
    self.columns = columns
    self.showLabel = showLabel
    self.aspectRatio = aspectRatio
    self.cornerRadius = cornerRadius
    self.thumbnailBuilder = thumbnailBuilder
  }

  private var gridColumns: [GridItem] {
    Array(repeating: GridItem(.flexible(), spacing: 8), count: columns)
  }

  public var body: some View {
    LazyVGrid(columns: gridColumns, spacing: 8) {
      ForEach(items) { item in
        OptionThumbnailView(
          isSelected: selection == item.id,
          label: item.label,
          showLabel: showLabel,
          aspectRatio: aspectRatio,
          cornerRadius: cornerRadius,
          action: {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
              selection = item.id
            }
          }
        ) {
          thumbnailBuilder(item)
        }
      }
    }
  }
}

// MARK: - Xcode Canvas Preview

#Preview {
  VStack(spacing: 20) {
    OptionThumbnailGrid(
      items: [
        OptionItem(id: "none", label: "None"),
        OptionItem(id: "soft", label: "Soft"),
        OptionItem(id: "medium", label: "Medium"),
        OptionItem(id: "heavy", label: "Heavy")
      ],
      selection: .constant("soft"),
      columns: 4,
      showLabel: false,
      aspectRatio: 1.0,
      cornerRadius: 10
    ) { item in
      GeometryReader { geo in
        let w = geo.size.width
        let h = geo.size.height
        let boxW = w * 0.70
        let boxH = h * 0.70

        ZStack {
          Color.white

          RoundedRectangle(cornerRadius: 5, style: .continuous)
            .fill(Color("foreground", bundle: .main))
            .frame(width: boxW, height: boxH)
            .shadow(
              color: Color.black.opacity(item.id == "none" ? 0 : 0.5),
              radius: item.id == "heavy" ? 10 : 4,
              x: -4,
              y: 5
            )
            .offset(x: boxW / 2, y: -boxH / 2)
        }
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
      }
    }
  }
  .padding()
  .frame(width: 260)
  .background(Color("foreground", bundle: .main))
}
