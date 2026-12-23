import CoreHaptics
import Foundation

/// Ceremonial haptics. Everyday taps use `.sensoryFeedback`; these patterns are reserved for
/// the final seconds, anniversaries and milestones. Silently does nothing without a Taptic Engine.
@MainActor
final class Haptics {
    static let shared = Haptics()

    enum Pattern {
        /// One short tap per second in the last ten seconds, getting firmer as zero approaches.
        case finalTick(secondsLeft: Int)
        /// "Lub-dub": a strong dull beat then a softer one, three times.
        case heartbeat
        /// Rising taps that settle into a short continuous buzz, in time with the confetti.
        case celebration
        /// One soft "lub-dub" as the launch number rolls in.
        case launchBeat
    }

    /// Spins the engine up ahead of time; its first start can take long enough to miss a beat.
    func prepare() {
        guard isSupported else { return }
        _ = try? runningEngine()
    }

    private var engine: CHHapticEngine?
    private let isSupported = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    func play(_ pattern: Pattern) {
        guard isSupported else { return }
        do {
            let engine = try runningEngine()
            let player = try engine.makePlayer(with: try Self.make(pattern))
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            self.engine = nil
        }
    }

    private func runningEngine() throws -> CHHapticEngine {
        if let engine { return engine }
        let engine = try CHHapticEngine()
        engine.isAutoShutdownEnabled = true
        engine.resetHandler = { [weak engine] in try? engine?.start() }
        try engine.start()
        self.engine = engine
        return engine
    }

    private static func make(_ pattern: Pattern) throws -> CHHapticPattern {
        switch pattern {
        case .finalTick(let secondsLeft):
            let intensity = Float(0.35 + 0.06 * Double(10 - min(max(secondsLeft, 0), 10)))
            return try CHHapticPattern(events: [tap(at: 0, intensity: intensity, sharpness: 0.6)], parameters: [])

        case .heartbeat:
            var events: [CHHapticEvent] = []
            for beat in 0..<3 {
                let start = Double(beat) * 0.9
                events.append(tap(at: start, intensity: 0.9, sharpness: 0.2))
                events.append(tap(at: start + 0.22, intensity: 0.55, sharpness: 0.25))
            }
            return try CHHapticPattern(events: events, parameters: [])

        case .launchBeat:
            return try CHHapticPattern(events: [
                tap(at: 0, intensity: 0.70, sharpness: 0.20),
                tap(at: 0.22, intensity: 0.45, sharpness: 0.25),
            ], parameters: [])

        case .celebration:
            var events = (0..<6).map { step in
                tap(at: Double(step) * 0.08, intensity: 0.4 + Float(step) * 0.1, sharpness: 0.7)
            }
            events.append(CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3),
                ],
                relativeTime: 0.5,
                duration: 0.35
            ))
            return try CHHapticPattern(events: events, parameters: [])
        }
    }

    private static func tap(at time: TimeInterval, intensity: Float, sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: time
        )
    }
}

/// Remembers which celebrations already played, so each milestone fires once.
enum CelebrationLog {
    static func shouldCelebrate(_ eventID: UUID, on day: Date, calendar: Calendar = .current) -> Bool {
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        let key = "celebrated.\(eventID.uuidString).\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
        guard !UserDefaults.standard.bool(forKey: key) else { return false }
        UserDefaults.standard.set(true, forKey: key)
        return true
    }
}
