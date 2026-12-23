import CoreKit
import SwiftUI

/// The warm-grey segmented control from the design, with a sliding white pill.
struct PillSegmentedControl<Value: Hashable>: View {
    struct Option {
        let value: Value
        let title: LocalizedStringKey
    }

    @Binding var selection: Value
    let options: [Option]

    @Namespace private var pill

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let isSelected = option.value == selection
                Button {
                    withAnimation(Theme.Motion.standard) { selection = option.value }
                } label: {
                    Text(option.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isSelected ? Palette.ink : Palette.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(Palette.card)
                                    .shadow(color: .black.opacity(0.08), radius: 1.5, y: 1)
                                    .matchedGeometryEffect(id: "pill", in: pill)
                            }
                        }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Palette.segmentTrack, in: .rect(cornerRadius: 12, style: .continuous))
        .sensoryFeedback(.selection, trigger: selection)
    }
}
