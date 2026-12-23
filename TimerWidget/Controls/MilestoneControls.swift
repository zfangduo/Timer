import AppIntents
import CoreKit
import SwiftUI
import WidgetKit

/// Control Center · "Record a moment": one tap adds a timestamped memory. Long-press the control
/// to choose its event; otherwise the pinned or nearest event is used.
@available(iOS 18.0, *)
struct RecordMomentControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        AppIntentControlConfiguration(
            kind: "com.van.ownbmt.Timer.control.record",
            intent: RecordMomentControlConfiguration.self
        ) { configuration in
            ControlWidgetButton(action: RecordMomentIntent(event: configuration.event)) {
                Label("Record a Moment", systemImage: "camera.aperture")
            }
        }
        .displayName("Record a Moment")
        .description("Save this moment to a day that matters.")
    }
}

@available(iOS 18.0, *)
struct RecordMomentControlConfiguration: ControlConfigurationIntent {
    static let title: LocalizedStringResource = "Record a Moment"

    @Parameter(title: "Event")
    var event: EventEntity?
}

/// Control Center · "New": opens the add sheet.
@available(iOS 18.0, *)
struct NewEventControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.van.ownbmt.Timer.control.new") {
            ControlWidgetButton(action: NewEventIntent()) {
                Label("New Countdown", systemImage: "plus")
            }
        }
        .displayName("New Countdown")
        .description("Start counting toward a new day.")
    }
}

@available(iOS 18.0, *)
struct NewEventIntent: AppIntent {
    static let title: LocalizedStringResource = "New Countdown"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult & OpensIntent {
        .result(opensIntent: OpenURLIntent(DeepLink.newEvent.url))
    }
}
