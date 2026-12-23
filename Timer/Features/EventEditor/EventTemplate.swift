import CoreKit
import Foundation
import SwiftUI

/// First-launch starters: one tap fills in a title, icon, accent and repeat rule.
enum EventTemplate: String, CaseIterable, Identifiable, Hashable {
    case wedding
    case birthday
    case trip
    case anniversary

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .wedding: "💍"
        case .birthday: "🎂"
        case .trip: "✈️"
        case .anniversary: "💞"
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .wedding: "Wedding"
        case .birthday: "Birthday"
        case .trip: "Trip"
        case .anniversary: "Anniversary"
        }
    }

    var repeatsYearly: Bool {
        self == .birthday || self == .anniversary
    }

    var accentHex: String {
        switch self {
        case .wedding, .anniversary: AccentOption.coral.hex
        case .birthday: AccentOption.gold.hex
        case .trip: AccentOption.slate.hex
        }
    }

    var defaultDaysAhead: Int {
        switch self {
        case .wedding: 180
        case .trip: 30
        case .birthday, .anniversary: 60
        }
    }
}

extension EventDraft {
    init(template: EventTemplate, now: Date = .now) {
        self.init()
        title = String(localized: template.title)
        emoji = template.emoji
        accentHex = template.accentHex
        repeatYearly = template.repeatsYearly
        date = Calendar.current.date(byAdding: .day, value: template.defaultDaysAhead, to: now) ?? now
    }
}
