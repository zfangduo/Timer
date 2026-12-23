import CoreKit
import SwiftUI

enum ShareCardTemplate: Hashable, CaseIterable {
    /// Cover photo or dusk mesh, white type.
    case dusk
    /// Warm paper, ink type, the number in the event accent.
    case paper
    /// Night black with gold type. Pro.
    case blackGold

    var isPro: Bool { self == .blackGold }
}

/// 1080×1920 (9:16 story) poster rendered by `ImageRenderer`. Sizes are in pixels.
/// Text always sits on the bottom fade so it stays readable over any photo.
struct ShareCardView: View {
    static let size = CGSize(width: 1080, height: 1920)

    let event: EventSnapshot
    let coverImage: Data?
    let template: ShareCardTemplate
    var now: Date = .now

    var body: some View {
        let phase = event.phase(now: now)

        ZStack {
            background

            VStack(spacing: 0) {
                Text("Milestone")
                    .font(.system(size: 40, weight: .semibold, design: .serif).italic().smallCaps())
                    .tracking(8)
                    .foregroundStyle(labelColor)
                    .padding(.top, 200)

                Spacer()

                Text(event.kind == .countdown ? "Counting down to" : "Counting up since")
                    .font(.system(size: 38, weight: .medium))
                    .foregroundStyle(secondary)

                Text("\(event.title) \(event.emoji)")
                    .font(.system(size: 84, weight: .bold, design: .serif))
                    .foregroundStyle(primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .padding(.top, 20)

                heroNumber(phase: phase)
                    .padding(.top, 40)

                Text(phase.heroUnit)
                    .font(.system(size: 54, weight: .semibold))
                    .foregroundStyle(secondary)

                Text(dateLine)
                    .font(.system(size: 36))
                    .foregroundStyle(secondary)
                    .padding(.top, 48)

                Spacer()

                Text("Milestone · Days that matter")
                    .font(.system(size: 28, weight: .medium))
                    .tracking(2)
                    .foregroundStyle(secondary.opacity(0.8))
                    .padding(.bottom, 130)
            }
            .padding(.horizontal, 90)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .clipped()
        .environment(\.colorScheme, template == .paper ? .light : .dark)
    }

    @ViewBuilder private var background: some View {
        switch template {
        case .dusk:
            CoverBackground(imageData: coverImage, accentHex: event.accentHex)
            LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .center, endPoint: .bottom)
        case .paper:
            Palette.paper
        case .blackGold:
            Palette.night
            RadialGradient(colors: [Palette.gold.opacity(0.25), .clear], center: .center, startRadius: 0, endRadius: 900)
            RoundedRectangle(cornerRadius: 40, style: .continuous)
                .strokeBorder(Palette.gold.opacity(0.45), lineWidth: 3)
                .padding(54)
        }
    }

    private var primary: Color {
        switch template {
        case .dusk: .white
        case .paper: Palette.ink
        case .blackGold: Color(hex: 0xF3E6C8)
        }
    }

    private var secondary: Color {
        switch template {
        case .dusk: .white.opacity(0.75)
        case .paper: Palette.muted
        case .blackGold: Palette.gold.opacity(0.8)
        }
    }

    private var labelColor: Color {
        template == .dusk ? .white.opacity(0.85) : Palette.goldText
    }

    private var numberColor: Color {
        switch template {
        case .dusk: .white
        case .paper: Palette.accent(hex: event.accentHex)
        case .blackGold: Palette.gold
        }
    }

    private var dateLine: String {
        let date = EventFormat.longDate(event.kind == .countdown ? event.nextOccurrence(now: now) : event.targetDay())
        return event.location.isEmpty ? date : "\(date) · \(event.location)"
    }

    @ViewBuilder
    private func heroNumber(phase: CountdownPhase) -> some View {
        if phase == .today {
            Text("Today")
                .font(.system(size: 260, weight: .bold, design: .rounded))
                .foregroundStyle(numberColor)
        } else {
            Text(phase.days, format: .number)
                .font(.system(size: 400, weight: .bold, design: .rounded))
                .tracking(-16)
                .monospacedDigit()
                .foregroundStyle(numberColor)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
        }
    }
}
