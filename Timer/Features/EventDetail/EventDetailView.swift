import CoreKit
import SwiftData
import SwiftUI
import UIKit
import UserNotifications

/// Resolves a navigation id to a live event.
struct EventDetailScreen: View {
    @Query private var matches: [CountdownEvent]

    init(eventID: UUID) {
        _matches = Query(filter: #Predicate<CountdownEvent> { $0.id == eventID })
    }

    var body: some View {
        if let event = matches.first {
            EventDetailView(event: event)
        } else {
            ContentUnavailableView("Event not found", systemImage: "calendar.badge.exclamationmark")
                .background(Palette.paper.ignoresSafeArea())
        }
    }
}

struct EventDetailView: View {
    let event: CountdownEvent

    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router
    @Environment(EventService.self) private var eventService

    @State private var showsShareCard = false
    @State private var showsAddMemory = false
    @State private var showsDeleteConfirmation = false
    @State private var notificationsDenied = false
    @State private var celebrates = false
    @State private var showsCeremony = false
    @State private var screenHeight: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.detailShowsBackButton) private var showsBackButton

    /// 250pt in portrait; shorter on landscape and the near-square iPhone Duo cover screen.
    private var coverHeight: CGFloat {
        guard screenHeight > 0 else { return 250 }
        return min(250, max(170, screenHeight * 0.3))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                DetailCover(event: event)
                    .frame(height: coverHeight)

                VStack(spacing: 0) {
                    titleBlock
                        .padding(.top, 22)

                    BigCountdownView(event: event)
                        .padding(.top, 12)

                    if event.kind == .countdown {
                        if event.phase().isPassed {
                            TurnIntoSinceCard(event: event) {
                                withAnimation(Theme.Motion.standard) { eventService.convertToSince(event) }
                            }
                            .padding(.top, 24)
                        } else {
                            MilestoneAxisView(event: event)
                                .padding(.top, 24)
                        }
                    }

                    actions
                        .padding(.top, 18)

                    LiveActivityButton(event: event)
                        .padding(.top, 10)

                    if notificationsDenied {
                        ReminderBanner()
                            .padding(.top, 14)
                    }

                    if event.kind == .countup {
                        MemoryPhotoGrid(event: event)
                            .padding(.top, 28)
                        MilestoneListView(event: event)
                            .padding(.top, 24)
                    }

                    MemoryTimelineView(event: event)
                        .padding(.top, 28)
                }
                .padding(.horizontal, Theme.Spacing.screen)
                .padding(.bottom, 40)
                .readableWidth()
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { screenHeight = $0 }
        .ignoresSafeArea(edges: .top)
        .scrollIndicators(.hidden)
        .background(Palette.paper.ignoresSafeArea())
        .overlay(alignment: .top) {
            if celebrates {
                if reduceMotion {
                    GoldGlow().allowsHitTesting(false)
                } else {
                    ConfettiView()
                        .ignoresSafeArea()
                        .frame(height: 500)
                }
            }
        }
        .navigationBarBackButtonHidden()
        .modifier(TransparentNavigationBar())
        .toolbar { toolbarContent }
        .sheet(isPresented: $showsShareCard) { ShareCardSheet(event: event) }
        .sheet(isPresented: $showsAddMemory) { AddMemorySheet(event: event) }
        .fullScreenCover(isPresented: $showsCeremony) {
            DDayCeremonyView(event: event) {
                showsCeremony = false
                if !event.repeatYearly { eventService.convertToSince(event) }
                showsAddMemory = true
            } onShare: {
                showsCeremony = false
                showsShareCard = true
            }
        }
        .confirmationDialog("Delete this event?", isPresented: $showsDeleteConfirmation, titleVisibility: .visible) {
            Button("Delete “\(event.title)”", role: .destructive) {
                // Popping via the shared path works for both the stack and the split view.
                router.path.removeAll { $0 == event.id }
                eventService.delete(event)
            }
        } message: {
            Text("Its memories will be deleted too.")
        }
        .task {
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            notificationsDenied = status == .denied
            await celebrateIfNeeded()
        }
    }

    /// D-Day opens the ceremony; count-up milestones and anniversaries get confetti and a haptic.
    /// Each fires once per event per day.
    private func celebrateIfNeeded() async {
        guard event.isMilestoneDay(), CelebrationLog.shouldCelebrate(event.id, on: .now) else { return }
        try? await Task.sleep(for: .milliseconds(450))
        if event.kind == .countdown {
            showsCeremony = true
        } else {
            celebrates = true
            Haptics.shared.play(event.isAnniversary() ? .heartbeat : .celebration)
        }
    }

    private var titleBlock: some View {
        VStack(spacing: 4) {
            Text(event.kind == .countdown ? "Milestone" : "Since")
                .font(.system(size: 13, weight: .semibold, design: .serif).italic().smallCaps())
                .tracking(2)
                .foregroundStyle(Palette.goldText)
            Text(event.title)
                .font(.serifAccent(26))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
            Text(dateLine)
                .font(.system(size: 13))
                .foregroundStyle(Palette.muted)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
            if !event.note.isEmpty {
                Text(event.note)
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
            }
        }
    }

    private var dateLine: String {
        let date = EventFormat.longDate(event.kind == .countdown ? event.nextOccurrence() : event.targetDay())
        return event.location.isEmpty ? date : "\(date) · \(event.location)"
    }

    private var actions: some View {
        HStack(spacing: 10) {
            Button {
                showsShareCard = true
            } label: {
                Label("Share Card", systemImage: "square.and.arrow.up")
                    .labelStyle(.titleOnly)
            }
            .buttonStyle(.primary(.ink))

            Button("Add Memory") { showsAddMemory = true }
                .buttonStyle(.primary(.surface))
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if showsBackButton {
            ToolbarItem(placement: .topBarLeading) {
                GlassCircleButton(systemImage: "chevron.left", label: "Back") { dismiss() }
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button("Edit", systemImage: "pencil") { router.sheet = .editEvent(event.id) }
                Button("Share Card", systemImage: "square.and.arrow.up") { showsShareCard = true }
                Divider()
                Button("Delete", systemImage: "trash", role: .destructive) { showsDeleteConfirmation = true }
            } label: {
                GlassCircleLabel(systemImage: "ellipsis")
            }
            .accessibilityLabel("More")
        }
    }
}

/// Lets the cover run under the navigation bar.
///
/// On iOS 26+ a visible-but-clear bar is what lets `toolbarColorScheme` turn the status bar light;
/// earlier versions tint a "visible" bar, so the bar is simply hidden there.
private struct TransparentNavigationBar: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .toolbarBackground(Color.clear, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbarColorScheme(.dark, for: .navigationBar)
        } else {
            content
                .toolbarBackground(.hidden, for: .navigationBar)
        }
    }
}

/// Frosted round toolbar button over the cover. iOS 26 already draws Liquid Glass around toolbar items.
struct GlassCircleButton: View {
    let systemImage: String
    let label: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            GlassCircleLabel(systemImage: systemImage)
        }
        .accessibilityLabel(label)
    }
}

struct GlassCircleLabel: View {
    let systemImage: String

    var body: some View {
        if #available(iOS 26.0, *) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
        } else {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(.ultraThinMaterial.opacity(0.9), in: .circle)
                .environment(\.colorScheme, .dark)
                .frame(width: 44, height: 44)
                .contentShape(.circle)
        }
    }
}

private struct DetailCover: View {
    let event: CountdownEvent

    var body: some View {
        Color.clear
            // Bleeds under side bars too, e.g. the toolbar rail on the iPhone Duo cover screen.
            .background {
                CoverBackground(imageData: event.coverImage, accentHex: event.accentHex)
                    // Oversized so the parallax shift never reveals an edge.
                    .scaleEffect(1.08)
                    .motionParallax(6)
                    .clipped()
                    .ignoresSafeArea(edges: [.top, .horizontal])
            }
            .overlay(alignment: .bottomTrailing) {
                TimelineView(.everyMinute) { context in
                    HStack(spacing: 8) {
                        ProgressRing(progress: event.progress(now: context.date), tint: .white, lineWidth: 2.5)
                            .frame(width: 18, height: 18)
                        Text(event.progress(now: context.date), format: .percent.precision(.fractionLength(0)))
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial.opacity(0.8), in: .capsule)
                    .environment(\.colorScheme, .dark)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("\(Int(event.progress(now: context.date) * 100)) percent of the way"))
                }
                .padding(16)
            }
    }
}

/// Quiet banner shown when reminders were declined; opens the app's notification settings.
private struct ReminderBanner: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                openURL(url)
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "bell.slash")
                    .foregroundStyle(Palette.coral)
                Text("Reminders are off. Turn them on so you never miss the day.")
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.muted)
            }
            .padding(14)
            .cardSurface(radius: Theme.Radius.field)
        }
        .buttonStyle(.pressable)
    }
}

#Preview {
    NavigationStack {
        EventDetailView(event: PreviewSupport.firstEvent)
    }
    .previewEnvironment()
}
