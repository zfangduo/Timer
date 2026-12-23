import AppIntents
import CoreKit
import CoreSpotlight
import Foundation
import UniformTypeIdentifiers

/// Keeps events searchable from Spotlight: "wedding" → "45 · Kyoto Wedding · 45 days to go".
/// iOS 18 indexes App Entities (tapping opens through `OpenEventIntent`);
/// iOS 17 falls back to `CSSearchableItem` and is routed in `TimerApp`.
enum SpotlightIndexer {
    static let domain = "events"

    static func reindex(_ events: [EventSnapshot]) async {
        let index = CSSearchableIndex.default()
        if #available(iOS 18.0, *) {
            try? await index.indexAppEntities(events.map { EventEntity($0) })
        } else {
            let items = events.map { event in
                let attributes = CSSearchableItemAttributeSet(contentType: .content)
                attributes.title = "\(event.emoji) \(event.title)"
                attributes.contentDescription = "Milestone · \(event.phase().phrase)"
                attributes.keywords = [event.title, event.location].filter { !$0.isEmpty }
                return CSSearchableItem(uniqueIdentifier: event.id.uuidString, domainIdentifier: domain,
                                        attributeSet: attributes)
            }
            try? await index.indexSearchableItems(items)
        }
    }

    static func remove(_ id: UUID) async {
        let index = CSSearchableIndex.default()
        if #available(iOS 18.0, *) {
            try? await index.deleteAppEntities(identifiedBy: [id], ofType: EventEntity.self)
        } else {
            try? await index.deleteSearchableItems(withIdentifiers: [id.uuidString])
        }
    }
}
