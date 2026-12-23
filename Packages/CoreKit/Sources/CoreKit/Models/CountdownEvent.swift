import Foundation
import SwiftData

/// A day that matters.
///
/// CloudKit requires every attribute to be optional or defaulted and forbids unique constraints,
/// so all stored properties carry defaults and `id` is not marked `.unique`.
/// Everything a widget needs to render (including the accent colour) is persisted here,
/// because the widget extension runs in its own process.
@Model
public final class CountdownEvent {
    public var id: UUID = UUID()
    public var title: String = ""
    public var emoji: String = "✨"
    /// Calendar day of the event, pinned via `CalendarDay.storageDate(for:)`.
    public var targetDate: Date = Date.now
    var kindRaw: String = EventKind.countdown.rawValue
    public var note: String = ""
    public var location: String = ""
    @Attribute(.externalStorage) public var coverImage: Data?
    /// Small copy of the cover for widgets, which have a tight memory budget.
    @Attribute(.externalStorage) public var coverThumbnail: Data?
    public var accentHex: String = AccentOption.coral.hex
    public var repeatYearly: Bool = false
    public var createdAt: Date = Date.now
    /// Default target for "Record a moment" from Control Center and the Action button.
    public var isPinned: Bool = false

    @Relationship(deleteRule: .cascade, inverse: \EventMemory.event)
    public var memories: [EventMemory]? = []

    public var kind: EventKind {
        get { EventKind(rawValue: kindRaw) ?? .countdown }
        set { kindRaw = newValue.rawValue }
    }

    public init(
        title: String,
        targetDate: Date,
        kind: EventKind = .countdown,
        emoji: String = "✨",
        accentHex: String = AccentOption.coral.hex,
        repeatYearly: Bool = false,
        location: String = "",
        note: String = "",
        coverImage: Data? = nil,
        createdAt: Date = .now
    ) {
        self.id = UUID()
        self.title = title
        self.targetDate = targetDate
        self.kindRaw = kind.rawValue
        self.emoji = emoji
        self.accentHex = accentHex
        self.repeatYearly = repeatYearly
        self.location = location
        self.note = note
        self.coverImage = coverImage
        self.createdAt = createdAt
    }

    /// Memories, newest first.
    public var sortedMemories: [EventMemory] {
        (memories ?? []).sorted { $0.createdAt > $1.createdAt }
    }
}

extension CountdownEvent: CountdownSchedule {}
