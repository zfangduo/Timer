import SwiftUI

/// Ring that grows from zero to `progress` when it appears.
struct ProgressRing: View {
    let progress: Double
    var tint: Color
    var track: Color = .white.opacity(0.2)
    var lineWidth: CGFloat = 3

    @State private var shown: Double = 0

    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: shown)
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .onAppear {
            withAnimation(Theme.Motion.number.delay(0.15)) { shown = progress }
        }
        .onChange(of: progress) { _, newValue in
            withAnimation(Theme.Motion.number) { shown = newValue }
        }
        .accessibilityHidden(true)
    }
}
