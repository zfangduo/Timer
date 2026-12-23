import CoreKit
import SwiftUI
import UIKit

/// Notes and photos along a vertical timeline, newest first.
struct MemoryTimelineView: View {
    let event: CountdownEvent

    @Environment(EventService.self) private var eventService

    var body: some View {
        let memories = event.sortedMemories

        VStack(alignment: .leading, spacing: 14) {
            Text("Memories")
                .capsLabelStyle(Palette.gold, tracking: 2)

            if memories.isEmpty {
                Text("Photos and notes you add will collect here, one day at a time.")
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.muted)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(memories.enumerated()), id: \.element.id) { index, memory in
                        MemoryRow(memory: memory, accentHex: event.accentHex, isLast: index == memories.count - 1)
                            .contextMenu {
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    withAnimation(Theme.Motion.standard) { eventService.delete(memory) }
                                }
                            }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct MemoryRow: View {
    let memory: EventMemory
    let accentHex: String
    let isLast: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Circle()
                    .fill(Palette.accent(hex: accentHex))
                    .frame(width: 9, height: 9)
                    .padding(.top, 5)
                if !isLast {
                    Rectangle()
                        .fill(Palette.line)
                        .frame(width: 1.5)
                        .frame(maxHeight: .infinity)
                }
            }
            .frame(width: 10)

            VStack(alignment: .leading, spacing: 8) {
                Text(memory.createdAt.formatted(.dateTime.month(.abbreviated).day().year()))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.muted)

                if let data = memory.photo, let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 180)
                        .clipShape(.rect(cornerRadius: Theme.Radius.field, style: .continuous))
                }

                if !memory.text.isEmpty {
                    Text(memory.text)
                        .font(.system(size: 15))
                        .foregroundStyle(Palette.ink)
                } else if memory.photo == nil {
                    Label("Moment recorded at \(memory.createdAt.formatted(date: .omitted, time: .shortened))",
                          systemImage: "camera.aperture")
                        .font(.system(size: 15))
                        .foregroundStyle(Palette.inkSoft)
                }
            }
            .padding(.bottom, isLast ? 0 : 22)
        }
    }
}
