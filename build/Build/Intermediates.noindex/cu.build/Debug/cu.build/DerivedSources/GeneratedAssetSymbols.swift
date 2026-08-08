import Foundation
#if canImport(AppKit)
import AppKit
#endif
#if canImport(UIKit)
import UIKit
#endif
#if canImport(SwiftUI)
import SwiftUI
#endif
#if canImport(DeveloperToolsSupport)
import DeveloperToolsSupport
#endif

#if SWIFT_PACKAGE
private let resourceBundle = Foundation.Bundle.module
#else
private class ResourceBundleClass {}
private let resourceBundle = Foundation.Bundle(for: ResourceBundleClass.self)
#endif

// MARK: - Color Symbols -

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
extension DeveloperToolsSupport.ColorResource {

    /// The "Cyber Blue" asset catalog color resource.
    static let cyberBlue = DeveloperToolsSupport.ColorResource(name: "Cyber Blue", bundle: resourceBundle)

    /// The "Ember Red" asset catalog color resource.
    static let emberRed = DeveloperToolsSupport.ColorResource(name: "Ember Red", bundle: resourceBundle)

    /// The "Gold Dust " asset catalog color resource.
    static let goldDust = DeveloperToolsSupport.ColorResource(name: "Gold Dust ", bundle: resourceBundle)

    /// The "Neon Orange" asset catalog color resource.
    static let neonOrange = DeveloperToolsSupport.ColorResource(name: "Neon Orange", bundle: resourceBundle)

    /// The "Rose Quartz" asset catalog color resource.
    static let roseQuartz = DeveloperToolsSupport.ColorResource(name: "Rose Quartz", bundle: resourceBundle)

}

// MARK: - Image Symbols -

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
extension DeveloperToolsSupport.ImageResource {

}

// MARK: - Color Symbol Extensions -

#if canImport(AppKit)
@available(macOS 14.0, *)
@available(macCatalyst, unavailable)
extension AppKit.NSColor {

    /// The "Cyber Blue" asset catalog color.
    static var cyberBlue: AppKit.NSColor {
#if !targetEnvironment(macCatalyst)
        .init(resource: .cyberBlue)
#else
        .init()
#endif
    }

    /// The "Ember Red" asset catalog color.
    static var emberRed: AppKit.NSColor {
#if !targetEnvironment(macCatalyst)
        .init(resource: .emberRed)
#else
        .init()
#endif
    }

    /// The "Gold Dust " asset catalog color.
    static var goldDust: AppKit.NSColor {
#if !targetEnvironment(macCatalyst)
        .init(resource: .goldDust)
#else
        .init()
#endif
    }

    /// The "Neon Orange" asset catalog color.
    static var neonOrange: AppKit.NSColor {
#if !targetEnvironment(macCatalyst)
        .init(resource: .neonOrange)
#else
        .init()
#endif
    }

    /// The "Rose Quartz" asset catalog color.
    static var roseQuartz: AppKit.NSColor {
#if !targetEnvironment(macCatalyst)
        .init(resource: .roseQuartz)
#else
        .init()
#endif
    }

}
#endif

#if canImport(UIKit)
@available(iOS 17.0, tvOS 17.0, *)
@available(watchOS, unavailable)
extension UIKit.UIColor {

    /// The "Cyber Blue" asset catalog color.
    static var cyberBlue: UIKit.UIColor {
#if !os(watchOS)
        .init(resource: .cyberBlue)
#else
        .init()
#endif
    }

    /// The "Ember Red" asset catalog color.
    static var emberRed: UIKit.UIColor {
#if !os(watchOS)
        .init(resource: .emberRed)
#else
        .init()
#endif
    }

    /// The "Gold Dust " asset catalog color.
    static var goldDust: UIKit.UIColor {
#if !os(watchOS)
        .init(resource: .goldDust)
#else
        .init()
#endif
    }

    /// The "Neon Orange" asset catalog color.
    static var neonOrange: UIKit.UIColor {
#if !os(watchOS)
        .init(resource: .neonOrange)
#else
        .init()
#endif
    }

    /// The "Rose Quartz" asset catalog color.
    static var roseQuartz: UIKit.UIColor {
#if !os(watchOS)
        .init(resource: .roseQuartz)
#else
        .init()
#endif
    }

}
#endif

#if canImport(SwiftUI)
@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
extension SwiftUI.Color {

    /// The "Cyber Blue" asset catalog color.
    static var cyberBlue: SwiftUI.Color { .init(.cyberBlue) }

    /// The "Ember Red" asset catalog color.
    static var emberRed: SwiftUI.Color { .init(.emberRed) }

    /// The "Gold Dust " asset catalog color.
    static var goldDust: SwiftUI.Color { .init(.goldDust) }

    /// The "Neon Orange" asset catalog color.
    static var neonOrange: SwiftUI.Color { .init(.neonOrange) }

    /// The "Rose Quartz" asset catalog color.
    static var roseQuartz: SwiftUI.Color { .init(.roseQuartz) }

}

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
extension SwiftUI.ShapeStyle where Self == SwiftUI.Color {

    /// The "Cyber Blue" asset catalog color.
    static var cyberBlue: SwiftUI.Color { .init(.cyberBlue) }

    /// The "Ember Red" asset catalog color.
    static var emberRed: SwiftUI.Color { .init(.emberRed) }

    /// The "Gold Dust " asset catalog color.
    static var goldDust: SwiftUI.Color { .init(.goldDust) }

    /// The "Neon Orange" asset catalog color.
    static var neonOrange: SwiftUI.Color { .init(.neonOrange) }

    /// The "Rose Quartz" asset catalog color.
    static var roseQuartz: SwiftUI.Color { .init(.roseQuartz) }

}
#endif

// MARK: - Image Symbol Extensions -

#if canImport(AppKit)
@available(macOS 14.0, *)
@available(macCatalyst, unavailable)
extension AppKit.NSImage {

}
#endif

#if canImport(UIKit)
@available(iOS 17.0, tvOS 17.0, *)
@available(watchOS, unavailable)
extension UIKit.UIImage {

}
#endif

// MARK: - Thinnable Asset Support -

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
@available(watchOS, unavailable)
extension DeveloperToolsSupport.ColorResource {

    private init?(thinnableName: Swift.String, bundle: Foundation.Bundle) {
#if canImport(AppKit) && os(macOS)
        if AppKit.NSColor(named: NSColor.Name(thinnableName), bundle: bundle) != nil {
            self.init(name: thinnableName, bundle: bundle)
        } else {
            return nil
        }
#elseif canImport(UIKit) && !os(watchOS)
        if UIKit.UIColor(named: thinnableName, in: bundle, compatibleWith: nil) != nil {
            self.init(name: thinnableName, bundle: bundle)
        } else {
            return nil
        }
#else
        return nil
#endif
    }

}

#if canImport(AppKit)
@available(macOS 14.0, *)
@available(macCatalyst, unavailable)
extension AppKit.NSColor {

    private convenience init?(thinnableResource: DeveloperToolsSupport.ColorResource?) {
#if !targetEnvironment(macCatalyst)
        if let resource = thinnableResource {
            self.init(resource: resource)
        } else {
            return nil
        }
#else
        return nil
#endif
    }

}
#endif

#if canImport(UIKit)
@available(iOS 17.0, tvOS 17.0, *)
@available(watchOS, unavailable)
extension UIKit.UIColor {

    private convenience init?(thinnableResource: DeveloperToolsSupport.ColorResource?) {
#if !os(watchOS)
        if let resource = thinnableResource {
            self.init(resource: resource)
        } else {
            return nil
        }
#else
        return nil
#endif
    }

}
#endif

#if canImport(SwiftUI)
@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
extension SwiftUI.Color {

    private init?(thinnableResource: DeveloperToolsSupport.ColorResource?) {
        if let resource = thinnableResource {
            self.init(resource)
        } else {
            return nil
        }
    }

}

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
extension SwiftUI.ShapeStyle where Self == SwiftUI.Color {

    private init?(thinnableResource: DeveloperToolsSupport.ColorResource?) {
        if let resource = thinnableResource {
            self.init(resource)
        } else {
            return nil
        }
    }

}
#endif

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
@available(watchOS, unavailable)
extension DeveloperToolsSupport.ImageResource {

    private init?(thinnableName: Swift.String, bundle: Foundation.Bundle) {
#if canImport(AppKit) && os(macOS)
        if bundle.image(forResource: NSImage.Name(thinnableName)) != nil {
            self.init(name: thinnableName, bundle: bundle)
        } else {
            return nil
        }
#elseif canImport(UIKit) && !os(watchOS)
        if UIKit.UIImage(named: thinnableName, in: bundle, compatibleWith: nil) != nil {
            self.init(name: thinnableName, bundle: bundle)
        } else {
            return nil
        }
#else
        return nil
#endif
    }

}

#if canImport(UIKit)
@available(iOS 17.0, tvOS 17.0, *)
@available(watchOS, unavailable)
extension UIKit.UIImage {

    private convenience init?(thinnableResource: DeveloperToolsSupport.ImageResource?) {
#if !os(watchOS)
        if let resource = thinnableResource {
            self.init(resource: resource)
        } else {
            return nil
        }
#else
        return nil
#endif
    }

}
#endif

