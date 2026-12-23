import AppIntents
import CoreKit
import SwiftUI
import WidgetKit

/// Medium · two events, numbers pinned to the right, each with a progress bar. Free.
struct UpNextWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "UpNextWidget", provider: UpNextProvider(limit: 2)) { entry in
            UpNextWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetSurface(accentHex: entry.primary?.accentHex ?? AccentOption.coral.hex)
                }
        }
        .configurationDisplayName("Up Next")
        .description("Your next two days, side by side.")
        .supportedFamilies([.systemMedium])
    }
}

/// Large · the next day in full, every other day below it, and a "Record a moment" button. Free.
struct AllDaysWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AllDaysWidget", provider: UpNextProvider(limit: 5)) { entry in
            AllDaysWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetSurface(accentHex: entry.primary?.accentHex ?? AccentOption.coral.hex)
                }
        }
        .configurationDisplayName("All Days")
        .description("The next day up close, and the rest at a glance.")
        .supportedFamilies([.systemLarge])
    }
}

struct UpNextWidgetView: View {
    let entry: WidgetEntry

    var body: some View {
        if entry.events.isEmpty {
            EmptyWidgetView()
        } else {
            VStack(spacing: 10) {
                ForEach(entry.events) { event in
                    Link(destination: DeepLink.event(event.id).url) {
                        UpNextRow(event: event, date: entry.date)
                    }
                }
                if entry.events.count == 1 { Spacer(minLength: 0) }
            }
            .frame(maxHeight: .infinity)
        }
    }
}

private struct UpNextRow: View {
    let event: EventSnapshot
    let date: Date

    var body: some View {
        let phase = event.phase(now: date)
        VStack(spacing: 6) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    WidgetLabel(text: event.title)
                    Text("\(event.emoji) \(EventFormat.monthDay(event.nextOccurrence(now: date)))")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }
                .layoutPriority(0)
                Spacer(minLength: 8)
                WidgetNumber(phase: phase, size: 26, unit: event.kind == .countdown ? "days" : "D+")
                    .fixedSize()
                    .layoutPriority(1)
            }
            ProgressBar(progress: event.progress(now: date), accentHex: event.accentHex)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(event.title))
        .accessibilityValue(phase.accessibilityText)
    }
}

struct AllDaysWidgetView: View {
    let entry: WidgetEntry

    var body: some View {
        if let first = entry.primary {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    WidgetLabel(text: String(localized: "Next up"))
                    Spacer()
                    Button(intent: RecordMomentIntent(eventID: first.id)) {
                        Label("Moment", systemImage: "camera.aperture")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .tint(Palette.coral)
                    .buttonBorderShape(.capsule)
                    .controlSize(.mini)
                }

                Link(destination: DeepLink.event(first.id).url) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(first.title) \(first.emoji)")
                            .font(.system(size: 20, weight: .bold, design: .serif))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Text(EventFormat.longDate(first.nextOccurrence(now: entry.date)))
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                        WidgetNumber(phase: first.phase(now: entry.date), size: 52)
                            .padding(.top, 4)
                    }
                }
                .padding(.top, 6)

                Divider().padding(.vertical, 10)

                VStack(spacing: 0) {
                    ForEach(entry.events.dropFirst()) { event in
                        Link(destination: DeepLink.event(event.id).url) {
                            AllDaysRow(event: event, date: entry.date)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
        } else {
            EmptyWidgetView()
        }
    }
}

private struct AllDaysRow: View {
    let event: EventSnapshot
    let date: Date

    var body: some View {
        let phase = event.phase(now: date)
        HStack {
            Text("\(event.emoji) \(event.title)")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
            Spacer(minLength: 8)
            if event.kind == .countup {
                Text("D+ \(phase.days.formatted())")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Palette.gold)
                    .widgetAccentable()
            } else {
                WidgetNumber(phase: phase, size: 17, unit: "days")
                    .fixedSize()
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(event.title))
        .accessibilityValue(phase.accessibilityText)
    }
}

private struct ProgressBar: View {
    let progress: Double
    let accentHex: String

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.secondary.opacity(0.25))
                Capsule()
                    .fill(Palette.accent(hex: accentHex))
                    .frame(width: max(4, proxy.size.width * progress))
                    .widgetAccentable()
            }
        }
        .frame(height: 4)
    }
}

#Preview(as: .systemMedium) {
    UpNextWidget()
} timeline: {
    WidgetEntry.placeholder()
}

#Preview(as: .systemLarge) {
    AllDaysWidget()
} timeline: {
    WidgetEntry.placeholder()
}
