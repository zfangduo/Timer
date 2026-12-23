import CoreKit
import SwiftUI
import UIKit

struct ShareCardSheet: View {
    let event: CountdownEvent

    @Environment(\.dismiss) private var dismiss
    @Environment(ProStore.self) private var proStore
    @State private var template: ShareCardTemplate = .dusk
    @State private var rendered: Image?
    @State private var showsPaywall = false

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Share Card")
                    .font(.system(size: 28, weight: .bold))
                    .tracking(-0.5)
                Spacer()
                Button("Done") { dismiss() }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.muted)
            }

            PillSegmentedControl(selection: templateSelection, options: [
                .init(value: .dusk, title: "Dusk"),
                .init(value: .paper, title: "Paper"),
                .init(value: .blackGold, title: proStore.isPro ? "Black Gold" : "Black Gold 🔒"),
            ])

            ZStack {
                if let rendered {
                    rendered
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: 18, style: .continuous))
                        .shadow(color: Palette.ink.opacity(0.18), radius: 18, y: 10)
                        .transition(.opacity)
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if let rendered {
                ShareLink(
                    item: rendered,
                    preview: SharePreview(Text(event.title), image: rendered)
                ) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.primary())
            }
        }
        .padding(Theme.Spacing.screen)
        .readableWidth()
        .background(Palette.paper.ignoresSafeArea())
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.paper)
        .task(id: template) { await render() }
        .sheet(isPresented: $showsPaywall) { PaywallView() }
    }

    /// Pro themes open the paywall instead of switching.
    private var templateSelection: Binding<ShareCardTemplate> {
        Binding {
            template
        } set: { newValue in
            if newValue.isPro && !proStore.isPro {
                showsPaywall = true
            } else {
                template = newValue
            }
        }
    }

    private func render() async {
        withAnimation { rendered = nil }
        // Let the spinner draw before the synchronous render.
        await Task.yield()

        let card = ShareCardView(event: EventSnapshot(event), coverImage: event.coverImage, template: template)
        let renderer = ImageRenderer(content: card)
        renderer.proposedSize = ProposedViewSize(ShareCardView.size)
        renderer.scale = 1
        if let image = renderer.uiImage {
            withAnimation(Theme.Motion.standard) { rendered = Image(uiImage: image) }
        }
    }
}
