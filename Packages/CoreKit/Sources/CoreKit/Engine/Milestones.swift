import Foundation

/// One milestone rule set shared by the detail axis, notifications, widgets and confetti.
///
/// Counting convention: the start day is day 0, so "Day 100" falls 100 days after it. Korean "100일"
/// often counts the start as day 1; switching would mean subtracting one everywhere `elapsed` is used.
public enum Milestones {
    /// "D-100 … D-1" marks before a countdown's day.
    public static let countdownThresholds = [100, 50, 30, 7, 1]
    /// Fixed count-up milestones; after the last one they continue every `countupStride` days.
    public static let countupDays = [100, 200, 300, 365, 500, 1000]
    public static let countupStride = 500

    /// Count-up milestones in order, extended past 1,000 until one exceeds `elapsed`.
    public static func countupSequence(through elapsed: Int) -> [Int] {
        var days = countupDays
        var next = (days.last ?? 0) + countupStride
        while (days.last ?? 0) <= elapsed {
            days.append(next)
            next += countupStride
        }
        return days
    }

    /// The milestone at or after `elapsed`.
    public static func nextCountup(after elapsed: Int) -> Int {
        countupSequence(through: elapsed).first { $0 >= elapsed } ?? elapsed
    }

    public static func isCountupMilestone(_ elapsed: Int) -> Bool {
        countupSequence(through: elapsed).contains(elapsed)
    }
}

/// One stop on the detail-page milestone axis.
public struct MilestoneMark: Identifiable, Hashable, Sendable {
    public enum State: Hashable, Sendable {
        case reached
        case next
        case pending
    }

    /// Days before the target for countdowns (0 = D-Day), or days since the start for count-ups.
    public let value: Int
    public let date: Date
    public let state: State
    /// The last stop on the axis, styled in gold.
    public let isFinale: Bool

    public var id: Int { value }
}

public extension CountdownSchedule {
    /// Countdown: the D-marks that fit between creation and the day, then D-Day.
    /// Count-up: up to four reached milestones, the next one and the one after.
    func milestoneAxis(now: Date = .now, calendar: Calendar = .current) -> [MilestoneMark] {
        let values: [Int]
        let dateFor: (Int) -> Date
        let isReached: (Int) -> Bool

        switch kind {
        case .countdown:
            let target = nextOccurrence(now: now, calendar: calendar)
            let remaining = max(dayOffset(now: now, calendar: calendar), 0)
            let span = countdownSpan(target: target, calendar: calendar)
            values = Milestones.countdownThresholds.filter { $0 <= span } + [0]
            dateFor = { calendar.date(byAdding: .day, value: -$0, to: target) ?? target }
            isReached = { remaining <= $0 }
        case .countup:
            let start = targetDay(calendar: calendar)
            let elapsed = max(-dayOffset(now: now, calendar: calendar), 0)
            let all = Milestones.countupSequence(through: elapsed)
            let reached = all.filter { $0 <= elapsed }
            let ahead = all.filter { $0 > elapsed }.prefix(2)
            values = Array(reached.suffix(4)) + ahead
            dateFor = { calendar.date(byAdding: .day, value: $0, to: start) ?? start }
            isReached = { elapsed >= $0 }
        }

        let nextValue = values.first { !isReached($0) }
        return values.map { value in
            let state: MilestoneMark.State = isReached(value) ? .reached : (value == nextValue ? .next : .pending)
            return MilestoneMark(value: value, date: dateFor(value), state: state, isFinale: value == values.last)
        }
    }

    /// The next count-up milestone, including one that falls today.
    func upcomingMilestone(now: Date = .now, calendar: Calendar = .current) -> (day: Int, date: Date)? {
        guard kind == .countup else { return nil }
        let start = targetDay(calendar: calendar)
        let elapsed = -dayOffset(now: now, calendar: calendar)
        let day = elapsed < 0 ? Milestones.countupDays[0] : Milestones.nextCountup(after: elapsed)
        guard let date = calendar.date(byAdding: .day, value: day, to: start) else { return nil }
        return (day, date)
    }

    /// The most recent count-up milestone already reached.
    func lastReachedMilestone(now: Date = .now, calendar: Calendar = .current) -> Int? {
        guard case .counting(let elapsed) = phase(now: now, calendar: calendar) else { return nil }
        return Milestones.countupSequence(through: elapsed).last { $0 <= elapsed }
    }

    /// The next anniversary of a count-up's start: which one (1st, 2nd…) and its date.
    func nextAnniversary(now: Date = .now, calendar: Calendar = .current) -> (number: Int, date: Date)? {
        guard kind == .countup else { return nil }
        let start = targetDay(calendar: calendar)
        let today = calendar.startOfDay(for: now)
        let startYear = calendar.component(.year, from: start)
        var year = max(calendar.component(.year, from: today), startYear + 1)
        while true {
            let date = CalendarDay.anniversary(of: start, in: year, calendar: calendar)
            if date >= today { return (year - startYear, date) }
            year += 1
        }
    }

    /// True on an anniversary of a count-up's start (not the start day itself).
    func isAnniversary(now: Date = .now, calendar: Calendar = .current) -> Bool {
        guard let next = nextAnniversary(now: now, calendar: calendar) else { return false }
        return calendar.isDate(next.date, inSameDayAs: now)
    }

    /// True on D-Day, on a count-up milestone day, or on an anniversary. Drives the confetti.
    func isMilestoneDay(now: Date = .now, calendar: Calendar = .current) -> Bool {
        switch phase(now: now, calendar: calendar) {
        case .today: true
        case .counting(let days):
            kind == .countup && (Milestones.isCountupMilestone(days) || isAnniversary(now: now, calendar: calendar))
        default: false
        }
    }

    /// Days from creation to the target, so a trip added a week ahead doesn't show a "passed" D-100.
    /// Yearly events always span a full year.
    private func countdownSpan(target: Date, calendar: Calendar) -> Int {
        if repeatYearly { return 366 }
        let created = calendar.startOfDay(for: createdAt)
        return max(calendar.dateComponents([.day], from: created, to: target).day ?? 0, 0)
    }
}
