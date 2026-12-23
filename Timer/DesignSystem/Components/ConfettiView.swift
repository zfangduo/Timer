import CoreKit
import SwiftUI

/// One-shot black-and-gold confetti burst drawn with `Canvas`.
struct ConfettiView: View {
    var count = 60
    var colors: [Color] = [Palette.gold, Palette.coral, Palette.ink, Color(hex: 0xE9D9B5)]
    var duration: TimeInterval = 2.8

    @State private var particles: [Particle] = []
    @State private var startDate = Date.now

    var body: some View {
        TimelineView(.animation(paused: particles.isEmpty)) { timeline in
            Canvas { context, size in
                let elapsed = timeline.date.timeIntervalSince(startDate)
                guard elapsed < duration else { return }
                for particle in particles {
                    draw(particle, at: elapsed, in: &context, size: size)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            startDate = .now
            particles = (0..<count).map { _ in Particle.random(colorCount: colors.count) }
        }
    }

    private func draw(_ particle: Particle, at time: TimeInterval, in context: inout GraphicsContext, size: CGSize) {
        let gravity = 900.0
        let x = size.width * particle.originX + particle.velocity.dx * time
        let y = -10 + particle.velocity.dy * time + 0.5 * gravity * time * time
        let fade = max(0, 1 - time / duration)

        var piece = context
        piece.opacity = fade
        piece.translateBy(x: x, y: y)
        piece.rotate(by: .degrees(particle.spin * time * 360))
        piece.scaleBy(x: cos(time * particle.flutter), y: 1)
        let rect = CGRect(x: -particle.size.width / 2, y: -particle.size.height / 2,
                          width: particle.size.width, height: particle.size.height)
        piece.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(colors[particle.colorIndex]))
    }
}

private struct Particle {
    let originX: Double
    let velocity: CGVector
    let size: CGSize
    let spin: Double
    let flutter: Double
    let colorIndex: Int

    static func random(colorCount: Int) -> Particle {
        Particle(
            originX: .random(in: 0.2...0.8),
            velocity: CGVector(dx: .random(in: -220...220), dy: .random(in: -520 ... -180)),
            size: CGSize(width: .random(in: 5...9), height: .random(in: 8...14)),
            spin: .random(in: -1.5...1.5),
            flutter: .random(in: 4...10),
            colorIndex: .random(in: 0..<colorCount)
        )
    }
}
