import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Design tokens from the spec: warm paper by day, warm night (OLED) by night.
/// Coral carries anticipation and gold belongs to milestones; both step up one shade in dark mode.
public enum Palette {
    public static let paper = Color(light: 0xF6F4EF, dark: 0x121116)
    public static let ink = Color(light: 0x16151A, dark: 0xF3F0E8)
    public static let inkSoft = Color(light: 0x3E3B44, dark: 0xC9C5BC)
    public static let card = Color(light: 0xFFFFFF, dark: 0x1C1B22)
    public static let muted = Color(light: 0x8A8676, dark: 0x9A958A)
    public static let line = Color(light: 0xE9E4DA, dark: 0x2E2C35)
    public static let segmentTrack = Color(light: 0xECE9E1, dark: 0x23222A)
    public static let placeholder = Color(light: 0xC4BFB2, dark: 0x5A5750)
    public static let grabber = Color(light: 0xD8D3C7, dark: 0x3A3840)

    public static let coral = Color(light: 0xE8604C, dark: 0xF07864)
    public static let coralDeep = Color(hex: 0xC74534)
    public static let gold = Color(light: 0xB99358, dark: 0xD4B57C)
    /// Gold for text on paper; the swatch gold is too light to read at body sizes.
    public static let goldText = Color(light: 0x8C6A33, dark: 0xD4B57C)
    public static let night = Color(hex: 0x0E0D12)

    /// Resolves an event accent. The ink swatch follows the colour scheme so it never vanishes in dark mode.
    public static func accent(hex: String) -> Color {
        hex.uppercased() == AccentOption.ink.hex ? ink : Color(hexString: hex)
    }

    /// Number colour rule: coral within a week, ink further out, gold for count-ups.
    public static func heat(for phase: CountdownPhase) -> Color {
        switch phase {
        case .upcoming(let days): days <= CountdownPhase.hotDays ? coral : ink
        case .today: coral
        case .passed: muted
        case .counting: goldText
        }
    }
}

/// The per-event colour dots offered in the editor.
public struct AccentOption: Identifiable, Hashable, Sendable {
    public let hex: String
    public let name: String

    public var id: String { hex }
    public var color: Color { Palette.accent(hex: hex) }

    public static let coral = AccentOption(hex: "E8604C", name: "Coral")
    public static let gold = AccentOption(hex: "B99358", name: "Gold")
    public static let slate = AccentOption(hex: "5B7B9A", name: "Slate")
    public static let sage = AccentOption(hex: "6E8B6E", name: "Sage")
    public static let lilac = AccentOption(hex: "8A6FA8", name: "Lilac")
    public static let ink = AccentOption(hex: "16151A", name: "Ink")

    public static let all: [AccentOption] = [coral, gold, slate, sage, lilac, ink]
}

public extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// Parses "E8604C" or "#E8604C"; falls back to coral.
    init(hexString: String) {
        let cleaned = hexString.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
        self.init(hex: UInt32(cleaned, radix: 16) ?? 0xE8604C)
    }

    init(light: UInt32, dark: UInt32) {
        #if canImport(UIKit)
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
        #elseif canImport(AppKit)
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return NSColor(Color(hex: isDark ? dark : light))
        })
        #else
        self.init(hex: light)
        #endif
    }
}
