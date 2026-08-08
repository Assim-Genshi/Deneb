//
//  VideoEditorMainView.swift
//  cu
//
//  Complete Video Editor UI matching Screen Studio layout & workflow
//

import AVKit
import SwiftUI

struct VideoEditorMainView: View {
  @ObservedObject var state: VideoEditorState
  @ObservedObject var accentManager = AccentColorManager.shared
  @ObservedObject var themeManager = ThemeManager.shared

  var body: some View {
    VStack(spacing: 0) {
      // MARK: - Top Navigation Bar
      HStack {
        HStack(spacing: 8) {
          Image(systemName: "film")
            .foregroundColor(accentManager.currentColor)
          Text(state.videoURL?.lastPathComponent ?? "Untitled Recording")
            .font(.system(size: 13, weight: .bold))
        }

        Spacer()

        // Play / Pause Button
        Button {
          state.togglePlayPause()
        } label: {
          Image(systemName: state.isPlaying ? "pause.fill" : "play.fill")
            .font(.system(size: 14, weight: .bold))
            .foregroundColor(.white)
            .frame(width: 32, height: 32)
            .background(accentManager.currentColor)
            .clipShape(Circle())
        }
        .buttonStyle(.plain)

        // Add Zoom Segment Button
        Button {
          state.addZoomSegment(at: state.currentTime)
        } label: {
          HStack(spacing: 4) {
            Image(systemName: "plus.magnifyingglass")
            Text("Add Zoom")
          }
          .font(.system(size: 12, weight: .semibold))
          .padding(.horizontal, 10)
          .padding(.vertical, 6)
          .background(Color.primary.opacity(0.1))
          .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)

        Spacer()

        // Export Button
        Button {
          exportVideo()
        } label: {
          HStack(spacing: 6) {
            Image(systemName: "square.and.arrow.up")
            Text("Export")
          }
          .font(.system(size: 13, weight: .bold))
          .foregroundColor(.white)
          .padding(.horizontal, 14)
          .padding(.vertical, 7)
          .background(accentManager.currentColor)
          .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 12)
      .background(Color.black.opacity(0.15))

      Divider()

      // MARK: - Center Canvas & Inspector Sidebars
      HStack(spacing: 0) {
        // Left Sidebar: Canvas & Background Controls
        VStack(alignment: .leading, spacing: 16) {
          Text("Canvas & Padding")
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(.secondary)

          VStack(alignment: .leading, spacing: 6) {
            Text("Padding: \(Int(state.exportSettings.padding))px")
              .font(.system(size: 11))
            Slider(value: $state.exportSettings.padding, in: 0...100, step: 4)
              .tint(accentManager.currentColor)
          }

          VStack(alignment: .leading, spacing: 6) {
            Text("Corner Radius: \(Int(state.exportSettings.cornerRadius))px")
              .font(.system(size: 11))
            Slider(value: $state.exportSettings.cornerRadius, in: 0...40, step: 2)
              .tint(accentManager.currentColor)
          }

          VStack(alignment: .leading, spacing: 6) {
            Text("Shadow: \(Int(state.exportSettings.shadowRadius))px")
              .font(.system(size: 11))
            Slider(value: $state.exportSettings.shadowRadius, in: 0...50, step: 2)
              .tint(accentManager.currentColor)
          }

          Spacer()
        }
        .padding(14)
        .frame(width: 200)
        .background(Color.primary.opacity(0.03))

        Divider()

        // Center Video Canvas Preview
        ZStack {
          Color.black.opacity(0.2)
            .ignoresSafeArea()

          if let player = state.player {
            let activeZoom = VideoEditorZoomCalculator.calculateZoomState(
              at: state.currentTime,
              segments: state.zoomSegments
            )

            VideoPlayer(player: player)
              .scaleEffect(activeZoom.zoomLevel)
              .clipShape(RoundedRectangle(cornerRadius: state.exportSettings.cornerRadius, style: .continuous))
              .shadow(
                color: Color.black.opacity(state.exportSettings.shadowOpacity),
                radius: state.exportSettings.shadowRadius
              )
              .padding(state.exportSettings.padding)
              .animation(.easeInOut(duration: 0.1), value: activeZoom.zoomLevel)
          } else {
            VStack(spacing: 8) {
              Image(systemName: "film")
                .font(.system(size: 36))
                .foregroundColor(.secondary)
              Text("No Video Loaded")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.secondary)
            }
          }
        }

        Divider()

        // Right Sidebar: Zoom & Quality Inspector
        VStack(alignment: .leading, spacing: 16) {
          Text("Export Settings")
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(.secondary)

          VStack(alignment: .leading, spacing: 6) {
            Text("Resolution")
              .font(.system(size: 11))
            Picker("", selection: $state.exportSettings.preset) {
              ForEach(ExportPreset.allCases) { preset in
                Text(preset.rawValue).tag(preset)
              }
            }
            .pickerStyle(.menu)
          }

          Divider()

          Text("Zoom Segments (\(state.zoomSegments.count))")
            .font(.system(size: 12, weight: .bold))
            .foregroundColor(.secondary)

          ScrollView {
            VStack(spacing: 8) {
              ForEach(state.zoomSegments) { segment in
                HStack {
                  VStack(alignment: .leading, spacing: 2) {
                    Text("\(String(format: "%.1fx", segment.zoomLevel)) Zoom")
                      .font(.system(size: 11, weight: .bold))
                    Text("At \(String(format: "%.1fs", segment.startTime)) (\(segment.type.rawValue.capitalized))")
                      .font(.system(size: 10))
                      .foregroundColor(.secondary)
                  }

                  Spacer()

                  Button {
                    state.removeZoomSegment(id: segment.id)
                  } label: {
                    Image(systemName: "trash")
                      .font(.system(size: 11))
                      .foregroundColor(.red.opacity(0.8))
                  }
                  .buttonStyle(.plain)
                }
                .padding(8)
                .background(Color.primary.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
              }
            }
          }

          Spacer()
        }
        .padding(14)
        .frame(width: 220)
        .background(Color.primary.opacity(0.03))
      }

      Divider()

      // MARK: - Bottom Timeline Scrubber
      VideoEditorTimelineView(state: state)
        .padding(.vertical, 12)
        .background(Color.black.opacity(0.1))
    }
    .frame(minWidth: 1000, minHeight: 680)
    .preferredColorScheme(themeManager.systemAppearance)
  }

  private func exportVideo() {
    print("Exporting video with resolution \(state.exportSettings.preset.rawValue)...")
  }
}
