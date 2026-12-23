import CoreKit
import SwiftUI
import WidgetKit

/// Lock Screen · progress ring + days. Pro.
struct LockScreenWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "LockScreenWidget",
            intent: SelectEventIntent.self,
            provider: SelectedEventProvider(fallback: .nearestCountdown)
        ) { entry in
            LockScreenWidgetView(entry: entry)
                .containerBackground(for: .widget) { Color.clear }
        }
        .configurationDisplayName("Lock Screen Ring")
        .description("See the days left every time you wake your phone.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct LockScreenWidgetView: View {
    let entry: WidgetEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        if !entry.isPro {
            locked
        } else if let event = entry.primary {
            content(for: event)
                .widgetURL(DeepLink.event(event.id).url)
        } else {
            Image(systemName: "calendar.badge.plus")
                .widgetURL(DeepLink.newEvent.url)
        }
    }

    @ViewBuilder
    private func content(for event: EventSnapshot) -> some View {
        let phase = event.phase(now: entry.date)
        let progress = event.progress(now: entry.date)
        let short = phase == .today ? String(localized: "Today") : "\(phase.days)d"

        switch family {
        case .accessoryCircular:
            Gauge(value: progress) {
                Text(event.emoji)
            } currentValueLabel: {
                Text(short)
                    .font(.system(.body, design: .rounded).weight(.bold))
                    .minimumScaleFactor(0.5)
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .accessibilityLabel(Text(event.title))
            .accessibilityValue(phase.accessibilityText)
        case .accessoryInline:
            Text("\(event.emoji) \(short) · \(event.title)")
        default:
            HStack(spacing: 10) {
                ZStack {
                    Circle().stroke(.white.opacity(0.25), lineWidth: 3)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .widgetAccentable()
                }
                .frame(width: 34, height: 34)

                VStack(alignment: .leading, spacing: 0) {
                    Text(short)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .widgetAccentable()
                    Text(event.title)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                        .opacity(0.7)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(event.title))
            .accessibilityValue(phase.accessibilityText)
        }
    }

    @ViewBuilder
    private var locked: some View {
        switch family {
        case .accessoryInline:
            Label("Milestone Pro", systemImage: "lock.fill")
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: "lock.fill")
            }
            .widgetURL(DeepLink.pro.url)
        default:
            Label("Unlock Lock Screen widgets with Pro", systemImage: "lock.fill")
                .font(.system(size: 13, weight: .semibold))
                .widgetURL(DeepLink.pro.url)
        }
    }
}

#Preview(as: .accessoryRectangular) {
    LockScreenWidget()
} timeline: {
    WidgetEntry.placeholder()
}
