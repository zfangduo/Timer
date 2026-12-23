import Foundation

/// Time-zone-safe handling of date-only values.
///
/// Events are whole calendar days. Storing them as a local midnight would shift the day when the
/// user travels west, so the day is pinned to 12:00 UTC and rebuilt in whatever calendar is current.
public enum CalendarDay {
    private static let storageCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    /// Converts the local calendar day of `localDate` to its persisted form.
    public static func storageDate(for localDate: Date, calendar: Calendar = .current) -> Date {
        let parts = calendar.dateComponents([.year, .month, .day], from: localDate)
        let pinned = DateComponents(year: parts.year, month: parts.month, day: parts.day, hour: 12)
        return storageCalendar.date(from: pinned) ?? localDate
    }

    /// Start of the persisted day in `calendar`'s time zone.
    public static func localDay(for storedDate: Date, calendar: Calendar = .current) -> Date {
        let parts = storageCalendar.dateComponents([.year, .month, .day], from: storedDate)
        let local = DateComponents(year: parts.year, month: parts.month, day: parts.day)
        return calendar.date(from: local) ?? calendar.startOfDay(for: storedDate)
    }

    /// The anniversary of `day` in `year`. Feb 29 falls back to Feb 28 in common years.
    public static func anniversary(of day: Date, in year: Int, calendar: Calendar = .current) -> Date {
        var parts = calendar.dateComponents([.month, .day], from: day)
        parts.year = year
        if parts.month == 2, parts.day == 29, !isLeapYear(year, calendar: calendar) {
            parts.day = 28
        }
        return calendar.date(from: parts) ?? day
    }

    public static func isLeapYear(_ year: Int, calendar: Calendar = .current) -> Bool {
        guard let february = calendar.date(from: DateComponents(year: year, month: 2, day: 1)),
              let days = calendar.range(of: .day, in: .month, for: february) else { return false }
        return days.count == 29
    }

    /// Midnight that starts the day after `date`.
    public static func nextMidnight(after date: Date, calendar: Calendar = .current) -> Date {
        let today = calendar.startOfDay(for: date)
        return calendar.date(byAdding: .day, value: 1, to: today) ?? date.addingTimeInterval(86_400)
    }
}
