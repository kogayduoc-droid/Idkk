import Foundation
import UIKit

/// Quản lý ảnh nền tuỳ chọn do người dùng chọn từ Thư viện Ảnh (lưu bền vững trong Documents).
@MainActor
final class CustomWallpaperStore: ObservableObject {
    static let shared = CustomWallpaperStore()

    @Published private(set) var image: UIImage?

    private let fileURL: URL

    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        self.fileURL = docs.appendingPathComponent("custom_wallpaper.jpg")
        loadFromDisk()
    }

    func save(data: Data) {
        guard let rawImage = UIImage(data: data) else { return }
        let resized = downscaleIfNeeded(rawImage, maxDimension: 1800)
        if let jpeg = resized.jpegData(compressionQuality: 0.86) {
            try? jpeg.write(to: fileURL, options: .atomic)
            self.image = UIImage(data: jpeg) ?? resized
        } else {
            self.image = resized
        }
    }

    func clear() {
        try? FileManager.default.removeItem(at: fileURL)
        self.image = nil
    }

    private func loadFromDisk() {
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL),
              let img = UIImage(data: data) else {
            self.image = nil
            return
        }
        self.image = img
    }

    private func downscaleIfNeeded(_ img: UIImage, maxDimension: CGFloat) -> UIImage {
        let maxSide = max(img.size.width, img.size.height)
        guard maxSide > maxDimension else { return img }
        let scale = maxDimension / maxSide
        let newSize = CGSize(width: img.size.width * scale, height: img.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            img.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
