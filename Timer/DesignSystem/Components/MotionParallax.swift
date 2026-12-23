import CoreMotion
import Observation
import SwiftUI

/// Device attitude, smoothed to -1...1 on each axis. Runs only while something observes it.
@MainActor
@Observable
final class DeviceTilt {
    static let shared = DeviceTilt()

    private(set) var x: Double = 0
    private(set) var y: Double = 0

    @ObservationIgnored private let manager = CMMotionManager()
    @ObservationIgnored private var observers = 0

    func start() {
        observers += 1
        guard observers == 1, manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let attitude = motion?.attitude else { return }
            x = x * 0.85 + max(-1, min(1, attitude.roll / 0.6)) * 0.15
            y = y * 0.85 + max(-1, min(1, (attitude.pitch - 0.8) / 0.6)) * 0.15
        }
    }

    func stop() {
        observers = max(observers - 1, 0)
        if observers == 0 { manager.stopDeviceMotionUpdates() }
    }
}

/// Shifts a layer a few points against the tilt, for a gentle sense of depth.
/// Off under Reduce Motion.
private struct MotionParallax: ViewModifier {
    let magnitude: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let tilt = DeviceTilt.shared

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            content
                .offset(x: -tilt.x * magnitude, y: -tilt.y * magnitude)
                .onAppear { tilt.start() }
                .onDisappear { tilt.stop() }
        }
    }
}

extension View {
    func motionParallax(_ magnitude: CGFloat = 6) -> some View {
        modifier(MotionParallax(magnitude: magnitude))
    }
}
