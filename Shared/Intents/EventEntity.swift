import AppIntents
import CoreKit
import Foundation

/// An event as Shortcuts, Siri, Spotlight, widgets and controls see it.
nonisolated struct EventEntity: AppEntity, Identifiable {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Event"
    static let defaultQuery = EventEntityQuery()

    let id: UUID
    let title: String
    let emoji: String
    let targetDate: Date
    /// "45 days to go", shown in Spotlight and the Shortcuts picker.
    let status: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(emoji) \(title)",
            subtitle: "\(status) · \(EventFormat.shortDate(targetDate))"
        )
    }

    init(_ snapshot: EventSnapshot, now: Date = .now) {
        id = snapshot.id
        title = snapshot.title
        emoji = snapshot.emoji
        targetDate = snapshot.kind == .countdown ? snapshot.nextOccurrence(now: now) : snapshot.targetDay()
        status = snapshot.phase(now: now).phrase
    }
}

nonisolated struct EventEntityQuery: EntityStringQuery {
    func entities(for identifiers: [UUID]) async throws -> [EventEntity] {
        SharedStore.snapshots().filter { identifiers.contains($0.id) }.map { EventEntity($0) }
    }

    /// Lets Siri resolve "How many days until the wedding?" by title.
    func entities(matching string: String) async throws -> [EventEntity] {
        SharedStore.snapshots()
            .filter { $0.title.localizedStandardContains(string) }
            .map { EventEntity($0) }
    }

    func suggestedEntities() async throws -> [EventEntity] {
        SharedStore.snapshots().map { EventEntity($0) }
    }
}

/// iOS 18+: events can be donated to Spotlight as entities.
@available(iOS 18.0, *)
extension EventEntity: IndexedEntity {}
