import CoreKit
import SwiftUI

/// In the last 24 hours and on D-Day: put the countdown in the Dynamic Island and on the Lock Screen.
struct LiveActivityButton: View {
    let event: CountdownEvent

    @State private var isRunning = false

    var body: some View {
        let snapshot = EventSnapshot(event)
        if LiveActivityController.isAvailable, LiveActivityController.isInManualWindow(snapshot) {
            Button {
                if isRunning {
                    Task {
                        await LiveActivityController.end(event.id)
                        isRunning = false
                    }
                } else {
                    try? LiveActivityController.start(snapshot)
                    isRunning = LiveActivityController.isRunning(event.id)
                }
            } label: {
                Label(isRunning ? "Live on Lock Screen · Stop" : "Follow live on Lock Screen",
                      systemImage: isRunning ? "dot.radiowaves.left.and.right" : "livephoto")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isRunning ? Palette.muted : Palette.coral)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.pressable)
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: isRunning)
            .onAppear { isRunning = LiveActivityController.isRunning(event.id) }
        }
    }
}
