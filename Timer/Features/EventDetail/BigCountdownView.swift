import CoreKit
import SwiftUI

/// The hero: a rounded day count that rolls at midnight, then the time left today (countdowns)
/// or elapsed today (count-ups) as hours · minutes · seconds, then a lived-in comparison.
struct BigCountdownView: View {
    let event: CountdownEvent

    @State private var shownDays = 0
    @ScaledMetric(relativeTo: .largeTitle) private var heroSize: CGFloat = 80

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let phase = event.phase(now: now)

            VStack(spacing: 14) {
                hero(for: phase)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(phase.accessibilityText)

                if let clock = event.todayClock(now: now) {
                    ClockBoxes(parts: clock.parts, countsDown: clock.countsDown)
                        // Read once rather than every second.
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(clock.countsDown ? Text("Time left today") : Text("Time so far today"))
                        .accessibilityValue(Text(Duration.seconds(clock.parts.hours * 3600 + clock.parts.minutes * 60)
                            .formatted(.units(allowed: [.hours, .minutes], width: .wide))))
                } else if phase == .today {
                    Text(event.kind == .countdown ? "It's the day. Enjoy every second." : "Happy milestone!")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.inkSoft)
                }

                if let line = subline(now: now) {
                    line
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Palette.muted)
                        .multilineTextAlignment(.center)
                }
            }
            .onChange(of: phase.days, initial: true) { _, days in
                withAnimation(Theme.Motion.number) { shownDays = days }
            }
            .onChange(of: Int(now.timeIntervalSinceReferenceDate)) {
                // The eve of D-Day: tap along with the last ten seconds before midnight.
                guard event.kind == .countdown, phase == .upcoming(days: 1),
                      let clock = event.todayClock(now: now), clock.parts.hours == 0, clock.parts.minutes == 0,
                      clock.parts.seconds <= 10 else { return }
                Haptics.shared.play(.finalTick(secondsLeft: clock.parts.seconds))
            }
        }
    }

    @ViewBuilder
    private func hero(for phase: CountdownPhase) -> some View {
        if phase == .today {
            Text("Today")
                .font(.heroNumber(min(heroSize, 96) * 0.9))
                .tracking(-2)
                .foregroundStyle(Palette.coral)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(shownDays, format: .number)
                    .font(.heroNumber(min(heroSize, 96)))
                    .tracking(-3)
                    .monospacedDigit()
                    .foregroundStyle(Palette.heat(for: phase))
                    .contentTransition(.numericText(value: Double(shownDays)))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(phase.heroUnit)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Palette.muted)
                    .fixedSize()
            }
        }
    }

    /// "≈ 6 weekends · 1 full moon to go", or "3 years · 3 months · and counting".
    private func subline(now: Date) -> Text? {
        if let analogy = event.lifeAnalogy(now: now) {
            switch analogy.days {
            case 1: return Text("One more sleep")
            case 2..<14: return Text("^[\(analogy.days) sleep](inflect: true) to go")
            default:
                if analogy.fullMoons > 0 {
                    return Text("≈ ^[\(analogy.weekends) weekend](inflect: true) · ^[\(analogy.fullMoons) full moon](inflect: true) to go")
                }
                return Text("≈ ^[\(analogy.weekends) weekend](inflect: true) to go")
            }
        }
        if let parts = event.elapsedComponents(now: now) {
            let years = parts.year ?? 0
            let months = parts.month ?? 0
            switch (years, months) {
            case (0, 0): return Text("and counting")
            case (0, _): return Text("^[\(months) month](inflect: true) · and counting")
            case (_, 0): return Text("^[\(years) year](inflect: true) · and counting")
            default: return Text("^[\(years) year](inflect: true) · ^[\(months) month](inflect: true) · and counting")
            }
        }
        return nil
    }
}

/// Three boxes: 09 Hours · 40 Min · 59 Sec. Only the seconds box is coral, and it breathes
/// softly instead of jumping, so watching it for a while isn't tiring.
private struct ClockBoxes: View {
    let parts: ClockParts
    let countsDown: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            box(parts.hours, unit: "Hours", isSeconds: false)
            box(parts.minutes, unit: "Min", isSeconds: false)
            box(parts.seconds, unit: "Sec", isSeconds: true)
        }
    }

    private func box(_ value: Int, unit: LocalizedStringKey, isSeconds: Bool) -> some View {
        VStack(spacing: 2) {
            Text(String(format: "%02d", value))
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(isSeconds ? Palette.coral : Palette.ink)
                .opacity(isSeconds && !reduceMotion ? (value.isMultiple(of: 2) ? 1 : 0.78) : 1)
                .animation(.easeInOut(duration: 0.8), value: value)
                .contentTransition(.numericText(countsDown: countsDown))
            Text(unit)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Palette.muted)
        }
        .frame(width: 76)
        .padding(.vertical, 10)
        .cardSurface(radius: Theme.Radius.field)
    }
}
