import CoreKit
import SwiftUI

/// First launch: a breathing halo, one line of encouragement and four one-tap templates.
struct EmptyStateView: View {
    let onTemplate: (EventTemplate) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        VStack(spacing: 14) {
            BreathingHalo(isAnimating: !reduceMotion)
                .padding(.bottom, 8)

            Text("Every day counts.")
                .font(.serifAccent(26))
                .foregroundStyle(Palette.ink)

            Text("Add the day you're looking forward to — we'll keep counting for you.")
                .font(.system(size: 15))
                .foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 290)

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(EventTemplate.allCases) { template in
                    Button { onTemplate(template) } label: {
                        HStack(spacing: 8) {
                            Text(template.emoji)
                                .font(.system(size: 20))
                            Text(template.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Palette.ink)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 52)
                        .cardSurface(radius: 14)
                    }
                    .buttonStyle(.pressable)
                }
            }
            .padding(.top, 16)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 48)
    }
}

/// Gold "D" medallion with a soft ring that swells every 2.4s, drawing the eye toward "+".
private struct BreathingHalo: View {
    let isAnimating: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(Palette.coral.opacity(0.12))
                .frame(width: 128, height: 128)
                .phaseAnimator(isAnimating ? [0.86, 1.08] : [1]) { content, scale in
                    content.scaleEffect(scale).opacity(isAnimating ? 1.6 - scale : 1)
                } animation: { _ in .easeInOut(duration: 1.2) }
            Circle()
                .fill(Palette.card)
                .frame(width: 84, height: 84)
                .shadow(color: Palette.ink.opacity(0.08), radius: 8, y: 4)
            Text("D")
                .font(.system(size: 38, weight: .bold, design: .serif))
                .italic()
                .foregroundStyle(Palette.goldText)
        }
        .accessibilityHidden(true)
    }
}

/// Shown when one tab is empty but the other isn't.
struct SectionEmptyView: View {
    let filter: EventListView.Filter
    let hasNextUp: Bool

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: filter == .countdown ? "calendar.badge.clock" : "heart.text.square")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(Palette.gold)
            Text(message)
                .font(.system(size: 14))
                .foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 280)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 36)
    }

    private var message: LocalizedStringKey {
        switch filter {
        case .countdown where hasNextUp: "That's the only day on the way. Add another with +."
        case .countdown: "No days on the way. Add one with +."
        case .since: "Count the days since something began — together, sober, coffee-free."
        }
    }
}

/// Coral "+" button. Breathes 1.0 ↔ 1.05 every 2.4s while the list is empty.
struct FloatingAddButton: View {
    var isBreathing: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(.white)
                .frame(width: 62, height: 62)
                .background(Palette.coral, in: .circle)
                .shadow(color: Palette.coral.opacity(0.35), radius: 10, y: 6)
        }
        .buttonStyle(PressableCardStyle(scale: 0.92))
        .phaseAnimator(isBreathing ? [1.0, 1.05] : [1.0]) { content, scale in
            content.scaleEffect(scale)
        } animation: { _ in
            .easeInOut(duration: 1.2)
        }
        .accessibilityLabel("Add Event")
    }
}
