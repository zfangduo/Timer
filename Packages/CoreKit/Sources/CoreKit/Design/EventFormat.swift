import Foundation

/// Shared date formats so the app, widgets and share cards read the same.
public enum EventFormat {
    /// "Sat, May 16, 2027"
    public static func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year())
    }

    /// "Saturday, May 16, 2027"
    public static func longDate(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).month(.wide).day().year())
    }

    /// "May 16"
    public static func monthDay(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }

    /// "2024.09.01"
    public static func dotted(_ date: Date) -> String {
        date.formatted(.verbatim(
            "\(year: .defaultDigits).\(month: .twoDigits).\(day: .twoDigits)",
            timeZone: .current,
            calendar: .current
        ))
    }
}
