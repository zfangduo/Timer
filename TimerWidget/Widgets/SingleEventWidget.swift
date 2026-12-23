import CoreKit
import SwiftUI
import WidgetKit

/// Small · one event: big number and the time left today. In StandBy it becomes a black
/// nightstand clock: title and days only, larger. Free; photo covers are Pro.
struct SingleEventWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "SingleEventWidget",
            intent: SelectEventIntent.self,
            provider: SelectedEventProvider(fallback: .nearestCountdown)
        ) { entry in
            SingleEventWidgetView(entry: entry)
        }
        .configurationDisplayName("Countdown")
        .description("One day, counted to the second.")
        .supportedFamilies([.systemSmall])
    }
}

struct SingleEventWidgetView: View {
    let entry: WidgetEntry

    var body: some View {
        let photo = entry.isPro ? entry.primary?.coverThumbnail : nil

        StandByReader { isStandBy in
            Group {
                if let event = entry.primary {
                    if isStandBy {
                        standBy(event)
                    } else {
                        regular(event)
                    }
                } else {
                    EmptyWidgetView()
                }
            }
            .widgetPhotoScheme(photo != nil)
        }
        .containerBackground(for: .widget) {
            WidgetSurface(accentHex: entry.primary?.accentHex ?? AccentOption.coral.hex, photo: photo)
                .widgetPhotoScheme(photo != nil)
        }
    }

    private func regular(_ event: EventSnapshot) -> some View {
        let phase = event.phase(now: entry.date)
        return VStack(alignment: .leading, spacing: 2) {
            WidgetLabel(text: event.title)
            Text("\(EventFormat.monthDay(event.nextOccurrence(now: entry.date))) \(event.emoji)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
            Spacer(minLength: 0)
            WidgetNumber(phase: phase)
            WidgetSecondsLine(event: event, date: entry.date)
                .font(.system(size: 10, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(DeepLink.event(event.id).url)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(event.title))
        .accessibilityValue(phase.accessibilityText)
    }

    /// No background, bold tabular digits, nothing thin: readable across the room and under
    /// the red night-mode filter.
    private func standBy(_ event: EventSnapshot) -> some View {
        let phase = event.phase(now: entry.date)
        return VStack(alignment: .leading, spacing: 0) {
            Text("\(event.emoji) \(event.title)")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer(minLength: 0)
            WidgetNumber(phase: phase, size: 64)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(DeepLink.event(event.id).url)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(event.title))
        .accessibilityValue(phase.accessibilityText)
    }
}

#Preview(as: .systemSmall) {
    SingleEventWidget()
} timeline: {
    WidgetEntry.placeholder()
}
