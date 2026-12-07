import SwiftUI

/// Colours and type taken from the web client in `client/src`: blue page,
/// green header and buttons, white cards, monospaced type.
enum Theme {
    static let background = Color(hex: 0x1C82AD)
    static let brand = Color(hex: 0x03C988)
    static let card = Color.white.opacity(0.95)
    static let disabled = Color(hex: 0xA9A9A9)

    /// SF Mono, the closest system match for the site's Roboto Mono.
    static func mono(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .monospaced, weight: weight)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
