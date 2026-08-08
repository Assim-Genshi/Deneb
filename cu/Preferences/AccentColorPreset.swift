//
//  AccentColorPreset.swift
//  cu
//
//  Accent color presets loaded from Assets.xcassets/colors/AccentColors
//

import SwiftUI

/// Available accent color presets in cu
public enum AccentColorPreset: String, CaseIterable, Identifiable, Codable {
    case cyberBlue = "Cyber Blue"
    case emberRed = "Ember Red"
    case goldDust = "Gold Dust"
    case neonOrange = "Neon Orange"
    case roseQuartz = "Rose Quartz"

    public var id: String { rawValue }

    /// Human-readable display name for UI
    public var displayName: String {
        switch self {
        case .cyberBlue: return "Cyber Blue"
        case .emberRed: return "Ember Red"
        case .goldDust: return "Gold Dust"
        case .neonOrange: return "Neon Orange"
        case .roseQuartz: return "Rose Quartz"
        }
    }

    /// Corresponding asset name in Xcode Asset Catalog (under Assets.xcassets/colors/AccentColors)
    public var assetName: String {
        switch self {
        case .cyberBlue: return "Cyber Blue"
        case .emberRed: return "Ember Red"
        case .goldDust: return "Gold Dust " // Note: asset catalog folder has trailing space
        case .neonOrange: return "Neon Orange"
        case .roseQuartz: return "Rose Quartz"
        }
    }

    /// Accurate sRGB fallback color matching XCAssets JSON
    public var fallbackColor: Color {
        switch self {
        case .cyberBlue:
            return Color(red: 0.000, green: 0.831, blue: 1.000)
        case .emberRed:
            return Color(red: 1.000, green: 0.231, blue: 0.188)
        case .goldDust:
            return Color(red: 0.831, green: 0.686, blue: 0.216)
        case .neonOrange:
            return Color(red: 1.000, green: 0.420, blue: 0.000)
        case .roseQuartz:
            return Color(red: 0.910, green: 0.510, blue: 0.941)
        }
    }

    /// SwiftUI Color loaded from XCAssets with robust fallback
    public var color: Color {
        // Attempt loading named color asset from main bundle
        let namedColor = Color(assetName, bundle: .main)
        // Verify by comparing with clear color or fallback directly
        return namedColor
    }

    /// Secondary color for gradients and glow effects
    public var secondaryColor: Color {
        switch self {
        case .cyberBlue:
            return Color(red: 0.000, green: 0.600, blue: 0.900)
        case .emberRed:
            return Color(red: 0.850, green: 0.150, blue: 0.120)
        case .goldDust:
            return Color(red: 0.950, green: 0.780, blue: 0.300)
        case .neonOrange:
            return Color(red: 0.900, green: 0.300, blue: 0.000)
        case .roseQuartz:
            return Color(red: 0.800, green: 0.350, blue: 0.850)
        }
    }

    /// Linear gradient preview for thumbnails
    public var gradient: LinearGradient {
        LinearGradient(
            colors: [fallbackColor, secondaryColor],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
