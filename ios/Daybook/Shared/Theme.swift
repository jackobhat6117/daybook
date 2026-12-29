import SwiftUI
import UIKit

/// The chat's own colours, so the native parts and the web page read as one screen in light and dark.
enum Theme {
    static let surfaceColor = dynamic(light: 0xFFFFFF, dark: 0x17181D)
    static let surface = Color(uiColor: surfaceColor)
    static let ground = Color(uiColor: dynamic(light: 0xF6F7F9, dark: 0x0E0F13))
    static let muted = Color(uiColor: dynamic(light: 0x5E636D, dark: 0x9AA0AA))
    static let accent = Color(uiColor: dynamic(light: 0x046B92, dark: 0x0AB9F7))

    private static func dynamic(light: Int, dark: Int) -> UIColor {
        UIColor { $0.userInterfaceStyle == .dark ? color(dark) : color(light) }
    }

    private static func color(_ hex: Int) -> UIColor {
        UIColor(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

extension DynamicTypeSize {
    /// The chat page sets its text in pixels, so the page is scaled to follow the phone's text size.
    /// It stops at 1.6 because the page needs about 250 points of width.
    var chatScale: Double {
        switch self {
        case .xSmall, .small, .medium, .large: 1
        case .xLarge: 1.1
        case .xxLarge: 1.2
        case .xxxLarge: 1.35
        default: 1.6
        }
    }
}
