import Foundation

/// Where an event stands relative to today.
public enum CountdownPhase: Equatable, Sendable {
    /// Still ahead. For count-ups this means the start date is in the future.
    case upcoming(days: Int)
    /// The target day is today.
    case today
    /// A one-off countdown that has already happened.
    case passed(days: Int)
    /// A count-up that has started; `days` is the number of days since the start.
    case counting(days: Int)

    /// Within this many days a countdown turns coral.
    public static let hotDays = 7

    /// The number shown as the hero figure.
    public var days: Int {
        switch self {
        case .upcoming(let days), .passed(let days), .counting(let days): days
        case .today: 0
        }
    }
}

/// The scheduling facts the countdown engine needs. Implemented by the SwiftData model and by
/// `EventSnapshot`, so the same pure functions drive the app, widgets and tests.
public protocol CountdownSchedule {
    var targetDate: Date { get }
    var kind: EventKind { get }
    var repeatYearly: Bool { get }
    var createdAt: Date { get }
}

public extension CountdownSchedule {
    /// Start of the event's day in `calendar`'s time zone.
    func targetDay(calendar: Calendar = .current) -> Date {
        CalendarDay.localDay(for: targetDate, calendar: calendar)
    }

    /// The day being counted toward. Yearly countdowns roll forward once the date has passed.
    func nextOccurrence(now: Date = .now, calendar: Calendar = .current) -> Date {
        let base = targetDay(calendar: calendar)
        let today = calendar.startOfDay(for: now)
        guard kind == .countdown, repeatYearly, base < today else { return base }

        let year = calendar.component(.year, from: today)
        let thisYear = CalendarDay.anniversary(of: base, in: year, calendar: calendar)
        return thisYear >= today ? thisYear : CalendarDay.anniversary(of: base, in: year + 1, calendar: calendar)
    }

    /// Signed calendar-day distance from today to the reference day. Uses calendar arithmetic
    /// rather than dividing seconds by 86,400, so DST and time zones are handled correctly.
    func dayOffset(now: Date = .now, calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: now)
        let reference = kind == .countdown ? nextOccurrence(now: now, calendar: calendar) : targetDay(calendar: calendar)
        return calendar.dateComponents([.day], from: today, to: reference).day ?? 0
    }

    func phase(now: Date = .now, calendar: Calendar = .current) -> CountdownPhase {
        let offset = dayOffset(now: now, calendar: calendar)
        switch kind {
        case .countdown:
            if offset > 0 { return .upcoming(days: offset) }
            return offset == 0 ? .today : .passed(days: -offset)
        case .countup:
            return offset > 0 ? .upcoming(days: offset) : .counting(days: -offset)
        }
    }

    /// 0...1 progress used by rings and bars.
    ///
    /// Countdowns measure from creation (or the previous anniversary) to the target day.
    /// Count-ups measure between the surrounding milestones.
    func progress(now: Date = .now, calendar: Calendar = .current) -> Double {
        switch kind {
        case .countdown:
            let end = nextOccurrence(now: now, calendar: calendar)
            let start = repeatYearly
                ? (calendar.date(byAdding: .year, value: -1, to: end) ?? end)
                : calendar.startOfDay(for: createdAt)
            let total = end.timeIntervalSince(start)
            guard total > 0 else { return 1 }
            return min(max(now.timeIntervalSince(start) / total, 0), 1)
        case .countup:
            guard case .counting(let elapsed) = phase(now: now, calendar: calendar) else { return 0 }
            let sequence = Milestones.countupSequence(through: elapsed)
            let previous = sequence.last { $0 <= elapsed } ?? 0
            guard let next = sequence.first(where: { $0 > elapsed }) else { return 1 }
            return Double(elapsed - previous) / Double(next - previous)
        }
    }
}

public extension Sequence where Element: CountdownSchedule {
    /// List ordering from the design spec: upcoming countdowns by days remaining, then today,
    /// then past one-off events, with count-ups grouped at the bottom (longest-running first).
    func sortedForDisplay(now: Date = .now, calendar: Calendar = .current) -> [Element] {
        func rank(_ element: Element) -> (Int, Int) {
            switch element.phase(now: now, calendar: calendar) {
            case .today: (0, 0)
            case .upcoming(let days) where element.kind == .countdown: (1, days)
            case .passed(let days): (2, days)
            case .upcoming(let days): (3, days)
            case .counting(let days): (4, -days)
            }
        }
        return sorted { rank($0) < rank($1) }
    }
}
