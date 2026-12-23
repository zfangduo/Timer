import CoreKit
import SwiftUI

/// Cold-launch sequence, ≈ 0.88 s in total:
///
/// | time    | phase     | on screen                                                               |
/// |---------|-----------|-------------------------------------------------------------------------|
/// | 0 ms    | still     | identical to `UILaunchScreen`: backdrop + centred mark                  |
/// | 120 ms  | dawn      | coral/gold light blooms from under the Dynamic Island, mark → 1.04×     |
/// | 300 ms  | counting  | mark floats up and out; number springs up to the day count; heartbeat   |
/// | 720 ms  | landing   | title and number glide into the "Next up" card, backdrop dissolves      |
/// | 880 ms  | done      | overlay removed                                                         |
///
/// Tapping skips it; deep links (widgets, notifications, Spotlight) remove it at once.
/// Without a cached event it only fades, and Reduce Motion turns it into a 0.25 s fade.
struct LaunchOverlayView: View {
    let coordinator: LaunchCoordinator

    @Environment(AppRouter.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var displayedDays = 0
    @State private var isFadedOut = false
    @State private var isSkipped = false

    private var phase: LaunchCoordinator.Phase { coordinator.phase }

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)

            ZStack {
                Color(.launchBackground)
                    .opacity(phase >= .landing ? 0 : 1)

                DawnGlow(isLit: phase >= .dawn)
                    .frame(height: proxy.size.height * 0.62)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .opacity(phase >= .landing ? 0 : 1)

                Image(.launchMark)
                    .scaleEffect(phase >= .dawn ? 1.04 : 1)
                    .offset(y: phase >= .counting ? -36 : 0)
                    .opacity(phase >= .counting ? 0 : 1)
                    .position(center)

                if let snapshot = coordinator.snapshot {
                    countdown(snapshot, center: center, origin: origin)
                }
            }
        }
        .ignoresSafeArea()
        .opacity(isFadedOut ? 0 : 1)
        .contentShape(.rect)
        .onTapGesture(perform: skip)
        .accessibilityHidden(true)
        .onChange(of: router.path) { finishNow() }
        .onChange(of: router.sheet != nil) { finishNow() }
        .task { await run() }
    }

    // MARK: - Countdown copy

    @ViewBuilder
    private func countdown(_ snapshot: LaunchSnapshot, center: CGPoint, origin: CGPoint) -> some View {
        let target = snapshot.schedule.phase()
        let shown: CountdownPhase = target == .today ? .today : .upcoming(days: displayedDays)
        let card = coordinator.canLand ? coordinator.card : nil
        let isLanding = phase >= .landing
        let lands = isLanding && card != nil

        NextUpTitle(title: snapshot.title, onCover: lands)
            .frame(width: card?.title.width, height: card?.title.height, alignment: .leading)
            .fixedSize(horizontal: card == nil, vertical: card == nil)
            .position(lands ? point(card!.title, origin) : CGPoint(x: center.x, y: center.y - 64))
            .opacity(phase >= .counting && (!isLanding || lands) ? 1 : 0)

        NextUpHero(phase: shown, onCover: lands)
            .frame(width: card?.hero.width, height: card?.hero.height, alignment: .leading)
            .fixedSize(horizontal: card == nil, vertical: card == nil)
            .scaleEffect(lands ? 1 : 1.5)
            .position(lands ? point(card!.hero, origin) : CGPoint(x: center.x, y: center.y + 12))
            .opacity(phase >= .counting && (!isLanding || lands) ? 1 : 0)
    }

    private func point(_ frame: CGRect, _ origin: CGPoint) -> CGPoint {
        CGPoint(x: frame.midX - origin.x, y: frame.midY - origin.y)
    }

    // MARK: - Timeline

    private func run() async {
        // A deep link already decided where the app opens.
        guard router.path.isEmpty, router.sheet == nil else { return finishNow() }

        if reduceMotion {
            return await fadeOut(after: 0, duration: 0.25)
        }
        guard let snapshot = coordinator.snapshot else {
            // First install or nothing upcoming: no fake numbers, just a light fade.
            await step(after: 120, .easeOut(duration: 0.3)) { coordinator.advance(to: .dawn) }
            return await fadeOut(after: 120, duration: 0.25)
        }

        Haptics.shared.prepare()
        await step(after: 120, .easeOut(duration: 0.45)) { coordinator.advance(to: .dawn) }
        await step(after: 180, .easeOut(duration: 0.3)) { coordinator.advance(to: .counting) }
        guard !isSkipped else { return }
        withAnimation(.spring(response: 0.5 * LaunchTiming.scale, dampingFraction: 0.85)) {
            displayedDays = snapshot.schedule.phase().days
        }
        Haptics.shared.play(.launchBeat)

        await step(after: 420, .smooth(duration: 0.16)) { coordinator.advance(to: .landing) }
        try? await Task.sleep(for: LaunchTiming.ms(160))
        guard !isSkipped else { return }
        coordinator.advance(to: .done)
    }

    private func step(after milliseconds: Double, _ animation: Animation, _ change: () -> Void) async {
        try? await Task.sleep(for: LaunchTiming.ms(milliseconds))
        guard !isSkipped else { return }
        withAnimation(animation.speed(1 / LaunchTiming.scale), change)
    }

    private func fadeOut(after milliseconds: Double, duration: Double) async {
        try? await Task.sleep(for: LaunchTiming.ms(milliseconds))
        guard !isSkipped else { return }
        withAnimation(.easeOut(duration: duration * LaunchTiming.scale)) { isFadedOut = true }
        try? await Task.sleep(for: LaunchTiming.ms(duration * 1000))
        coordinator.advance(to: .done)
    }

    private func skip() {
        guard !isSkipped else { return }
        isSkipped = true
        withAnimation(.easeOut(duration: 0.15)) { isFadedOut = true }
        Task {
            try? await Task.sleep(for: .milliseconds(150))
            coordinator.advance(to: .done)
        }
    }

    private func finishNow() {
        isSkipped = true
        coordinator.advance(to: .done)
    }
}

/// Morning light rising from under the Dynamic Island.
private struct DawnGlow: View {
    let isLit: Bool

    var body: some View {
        glow
            .scaleEffect(x: 1, y: isLit ? 1 : 0.25, anchor: .top)
            .opacity(isLit ? 1 : 0)
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private var glow: some View {
        let fade = Color(.launchBackground).opacity(0)
        if #available(iOS 18.0, *) {
            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0, 0], [0.5, 0], [1, 0],
                    [0, 0.4], [0.5, 0.32], [1, 0.4],
                    [0, 1], [0.5, 1], [1, 1],
                ],
                colors: [
                    Palette.gold.opacity(0.45), Palette.coral.opacity(0.85), Palette.gold.opacity(0.45),
                    Palette.gold.opacity(0.16), Palette.coral.opacity(0.3), Palette.gold.opacity(0.16),
                    fade, fade, fade,
                ]
            )
        } else {
            ZStack {
                RadialGradient(colors: [Palette.coral.opacity(0.8), fade],
                               center: .top, startRadius: 0, endRadius: 260)
                RadialGradient(colors: [Palette.gold.opacity(0.4), fade],
                               center: UnitPoint(x: 0.5, y: 0.1), startRadius: 40, endRadius: 420)
            }
        }
    }
}

enum LaunchTiming {
    /// `-launchSlowMotion 8` stretches the sequence for inspection in DEBUG builds.
    static let scale: Double = {
        #if DEBUG
        let value = UserDefaults.standard.double(forKey: "launchSlowMotion")
        return value > 0 ? value : 1
        #else
        return 1
        #endif
    }()

    static func ms(_ milliseconds: Double) -> Duration {
        .milliseconds(Int(milliseconds * scale))
    }
}
