import Foundation

/// Immutable, `Sendable` copy of an event for widget timelines and other cross-boundary use.
public struct EventSnapshot: Identifiable, Hashable, Sendable, CountdownSchedule {
    public let id: UUID
    public let title: String
    public let emoji: String
    public let targetDate: Date
    public let kind: EventKind
    public let accentHex: String
    public let repeatYearly: Bool
    public let createdAt: Date
    public let location: String
    public let isPinned: Bool
    public let coverThumbnail: Data?

    public init(
        id: UUID = UUID(),
        title: String,
        emoji: String,
        targetDate: Date,
        kind: EventKind,
        accentHex: String,
        repeatYearly: Bool = false,
        createdAt: Date = .now,
        location: String = "",
        isPinned: Bool = false,
        coverThumbnail: Data? = nil
    ) {
        self.id = id
        self.title = title
        self.emoji = emoji
        self.targetDate = targetDate
        self.kind = kind
        self.accentHex = accentHex
        self.repeatYearly = repeatYearly
        self.createdAt = createdAt
        self.location = location
        self.isPinned = isPinned
        self.coverThumbnail = coverThumbnail
    }

    public init(_ event: CountdownEvent, includesThumbnail: Bool = false) {
        self.init(
            id: event.id,
            title: event.title,
            emoji: event.emoji,
            targetDate: event.targetDate,
            kind: event.kind,
            accentHex: event.accentHex,
            repeatYearly: event.repeatYearly,
            createdAt: event.createdAt,
            location: event.location,
            isPinned: event.isPinned,
            coverThumbnail: includesThumbnail ? event.coverThumbnail : nil
        )
    }
}

public extension EventSnapshot {
    /// Design-spec sample data, relative to `now`.
    static func samples(now: Date = .now, calendar: Calendar = .current) -> [EventSnapshot] {
        func day(_ offset: Int) -> Date {
            let local = calendar.date(byAdding: .day, value: offset, to: now) ?? now
            return CalendarDay.storageDate(for: local, calendar: calendar)
        }
        let created = calendar.date(byAdding: .day, value: -120, to: now) ?? now
        return [
            EventSnapshot(title: "Kyoto Wedding", emoji: "💍", targetDate: day(45), kind: .countdown,
                          accentHex: AccentOption.coral.hex, createdAt: created, location: "Kyoto, JP"),
            EventSnapshot(title: "Tokyo Trip", emoji: "🗼", targetDate: day(73), kind: .countdown,
                          accentHex: AccentOption.slate.hex, createdAt: created),
            EventSnapshot(title: "Anna's Graduation", emoji: "🎓", targetDate: day(173), kind: .countdown,
                          accentHex: AccentOption.gold.hex, createdAt: created),
            EventSnapshot(title: "Together Since", emoji: "☕", targetDate: day(-1204), kind: .countup,
                          accentHex: AccentOption.gold.hex, createdAt: created),
            EventSnapshot(title: "Running Streak", emoji: "🏃", targetDate: day(-212), kind: .countup,
                          accentHex: AccentOption.sage.hex, createdAt: created),
        ]
    }

    static var sample: EventSnapshot { samples()[0] }
}
