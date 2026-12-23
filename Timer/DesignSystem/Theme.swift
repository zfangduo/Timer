import SwiftUI

/// Layout, type and motion tokens from the design spec.
enum Theme {
    enum Radius {
        static let card: CGFloat = 16
        static let hero: CGFloat = 20
        static let field: CGFloat = 12
        static let tile: CGFloat = 12
    }

    enum Spacing {
        static let screen: CGFloat = 20
        static let cardGap: CGFloat = 12
    }

    enum Motion {
        /// cubic-bezier(.2,.9,.3,1.2) — a gentle overshoot.
        static let standard = Animation.spring(response: 0.38, dampingFraction: 0.72)
        static let number = Animation.spring(duration: 0.5, bounce: 0.35)
        static let press = Animation.spring(duration: 0.3, bounce: 0.5)
    }
}

extension Font {
    /// SF Rounded hero digits.
    static func heroNumber(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static let screenTitle = Font.system(size: 34, weight: .bold)
    static let eventTitle = Font.system(size: 17, weight: .semibold)
    static let supporting = Font.system(size: 13)
    /// 11pt caps label, e.g. "MILESTONE".
    static let capsLabel = Font.system(size: 11, weight: .semibold)
    /// New York accent for detail titles and share cards.
    static func serifAccent(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .serif)
    }
}
