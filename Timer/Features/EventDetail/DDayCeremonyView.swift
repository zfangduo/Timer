import CoreKit
import SwiftUI

/// D-Day, full screen: gold serif "Today is the day", one burst of black-and-gold confetti and a
/// celebratory haptic. The main action saves the day as a memory and keeps it as a "Since".
struct DDayCeremonyView: View {
    let event: CountdownEvent
    let onSave: () -> Void
    let onShare: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        ZStack {
            background

            VStack(spacing: 0) {
                Spacer()

                Text("Today is the day")
                    .font(.system(size: 34, weight: .bold, design: .serif).italic())
                    .foregroundStyle(Palette.gold)
                    .multilineTextAlignment(.center)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared || reduceMotion ? 0 : 12)

                Text("D-Day")
                    .font(.heroNumber(88))
                    .tracking(-3)
                    .foregroundStyle(.white)
                    .padding(.top, 8)
                    .scaleEffect(appeared || reduceMotion ? 1 : 0.9)

                Text("\(event.title) \(event.emoji)")
                    .font(.serifAccent(26))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.top, 14)

                Text(subtitle)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.65))
                    .padding(.top, 6)

                Spacer()

                VStack(spacing: 10) {
                    Button(action: onSave) {
                        Text("Save this moment")
                    }
                    .buttonStyle(GoldButtonStyle())

                    Text(event.repeatYearly ? "Add a memory to this year's day" : "Turn it into a “Since” memory")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.5))

                    HStack(spacing: 24) {
                        Button("Share", systemImage: "square.and.arrow.up", action: onShare)
                        Button("Later") { dismiss() }
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.top, 8)
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
            }
            .readableWidth()

            if reduceMotion {
                GoldGlow().allowsHitTesting(false)
            } else {
                ConfettiView(colors: [Palette.gold, Color(hex: 0xE9D9B5), .white, Color(hex: 0x2A2416)])
                    .ignoresSafeArea()
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.spring(duration: 0.8, bounce: 0.3).delay(0.1)) { appeared = true }
            Haptics.shared.play(.celebration)
        }
    }

    private var subtitle: LocalizedStringKey {
        let weekday = Date.now.formatted(.dateTime.weekday(.wide))
        return "\(weekday) · The wait is over"
    }

    private var background: some View {
        ZStack {
            Palette.night
            CoverBackground(imageData: event.coverImage, accentHex: event.accentHex, showsStars: true)
                .opacity(0.45)
            RadialGradient(colors: [Palette.gold.opacity(0.28), .clear], center: .center, startRadius: 0, endRadius: 360)
            LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
        }
        .ignoresSafeArea()
    }
}

/// Stand-in for confetti when Reduce Motion is on: a gold glow that fades in.
struct GoldGlow: View {
    @State private var isVisible = false

    var body: some View {
        RadialGradient(colors: [Palette.gold.opacity(0.35), .clear], center: .top, startRadius: 0, endRadius: 420)
            .ignoresSafeArea()
            .opacity(isVisible ? 1 : 0)
            .onAppear { withAnimation(.easeIn(duration: 0.8)) { isVisible = true } }
            .accessibilityHidden(true)
    }
}

/// Black-and-gold CTA used on D-Day and the paywall.
struct GoldButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(Color(hex: 0x1A1608))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                LinearGradient(colors: [Color(hex: 0xE9D3A2), Color(hex: 0xB99358)],
                               startPoint: .top, endPoint: .bottom),
                in: .rect(cornerRadius: 14, style: .continuous)
            )
            .shadow(color: Palette.gold.opacity(0.35), radius: 10, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: configuration.isPressed) { _, pressed in pressed }
    }
}
