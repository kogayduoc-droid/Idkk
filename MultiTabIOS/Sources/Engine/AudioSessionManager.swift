import AVFoundation
import Foundation

/// Cấu hình AVAudioSession giúp âm thanh/video web tiếp tục phát khi chuyển app hoặc khoá màn hình (Background Audio - kiểu Orion).
enum AudioSessionManager {
    static func configure(backgroundAudioEnabled: Bool) {
        let session = AVAudioSession.sharedInstance()
        do {
            if backgroundAudioEnabled {
                try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
                try session.setActive(true)
            } else {
                try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            }
        } catch {
            // Bỏ qua lỗi cấu hình audio trên Simulator hoặc thiết bị hạn chế
        }
    }
}
