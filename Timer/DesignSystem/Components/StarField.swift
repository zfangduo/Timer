import SwiftUI

/// The sparse star dots over detail covers.
struct StarField: View {
    private static let stars: [(x: CGFloat, y: CGFloat, r: CGFloat)] = [
        (30, 30, 1.4), (80, 18, 1), (140, 34, 1.6), (210, 22, 1.1), (258, 38, 1.4), (60, 60, 1),
        (180, 58, 1.2), (240, 70, 1), (34, 100, 1.1), (120, 88, 1.5), (270, 108, 1.2), (200, 130, 1),
    ]

    var body: some View {
        Canvas { context, size in
            let scaleX = size.width / 288
            let scaleY = size.height / 172
            for star in Self.stars {
                let radius = star.r * min(scaleX, scaleY)
                let rect = CGRect(x: star.x * scaleX - radius, y: star.y * scaleY - radius,
                                  width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: rect), with: .color(.white))
            }
        }
        .opacity(0.5)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
