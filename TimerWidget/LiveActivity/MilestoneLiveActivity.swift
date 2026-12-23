import ActivityKit
import CoreKit
import SwiftUI
import WidgetKit

/// Final-stretch countdown in the Dynamic Island and on the Lock Screen.
/// The timer is drawn by the system; after midnight the activity is stale and says "Today is the day".
struct MilestoneLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: MilestoneAttributes.self) { context in
            LockScreenLiveActivityView(context: context)
                .activityBackgroundTint(Palette.night.opacity(0.85))
                .activitySystemActionForegroundColor(.white)
                .widgetURL(DeepLink.event(context.attributes.eventID).url)
        } dynamicIsland: { context in
            let accent = Palette.accent(hex: context.attributes.accentHex)
            let isDDay = context.isStale || context.state.target <= .now

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.attributes.emoji)
                        .font(.system(size: 30))
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if isDDay {
                        Image(systemName: "sparkles")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(Palette.gold)
                    } else {
                        ProgressRingView(context: context, accent: accent)
                            .frame(width: 30, height: 30)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text(context.attributes.title)
                            .font(.system(size: 15, weight: .semibold))
                            .lineLimit(1)
                        Text(isDDay ? "Today is the day" : "D-Day tomorrow")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(isDDay ? Palette.gold : .white.opacity(0.6))
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if isDDay {
                        Text("D-Day")
                            .font(.system(size: 34, weight: .bold, design: .serif).italic())
                            .foregroundStyle(Palette.gold)
                    } else {
                        CountdownText(target: context.state.target)
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .foregroundStyle(accent)
                    }
                }
            } compactLeading: {
                Text(context.attributes.emoji)
            } compactTrailing: {
                if isDDay {
                    Text("D-Day")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Palette.gold)
                } else {
                    CountdownText(target: context.state.target)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(accent)
                        .frame(maxWidth: 64)
                }
            } minimal: {
                if isDDay {
                    Text(context.attributes.emoji)
                } else {
                    ProgressRingView(context: context, accent: accent)
                }
            }
            .widgetURL(DeepLink.event(context.attributes.eventID).url)
            .keylineTint(accent)
        }
    }
}

/// "23:59:59" counting down. Guards against a closed range whose end is in the past, which traps.
private struct CountdownText: View {
    let target: Date

    var body: some View {
        if target > .now {
            Text(timerInterval: Date.now...target, countsDown: true)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        } else {
            Text("0:00:00").monospacedDigit()
        }
    }
}

/// Fills as the final stretch runs out; animated by the system.
private struct ProgressRingView: View {
    let context: ActivityViewContext<MilestoneAttributes>
    let accent: Color

    var body: some View {
        let start = min(context.state.windowStart, context.state.target)
        if context.state.target > .now {
            ProgressView(timerInterval: start...context.state.target, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                Text(context.attributes.emoji).font(.system(size: 10))
            }
            .progressViewStyle(.circular)
            .tint(accent)
        } else {
            Text(context.attributes.emoji)
        }
    }
}

private struct LockScreenLiveActivityView: View {
    let context: ActivityViewContext<MilestoneAttributes>

    var body: some View {
        let accent = Palette.accent(hex: context.attributes.accentHex)
        let isDDay = context.isStale || context.state.target <= .now

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(isDDay ? "LIVE · D-DAY" : "LIVE · FINAL \(LiveActivityWindow.hours)H")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(accent)
                Spacer()
                Text("Milestone")
                    .font(.system(size: 11, weight: .semibold, design: .serif).italic())
                    .foregroundStyle(Palette.gold)
            }

            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(context.attributes.title) \(context.attributes.emoji)")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(isDDay ? "Today is the day" : "D-Day tomorrow")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.6))
                }
                Spacer(minLength: 8)
                if isDDay {
                    Text("D-Day")
                        .font(.system(size: 34, weight: .bold, design: .serif).italic())
                        .foregroundStyle(Palette.gold)
                } else {
                    CountdownText(target: context.state.target)
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: 150, alignment: .trailing)
                }
            }

            Text(footer)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.45))
        }
        .padding(16)
    }

    private var footer: String {
        let date = EventFormat.shortDate(context.state.target)
        let location = context.attributes.location
        return location.isEmpty ? date : "\(date) · \(location)"
    }
}

#Preview("Lock Screen", as: .content, using: MilestoneAttributes(
    eventID: UUID(), title: "Kyoto Wedding", emoji: "💍", accentHex: "E8604C", location: "Kyoto, JP"
)) {
    MilestoneLiveActivity()
} contentStates: {
    MilestoneAttributes.ContentState(target: .now.addingTimeInterval(6 * 3600), windowStart: .now.addingTimeInterval(-2 * 3600))
}
