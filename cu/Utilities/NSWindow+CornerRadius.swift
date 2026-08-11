//
//  NSWindow+CornerRadius.swift
//  cu
//
//  Reusable NSWindow extension for custom corner radius
//

import AppKit

public extension NSWindow {
  static let defaultCornerRadius: CGFloat = 24

  func applyCornerRadius(_ radius: CGFloat = NSWindow.defaultCornerRadius) {
    setValue(radius, forKey: "cornerRadius")

    if let contentView = contentView {
      contentView.wantsLayer = true
      contentView.layer?.cornerRadius = radius
      contentView.layer?.masksToBounds = true
    }

    if let frameView = contentView?.superview {
      frameView.wantsLayer = true
      frameView.layer?.cornerRadius = radius
      frameView.layer?.masksToBounds = true

      for subview in frameView.subviews {
        if let visualEffectView = subview as? NSVisualEffectView {
          visualEffectView.wantsLayer = true
          visualEffectView.layer?.cornerRadius = radius
          visualEffectView.layer?.masksToBounds = true
        }
      }
    }
  }
}
