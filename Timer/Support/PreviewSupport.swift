#if DEBUG
import CoreKit
import SwiftData
import SwiftUI

/// Design-spec sample events for previews and the `-seedSampleData` launch argument.
@MainActor
enum PreviewSupport {
    static let container: ModelContainer = {
        let container = SharedModelContainer.inMemory()
        insertSamples(into: container.mainContext)
        return container
    }()

    static var firstEvent: CountdownEvent {
        let events = (try? container.mainContext.fetch(FetchDescriptor<CountdownEvent>())) ?? []
        return events.sortedForDisplay()[0]
    }

    static func insertSamples(into context: ModelContext) {
        for sample in EventSnapshot.samples() {
            context.insert(CountdownEvent(
                title: sample.title,
                targetDate: sample.targetDate,
                kind: sample.kind,
                emoji: sample.emoji,
                accentHex: sample.accentHex,
                location: sample.location,
                createdAt: sample.createdAt
            ))
        }
        try? context.save()
    }

    /// Deep link passed as `-openURL milestone://…`, for driving screens from the command line.
    static var launchURL: URL? {
        UserDefaults.standard.string(forKey: "openURL").flatMap(URL.init(string:))
    }

    /// Event passed as `-openEventTitled "Kyoto Wedding"`, for screenshots of detail pages.
    static func launchEventID(in context: ModelContext) -> UUID? {
        guard let title = UserDefaults.standard.string(forKey: "openEventTitled") else { return nil }
        let events = (try? context.fetch(FetchDescriptor<CountdownEvent>(predicate: #Predicate { $0.title == title }))) ?? []
        return events.first?.id
    }

    /// Replaces stored events when launched with `-seedSampleData`, `-seedEmpty` or `-seedDDay`
    /// (the samples, with Kyoto Wedding today and Tokyo Trip tomorrow).
    static func seedIfRequested(_ context: ModelContext) {
        let arguments = ProcessInfo.processInfo.arguments
        guard arguments.contains("-seedSampleData") || arguments.contains("-seedEmpty")
                || arguments.contains("-seedDDay") else { return }
        try? context.delete(model: CountdownEvent.self)
        guard !arguments.contains("-seedEmpty") else {
            try? context.save()
            return
        }
        insertSamples(into: context)
        if arguments.contains("-seedDDay") {
            let events = (try? context.fetch(FetchDescriptor<CountdownEvent>())) ?? []
            for event in events {
                let offset = switch event.title {
                case "Kyoto Wedding": 0
                case "Tokyo Trip": 1
                default: Int?.none
                }
                if let offset, let day = Calendar.current.date(byAdding: .day, value: offset, to: .now) {
                    event.targetDate = CalendarDay.storageDate(for: day)
                }
            }
            try? context.save()
        }
    }

    /// `-startLiveActivityFor "Tokyo Trip"` starts that event's Live Activity on launch.
    static func startLiveActivityIfRequested(in context: ModelContext) async {
        guard let title = UserDefaults.standard.string(forKey: "startLiveActivityFor") else { return }
        // Lets the launch-time sync, which still sees the pre-seed events, finish first.
        try? await Task.sleep(for: .seconds(1))
        let events = (try? context.fetch(FetchDescriptor<CountdownEvent>(predicate: #Predicate { $0.title == title }))) ?? []
        guard let event = events.first else { return }
        do {
            try LiveActivityController.start(EventSnapshot(event))
        } catch {
            print("[LiveActivity] failed: \(error)")
        }
    }

    /// `-openDeepLink milestone://pro` routes a deep link on launch, skipping the system "Open in" prompt.
    static var launchDeepLink: URL? {
        UserDefaults.standard.string(forKey: "openDeepLink").flatMap(URL.init(string:))
    }
}

extension View {
    func previewEnvironment() -> some View {
        environment(AppRouter())
            .environment(ProStore())
            .environment(EventService(context: PreviewSupport.container.mainContext,
                                      notifications: NotificationScheduler()))
            .modelContainer(PreviewSupport.container)
    }
}
#endif
