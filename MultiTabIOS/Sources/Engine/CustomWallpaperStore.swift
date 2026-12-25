import AVFoundation
import Foundation
import ImageIO
import SwiftUI
import UIKit
import UniformTypeIdentifiers

enum CustomWallpaperMediaType: String, Codable {
    case none
    case image
    case gif
    case video
}

/// Quản lý hình nền tuỳ chọn từ Thư viện Ảnh hỗ trợ đầy đủ: Ảnh tĩnh, Ảnh động GIF và Video lặp mượt.
@MainActor
final class CustomWallpaperStore: ObservableObject {
    static let shared = CustomWallpaperStore()

    @Published private(set) var mediaType: CustomWallpaperMediaType = .none
    @Published private(set) var staticImage: UIImage?
    @Published private(set) var gifData: Data?
    @Published private(set) var videoURL: URL?

    var hasCustomMedia: Bool {
        mediaType != .none
    }

    private let docsDir: URL
    private let imageFileURL: URL
    private let gifFileURL: URL
    private let videoFileURL: URL
    private let typeKey = "multitab.customWallpaperType.v1"

    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        self.docsDir = docs
        self.imageFileURL = docs.appendingPathComponent("custom_wallpaper.jpg")
        self.gifFileURL = docs.appendingPathComponent("custom_wallpaper.gif")
        self.videoFileURL = docs.appendingPathComponent("custom_wallpaper.mp4")
        loadFromDisk()
    }

    func saveImageOrGIF(data: Data) {
        clearFilesOnly()
        if Self.isGIFData(data) {
            try? data.write(to: gifFileURL, options: .atomic)
            self.gifData = data
            self.staticImage = nil
            self.videoURL = nil
            self.mediaType = .gif
            UserDefaults.standard.set(CustomWallpaperMediaType.gif.rawValue, forKey: typeKey)
            return
        }

        guard let rawImage = UIImage(data: data) else { return }
        let resized = downscaleIfNeeded(rawImage, maxDimension: 1800)
        if let jpeg = resized.jpegData(compressionQuality: 0.86) {
            try? jpeg.write(to: imageFileURL, options: .atomic)
            self.staticImage = UIImage(data: jpeg) ?? resized
        } else {
            self.staticImage = resized
        }
        self.gifData = nil
        self.videoURL = nil
        self.mediaType = .image
        UserDefaults.standard.set(CustomWallpaperMediaType.image.rawValue, forKey: typeKey)
    }

    func saveVideo(from sourceURL: URL) {
        clearFilesOnly()
        let ext = sourceURL.pathExtension.isEmpty ? "mp4" : sourceURL.pathExtension.lowercased()
        let target = docsDir.appendingPathComponent("custom_wallpaper.\(ext)")
        try? FileManager.default.removeItem(at: target)
        do {
            try FileManager.default.copyItem(at: sourceURL, to: target)
            self.videoURL = target
            self.staticImage = nil
            self.gifData = nil
            self.mediaType = .video
            UserDefaults.standard.set(CustomWallpaperMediaType.video.rawValue, forKey: typeKey)
            UserDefaults.standard.set(target.lastPathComponent, forKey: "\(typeKey).videoName")
        } catch {
            self.mediaType = .none
        }
    }

    func clear() {
        clearFilesOnly()
        staticImage = nil
        gifData = nil
        videoURL = nil
        mediaType = .none
        UserDefaults.standard.removeObject(forKey: typeKey)
        UserDefaults.standard.removeObject(forKey: "\(typeKey).videoName")
    }

    private func clearFilesOnly() {
        try? FileManager.default.removeItem(at: imageFileURL)
        try? FileManager.default.removeItem(at: gifFileURL)
        try? FileManager.default.removeItem(at: videoFileURL)
        if let savedName = UserDefaults.standard.string(forKey: "\(typeKey).videoName") {
            try? FileManager.default.removeItem(at: docsDir.appendingPathComponent(savedName))
        }
    }

    private func loadFromDisk() {
        let savedRaw = UserDefaults.standard.string(forKey: typeKey)
        let savedType = savedRaw.flatMap(CustomWallpaperMediaType.init(rawValue:)) ?? .none

        switch savedType {
        case .gif:
            if let data = try? Data(contentsOf: gifFileURL) {
                gifData = data
                mediaType = .gif
                return
            }
        case .video:
            let fileName = UserDefaults.standard.string(forKey: "\(typeKey).videoName") ?? "custom_wallpaper.mp4"
            let url = docsDir.appendingPathComponent(fileName)
            if FileManager.default.fileExists(atPath: url.path) {
                videoURL = url
                mediaType = .video
                return
            }
        case .image:
            if let data = try? Data(contentsOf: imageFileURL), let img = UIImage(data: data) {
                staticImage = img
                mediaType = .image
                return
            }
        case .none:
            // Tương thích bản cũ nếu đã lưu custom_wallpaper.jpg
            if let data = try? Data(contentsOf: imageFileURL), let img = UIImage(data: data) {
                staticImage = img
                mediaType = .image
                return
            }
        }
        mediaType = .none
    }

    private static func isGIFData(_ data: Data) -> Bool {
        guard data.count >= 6 else { return false }
        let header = String(data: data.prefix(6), encoding: .ascii)
        return header == "GIF87a" || header == "GIF89a"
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

/// Transferable để tải Video trực tiếp từ PhotosPicker thành file tạm an toàn.
struct PickedVideoMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let ext = received.file.pathExtension.isEmpty ? "mp4" : received.file.pathExtension
            let tempCopy = FileManager.default.temporaryDirectory
                .appendingPathComponent("picked_wallpaper_\(UUID().uuidString).\(ext)")
            try? FileManager.default.removeItem(at: tempCopy)
            try FileManager.default.copyItem(at: received.file, to: tempCopy)
            return PickedVideoMovie(url: tempCopy)
        }
    }
}

/// Trình phát GIF gốc dùng ImageIO + UIImageView, không cần thư viện ngoài.
struct AnimatedGIFView: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> UIImageView {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.image = Self.decodeAnimatedGIF(data: data)
        return iv
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {
        if context.coordinator.lastHash != data.hashValue {
            context.coordinator.lastHash = data.hashValue
            uiView.image = Self.decodeAnimatedGIF(data: data)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var lastHash: Int = 0
    }

    private static func decodeAnimatedGIF(data: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return UIImage(data: data)
        }
        let count = CGImageSourceGetCount(source)
        guard count > 1 else {
            return UIImage(data: data)
        }
        var frames: [UIImage] = []
        var totalDuration: Double = 0
        let maxFrames = min(count, 120)
        for i in 0..<maxFrames {
            if let cgImg = CGImageSourceCreateImageAtIndex(source, i, nil) {
                frames.append(UIImage(cgImage: cgImg))
                var delay = 0.08
                if let props = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [CFString: Any],
                   let gifProps = props[kCGImagePropertyGIFDictionary] as? [CFString: Any] {
                    if let unclamped = gifProps[kCGImagePropertyGIFUnclampedDelayTime] as? Double, unclamped > 0.01 {
                        delay = unclamped
                    } else if let clamped = gifProps[kCGImagePropertyGIFDelayTime] as? Double, clamped > 0.01 {
                        delay = clamped
                    }
                }
                totalDuration += delay
            }
        }
        guard !frames.isEmpty else { return UIImage(data: data) }
        return UIImage.animatedImage(with: frames, duration: max(0.2, totalDuration))
    }
}

/// Trình phát Video làm hình nền lặp vô tận mượt mà (tắt tiếng, không ngắt nhạc nền).
final class LoopingVideoUIView: UIView {
    private var queuePlayer: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var playerLayer: AVPlayerLayer?
    private var currentURL: URL?

    func configure(url: URL) {
        guard currentURL != url else { return }
        currentURL = url
        playerLayer?.removeFromSuperlayer()
        queuePlayer?.pause()

        let asset = AVURLAsset(url: url)
        let item = AVPlayerItem(asset: asset)
        let player = AVQueuePlayer(playerItem: item)
        player.isMuted = true
        player.actionAtItemEnd = .none
        let looper = AVPlayerLooper(player: player, templateItem: item)

        let layer = AVPlayerLayer(player: player)
        layer.videoGravity = .resizeAspectFill
        layer.frame = bounds
        self.layer.addSublayer(layer)

        self.queuePlayer = player
        self.looper = looper
        self.playerLayer = layer
        player.play()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer?.frame = bounds
    }

    deinit {
        queuePlayer?.pause()
    }
}

struct VideoWallpaperView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> LoopingVideoUIView {
        let v = LoopingVideoUIView()
        v.clipsToBounds = true
        v.configure(url: url)
        return v
    }

    func updateUIView(_ uiView: LoopingVideoUIView, context: Context) {
        uiView.configure(url: url)
    }
}
