//
//  VideoEditorManager.swift
//  cu
//
//  Singleton manager for video editor windows
//

import AppKit
import Foundation
import UniformTypeIdentifiers

@MainActor
public final class VideoEditorManager {
  public static let shared = VideoEditorManager()

  private var urlWindowControllers: [URL: VideoEditorWindowController] = [:]
  private var emptyWindowController: VideoEditorWindowController?
  private var urlObservers: [URL: NSObjectProtocol] = [:]

  private init() {}

  public var hasOpenWindows: Bool {
    !urlWindowControllers.isEmpty || emptyWindowController != nil
  }

  private func becomeRegularApp() {
    if NSApp.activationPolicy() != .regular {
      NSApp.setActivationPolicy(.regular)
    }
  }

  private func becomeAccessoryAppIfNeeded() {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      guard !self.hasOpenWindows else { return }
      NSApp.setActivationPolicy(.accessory)
    }
  }

  public func openEditor(for url: URL, mouseSamples: [RecordedMouseSample] = []) {
    guard isVideoFile(url) else { return }

    if let existing = urlWindowControllers[url] {
      existing.showWindow()
      return
    }

    becomeRegularApp()

    let controller = VideoEditorWindowController(url: url, mouseSamples: mouseSamples)
    urlWindowControllers[url] = controller

    if let window = controller.window {
      let observer = NotificationCenter.default.addObserver(
        forName: NSWindow.willCloseNotification,
        object: window,
        queue: .main
      ) { [weak self] _ in
        MainActor.assumeIsolated {
          self?.cleanupURLWindow(for: url)
          self?.becomeAccessoryAppIfNeeded()
        }
      }
      urlObservers[url] = observer
    }

    controller.showWindow()
  }

  public func openEmptyEditor() {
    if let existing = emptyWindowController {
      existing.showWindow()
      return
    }

    becomeRegularApp()

    let controller = VideoEditorWindowController()
    controller.onVideoLoaded = { [weak self] url in
      self?.handleVideoLoaded(url: url, from: controller)
    }
    emptyWindowController = controller

    if let window = controller.window {
      NotificationCenter.default.addObserver(
        forName: NSWindow.willCloseNotification,
        object: window,
        queue: .main
      ) { [weak self] _ in
        MainActor.assumeIsolated {
          self?.emptyWindowController = nil
          self?.becomeAccessoryAppIfNeeded()
        }
      }
    }

    controller.showWindow()
  }

  private func isVideoFile(_ url: URL) -> Bool {
    guard let type = try? url.resourceValues(forKeys: [.contentTypeKey]).contentType else {
      return url.pathExtension.lowercased() == "gif"
    }
    return type.conforms(to: .movie) || type.conforms(to: .video) || type.conforms(to: .gif)
  }

  private func handleVideoLoaded(url: URL, from controller: VideoEditorWindowController) {
    emptyWindowController = nil
    controller.window?.close()
    openEditor(for: url)
  }

  private func cleanupURLWindow(for url: URL) {
    if let observer = urlObservers[url] {
      NotificationCenter.default.removeObserver(observer)
      urlObservers.removeValue(forKey: url)
    }
    urlWindowControllers.removeValue(forKey: url)
  }

  public func closeAll() {
    for (_, observer) in urlObservers {
      NotificationCenter.default.removeObserver(observer)
    }
    urlObservers.removeAll()

    for controller in urlWindowControllers.values {
      controller.window?.close()
    }
    urlWindowControllers.removeAll()

    emptyWindowController?.window?.close()
    emptyWindowController = nil

    becomeAccessoryAppIfNeeded()
  }
}
