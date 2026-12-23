import AppIntents
import CoreKit
import Foundation
import WidgetKit

struct SelectEventIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Select Event"
    static var description = IntentDescription("Choose which day this widget counts.")

    @Parameter(title: "Event")
    var event: EventEntity?
}

/// Shows the configured event, falling back to the nearest one when none is selected.
struct SelectedEventProvider: AppIntentTimelineProvider {
    let fallback: EventFallback

    func placeholder(in context: Context) -> WidgetEntry {
        .placeholder()
    }

    func snapshot(for configuration: SelectEventIntent, in context: Context) async -> WidgetEntry {
        context.isPreview ? .placeholder() : entry(for: configuration, at: .now)
    }

    func timeline(for configuration: SelectEventIntent, in context: Context) async -> Timeline<WidgetEntry> {
        WidgetTimeline.make { entry(for: configuration, at: $0) }
    }

    private func entry(for configuration: SelectEventIntent, at date: Date) -> WidgetEntry {
        let id = configuration.event?.id ?? fallback.pick(from: SharedStore.snapshots(now: date), now: date)?.id
        let event = id.flatMap { SharedStore.snapshot(id: $0) }
        return WidgetEntry(date: date, events: event.map { [$0] } ?? [], isPro: ProAccess.isUnlocked)
    }
}

/// Upcoming events first: two for the medium widget, five for the large one.
struct UpNextProvider: TimelineProvider {
    var limit = 2

    func placeholder(in context: Context) -> WidgetEntry {
        .placeholder()
    }

    func getSnapshot(in context: Context, completion: @escaping (WidgetEntry) -> Void) {
        completion(context.isPreview ? .placeholder() : entry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WidgetEntry>) -> Void) {
        completion(WidgetTimeline.make(entry(at:)))
    }

    private func entry(at date: Date) -> WidgetEntry {
        let events = SharedStore.snapshots(now: date)
        let upcoming = events.filter { $0.kind == .countdown && $0.dayOffset(now: date) >= 0 }
        let rest = events.filter { !upcoming.contains($0) && $0.kind == .countup }
        return WidgetEntry(date: date, events: Array((upcoming + rest).prefix(limit)), isPro: ProAccess.isUnlocked)
    }
}
