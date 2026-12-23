import Foundation

/// Hours, minutes and seconds within a single day. Never exceeds 23:59:59, which is why the
/// detail page shows "time left today" rather than a total-hours timer like "1089:40:59".
public struct ClockParts: Equatable, Sendable {
    public let hours: Int
    public let minutes: Int
    public let seconds: Int

    public init(totalSeconds: Int) {
        let clamped = max(totalSeconds, 0)
        hours = clamped / 3600
        minutes = clamped / 60 % 60
        seconds = clamped % 60
    }

    /// "09:40:59"
    public var formatted: String {
        String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
}

/// Lived-in ways to say how far away a day is: "≈ 6 weekends · 1 full moon to go".
public struct LifeAnalogy: Equatable, Sendable {
    public let days: Int
    /// Saturdays strictly between today and the day.
    public let weekends: Int
    /// Full moons between now and the start of the day.
    public let fullMoons: Int
}

public extension CountdownSchedule {
    /// Countdowns: time left until midnight. Count-ups: time elapsed since midnight.
    /// Nil on D-Day and for past one-off events, where a ticking clock means nothing.
    func todayClock(now: Date = .now, calendar: Calendar = .current) -> (parts: ClockParts, countsDown: Bool)? {
        switch phase(now: now, calendar: calendar) {
        case .upcoming where kind == .countdown:
            let left = CalendarDay.nextMidnight(after: now, calendar: calendar).timeIntervalSince(now)
            return (ClockParts(totalSeconds: Int(left)), true)
        case .counting:
            let elapsed = now.timeIntervalSince(calendar.startOfDay(for: now))
            return (ClockParts(totalSeconds: Int(elapsed)), false)
        default:
            return nil
        }
    }

    func lifeAnalogy(now: Date = .now, calendar: Calendar = .current) -> LifeAnalogy? {
        guard kind == .countdown, case .upcoming(let days) = phase(now: now, calendar: calendar) else { return nil }
        let target = nextOccurrence(now: now, calendar: calendar)
        return LifeAnalogy(
            days: days,
            weekends: LunarCalendar.saturdays(within: days, from: now, calendar: calendar),
            fullMoons: LunarCalendar.fullMoons(from: now, to: target)
        )
    }

    /// Whole years, months and days since a count-up started: "3 years · 3 months".
    func elapsedComponents(now: Date = .now, calendar: Calendar = .current) -> DateComponents? {
        guard case .counting = phase(now: now, calendar: calendar) else { return nil }
        return calendar.dateComponents([.year, .month, .day], from: targetDay(calendar: calendar),
                                       to: calendar.startOfDay(for: now))
    }
}

enum LunarCalendar {
    /// Mean synodic month and a reference full moon (2000-01-21 04:40 UTC). Accurate to within a day,
    /// which is all a "≈ 1 full moon" line needs.
    static let synodicMonth: TimeInterval = 29.530588853 * 86_400
    static let referenceFullMoon = Date(timeIntervalSince1970: 948_429_600)

    static func fullMoons(from start: Date, to end: Date) -> Int {
        guard end > start else { return 0 }
        func cycles(_ date: Date) -> Double {
            (date.timeIntervalSince(referenceFullMoon) / synodicMonth).rounded(.down)
        }
        return Int(cycles(end) - cycles(start))
    }

    /// Saturdays among the `days - 1` whole days between today and the target day.
    static func saturdays(within days: Int, from now: Date, calendar: Calendar) -> Int {
        let weekday = calendar.component(.weekday, from: now)
        var firstSaturday = (7 - weekday + 7) % 7
        if firstSaturday == 0 { firstSaturday = 7 }
        guard firstSaturday < days else { return 0 }
        return (days - 1 - firstSaturday) / 7 + 1
    }
}
