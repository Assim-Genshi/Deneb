//
//  ToolbarMicToggleButton.swift
//  cu
//
//  Microphone input toggle & device selector menu
//

import AVFoundation
import SwiftUI

struct ToolbarMicToggleButton: View {
  @ObservedObject var state: RecordingToolbarState
  @State private var isHovered = false
  @State private var availableDevices: [RecordingMicrophoneDevice] = []

  private var systemName: String {
    state.captureMicrophone ? "mic.fill" : "mic.slash.fill"
  }

  var body: some View {
    Button {
      state.captureMicrophone.toggle()
    } label: {
      ToolbarIconButtonLabel(
        systemName: systemName,
        isHovered: isHovered,
        isActive: state.captureMicrophone
      )
    }
    .buttonStyle(ToolbarScaleButtonStyle())
    .onHover { isHovered = $0 }
    .contextMenu {
      micDeviceMenuContent
    }
    .help(state.captureMicrophone ? "Microphone: On (Right-click to select device)" : "Microphone: Off")
    .accessibilityLabel("Microphone Toggle")
    .onAppear {
      loadMicrophones()
    }
  }

  @ViewBuilder
  private var micDeviceMenuContent: some View {
    Button {
      state.captureMicrophone = false
    } label: {
      if !state.captureMicrophone {
        Label("Off", systemImage: "checkmark")
      } else {
        Text("Off")
      }
    }

    Divider()

    if availableDevices.isEmpty {
      Button("Built-in Microphone") {
        state.captureMicrophone = true
        state.microphoneDeviceID = "default"
      }
    } else {
      ForEach(availableDevices) { device in
        Button {
          state.microphoneDeviceID = device.id
          state.captureMicrophone = true
        } label: {
          if state.captureMicrophone && state.microphoneDeviceID == device.id {
            Label(device.displayName, systemImage: "checkmark")
          } else {
            Text(device.displayName)
          }
        }
      }
    }
  }

  private func loadMicrophones() {
    let deviceTypes: [AVCaptureDevice.DeviceType]
    if #available(macOS 14.0, *) {
      deviceTypes = [.microphone, .external]
    } else {
      deviceTypes = [.builtInMicrophone, .externalUnknown]
    }
    let session = AVCaptureDevice.DiscoverySession(
      deviceTypes: deviceTypes,
      mediaType: .audio,
      position: .unspecified
    )
    let devices = session.devices.map {
      RecordingMicrophoneDevice(id: $0.uniqueID, displayName: $0.localizedName)
    }
    self.availableDevices = devices
    if devices.first != nil && state.microphoneDeviceID.isEmpty {
      state.microphoneDeviceID = devices.first!.id
    }
  }
}
