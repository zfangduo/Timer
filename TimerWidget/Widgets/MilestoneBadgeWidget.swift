import CoreKit
import SwiftUI
import WidgetKit

/// Gold "Day 100" badge for count-ups (KR/JP 100-day culture). Pro.
struct MilestoneBadgeWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "MilestoneBadgeWidget",
            intent: SelectEventIntent.self,
            provider: SelectedEventProvider(fallback: .firstCountup)
        ) { entry in
            MilestoneBadgeWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(colors: [Color(hex: 0x2A2416), Color(hex: 0x4A3B22)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
        }
        .configurationDisplayName("Milestone Badge")
        .description("A gold badge for Day 100, 200, 365 and beyond.")
        .supportedFamilies([.systemSmall])
    }
}

struct MilestoneBadgeWidgetView: View {
    let entry: WidgetEntry

    private let goldLight = Color(hex: 0xC9A86A)

    var body: some View {
        ZStack {
            if let event = entry.primary {
                badge(for: event)
                    .widgetURL(entry.isPro ? DeepLink.event(event.id).url : DeepLink.pro.url)
            } else {
                EmptyWidgetView()
            }
            if !entry.isPro {
                ProLockedOverlay()
            }
        }
    }

    private func badge(for event: EventSnapshot) -> some View {
        let phase = event.phase(now: entry.date)
        let isCountup = event.kind == .countup

        return VStack(spacing: 4) {
            Text(isCountup ? "Day" : "D-")
                .font(.system(size: 10, weight: .semibold))
                .tracking(2.4)
                .textCase(.uppercase)
                .foregroundStyle(goldLight.opacity(0.85))

            Text(phase == .today ? String(localized: "Day") : phase.days.formatted())
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .tracking(-0.8)
                .monospacedDigit()
                .foregroundStyle(Palette.gold)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .widgetAccentable()

            Text(subtitle(for: event))
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.55))
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(event.title))
        .accessibilityValue(phase.accessibilityText)
    }

    private func subtitle(for event: EventSnapshot) -> String {
        switch event.kind {
        case .countup:
            if event.isMilestoneDay(now: entry.date) {
                return String(localized: "\(event.title) · milestone today")
            }
            return String(localized: "\(event.title) · since \(EventFormat.dotted(event.targetDay()))")
        case .countdown:
            return String(localized: "\(event.title) · \(EventFormat.monthDay(event.nextOccurrence(now: entry.date)))")
        }
    }
}

#Preview(as: .systemSmall) {
    MilestoneBadgeWidget()
} timeline: {
    WidgetEntry(date: .now, events: [EventSnapshot.samples()[3]], isPro: true)
}
