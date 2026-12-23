import CoreKit
import SwiftUI

/// One timeline from D-100 to D-Day: passed nodes fade, the next node glows coral,
/// D-Day is set in gold serif. The track fills up to the last passed node.
struct MilestoneAxisView: View {
    let event: CountdownEvent

    var body: some View {
        TimelineView(.everyMinute) { context in
            let marks = event.milestoneAxis(now: context.date)
            let lastReached = marks.lastIndex { $0.state == .reached }

            VStack(spacing: 8) {
                HStack(spacing: 0) {
                    ForEach(marks) { mark in
                        Text(title(for: mark))
                            .font(mark.isFinale ? .system(size: 15, weight: .bold, design: .serif).italic()
                                                : .system(size: 14, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(titleColor(for: mark))
                            .lineLimit(1)
                            .fixedSize()
                            .frame(maxWidth: .infinity)
                    }
                }

                GeometryReader { proxy in
                    let column = proxy.size.width / CGFloat(max(marks.count, 1))
                    let start = column / 2
                    let span = proxy.size.width - column
                    let filled = lastReached.map { CGFloat($0) * column } ?? 0

                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Palette.line)
                            .frame(width: span, height: 2)
                            .offset(x: start)
                        Capsule()
                            .fill(Palette.muted.opacity(0.6))
                            .frame(width: filled, height: 2)
                            .offset(x: start)
                        HStack(spacing: 0) {
                            ForEach(marks) { mark in
                                MilestoneNode(mark: mark)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .frame(height: proxy.size.height)
                }
                .frame(height: 18)

                HStack(spacing: 0) {
                    ForEach(marks) { mark in
                        Text(caption(for: mark, now: context.date))
                            .font(.system(size: 11, weight: mark.state == .next ? .semibold : .regular))
                            .foregroundStyle(mark.state == .next ? Palette.coral : Palette.muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 6)
            .cardSurface()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Milestones")
            .accessibilityValue(Text(marks.map { "\(title(for: $0)) \(caption(for: $0, now: context.date))" }.joined(separator: ", ")))
        }
    }

    private func title(for mark: MilestoneMark) -> String {
        mark.value == 0 ? String(localized: "D-Day") : "D-\(mark.value)"
    }

    private func caption(for mark: MilestoneMark, now: Date) -> String {
        if mark.isFinale { return EventFormat.monthDay(mark.date) }
        if Calendar.current.isDate(mark.date, inSameDayAs: now) { return String(localized: "Today") }
        switch mark.state {
        case .reached: return String(localized: "Passed")
        case .next: return String(localized: "Next")
        case .pending: return EventFormat.monthDay(mark.date)
        }
    }

    private func titleColor(for mark: MilestoneMark) -> Color {
        if mark.isFinale { return Palette.goldText }
        switch mark.state {
        case .reached: return Palette.muted
        case .next: return Palette.coral
        case .pending: return Palette.ink
        }
    }
}

private struct MilestoneNode: View {
    let mark: MilestoneMark

    var body: some View {
        ZStack {
            switch mark.state {
            case .reached:
                Circle().fill(Palette.muted.opacity(0.7)).frame(width: 8, height: 8)
            case .next:
                Circle().fill(Palette.coral.opacity(0.18)).frame(width: 18, height: 18)
                Circle().fill(Palette.coral).frame(width: 9, height: 9)
            case .pending where mark.isFinale:
                Circle().fill(Palette.paper).frame(width: 12, height: 12)
                Circle().strokeBorder(Palette.gold, lineWidth: 2).frame(width: 12, height: 12)
            case .pending:
                Circle().fill(Palette.card).frame(width: 9, height: 9)
                Circle().strokeBorder(Palette.muted.opacity(0.6), lineWidth: 1.5).frame(width: 9, height: 9)
            }
        }
        .frame(height: 18)
    }
}

/// Since events: the last milestone reached, the next one, and the next anniversary.
struct MilestoneListView: View {
    let event: CountdownEvent

    var body: some View {
        TimelineView(.everyMinute) { context in
            let now = context.date
            VStack(alignment: .leading, spacing: 10) {
                Text("Milestones")
                    .capsLabelStyle(Palette.goldText, tracking: 2)

                VStack(spacing: 0) {
                    if let reached = event.lastReachedMilestone(now: now) {
                        row(title: Text("Day \(reached.formatted())"), detail: Text("Reached"), isReached: true)
                        Divider().overlay(Palette.line)
                    }
                    if let next = event.upcomingMilestone(now: now) {
                        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: now), to: next.date).day ?? 0
                        row(title: Text("Day \(next.day.formatted())"),
                            detail: days == 0 ? Text("Today") : Text("^[in \(days) day](inflect: true)"),
                            isReached: false)
                        Divider().overlay(Palette.line)
                    }
                    if let anniversary = event.nextAnniversary(now: now) {
                        row(title: Text("\(ordinal(anniversary.number)) Anniversary"),
                            detail: Text(EventFormat.monthDay(anniversary.date)),
                            isReached: false)
                    }
                }
                .padding(.horizontal, 16)
                .cardSurface()
            }
        }
    }

    private func row(title: Text, detail: Text, isReached: Bool) -> some View {
        HStack {
            Image(systemName: isReached ? "checkmark.seal.fill" : "seal")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.gold)
            title
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(Palette.ink)
            Spacer()
            detail
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(isReached ? Palette.goldText : Palette.muted)
        }
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }

    /// "4th"
    private func ordinal(_ number: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter.string(from: NSNumber(value: number)) ?? "\(number)"
    }
}
