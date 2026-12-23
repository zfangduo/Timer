import CoreKit
import SwiftUI
import UIKit

/// Shown on a one-off countdown after its day: the day isn't deleted, it becomes a memory.
struct TurnIntoSinceCard: View {
    let event: CountdownEvent
    let onConvert: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("The day has passed")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.ink)
            Text("Keep counting from \(EventFormat.monthDay(event.targetDay())) — every day since becomes part of the story.")
                .font(.system(size: 14))
                .foregroundStyle(Palette.muted)
            Button(action: onConvert) {
                Label("Turn into “Since”", systemImage: "arrow.uturn.up")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.goldText)
                    .frame(minHeight: 44)
            }
            .buttonStyle(.pressable)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .cardSurface()
    }
}

/// Up to six memory photos in a three-column grid; the full timeline sits below.
struct MemoryPhotoGrid: View {
    let event: CountdownEvent

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)

    var body: some View {
        let photos = event.sortedMemories.compactMap { memory in
            memory.photo.map { (id: memory.id, data: $0) }
        }

        if !photos.isEmpty {
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(photos.prefix(6), id: \.id) { photo in
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            if let image = UIImage(data: photo.data) {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                            }
                        }
                        .clipShape(.rect(cornerRadius: 10, style: .continuous))
                        .accessibilityHidden(true)
                }
            }
        }
    }
}
