//
//  NSWindow+TrafficLights.swift
//  cu
//
//  Reusable NSWindow extension for traffic light button positioning
//

import AppKit

public struct TrafficLightConfiguration {
  public var toolbarGap: CGFloat = 4
  public var toolbarTopPadding: CGFloat = 0
  public var toolbarItemHeight: CGFloat = 28
  public var horizontalOffset: CGFloat = 12
  public var buttonSpacing: CGFloat = 8

  public static let `default` = TrafficLightConfiguration()
}

public extension NSWindow {
  func layoutTrafficLights(config: TrafficLightConfiguration = .default) {
    guard let closeButton = standardWindowButton(.closeButton),
          let miniaturizeButton = standardWindowButton(.miniaturizeButton),
          let zoomButton = standardWindowButton(.zoomButton) else {
      return
    }

    let trafficLightHeight = closeButton.frame.height
    let yPosition = config.toolbarTopPadding - config.toolbarGap +
      (config.toolbarItemHeight - trafficLightHeight) / 2

    closeButton.frame.origin.y = yPosition
    miniaturizeButton.frame.origin.y = yPosition
    zoomButton.frame.origin.y = yPosition

    closeButton.frame.origin.x = config.horizontalOffset
    miniaturizeButton.frame.origin.x = closeButton.frame.maxX + config.buttonSpacing
    zoomButton.frame.origin.x = miniaturizeButton.frame.maxX + config.buttonSpacing
  }
}
