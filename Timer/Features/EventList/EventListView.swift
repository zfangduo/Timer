import CoreKit
import SwiftData
import SwiftUI

struct EventListView: View {
    enum Filter: Hashable {
        case countdown
        case since
    }

    /// Set in a stack: rows push the detail with a zoom transition.
    private let zoomNamespace: Namespace.ID?
    /// Set in a split view: rows select instead of push.
    private let selectedEventID: UUID?
    private let onSelect: ((UUID) -> Void)?

    init(zoomNamespace: Namespace.ID) {
        self.zoomNamespace = zoomNamespace
        self.selectedEventID = nil
        self.onSelect = nil
    }

    init(selectedEventID: UUID?, onSelect: @escaping (UUID) -> Void) {
        self.zoomNamespace = nil
        self.selectedEventID = selectedEventID
        self.onSelect = onSelect
    }

    @Environment(AppRouter.self) private var router
    @Environment(ProStore.self) private var proStore
    @Environment(EventService.self) private var eventService

    @Query private var events: [CountdownEvent]
    @State private var filter: Filter = .countdown
    @State private var pendingDelete: CountdownEvent?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Ticks each minute so counts and ordering roll over at midnight.
        TimelineView(.everyMinute) { context in
            content(now: context.date)
        }
        .background(Palette.paper.ignoresSafeArea())
        .overlay(alignment: .bottom) {
            FloatingAddButton(isBreathing: events.isEmpty && !reduceMotion, action: addEvent)
                .padding(.bottom, 12)
        }
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog(
            "Delete this event?",
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible,
            presenting: pendingDelete
        ) { event in
            Button("Delete “\(event.title)”", role: .destructive) {
                router.path.removeAll { $0 == event.id }
                withAnimation(Theme.Motion.standard) { eventService.delete(event) }
            }
        } message: { _ in
            Text("Its memories will be deleted too.")
        }
    }

    private func content(now: Date) -> some View {
        let sorted = events.sortedForDisplay(now: now)
        let countdowns = sorted.filter { $0.kind == .countdown }
        let nextUp = countdowns.first { $0.dayOffset(now: now) >= 0 }
        let upcoming = countdowns.filter { $0.dayOffset(now: now) >= 0 && $0.id != nextUp?.id }
        let passed = countdowns.filter { $0.dayOffset(now: now) < 0 }
        let countups = sorted.filter { $0.kind == .countup }

        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                EventListHeader(now: now, isPro: proStore.isPro) {
                    router.sheet = .paywall
                }

                if events.isEmpty {
                    EmptyStateView(onTemplate: addEvent(from:))
                        .transition(.opacity)
                } else {
                    if let nextUp {
                        selectable(nextUp) { NextUpCard(event: nextUp) }
                            .padding(.top, 16)
                    }

                    PillSegmentedControl(selection: $filter, options: [
                        .init(value: .countdown, title: "Countdown"),
                        .init(value: .since, title: "Since"),
                    ])
                    .padding(.top, 16)

                    switch filter {
                    case .countdown:
                        if upcoming.isEmpty && passed.isEmpty {
                            SectionEmptyView(filter: .countdown, hasNextUp: nextUp != nil)
                        }
                        section("Upcoming", events: upcoming, now: now)
                        section("Passed", events: passed, now: now)
                    case .since:
                        if countups.isEmpty {
                            SectionEmptyView(filter: .since, hasNextUp: false)
                        }
                        section("Counting up", events: countups, now: now)
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.screen)
            .padding(.bottom, 120)
            .animation(Theme.Motion.standard, value: filter)
            .animation(Theme.Motion.standard, value: sorted.map(\.id))
        }
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, events: [CountdownEvent], now: Date) -> some View {
        if !events.isEmpty {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                Text(events.count, format: .number)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.muted)
            }
            .padding(.top, 22)
            .padding(.bottom, 10)
            .accessibilityAddTraits(.isHeader)

            LazyVStack(spacing: Theme.Spacing.cardGap) {
                ForEach(events) { event in
                    selectable(event) { EventCardView(event: event, now: now) }
                }
            }
        }
    }

    /// Pushes with a zoom in a stack, selects in a split view. Long-press offers pin, edit and delete.
    private func selectable(_ event: CountdownEvent, @ViewBuilder label: () -> some View) -> some View {
        let isSelected = event.id == selectedEventID
        let card = label()
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                        .strokeBorder(Palette.accent(hex: event.accentHex), lineWidth: 1.5)
                }
            }

        return Group {
            if let onSelect {
                Button { onSelect(event.id) } label: { card }
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
            } else if let zoomNamespace {
                NavigationLink(value: event.id) { card }
                    .zoomTransitionSource(id: event.id, in: zoomNamespace)
            }
        }
        .buttonStyle(.pressable)
        .contextMenu {
            Button(event.isPinned ? "Unpin" : "Pin", systemImage: event.isPinned ? "pin.slash" : "pin") {
                eventService.togglePin(event)
            }
            Button("Edit", systemImage: "pencil") {
                router.sheet = .editEvent(event.id)
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                pendingDelete = event
            }
        }
    }

    private func addEvent(from template: EventTemplate) {
        router.presentNewEvent(canCreate: eventService.canCreateEvent(isPro: proStore.isPro), template: template)
    }

    private func addEvent() {
        router.presentNewEvent(canCreate: eventService.canCreateEvent(isPro: proStore.isPro))
    }
}

private struct EventListHeader: View {
    let now: Date
    let isPro: Bool
    let onProTap: () -> Void

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Milestone")
                    .font(.screenTitle)
                    .tracking(-0.6)
                    .foregroundStyle(Palette.ink)
                Text("\(now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())) · Days that matter")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.muted)
            }
            Spacer()
            if isPro {
                Text("PRO")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Palette.gold)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .overlay(Capsule().strokeBorder(Palette.gold.opacity(0.5), lineWidth: 1))
                    .padding(.top, 10)
            } else {
                Button(action: onProTap) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.gold)
                        .frame(width: 38, height: 38)
                        .background(Palette.card, in: .circle)
                        .shadow(color: Palette.ink.opacity(0.06), radius: 3, y: 2)
                        .frame(width: 44, height: 44)
                        .contentShape(.circle)
                }
                .buttonStyle(.pressable)
                .padding(.top, 6)
                .accessibilityLabel("Milestone Pro")
            }
        }
        .padding(.top, 8)
    }
}

#Preview {
    @Previewable @Namespace var zoom
    NavigationStack {
        EventListView(zoomNamespace: zoom)
    }
    .previewEnvironment()
}
