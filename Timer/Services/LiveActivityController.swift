import ActivityKit
import CoreKit
import Foundation

/// Puts the final stretch in the Dynamic Island and on the Lock Screen.
///
/// Activities only appear in the last `LiveActivityWindow.hours` before D-Day and on D-Day itself,
/// never on ordinary days. Without a push server they can only start while the app is in the
/// foreground, so `sync` runs on launch and whenever the app becomes active.
enum LiveActivityController {
    static var isAvailable: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    /// Starts activities for events inside the window and ends ones that are over or deleted.
    static func sync(_ events: [EventSnapshot], now: Date = .now) async {
        let wanted = Dictionary(uniqueKeysWithValues: events.compactMap { event in
            isInAutomaticWindow(event, now: now) ? (event.id, event) : nil
        })

        for activity in Activity<MilestoneAttributes>.activities {
            let id = activity.attributes.eventID
            guard let event = events.first(where: { $0.id == id }), isInManualWindow(event, now: now) else {
                await activity.end(nil, dismissalPolicy: .immediate)
                continue
            }
        }

        let running = Set(Activity<MilestoneAttributes>.activities.map(\.attributes.eventID))
        for (id, event) in wanted where !running.contains(id) {
            try? start(event, now: now)
        }
    }

    static func isRunning(_ eventID: UUID) -> Bool {
        Activity<MilestoneAttributes>.activities.contains { $0.attributes.eventID == eventID }
    }

    /// The detail page offers a manual start anywhere in the last 24 hours and on D-Day.
    static func isInManualWindow(_ event: EventSnapshot, now: Date = .now) -> Bool {
        guard event.kind == .countdown else { return false }
        switch event.phase(now: now) {
        case .upcoming(days: 1), .today: return true
        default: return false
        }
    }

    static func start(_ event: EventSnapshot, now: Date = .now) throws {
        guard isAvailable, !isRunning(event.id) else { return }
        let target = event.nextOccurrence(now: now)
        let state = MilestoneAttributes.ContentState(
            target: target,
            windowStart: target.addingTimeInterval(-LiveActivityWindow.duration)
        )
        let attributes = MilestoneAttributes(
            eventID: event.id,
            title: event.title,
            emoji: event.emoji,
            accentHex: event.accentHex,
            location: event.location
        )
        // Stale at midnight: the views switch from the timer to "Today is the day".
        _ = try Activity.request(
            attributes: attributes,
            content: ActivityContent(state: state, staleDate: target),
            pushType: nil
        )
    }

    static func end(_ eventID: UUID) async {
        for activity in Activity<MilestoneAttributes>.activities where activity.attributes.eventID == eventID {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private static func isInAutomaticWindow(_ event: EventSnapshot, now: Date) -> Bool {
        guard event.kind == .countdown else { return false }
        switch event.phase(now: now) {
        case .today:
            return true
        case .upcoming(days: 1):
            return event.nextOccurrence(now: now).timeIntervalSince(now) <= LiveActivityWindow.duration
        default:
            return false
        }
    }
}
