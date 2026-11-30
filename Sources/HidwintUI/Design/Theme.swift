import SwiftUI

/// Brand colours and spacing shared by every Hidwint screen.
enum Theme {
    static let brandStart = Color(red: 0x5B / 255, green: 0x5B / 255, blue: 0xF6 / 255)
    static let brandEnd = Color(red: 0x13 / 255, green: 0xB8 / 255, blue: 0xA6 / 255)
    static let brandGradient = LinearGradient(
        colors: [brandStart, brandEnd], startPoint: .topLeading, endPoint: .bottomTrailing)

    static let panelWidth: CGFloat = 312
    static let cornerRadius: CGFloat = 12
    static let spacing: CGFloat = 12

    /// Background of grouped cards on top of the popover material.
    static let cardBackground = Color.primary.opacity(0.06)
}
