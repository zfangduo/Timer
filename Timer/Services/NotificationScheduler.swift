import CoreKit
import Foundation
import UserNotifications

/// Local reminders: 09:00 on the day and the day before for countdowns,
/// and 09:00 on the next milestone for count-ups.
final class NotificationScheduler {
    private let center = UNUserNotificationCenter.current()
    private let reminderHour = 9

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    /// Prompts only when the user hasn't decided yet.
    func requestAuthorizationIfNeeded() async -> Bool {
        switch await authorizationStatus() {
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .badge, .sound])) ?? false
        case .authorized, .provisional, .ephemeral:
            return true
        default:
            return false
        }
    }

    /// Never prompts; does nothing until the user has granted permission.
    func schedule(for event: EventSnapshot) async {
        cancel(eventID: event.id)
        switch await authorizationStatus() {
        case .authorized, .provisional, .ephemeral: break
        default: return
        }

        for request in requests(for: event) {
            try? await center.add(request)
        }
    }

    func cancel(eventID: UUID) {
        let ids = Reminder.allCases.map { $0.identifier(for: eventID) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    private func requests(for event: EventSnapshot) -> [UNNotificationRequest] {
        let calendar = Calendar.current
        switch event.kind {
        case .countdown:
            let day = event.nextOccurrence(calendar: calendar)
            guard day >= calendar.startOfDay(for: .now) else { return [] }
            let eve = calendar.date(byAdding: .day, value: -1, to: day) ?? day
            return [
                request(.dayOf, for: event, on: day, title: String(localized: "Today is the day"),
                        body: "\(event.emoji) \(event.title)"),
                request(.dayBefore, for: event, on: eve, title: String(localized: "Tomorrow"),
                        body: String(localized: "\(event.emoji) \(event.title) is one day away")),
                // Live Activities can't be started in the background without a push server,
                // so the final 8 hours begin with a nudge to open the app.
                request(.finalStretch, for: event, on: eve, hour: 24 - LiveActivityWindow.hours,
                        title: String(localized: "The final \(LiveActivityWindow.hours) hours"),
                        body: String(localized: "Open Milestone to count down \(event.title) live on your Lock Screen.")),
            ].compactMap { $0 }
        case .countup:
            guard let milestone = event.upcomingMilestone(calendar: calendar) else { return [] }
            return [
                request(.milestone, for: event, on: milestone.date,
                        title: String(localized: "Day \(milestone.day)"),
                        body: "\(event.emoji) \(event.title)"),
            ].compactMap { $0 }
        }
    }

    private func request(
        _ reminder: Reminder,
        for event: EventSnapshot,
        on day: Date,
        hour: Int? = nil,
        title: String,
        body: String
    ) -> UNNotificationRequest? {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        components.hour = hour ?? reminderHour

        guard let fireDate = calendar.date(from: components), fireDate > .now else { return nil }

        // Yearly events repeat by month/day, except Feb 29 which would only fire in leap years;
        // that one is scheduled for its next concrete date and re-armed on launch.
        let isLeapDay = components.month == 2 && components.day == 29
        let repeats = event.kind == .countdown && event.repeatYearly && !isLeapDay
        if repeats { components.year = nil }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.userInfo = ["url": DeepLink.event(event.id).url.absoluteString]

        return UNNotificationRequest(
            identifier: reminder.identifier(for: event.id),
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: repeats)
        )
    }
}

private enum Reminder: String, CaseIterable {
    case dayOf
    case dayBefore
    case finalStretch
    case milestone

    func identifier(for eventID: UUID) -> String {
        "\(eventID.uuidString).\(rawValue)"
    }
}
