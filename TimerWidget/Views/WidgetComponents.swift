import CoreKit
import SwiftUI
import UIKit
import WidgetKit

/// Widget backdrop that follows the system appearance: warm paper glass by day, night glass by
/// night, or the event's cover photo (Pro) under a dark fade. StandBy and the tinted / clear
/// appearances remove it, so nothing important lives here.
struct WidgetSurface: View {
    var accentHex: String = AccentOption.coral.hex
    var photo: Data?

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if let photo, let image = UIImage(data: photo) {
            ZStack {
                Image(uiImage: image)
                    .widgetAccentedRenderingModeIfAvailable()
                LinearGradient(colors: [.black.opacity(0.15), .black.opacity(0.65)], startPoint: .top, endPoint: .bottom)
            }
        } else if colorScheme == .dark {
            ZStack {
                LinearGradient(colors: [Color(hex: 0x24222B), Palette.night], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Palette.accent(hex: accentHex).opacity(0.28), .clear],
                               center: .topTrailing, startRadius: 0, endRadius: 180)
            }
        } else {
            ZStack {
                LinearGradient(colors: [.white, Color(hex: 0xF6F4EF)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Palette.accent(hex: accentHex).opacity(0.16), .clear],
                               center: .topTrailing, startRadius: 0, endRadius: 180)
            }
        }
    }
}

private extension Image {
    /// iOS 18 tinted mode: photos fade to a soft monochrome instead of a flat tint.
    @ViewBuilder
    func widgetAccentedRenderingModeIfAvailable() -> some View {
        if #available(iOS 18.0, *) {
            resizable().widgetAccentedRenderingMode(.desaturated).scaledToFill()
        } else {
            resizable().scaledToFill()
        }
    }
}

extension View {
    /// Cover photos always read as dark, whatever the system appearance.
    func widgetPhotoScheme(_ hasPhoto: Bool) -> some View {
        modifier(PhotoScheme(hasPhoto: hasPhoto))
    }
}

private struct PhotoScheme: ViewModifier {
    let hasPhoto: Bool
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.environment(\.colorScheme, hasPhoto ? .dark : colorScheme)
    }
}

/// True in StandBy (and other places that strip the background) while still in full colour.
struct StandByReader<Content: View>: View {
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    @Environment(\.widgetRenderingMode) private var renderingMode
    @ViewBuilder let content: (Bool) -> Content

    var body: some View {
        content(!showsBackground && renderingMode == .fullColor)
    }
}

/// Caps label.
struct WidgetLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(.secondary)
            .lineLimit(1)
    }
}

/// "45 days" in rounded digits. Coral within a week, gold for count-ups; the digits are the
/// accented layer in tinted mode.
struct WidgetNumber: View {
    let phase: CountdownPhase
    var size: CGFloat = 44
    var unit: LocalizedStringKey?

    var body: some View {
        if phase == .today {
            Text("Today")
                .font(.system(size: size * 0.7, weight: .bold, design: .rounded))
                .foregroundStyle(Palette.coral)
                .widgetAccentable()
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(phase.days, format: .number)
                    .font(.system(size: size, weight: .bold, design: .rounded))
                    .tracking(-size * 0.03)
                    .monospacedDigit()
                    .foregroundStyle(color)
                    .contentTransition(.numericText(value: Double(phase.days)))
                    .widgetAccentable()
                Text(unit ?? phase.listUnit)
                    .font(.system(size: max(size * 0.25, 10), weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
    }

    private var color: AnyShapeStyle {
        switch phase {
        case .upcoming(let days) where days <= CountdownPhase.hotDays: AnyShapeStyle(Palette.coral)
        case .counting: AnyShapeStyle(Palette.gold)
        case .passed: AnyShapeStyle(.secondary)
        default: AnyShapeStyle(.primary)
        }
    }
}

/// "09:40:59 left today" (countdown) or "14:36:32 today" (count-up), ticked by the system
/// without spending the widget's refresh budget.
struct WidgetSecondsLine: View {
    let event: EventSnapshot
    let date: Date

    var body: some View {
        let start = Calendar.current.startOfDay(for: date)
        let end = CalendarDay.nextMidnight(after: date)
        switch event.phase(now: date) {
        case .upcoming where event.kind == .countdown:
            Text("\(Text(timerInterval: date...end, countsDown: true)) left today")
        case .counting:
            Text("\(Text(timerInterval: start...end, countsDown: false)) today")
        default:
            Text(EventFormat.monthDay(event.nextOccurrence(now: date)))
        }
    }
}

struct ProLockedOverlay: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "lock.fill")
                .font(.system(size: 16, weight: .semibold))
            Text("Unlock with Pro")
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(Palette.gold)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black.opacity(0.35))
    }
}

struct EmptyWidgetView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: "plus.circle.fill")
                .font(.system(size: 26))
                .foregroundStyle(Palette.coral)
                .widgetAccentable()
            Spacer()
            Text("Add your first day")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary)
            Text("Open Milestone")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(DeepLink.newEvent.url)
    }
}
