import AppIntents
import CoreKit
import SwiftUI

/// "How many days until the wedding?" Answers with a spoken line and a card in the app's style.
struct DaysUntilIntent: AppIntent {
    static let title: LocalizedStringResource = "How Many Days Until"
    static let description = IntentDescription("Tells you how far away a day is.")

    @Parameter(title: "Event", requestValueDialog: "Which day?")
    var event: EventEntity

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        guard let snapshot = SharedStore.snapshot(id: event.id) else {
            return .result(dialog: "That event no longer exists.") { EmptyView() }
        }
        let phase = snapshot.phase()
        let dialog: IntentDialog = switch phase {
        case .upcoming(let days): "\(snapshot.title) is \(days) days away."
        case .today: "\(snapshot.title) is today!"
        case .passed(let days): "\(snapshot.title) was \(days) days ago."
        case .counting(let days): "It's been \(days) days since \(snapshot.title)."
        }
        return .result(dialog: dialog) { EventSnippetView(event: snapshot) }
    }
}

/// Opens an event's detail page. Spotlight uses this when an indexed event is tapped.
struct OpenEventIntent: OpenIntent {
    static let title: LocalizedStringResource = "Open Event"

    @Parameter(title: "Event")
    var target: EventEntity

    @MainActor
    func perform() async throws -> some IntentResult {
        AppRouter.shared.handle(DeepLink.event(target.id).url)
        return .result()
    }
}

/// Phrases for Siri and the Shortcuts app. Any of these can be assigned to the Action button
/// under Settings › Action Button › Shortcut.
nonisolated struct MilestoneShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: DaysUntilIntent(),
            phrases: [
                "How many days until in \(.applicationName)",
                "Days until with \(.applicationName)",
                "\(.applicationName) 还有几天",
            ],
            shortTitle: "Days Until",
            systemImageName: "hourglass"
        )
        AppShortcut(
            intent: RecordMomentIntent(),
            phrases: [
                "Record a moment in \(.applicationName)",
                "\(.applicationName) 记录此刻",
            ],
            shortTitle: "Record a Moment",
            systemImageName: "camera.aperture"
        )
        AppShortcut(
            intent: OpenEventIntent(),
            phrases: ["Open \(.applicationName)"],
            shortTitle: "Open Event",
            systemImageName: "calendar"
        )
    }
}

/// The card Siri shows under its answer.
struct EventSnippetView: View {
    let event: EventSnapshot

    var body: some View {
        let phase = event.phase()
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Milestone")
                    .font(.system(size: 11, weight: .semibold, design: .serif).italic().smallCaps())
                    .tracking(1.5)
                    .foregroundStyle(Palette.goldText)
                Text("\(event.title) \(event.emoji)")
                    .font(.system(size: 18, weight: .bold, design: .serif))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                Text(EventFormat.longDate(event.kind == .countdown ? event.nextOccurrence() : event.targetDay()))
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.muted)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 0) {
                Text(phase == .today ? String(localized: "Today") : phase.days.formatted())
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Palette.heat(for: phase))
                Text(phase.listUnit)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.muted)
            }
        }
        .padding(16)
    }
}
