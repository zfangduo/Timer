import CoreKit
import Foundation
import SwiftData

/// Data access for code that runs in either process: widgets, controls, Live Activities and intents.
///
/// The app registers its own container at launch, so intents running in the app never open a second
/// copy of the CloudKit-mirrored store. Extensions fall back to a local App Group container.
nonisolated enum SharedStore {
    nonisolated(unsafe) private static var registered: ModelContainer?
    private static let extensionContainer = SharedModelContainer.make(cloudSync: false)

    static var container: ModelContainer { registered ?? extensionContainer }

    static func register(_ container: ModelContainer) {
        registered = container
    }

    static func snapshots(now: Date = .now) -> [EventSnapshot] {
        let context = ModelContext(container)
        let events = (try? context.fetch(FetchDescriptor<CountdownEvent>())) ?? []
        return events.map { EventSnapshot($0) }.sortedForDisplay(now: now)
    }

    /// Includes the cover thumbnail, for widgets that show a single event.
    static func snapshot(id: UUID) -> EventSnapshot? {
        let context = ModelContext(container)
        var descriptor = FetchDescriptor<CountdownEvent>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first.map { EventSnapshot($0, includesThumbnail: true) }
    }

    /// Target for "Record a moment": the chosen event, else the pinned one, else the nearest day.
    static func momentTarget(preferred id: UUID?, now: Date = .now) -> EventSnapshot? {
        let all = snapshots(now: now)
        if let id, let match = all.first(where: { $0.id == id }) { return match }
        return all.first(where: \.isPinned)
            ?? all.first { $0.kind == .countdown && $0.dayOffset(now: now) >= 0 }
            ?? all.first
    }

    /// Appends a timestamped memory. Returns the event's title, or nil if it no longer exists.
    @discardableResult
    static func recordMoment(for id: UUID, at date: Date = .now) throws -> String? {
        let context = ModelContext(container)
        var descriptor = FetchDescriptor<CountdownEvent>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        guard let event = try context.fetch(descriptor).first else { return nil }
        let memory = EventMemory(text: "", createdAt: date)
        context.insert(memory)
        memory.event = event
        try context.save()
        return event.title
    }
}
