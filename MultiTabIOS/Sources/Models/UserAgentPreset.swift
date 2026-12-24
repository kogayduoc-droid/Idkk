import Foundation

/// Các cấu hình User-Agent cho từng tab
enum UserAgentPreset: String, Codable, CaseIterable, Identifiable {
    case mobileSafari
    case desktopSafari
    case desktopChrome
    case custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .mobileSafari: return "Di động (iPhone)"
        case .desktopSafari: return "Máy tính (Mac Safari)"
        case .desktopChrome: return "Máy tính (Chrome)"
        case .custom: return "Tuỳ chỉnh"
        }
    }

    var shortBadge: String {
        switch self {
        case .mobileSafari: return "Mobile"
        case .desktopSafari: return "Mac"
        case .desktopChrome: return "Chrome"
        case .custom: return "Custom"
        }
    }

    var systemImage: String {
        switch self {
        case .mobileSafari: return "iphone"
        case .desktopSafari: return "laptopcomputer"
        case .desktopChrome: return "desktopcomputer"
        case .custom: return "slider.horizontal.3"
        }
    }

    func resolvedUserAgent(customValue: String) -> String? {
        switch self {
        case .mobileSafari:
            return nil // Dùng mặc định WKWebView iOS
        case .desktopSafari:
            return "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        case .desktopChrome:
            return "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
        case .custom:
            let trimmed = customValue.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
    }

    var prefersDesktopContentMode: Bool {
        switch self {
        case .desktopSafari, .desktopChrome:
            return true
        case .mobileSafari, .custom:
            return false
        }
    }
}
