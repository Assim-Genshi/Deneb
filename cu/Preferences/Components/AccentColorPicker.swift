//
//  AccentColorPicker.swift
//  cu
//
//  Visual thumbnail & swatch picker for selecting accent color presets
//  Styled after Snapzy Preferences card pickers
//

import SwiftUI

struct AccentColorCard: View {
    let preset: AccentColorPreset
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                // Color swatch container with window preview style
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color(nsColor: .windowBackgroundColor))
                        .shadow(color: .black.opacity(0.12), radius: 3, x: 0, y: 1.5)

                    // Card interior with window chrome preview
                    VStack(spacing: 0) {
                        // Titlebar mock
                        HStack(spacing: 4) {
                            Circle().fill(Color.red.opacity(0.85)).frame(width: 5, height: 5)
                            Circle().fill(Color.yellow.opacity(0.85)).frame(width: 5, height: 5)
                            Circle().fill(Color.green.opacity(0.85)).frame(width: 5, height: 5)
                            Spacer()
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(Color.primary.opacity(0.04))

                        // Large vibrant color bubble
                        ZStack {
                            preset.gradient

                            // Inner mock UI element showing how accent color looks
                            HStack(spacing: 4) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white)
                                Text("Preview")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color.black.opacity(0.2))
                            .clipShape(Capsule())
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                    // Glowing selection border
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(isSelected ? preset.fallbackColor : Color.primary.opacity(isHovered ? 0.2 : 0.08), lineWidth: isSelected ? 2.5 : 1)

                    if isSelected {
                        // Selection checkmark badge
                        VStack {
                            HStack {
                                Spacer()
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                    .background(Circle().fill(preset.fallbackColor))
                                    .offset(x: 4, y: -4)
                            }
                            Spacer()
                        }
                    }
                }
                .frame(width: 95, height: 64)
                .scaleEffect(isHovered ? 1.03 : 1.0)
                .animation(.easeInOut(duration: 0.15), value: isHovered)

                // Label
                Text(preset.displayName)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? preset.fallbackColor : .primary)
            }
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

struct AccentColorPicker: View {
    @ObservedObject var accentManager = AccentColorManager.shared

    var body: some View {
        HStack(spacing: 12) {
            ForEach(AccentColorPreset.allCases) { preset in
                AccentColorCard(
                    preset: preset,
                    isSelected: accentManager.activePreset == preset,
                    action: {
                        accentManager.setAccentColor(preset)
                    }
                )
            }
        }
        .padding(.vertical, 6)
    }
}
