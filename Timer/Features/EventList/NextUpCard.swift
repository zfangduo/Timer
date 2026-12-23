import CoreKit
import SwiftUI

/// The soonest day, given the room it deserves: cover, big number and the time left today.
struct NextUpCard: View {
    let event: CountdownEvent

    @Environment(\.launchCoordinator) private var launch

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let phase = event.phase(now: now)

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Next up · \(event.emoji)")
                        .font(.system(size: 12, weight: .semibold))
                        .tracking(0.4)
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Text(EventFormat.shortDate(event.nextOccurrence(now: now)))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                }

                NextUpTitle(title: event.title, onCover: true)
                    .opacity(isCoveredByLaunch ? 0 : 1)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                        reportGeometry { $0.title = frame }
                    }
                    .padding(.top, 10)

                Spacer(minLength: 8)

                HStack(alignment: .lastTextBaseline) {
                    NextUpHero(phase: phase, onCover: true)
                        .opacity(isCoveredByLaunch ? 0 : 1)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                            reportGeometry { $0.hero = frame }
                        }
                    Spacer(minLength: 8)
                    if let clock = event.todayClock(now: now) {
                        Text("\(clock.parts.formatted) left today")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.8))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 176, alignment: .topLeading)
            .background {
                ZStack {
                    CoverBackground(imageData: event.coverImage, accentHex: event.accentHex)
                    LinearGradient(colors: [.black.opacity(0.05), .black.opacity(0.45)],
                                   startPoint: .top, endPoint: .bottom)
                }
            }
            .clipShape(.rect(cornerRadius: Theme.Radius.hero, style: .continuous))
            .shadow(color: Palette.ink.opacity(0.12), radius: 14, y: 8)
            .environment(\.colorScheme, .dark)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Next up: \(event.title)"))
            .accessibilityValue(phase.accessibilityText)
        }
    }

    private var isCoveredByLaunch: Bool {
        launch?.covers(event.id) == true
    }

    private func reportGeometry(_ update: (inout LaunchCoordinator.CardGeometry) -> Void) {
        guard let launch, !launch.isFinished else { return }
        var geometry = launch.card ?? .init(eventID: event.id, title: .zero, hero: .zero)
        geometry.eventID = event.id
        update(&geometry)
        launch.card = geometry
    }
}

/// The card's serif title; also drawn by the launch overlay so the hand-over is seamless.
struct NextUpTitle: View {
    let title: String
    /// White on the card's cover; ink on the bare launch backdrop.
    let onCover: Bool

    var body: some View {
        Text(title)
            .font(.serifAccent(24))
            .foregroundStyle(onCover ? .white : Palette.ink)
            .lineLimit(2)
            .minimumScaleFactor(0.8)
    }
}

/// The card's big number and unit; also drawn by the launch overlay.
struct NextUpHero: View {
    let phase: CountdownPhase
    let onCover: Bool

    var body: some View {
        if phase == .today {
            Text("Today")
                .font(.heroNumber(44))
                .foregroundStyle(onCover ? .white : Palette.goldText)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(phase.days, format: .number)
                    .font(.heroNumber(56))
                    .tracking(-2)
                    .monospacedDigit()
                    .foregroundStyle(numberColor)
                    .contentTransition(.numericText(value: Double(phase.days)))
                Text(phase.heroUnit)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(onCover ? .white.opacity(0.75) : Palette.muted)
                    .fixedSize()
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
    }

    private var numberColor: Color {
        let isHot = phase.days <= CountdownPhase.hotDays
        if onCover { return isHot ? Color(hex: 0xFFB4A6) : .white }
        return isHot ? Palette.coral : Palette.ink
    }
}
