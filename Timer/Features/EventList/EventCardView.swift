import CoreKit
import SwiftUI

struct EventCardView: View {
    let event: CountdownEvent
    let now: Date

    var body: some View {
        let phase = event.phase(now: now)

        HStack(spacing: 14) {
            EmojiTile(emoji: event.emoji, accentHex: event.accentHex)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(event.title)
                        .font(.eventTitle)
                        .foregroundStyle(Palette.ink)
                        .lineLimit(2)
                    if event.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.muted)
                            .accessibilityLabel("Pinned")
                    }
                }
                subtitle(for: phase)
                    .font(.supporting)
                    .foregroundStyle(Palette.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Spacer(minLength: 8)

            DayCountLabel(phase: phase, color: Palette.heat(for: phase))
                .fixedSize()
                .layoutPriority(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .cardSurface()
        .opacity(phase.isPassed ? 0.6 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(event.title))
        .accessibilityValue(phase.accessibilityText)
    }

    /// Colour is never the only cue: within a week the subtitle also says "in 3 days".
    private func subtitle(for phase: CountdownPhase) -> Text {
        switch event.kind {
        case .countdown:
            let date = EventFormat.shortDate(event.nextOccurrence(now: now))
            if case .upcoming(let days) = phase, days <= CountdownPhase.hotDays {
                return Text("\(date) · ^[in \(days) day](inflect: true)")
            }
            return event.repeatYearly ? Text("\(date) · Every year") : Text(date)
        case .countup:
            if let next = event.upcomingMilestone(now: now) {
                return Text("Next milestone · Day \(next.day.formatted())")
            }
            return Text("Since \(EventFormat.shortDate(event.targetDay()))")
        }
    }
}

extension CountdownPhase {
    var isPassed: Bool {
        if case .passed = self { true } else { false }
    }
}

struct EmojiTile: View {
    let emoji: String
    let accentHex: String
    var size: CGFloat = 48

    var body: some View {
        let accent = Palette.accent(hex: accentHex)
        Text(emoji)
            .font(.system(size: size * 0.46))
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: [accent.opacity(0.18), accent.opacity(0.06)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: .rect(cornerRadius: size * 0.3, style: .continuous)
            )
            .accessibilityHidden(true)
    }
}

/// "45 days" with tabular rounded digits that roll when the value changes.
struct DayCountLabel: View {
    let phase: CountdownPhase
    let color: Color
    var size: CGFloat = 32

    var body: some View {
        if phase == .today {
            Text("Today")
                .font(.heroNumber(size * 0.7))
                .foregroundStyle(color)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(phase.days, format: .number)
                    .font(.heroNumber(size))
                    .tracking(-0.6)
                    .monospacedDigit()
                    .foregroundStyle(color)
                    .contentTransition(.numericText(value: Double(phase.days)))
                Text(phase.listUnit)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.muted)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
    }
}
