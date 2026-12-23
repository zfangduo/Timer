import SwiftUI

/// User-facing wording for a countdown phase. Keys resolve against the host bundle's String Catalog.
public extension CountdownPhase {
    /// Short unit beside list and widget numbers: "days", "D+", "ago".
    var listUnit: LocalizedStringKey {
        switch self {
        case .upcoming(let days): days == 1 ? "day" : "days"
        case .today: "today"
        case .passed: "ago"
        case .counting: "D+"
        }
    }

    /// Unit beside the detail hero number.
    var heroUnit: LocalizedStringKey {
        switch self {
        case .upcoming(let days): days == 1 ? "day to go" : "days to go"
        case .today: "Today!"
        case .passed(let days): days == 1 ? "day ago" : "days ago"
        case .counting(let days): days == 1 ? "day since" : "days since"
        }
    }

    /// Plain phrase for Siri dialogs, Spotlight and Live Activities: "45 days to go".
    var phrase: String {
        switch self {
        case .upcoming(let days): String(localized: "\(days) days to go")
        case .today: String(localized: "Today is the day")
        case .passed(let days): String(localized: "\(days) days ago")
        case .counting(let days): String(localized: "\(days) days since")
        }
    }

    /// Full phrase for VoiceOver, so "45" reads as "45 days to go" rather than digits.
    var accessibilityText: Text {
        switch self {
        case .upcoming(let days): Text("\(days) days to go")
        case .today: Text("Today")
        case .passed(let days): Text("\(days) days ago")
        case .counting(let days): Text("\(days) days since")
        }
    }
}
