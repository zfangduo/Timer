import Foundation
import UIKit

enum ImageCompressor {
    /// Downscales and re-encodes picked photos so covers and memories stay small enough to sync.
    nonisolated static func jpegData(from data: Data, maxDimension: CGFloat = 1200, quality: CGFloat = 0.75) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, maxDimension / longest)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: quality)
    }

    /// Widget-sized cover, comfortably under the 200KB widget memory guideline.
    nonisolated static func thumbnail(from data: Data?) -> Data? {
        data.flatMap { jpegData(from: $0, maxDimension: 360, quality: 0.7) }
    }
}
