import CoreKit
import PhotosUI
import SwiftData
import SwiftUI

/// One screen, done: title, date, direction, repeat and accent up front; the rest folded away.
struct EventEditorView: View {
    enum Mode {
        case create
        case edit(CountdownEvent)
    }

    let mode: Mode

    @Environment(\.dismiss) private var dismiss
    @Environment(EventService.self) private var eventService
    @Environment(ProStore.self) private var proStore

    @State private var draft: EventDraft
    @State private var isDatePickerExpanded = false
    @State private var showsMoreOptions = false
    @State private var showsPaywall = false
    @State private var isSaving = false
    @FocusState private var focusedField: Field?

    private enum Field {
        case title
        case location
        case note
    }

    init(mode: Mode, template: EventTemplate? = nil) {
        self.mode = mode
        switch mode {
        case .create:
            _draft = State(initialValue: template.map { EventDraft(template: $0) } ?? EventDraft())
        case .edit(let event):
            _draft = State(initialValue: EventDraft(event: event))
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                header

                PillSegmentedControl(selection: $draft.kind, options: [
                    .init(value: .countdown, title: "Countdown ↓"),
                    .init(value: .countup, title: "Count up ↑"),
                ])
                .padding(.top, 6)
                .padding(.bottom, 4)

                titleField
                dateField
                if draft.kind == .countdown {
                    repeatField
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
                accentField
                coverField
                moreOptions

                Button(isEditing ? "Save Changes" : "Add Event", action: save)
                    .buttonStyle(.primary())
                    .disabled(!draft.isValid || isSaving)
                    .padding(.top, 8)

                if !isEditing && !proStore.isPro {
                    Text("Free plan · \(min(eventService.eventCount + 1, ProAccess.freeEventLimit)) of \(ProAccess.freeEventLimit) events used")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.muted)
                        .frame(maxWidth: .infinity)
                }

                Button("Cancel") { dismiss() }
                    .buttonStyle(.primary(.quiet))
            }
            .padding(.horizontal, Theme.Spacing.screen)
            .padding(.top, 20)
            .padding(.bottom, 24)
            .readableWidth()
            .animation(Theme.Motion.standard, value: draft.kind)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(Palette.paper.ignoresSafeArea())
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.paper)
        .presentationCornerRadius(28)
        .sheet(isPresented: $showsPaywall) { PaywallView() }
        .onAppear {
            if !isEditing { focusedField = .title }
        }
    }

    private var isEditing: Bool {
        if case .edit = mode { true } else { false }
    }

    // MARK: Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(isEditing ? "Edit Event" : "New Event")
                .font(.system(size: 28, weight: .bold))
                .tracking(-0.5)
                .foregroundStyle(Palette.ink)
            Text("One screen. Done.")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Palette.muted)
        }
    }

    private var titleField: some View {
        EditorField("Title") {
            TextField("", text: $draft.title, prompt: Text("e.g. Kyoto Wedding").foregroundStyle(Palette.placeholder))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Palette.ink)
                .focused($focusedField, equals: .title)
                .submitLabel(.done)
        }
        .onTapGesture { focusedField = .title }
    }

    private var dateField: some View {
        EditorField(draft.kind == .countdown ? "Date" : "Started on") {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    focusedField = nil
                    withAnimation(Theme.Motion.standard) { isDatePickerExpanded.toggle() }
                } label: {
                    HStack {
                        Text(EventFormat.shortDate(draft.date))
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Palette.ink)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.muted)
                            .rotationEffect(.degrees(isDatePickerExpanded ? 180 : 0))
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)

                if isDatePickerExpanded {
                    DatePicker("Date", selection: $draft.date, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .tint(Palette.coral)
                        .transition(.opacity)
                }

                if draft.kind == .countdown {
                    DateShortcutRow(date: $draft.date)
                }
            }
        }
    }

    private var coverField: some View {
        EditorField("Cover · optional") {
            CoverPickerRow(imageData: $draft.coverImage, accentHex: draft.accentHex, isLocked: !proStore.isPro) {
                showsPaywall = true
            }
        }
    }

    private var repeatField: some View {
        EditorField("Repeat") {
            Toggle(isOn: $draft.repeatYearly) {
                Text(draft.repeatYearly ? "Every year · anniversary" : "Once")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                    .contentTransition(.opacity)
            }
            .tint(Palette.coral)
        }
    }

    private var accentField: some View {
        EditorField("Accent") {
            HStack(spacing: 14) {
                ForEach(Array(AccentOption.all.enumerated()), id: \.element.id) { index, option in
                    let isLocked = !proStore.isPro && index >= ProAccess.freeAccentCount
                    AccentDot(option: option, isSelected: draft.accentHex == option.hex, isLocked: isLocked) {
                        if isLocked {
                            showsPaywall = true
                        } else {
                            withAnimation(Theme.Motion.press) { draft.accentHex = option.hex }
                        }
                    }
                }
            }
            .padding(.top, 6)
            .sensoryFeedback(.selection, trigger: draft.accentHex)
        }
    }

    private var moreOptions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(Theme.Motion.standard) { showsMoreOptions.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Text("More options")
                    Image(systemName: "chevron.down")
                        .rotationEffect(.degrees(showsMoreOptions ? 180 : 0))
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.muted)
                .padding(.vertical, 6)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)

            if showsMoreOptions {
                VStack(spacing: 10) {
                    EditorField("Icon") {
                        EmojiPicker(selection: $draft.emoji)
                    }
                    EditorField("Location") {
                        TextField("", text: $draft.location, prompt: Text("e.g. Kyoto, JP").foregroundStyle(Palette.placeholder))
                            .font(.system(size: 16, weight: .medium))
                            .focused($focusedField, equals: .location)
                    }
                    EditorField("Note") {
                        TextField("", text: $draft.note, prompt: Text("Why this day matters").foregroundStyle(Palette.placeholder), axis: .vertical)
                            .font(.system(size: 16))
                            .lineLimit(1...4)
                            .focused($focusedField, equals: .note)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    // MARK: Actions

    private func save() {
        guard draft.isValid, !isSaving else { return }
        isSaving = true
        Task {
            switch mode {
            case .create:
                await eventService.create(from: draft)
            case .edit(let event):
                await eventService.update(event, with: draft)
            }
            dismiss()
        }
    }
}

/// Loads an event by id for editing (used by router sheets).
struct EventEditorScreen: View {
    @Query private var matches: [CountdownEvent]

    init(eventID: UUID) {
        _matches = Query(filter: #Predicate<CountdownEvent> { $0.id == eventID })
    }

    var body: some View {
        if let event = matches.first {
            EventEditorView(mode: .edit(event))
        } else {
            ContentUnavailableView("Event not found", systemImage: "calendar.badge.exclamationmark")
        }
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            EventEditorView(mode: .create)
        }
        .previewEnvironment()
}
