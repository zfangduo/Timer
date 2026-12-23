import CoreKit
import SwiftUI

/// Full-width call to action. `.accent` is the coral CTA, `.ink` the dark detail action,
/// `.surface` a card-coloured secondary and `.quiet` a text-only cancel.
struct PrimaryButtonStyle: ButtonStyle {
    enum Variant {
        case accent
        case ink
        case surface
        case quiet
    }

    var variant: Variant = .accent

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: variant == .quiet ? .medium : .semibold))
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background { background }
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
            .contentShape(.rect)
    }

    private var foreground: Color {
        switch variant {
        case .accent: .white
        case .ink: Palette.card
        case .surface: Palette.inkSoft
        case .quiet: Palette.muted
        }
    }

    @ViewBuilder private var background: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        switch variant {
        case .accent:
            shape.fill(Palette.coral).shadow(color: Palette.coral.opacity(0.3), radius: 8, y: 6)
        case .ink:
            shape.fill(Palette.ink)
        case .surface:
            shape.fill(Palette.card).shadow(color: Palette.ink.opacity(0.06), radius: 2, y: 1)
        case .quiet:
            Color.clear
        }
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static func primary(_ variant: PrimaryButtonStyle.Variant = .accent) -> PrimaryButtonStyle {
        PrimaryButtonStyle(variant: variant)
    }
}
