import ActivityKit
import Foundation

/// Live Activity payload. Only ids, short strings and dates — far below ActivityKit's 4KB limit,
/// and never images.
nonisolated struct MilestoneAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Start of D-Day. Once it passes the activity goes stale and shows "Today is the day".
        var target: Date
        /// Start of the final stretch, for the minimal progress ring.
        var windowStart: Date
    }

    var eventID: UUID
    var title: String
    var emoji: String
    var accentHex: String
    var location: String
}

/// The system keeps a Live Activity in the Dynamic Island for at most 8 hours (plus up to 4 more on
/// the Lock Screen), so the activity covers the last 8 hours before D-Day and D-Day itself.
nonisolated enum LiveActivityWindow {
    static let hours = 8
    static var duration: TimeInterval { TimeInterval(hours * 3600) }
}
