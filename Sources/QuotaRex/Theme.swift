import AppKit
import SwiftUI

enum Theme {
    static let bg = Color(hex: 0x0B0C0E)
    static let panel = Color(hex: 0x111215)
    static let elevated = Color(hex: 0x17191D)
    static let capsuleTop = Color(hex: 0x1B1D23)
    static let capsuleBottom = Color(hex: 0x111318)
    static let capsuleLowTop = Color(hex: 0x3A2019)
    static let capsuleLowBottom = Color(hex: 0x1C1210)

    static let line = Color.white.opacity(0.08)
    static let lineHi = Color.white.opacity(0.18)
    static let track = Color.white.opacity(0.08)

    static let fg = Color(hex: 0xECEEF2)
    static let fg2 = Color(hex: 0x8A8F9B)
    static let fg3 = Color(hex: 0x4F545F)

    static let low = Color(hex: 0xE8633A)
    static let ok = Color(hex: 0xD6DAE2)

    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let postScriptName: String
        switch weight {
        case .semibold: postScriptName = "PaperMono-SemiBold"
        case .bold, .heavy, .black: postScriptName = "PaperMono-Bold"
        case .medium: postScriptName = "PaperMono-Medium"
        case .light, .thin, .ultraLight: postScriptName = "PaperMono-Light"
        default: postScriptName = "PaperMono-Regular"
        }

        if NSFont(name: postScriptName, size: size) != nil {
            return .custom(postScriptName, size: size).monospacedDigit()
        }
        return .system(size: size, weight: weight, design: .monospaced).monospacedDigit()
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
