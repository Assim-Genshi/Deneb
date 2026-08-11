//
//  PreferencesView.swift
//  cu
//
//  Root preferences window with tabbed interface
//

import SwiftUI

public enum PreferencesTab: String, CaseIterable, Identifiable {
    case recording = "Recording"
    case appearance = "Appearance"
    case general = "General"
    case about = "About"

    public var id: String { rawValue }
}

public struct PreferencesView: View {
    @ObservedObject var accentManager = AccentColorManager.shared
    @ObservedObject var themeManager = ThemeManager.shared
    @State private var selectedTab: PreferencesTab = .recording

    public init() {}

    public var body: some View {
        TabView(selection: $selectedTab) {
            RecordingSettingsView()
                .tabItem {
                    Label("Recording", systemImage: "record.circle")
                }
                .tag(PreferencesTab.recording)

            AppearanceSettingsView()
                .tabItem {
                    Label("Appearance", systemImage: "paintpalette.fill")
                }
                .tag(PreferencesTab.appearance)

            GeneralSettingsView()
                .tabItem {
                    Label("General", systemImage: "gearshape.fill")
                }
                .tag(PreferencesTab.general)

            AboutSettingsView()
                .tabItem {
                    Label("About", systemImage: "info.circle.fill")
                }
                .tag(PreferencesTab.about)
        }
        .frame(width: 660, height: 460)
        .tint(cuAccentColor())
        .preferredColorScheme(themeManager.systemAppearance)
    }
}

// MARK: - Recording Settings Tab

struct RecordingSettingsView: View {
    @AppStorage("cuShowCursor") private var showCursor = true
    @AppStorage("cuHighlightClicks") private var highlightClicks = false
    @AppStorage("cuShowKeystrokes") private var showKeystrokes = false
    @AppStorage("cuDimNonSelectedArea") private var dimNonSelectedArea = true

    var body: some View {
        Form {
            Section("Overlays & Cursor Effects") {
                PreferencesSettingRow(
                    icon: "cursorarrow.motionlines",
                    title: "Show Mouse Cursor",
                    description: "Include mouse pointer movement in recorded videos"
                ) {
                    Toggle("", isOn: $showCursor)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .tint(cuAccentColor())
                }

                PreferencesSettingRow(
                    icon: "hand.tap.fill",
                    title: "Highlight Mouse Clicks",
                    description: "Show animated visual click ripples when clicking"
                ) {
                    Toggle("", isOn: $highlightClicks)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .tint(cuAccentColor())
                }

                PreferencesSettingRow(
                    icon: "keyboard.fill",
                    title: "Show Keystrokes",
                    description: "Display shortcut key badges on screen when pressed"
                ) {
                    Toggle("", isOn: $showKeystrokes)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .tint(cuAccentColor())
                }

                PreferencesSettingRow(
                    icon: "square.dashed.inset.filled",
                    title: "Dim Unselected Area",
                    description: "Darken screen area outside the active recording selection"
                ) {
                    Toggle("", isOn: $dimNonSelectedArea)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .tint(cuAccentColor())
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Subviews (General & About)

struct GeneralSettingsView: View {
    @AppStorage("cuLaunchAtLogin") private var launchAtLogin = false
    @AppStorage("cuPlaySoundEffects") private var playSoundEffects = true

    var body: some View {
        Form {
            Section("System & Startup") {
                PreferencesSettingRow(
                    icon: "power.circle",
                    title: "Launch at Login",
                    description: "Automatically start cu when you log in to macOS"
                ) {
                    Toggle("", isOn: $launchAtLogin)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .tint(cuAccentColor())
                }

                PreferencesSettingRow(
                    icon: "speaker.wave.2.fill",
                    title: "Sound Effects",
                    description: "Play audio feedback when starting or stopping recording"
                ) {
                    Toggle("", isOn: $playSoundEffects)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .tint(cuAccentColor())
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct AboutSettingsView: View {
    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            ZStack {
                Circle()
                    .fill(cuAccentColor().opacity(0.15))
                    .frame(width: 80, height: 80)

                Image(systemName: "record.circle.fill")
                    .font(.system(size: 42, weight: .bold))
                    .foregroundColor(cuAccentColor())
            }

            VStack(spacing: 4) {
                Text("cu")
                    .font(.system(size: 22, weight: .bold))
                Text("Version 1.0.0 (Build 1)")
                    .font(.caption)
                    .foregroundColor(.secondaryContent)
            }

            Text("Minimalist High-Performance Recording Toolbar & Screen Studio Alternative for macOS.")
                .font(.system(size: 12))
                .foregroundColor(Color.secondaryContent)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    PreferencesView()
}
