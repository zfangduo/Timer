import Foundation

/// Direction an event counts in.
public enum EventKind: String, Codable, CaseIterable, Sendable {
    /// Counts down to a date ("45 days to go").
    case countdown
    /// Counts up from a date ("Day 1,204").
    case countup
}
