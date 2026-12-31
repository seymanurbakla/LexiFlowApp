import SwiftUI

/// The app's colors in one place: night blue for actions, peach for small highlights.
/// Green and red stay reserved for right and wrong answers.
enum Theme {
    static let primary = dynamic(light: 0x27408B, dark: 0x5876DB)
    static let primarySoft = dynamic(light: 0xDCE4F8, dark: 0x222E54)
    /// Icons and text on `primarySoft`.
    static let onPrimarySoft = dynamic(light: 0x27408B, dark: 0xB4C5F8)
    static let highlight = dynamic(light: 0xF58A5B, dark: 0xF58A5B)
    /// Icons and text on `highlight`.
    static let onHighlight = dynamic(light: 0x2A1208, dark: 0x2A1208)
    /// Highlight dark enough to read as text on a card.
    static let highlightText = dynamic(light: 0xB0451A, dark: 0xF58A5B)
    static let neutralBar = dynamic(light: 0xA3AFCB, dark: 0x66718F)
    static let background = dynamic(light: 0xF2F5FC, dark: 0x0C101C)
    static let card = dynamic(light: 0xFFFFFF, dark: 0x191F31)
    
    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? uiColor(dark) : uiColor(light) })
    }
    
    private static func uiColor(_ hex: UInt32) -> UIColor {
        UIColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension View {
    /// Tinted page color behind lists, forms and plain screens.
    func themedBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
    }
}

/// Colored number beside a set, so rows are easy to tell apart.
struct SetTile: View {
    let number: Int
    
    var body: some View {
        let isHighlighted = number % 2 == 0
        Text("\(number)")
            .font(.headline)
            .foregroundColor(isHighlighted ? Theme.onHighlight : Theme.onPrimarySoft)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .frame(width: 40, height: 40)
            .background(isHighlighted ? Theme.highlight : Theme.primarySoft)
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .accessibilityHidden(true)
    }
}
