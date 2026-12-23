import CoreKit
import SwiftUI

/// Light: white card with a y2 / blur 6 / 6% ink shadow. Dark: a lifted card with a 0.5pt inner
/// hairline and no shadow, since shadows disappear on OLED black.
struct CardSurface: ViewModifier {
    var radius: CGFloat = Theme.Radius.card

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let isDark = colorScheme == .dark
        content
            .background(Palette.card, in: .rect(cornerRadius: radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(isDark ? Color.white.opacity(0.07) : Palette.line.opacity(0.7), lineWidth: 0.5)
            }
            .shadow(color: isDark ? .clear : Palette.ink.opacity(0.06), radius: 3, y: 2)
    }
}

extension View {
    func cardSurface(radius: CGFloat = Theme.Radius.card) -> some View {
        modifier(CardSurface(radius: radius))
    }

    /// Spaced uppercase label used for section and field captions.
    func capsLabelStyle(_ color: Color = Palette.muted, tracking: CGFloat = 1.2) -> some View {
        font(.capsLabel)
            .tracking(tracking)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }
}
