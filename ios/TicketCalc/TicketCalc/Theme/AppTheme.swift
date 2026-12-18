import SwiftUI

enum AppTheme {
    static let bg = Color(hex: 0x0F0F10)
    static let surface = Color(hex: 0x18181A)
    static let surfaceElevated = Color(hex: 0x222225)
    static let surfacePill = Color(hex: 0x2A2A2E)
    static let border = Color(hex: 0x2A2A2E)
    static let borderStrong = Color(hex: 0x3A3A40)
    static let text = Color(hex: 0xF5F5F7)
    static let textSecondary = Color(hex: 0xA1A1A8)
    static let textMuted = Color(hex: 0x707078)
    static let accent = Color.white
    static let accentInk = Color(hex: 0x0F0F10)
    static let green = Color(hex: 0x34D399)
    static let greenDim = Color(hex: 0x34D399).opacity(0.14)
    static let greenBorder = Color(hex: 0x34D399).opacity(0.32)
    static let amber = Color(hex: 0xFBBF24)
    static let amberDim = Color(hex: 0xFBBF24).opacity(0.14)
    static let amberBorder = Color(hex: 0xFBBF24).opacity(0.32)
    static let coral = Color(hex: 0xFB7185)

    static let radiusCard: CGFloat = 22
    static let radiusInner: CGFloat = 14
    static let radiusPill: CGFloat = 999
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}
