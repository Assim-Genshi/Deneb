//
//  AppearanceSettingsView.swift
//  cu
//
//  Appearance & Accent Color settings tab styled after Snapzy Preferences
//

import SwiftUI

struct AppearanceSettingsView: View {
    @ObservedObject var accentManager = AccentColorManager.shared
    @ObservedObject var themeManager = ThemeManager.shared
    @AppStorage("cuShowMenuBarIcon") private var showMenuBarIcon = true

    var body: some View {
        Form {
            // Section 1: Theme / Appearance Mode Selection
            Section("Appearance") {
                PreferencesSettingRow(
                    icon: "circle.lefthalf.filled",
                    title: "Theme",
                    description: "Select System appearance, or lock to Light or Dark mode"
                ) {
                    AppearanceModePicker(selection: $themeManager.preferredAppearance)
                }
            }

            // Section 2: Accent Color Selection
            Section("Accent Color Theme") {
                VStack(alignment: .leading, spacing: 12) {
                    PreferencesSettingRow(
                        icon: "paintpalette.fill",
                        title: "Accent Color Preset",
                        description: "Choose an accent color theme loaded from Assets.xcassets"
                    ) {
                        EmptyView()
                    }

                    AccentColorPicker(accentManager: accentManager)
                        .padding(.top, 4)
                }
                .padding(.vertical, 4)
            }

            // Section 2: Live Component Preview
            Section("Live UI Preview") {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Components using exported cuAccentColor()")
                        .font(.caption)
                        .foregroundColor(.secondaryContent)

                    HStack(spacing: 16) {
                        // Sample active toolbar button
                        HStack(spacing: 6) {
                            Image(systemName: "video.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(cuAccentColor())
                            Text("Active Tool")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(cuAccentColor())
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(cuAccentColor().opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(cuAccentColor().opacity(0.4), lineWidth: 1)
                        )

                        // Sample Pill Toggle
                        HStack(spacing: 8) {
                            Circle()
                                .fill(cuAccentColor())
                                .frame(width: 8, height: 8)
                            Text("Preset: \(accentManager.activePreset.displayName)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.content)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.content.opacity(0.06))
                        .clipShape(Capsule())

                        Spacer()
                    }
                }
                .padding(.vertical, 4)
            }

            // Section 3: Menu Bar Utility Preferences
            Section("Menu Bar Utility Options") {
                PreferencesSettingRow(
                    icon: "menubar.rectangle",
                    title: "Menu Bar Icon",
                    description: "Keep cu accessible in the macOS status menu bar"
                ) {
                    Toggle("", isOn: $showMenuBarIcon)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .tint(cuAccentColor())
                }
            }
        }
        .formStyle(.grouped)
    }
}

#Preview {
    AppearanceSettingsView()
        .frame(width: 600, height: 450)
}
