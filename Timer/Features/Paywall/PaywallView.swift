import CoreKit
import StoreKit
import SwiftUI

/// Black-and-gold paywall that echoes the milestone styling. Appears on the 4th event or when a
/// Pro style is picked. Restore, Terms and Privacy are always visible (App Review requirement).
struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ProStore.self) private var proStore

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                    .padding(.top, 44)

                VStack(spacing: 0) {
                    FeatureRow(title: "Unlimited events", badge: .free("Free: \(ProAccess.freeEventLimit)"))
                    FeatureRow(title: "Gold milestone widgets & StandBy style", badge: .pro)
                    FeatureRow(title: "Photo covers", badge: .pro)
                    FeatureRow(title: "All share card themes", badge: .pro)
                    FeatureRow(title: "iCloud sync across your devices", badge: .included, isLast: true)
                }
                .padding(.horizontal, 16)
                .background(Color.white.opacity(0.05), in: .rect(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Palette.gold.opacity(0.25), lineWidth: 0.5)
                }
                .padding(.top, 30)

                purchaseSection
                    .padding(.top, 28)
            }
            .padding(.horizontal, Theme.Spacing.screen)
            .padding(.bottom, 24)
            .readableWidth()
        }
        .scrollIndicators(.hidden)
        .background {
            ZStack {
                Palette.night
                RadialGradient(colors: [Palette.gold.opacity(0.22), .clear], center: .top, startRadius: 0, endRadius: 380)
            }
            .ignoresSafeArea()
        }
        .overlay(alignment: .topTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 32, height: 32)
                    .background(.white.opacity(0.1), in: .circle)
                    .frame(width: 44, height: 44)
                    .contentShape(.circle)
            }
            .padding(10)
            .accessibilityLabel("Close")
        }
        .environment(\.colorScheme, .dark)
        .presentationBackground(Palette.night)
        .onChange(of: proStore.isPro) { _, isPro in
            if isPro { dismiss() }
        }
    }

    private var hero: some View {
        VStack(spacing: 10) {
            Image(systemName: "crown.fill")
                .font(.system(size: 34))
                .foregroundStyle(
                    LinearGradient(colors: [Color(hex: 0xF0DDB0), Palette.gold], startPoint: .top, endPoint: .bottom)
                )
                .frame(width: 76, height: 76)
                .background(
                    LinearGradient(colors: [Color(hex: 0x2A2416), Color(hex: 0x14110A)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: .rect(cornerRadius: 20, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Palette.gold.opacity(0.5), lineWidth: 0.5)
                }

            Text("Milestone Pro")
                .font(.system(size: 13, weight: .semibold, design: .serif).italic().smallCaps())
                .tracking(2)
                .foregroundStyle(Palette.gold)
                .padding(.top, 8)
            Text("Keep every day that matters")
                .font(.serifAccent(28))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text("One purchase. Yours forever.")
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    private var purchaseSection: some View {
        VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(proStore.product?.displayPrice ?? "$5.99")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("One-time purchase · Family Sharing")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.55))
            }

            Button {
                Task { await proStore.purchase() }
            } label: {
                if proStore.purchaseState == .purchasing {
                    ProgressView().tint(Color(hex: 0x1A1608))
                } else {
                    Text("Unlock Pro")
                }
            }
            .buttonStyle(GoldButtonStyle())
            .disabled(proStore.purchaseState == .purchasing)

            if case .failed(let message) = proStore.purchaseState {
                Text(message)
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.coral)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 20) {
                Button("Restore Purchase") {
                    Task { await proStore.restore() }
                }
                Link("Terms", destination: AppLinks.terms)
                Link("Privacy", destination: AppLinks.privacy)
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(.white.opacity(0.6))
            .frame(minHeight: 44)
        }
    }
}

private struct FeatureRow: View {
    enum Badge {
        case free(LocalizedStringKey)
        case pro
        case included
    }

    let title: LocalizedStringKey
    let badge: Badge
    var isLast = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "checkmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Palette.gold)
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
                Spacer(minLength: 8)
                badgeView
            }
            .padding(.vertical, 14)
            if !isLast {
                Divider().overlay(.white.opacity(0.08))
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var badgeView: some View {
        switch badge {
        case .free(let text):
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
        case .pro:
            Text("Pro")
                .font(.system(size: 11, weight: .bold))
                .tracking(1)
                .foregroundStyle(Color(hex: 0x1A1608))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Palette.gold, in: .capsule)
        case .included:
            Text("Included")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.gold)
        }
    }
}

/// Legal links shown on the paywall.
enum AppLinks {
    /// Apple's standard EULA.
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    /// Replace with the published privacy policy before submission.
    static let privacy = URL(string: "https://www.apple.com/legal/privacy/")!
}

#Preview {
    PaywallView()
        .previewEnvironment()
}
