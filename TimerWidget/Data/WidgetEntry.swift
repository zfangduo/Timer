import CoreKit
import Foundation
import WidgetKit

struct WidgetEntry: TimelineEntry {
    let date: Date
    let events: [EventSnapshot]
    let isPro: Bool

    var primary: EventSnapshot? { events.first }

    static func placeholder(date: Date = .now) -> WidgetEntry {
        WidgetEntry(date: date, events: EventSnapshot.samples(now: date), isPro: true)
    }
}

/// Which event a widget shows when the user hasn't picked one.
enum EventFallback {
    case nearestCountdown
    case firstCountup

    func pick(from events: [EventSnapshot], now: Date) -> EventSnapshot? {
        switch self {
        case .nearestCountdown:
            events.first { $0.kind == .countdown && $0.dayOffset(now: now) >= 0 } ?? events.first
        case .firstCountup:
            events.first { $0.kind == .countup } ?? events.first
        }
    }
}

enum WidgetTimeline {
    /// One entry now and one at the next midnight, refreshed after midnight. The day count
    /// changes at most once a day; second-level ticking is drawn by `Text(timerInterval:)`
    /// and costs nothing from the refresh budget.
    static func make(_ build: (Date) -> WidgetEntry) -> Timeline<WidgetEntry> {
        let now = Date.now
        let midnight = CalendarDay.nextMidnight(after: now)
        return Timeline(entries: [build(now), build(midnight)], policy: .after(midnight))
    }
}
