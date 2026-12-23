import CoreKit
import Foundation

/// Editable copy of an event. `date` is a local date; conversion to the stored
/// time-zone-safe form happens only when writing back.
struct EventDraft: Equatable {
    var title = ""
    var kind: EventKind = .countdown
    var date: Date = Calendar.current.date(byAdding: .day, value: 30, to: .now) ?? .now
    var repeatYearly = false
    var accentHex = AccentOption.coral.hex
    var emoji = "✨"
    var location = ""
    var note = ""
    var coverImage: Data?

    static let emojiChoices = ["✨", "💍", "🗼", "🎓", "☕", "🎂", "✈️", "❤️", "🏠", "👶", "🎄", "🏖️", "🎉", "💼", "🐶", "🌸"]

    init() {}

    init(event: CountdownEvent) {
        title = event.title
        kind = event.kind
        date = event.targetDay()
        repeatYearly = event.repeatYearly
        accentHex = event.accentHex
        emoji = event.emoji
        location = event.location
        note = event.note
        coverImage = event.coverImage
    }

    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isValid: Bool { !trimmedTitle.isEmpty }

    func makeEvent() -> CountdownEvent {
        let event = CountdownEvent(title: trimmedTitle, targetDate: CalendarDay.storageDate(for: date))
        apply(to: event)
        return event
    }

    func apply(to event: CountdownEvent) {
        event.title = trimmedTitle
        event.kind = kind
        event.targetDate = CalendarDay.storageDate(for: date)
        event.repeatYearly = kind == .countdown && repeatYearly
        event.accentHex = accentHex
        event.emoji = emoji
        event.location = location.trimmingCharacters(in: .whitespacesAndNewlines)
        event.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if event.coverImage != coverImage {
            event.coverImage = coverImage
            event.coverThumbnail = ImageCompressor.thumbnail(from: coverImage)
        }
    }
}
