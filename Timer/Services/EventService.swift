import CoreKit
import Foundation
import Observation
import SwiftData
import WidgetKit

/// The single write path for events. Every mutation saves, reschedules reminders and
/// reloads widgets, so widget refreshes only happen when data actually changes.
@Observable
final class EventService {
    private let context: ModelContext
    private let notifications: NotificationScheduler

    init(context: ModelContext, notifications: NotificationScheduler) {
        self.context = context
        self.notifications = notifications
    }

    var eventCount: Int {
        (try? context.fetchCount(FetchDescriptor<CountdownEvent>())) ?? 0
    }

    func canCreateEvent(isPro: Bool) -> Bool {
        isPro || eventCount < ProAccess.freeEventLimit
    }

    @discardableResult
    func create(from draft: EventDraft) async -> CountdownEvent {
        let event = draft.makeEvent()
        context.insert(event)
        commit()
        // Ask for notification permission on the first add, never at launch.
        if await notifications.requestAuthorizationIfNeeded() {
            await notifications.schedule(for: EventSnapshot(event))
        }
        return event
    }

    func update(_ event: CountdownEvent, with draft: EventDraft) async {
        draft.apply(to: event)
        commit()
        await notifications.schedule(for: EventSnapshot(event))
    }

    func delete(_ event: CountdownEvent) {
        let id = event.id
        notifications.cancel(eventID: id)
        context.delete(event)
        commit()
        Task { await SpotlightIndexer.remove(id) }
    }

    /// After its day, a one-off countdown keeps living as a count-up from that day.
    func convertToSince(_ event: CountdownEvent) {
        guard event.kind == .countdown, !event.repeatYearly else { return }
        event.kind = .countup
        commit()
        Task { await notifications.schedule(for: EventSnapshot(event)) }
    }

    /// Only one event is pinned at a time; it is the default target for "Record a moment".
    func togglePin(_ event: CountdownEvent) {
        let pin = !event.isPinned
        if pin {
            let pinned = (try? context.fetch(FetchDescriptor<CountdownEvent>(predicate: #Predicate { $0.isPinned }))) ?? []
            pinned.forEach { $0.isPinned = false }
        }
        event.isPinned = pin
        commit()
    }

    func addMemory(text: String, photo: Data?, to event: CountdownEvent) {
        let memory = EventMemory(text: text, photo: photo)
        context.insert(memory)
        memory.event = event
        commit(reloadWidgets: false)
    }

    func delete(_ memory: EventMemory) {
        context.delete(memory)
        commit(reloadWidgets: false)
    }

    /// Re-arms reminders, e.g. on launch, so yearly and milestone reminders keep rolling.
    func rescheduleAllReminders() async {
        let events = (try? context.fetch(FetchDescriptor<CountdownEvent>())) ?? []
        for event in events {
            await notifications.schedule(for: EventSnapshot(event))
        }
    }

    private func commit(reloadWidgets: Bool = true) {
        do {
            try context.save()
        } catch {
            assertionFailure("Failed to save events: \(error)")
        }
        if reloadWidgets {
            WidgetCenter.shared.reloadAllTimelines()
            refreshSystemSurfaces()
        }
    }

    /// Spotlight and Live Activities mirror event data outside the app.
    func refreshSystemSurfaces() {
        let events = (try? context.fetch(FetchDescriptor<CountdownEvent>())) ?? []
        LaunchSnapshot.save(from: events)
        let snapshots = events.map { EventSnapshot($0) }
        Task {
            await LiveActivityController.sync(snapshots)
            await SpotlightIndexer.reindex(snapshots)
        }
    }
}
