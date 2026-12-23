import CoreKit
import SwiftUI
import UIKit

/// Event cover: the user's photo, or a dusk gradient tinted with the event accent.
/// iOS 18+ draws the default as a `MeshGradient`; iOS 17 layers radial gradients instead.
struct CoverBackground: View {
    let imageData: Data?
    let accentHex: String
    var showsStars = true

    var body: some View {
        ZStack {
            if let imageData, let image = UIImage(data: imageData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                LinearGradient(colors: [.black.opacity(0.35), .clear, .black.opacity(0.25)],
                               startPoint: .top, endPoint: .bottom)
            } else {
                DuskGradient(accent: Palette.accent(hex: accentHex))
                if showsStars { StarField() }
            }
        }
        .clipped()
    }
}

private struct DuskGradient: View {
    let accent: Color

    private static let deep = Color(hex: 0x2B2E4A)
    private static let violet = Color(hex: 0x4A3D66)
    private static let plum = Color(hex: 0x6B4A78)

    var body: some View {
        if #available(iOS 18.0, *) {
            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0, 0], [0.5, 0], [1, 0],
                    [0, 0.5], [0.55, 0.45], [1, 0.5],
                    [0, 1], [0.5, 1], [1, 1],
                ],
                colors: [
                    Self.deep, Self.deep, Self.violet,
                    Self.deep, Self.violet, Self.plum,
                    Self.violet, Self.plum, accent.opacity(0.95),
                ]
            )
        } else {
            ZStack {
                LinearGradient(colors: [Self.deep, Self.violet], startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [Self.plum.opacity(0.8), .clear], center: .trailing, startRadius: 0, endRadius: 260)
                RadialGradient(colors: [accent.opacity(0.9), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 280)
            }
        }
    }
}
