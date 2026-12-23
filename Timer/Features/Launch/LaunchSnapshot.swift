import CoreKit
import Foundation

/// The home screen's "Next up" event, cached so the launch sequence can show the real number on
/// its very first frame, before SwiftData or iCloud have loaded anything.
struct LaunchSnapshot: Codable, Equatable {
    let eventID: UUID
    let title: String
    let emoji: String
    let targetDate: Date
    let repeatYearly: Bool
    let createdAt: Date

    private static let key = "launch.nextUp"

    /// Nil on first install, or when nothing is upcoming: the launch then simply fades.
    static func load(now: Date = .now) -> LaunchSnapshot? {
        guard let data = AppGroup.defaults.data(forKey: key),
              let snapshot = try? JSONDecoder().decode(LaunchSnapshot.self, from: data),
              snapshot.schedule.dayOffset(now: now) >= 0 else { return nil }
        return snapshot
    }

    /// Mirrors `EventListView`: the first upcoming countdown in display order.
    static func save(from events: [CountdownEvent], now: Date = .now) {
        let nextUp = events.sortedForDisplay(now: now)
            .first { $0.kind == .countdown && $0.dayOffset(now: now) >= 0 }
        guard let nextUp else {
            AppGroup.defaults.removeObject(forKey: key)
            return
        }
        let snapshot = LaunchSnapshot(
            eventID: nextUp.id,
            title: nextUp.title,
            emoji: nextUp.emoji,
            targetDate: nextUp.targetDate,
            repeatYearly: nextUp.repeatYearly,
            createdAt: nextUp.createdAt
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            AppGroup.defaults.set(data, forKey: key)
        }
    }

    var schedule: EventSnapshot {
        EventSnapshot(id: eventID, title: title, emoji: emoji, targetDate: targetDate, kind: .countdown,
                      accentHex: "", repeatYearly: repeatYearly, createdAt: createdAt)
    }
}
