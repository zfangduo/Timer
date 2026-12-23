import AppIntents
import CoreKit
import Foundation
import WidgetKit

/// "Record a moment": one tap from Control Center, the Action button, Siri or a widget button
/// adds a timestamped memory to the chosen, pinned or nearest event.
struct RecordMomentIntent: AppIntent {
    static let title: LocalizedStringResource = "Record a Moment"
    static let description = IntentDescription("Adds a timestamped memory to a day that matters.")

    @Parameter(title: "Event")
    var event: EventEntity?

    init() {}

    init(eventID: UUID) {
        event = SharedStore.snapshot(id: eventID).map { EventEntity($0) }
    }

    init(event: EventEntity?) {
        self.event = event
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let target = SharedStore.momentTarget(preferred: event?.id),
              let title = try SharedStore.recordMoment(for: target.id) else {
            return .result(dialog: "Add an event in Milestone first.")
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result(dialog: "Recorded in \(title).")
    }
}
