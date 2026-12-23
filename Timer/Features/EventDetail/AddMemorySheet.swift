import CoreKit
import PhotosUI
import SwiftUI
import UIKit

struct AddMemorySheet: View {
    let event: CountdownEvent

    @Environment(\.dismiss) private var dismiss
    @Environment(EventService.self) private var eventService

    @State private var text = ""
    @State private var photo: Data?
    @State private var pickerItem: PhotosPickerItem?
    @FocusState private var isTextFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Add Memory")
                    .font(.system(size: 28, weight: .bold))
                    .tracking(-0.5)
                Text("\(event.emoji) \(event.title)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.muted)
            }

            EditorField("Note") {
                TextField("", text: $text, prompt: Text("What happened today?").foregroundStyle(Palette.placeholder), axis: .vertical)
                    .font(.system(size: 16))
                    .lineLimit(3...8)
                    .focused($isTextFocused)
            }

            EditorField("Photo") {
                VStack(alignment: .leading, spacing: 10) {
                    if let photo, let image = UIImage(data: photo) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 160)
                            .clipShape(.rect(cornerRadius: 10, style: .continuous))
                    }
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label(photo == nil ? "Choose Photo" : "Replace Photo", systemImage: "photo")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Palette.coral)
                    }
                }
                .padding(.top, 4)
            }

            Spacer(minLength: 0)

            Button("Save Memory") {
                eventService.addMemory(text: text.trimmingCharacters(in: .whitespacesAndNewlines), photo: photo, to: event)
                dismiss()
            }
            .buttonStyle(.primary())
            .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && photo == nil)

            Button("Cancel") { dismiss() }
                .buttonStyle(.primary(.quiet))
        }
        .padding(.horizontal, Theme.Spacing.screen)
        .padding(.top, 24)
        .readableWidth()
        .background(Palette.paper.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.paper)
        .onAppear { isTextFocused = true }
        .task(id: pickerItem) {
            guard let pickerItem,
                  let raw = try? await pickerItem.loadTransferable(type: Data.self) else { return }
            let compressed = await Task.detached(priority: .userInitiated) {
                ImageCompressor.jpegData(from: raw)
            }.value
            withAnimation { photo = compressed }
        }
    }
}
