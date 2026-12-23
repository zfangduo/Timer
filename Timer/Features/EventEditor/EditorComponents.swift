import CoreKit
import PhotosUI
import SwiftUI

/// White field card with a small caps caption, as in the design's add sheet.
struct EditorField<Content: View>: View {
    let caption: LocalizedStringKey
    @ViewBuilder let content: Content

    init(_ caption: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.caption = caption
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(caption)
                .capsLabelStyle()
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .cardSurface(radius: Theme.Radius.field)
    }
}

struct AccentDot: View {
    let option: AccentOption
    let isSelected: Bool
    let isLocked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(option.color)
                .frame(width: 30, height: 30)
                .overlay(Circle().strokeBorder(.black.opacity(0.08), lineWidth: 1))
                .overlay {
                    if isLocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                }
                .padding(3)
                .overlay {
                    Circle()
                        .strokeBorder(Palette.ink, lineWidth: 2)
                        .opacity(isSelected ? 1 : 0)
                        .scaleEffect(isSelected ? 1 : 0.8)
                }
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.circle)
        }
        .buttonStyle(PressableCardStyle(scale: 0.9))
        .accessibilityLabel(Text(option.name))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct EmojiPicker: View {
    @Binding var selection: String

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 8)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(EventDraft.emojiChoices, id: \.self) { emoji in
                Button {
                    withAnimation(Theme.Motion.press) { selection = emoji }
                } label: {
                    Text(emoji)
                        .font(.system(size: 22))
                        .frame(width: 36, height: 36)
                        .background(
                            selection == emoji ? Palette.segmentTrack : .clear,
                            in: .rect(cornerRadius: 10, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 4)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// Tomorrow · This weekend · In 100 days · Next year.
struct DateShortcutRow: View {
    @Binding var date: Date

    private enum Shortcut: CaseIterable {
        case tomorrow, weekend, hundredDays, nextYear

        var title: LocalizedStringKey {
            switch self {
            case .tomorrow: "Tomorrow"
            case .weekend: "This weekend"
            case .hundredDays: "In 100 days"
            case .nextYear: "Next year"
            }
        }

        func date(from now: Date, calendar: Calendar = .current) -> Date {
            let today = calendar.startOfDay(for: now)
            switch self {
            case .tomorrow:
                return calendar.date(byAdding: .day, value: 1, to: today) ?? today
            case .weekend:
                let saturday = DateComponents(weekday: 7)
                if calendar.component(.weekday, from: today) == 7 { return today }
                return calendar.nextDate(after: today, matching: saturday, matchingPolicy: .nextTime) ?? today
            case .hundredDays:
                return calendar.date(byAdding: .day, value: 100, to: today) ?? today
            case .nextYear:
                return calendar.date(byAdding: .year, value: 1, to: today) ?? today
            }
        }
    }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(Shortcut.allCases, id: \.self) { shortcut in
                    let target = shortcut.date(from: .now)
                    let isSelected = Calendar.current.isDate(target, inSameDayAs: date)
                    Button {
                        withAnimation(Theme.Motion.press) { date = target }
                    } label: {
                        Text(shortcut.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(isSelected ? .white : Palette.inkSoft)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(isSelected ? Palette.coral : Palette.segmentTrack, in: .capsule)
                            .frame(minHeight: 44)
                            .contentShape(.capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
        .sensoryFeedback(.selection, trigger: date)
    }
}

/// Picks, compresses and previews a cover photo. Photo covers are a Pro feature.
struct CoverPickerRow: View {
    @Binding var imageData: Data?
    let accentHex: String
    var isLocked = false
    var onLocked: () -> Void = {}

    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        HStack(spacing: 12) {
            CoverBackground(imageData: imageData, accentHex: accentHex, showsStars: false)
                .frame(width: 64, height: 44)
                .clipShape(.rect(cornerRadius: 8, style: .continuous))

            if isLocked {
                Button(action: onLocked) {
                    Label("Choose Photo", systemImage: "lock.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.goldText)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            } else {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Text(imageData == nil ? "Choose Photo" : "Replace Photo")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.coral)
                        .frame(minHeight: 44)
                }
            }

            Spacer()

            if imageData != nil {
                Button("Remove", role: .destructive) {
                    withAnimation { imageData = nil }
                }
                .font(.system(size: 14, weight: .medium))
            }
        }
        .padding(.top, 4)
        .task(id: pickerItem) {
            guard let pickerItem,
                  let raw = try? await pickerItem.loadTransferable(type: Data.self) else { return }
            let compressed = await Task.detached(priority: .userInitiated) {
                ImageCompressor.jpegData(from: raw)
            }.value
            withAnimation { imageData = compressed }
        }
    }
}
