import Foundation
import SwiftUI

/// Dấu trang hiển thị trên Trang bắt đầu (Start Page) và quản lý Bookmarks
struct BookmarkItem: Codable, Identifiable, Equatable {
    let id: UUID
    var title: String
    var urlString: String
    var accentHex: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        urlString: String,
        accentHex: String = "#3B82F6",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.urlString = urlString
        self.accentHex = accentHex
        self.createdAt = createdAt
    }

    var host: String {
        URL(string: urlString)?.host?
            .replacingOccurrences(of: "^www\\.", with: "", options: .regularExpression)
            ?? urlString
    }

    var monogram: String {
        let base = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if let first = base.first {
            return String(first).uppercased()
        }
        return String(host.first ?? "W").uppercased()
    }

    var tintColor: Color {
        Color(hex: accentHex) ?? .accentColor
    }

    static let defaults: [BookmarkItem] = [
        BookmarkItem(title: "Google", urlString: "https://www.google.com", accentHex: "#4285F4"),
        BookmarkItem(title: "YouTube", urlString: "https://m.youtube.com", accentHex: "#EF4444"),
        BookmarkItem(title: "Facebook", urlString: "https://m.facebook.com", accentHex: "#1877F2"),
        BookmarkItem(title: "TikTok", urlString: "https://www.tiktok.com", accentHex: "#111827"),
        BookmarkItem(title: "Wikipedia", urlString: "https://vi.wikipedia.org", accentHex: "#6366F1"),
        BookmarkItem(title: "GitHub", urlString: "https://github.com", accentHex: "#334155"),
        BookmarkItem(title: "Reddit", urlString: "https://www.reddit.com", accentHex: "#F97316"),
        BookmarkItem(title: "Shopee", urlString: "https://shopee.vn", accentHex: "#EA580C")
    ]
}

/// Một mục lịch sử duyệt web (không ghi lại cho tab Ẩn danh)
struct HistoryEntry: Codable, Identifiable, Equatable {
    let id: UUID
    var title: String
    var urlString: String
    var visitedAt: Date

    init(id: UUID = UUID(), title: String, urlString: String, visitedAt: Date = Date()) {
        self.id = id
        self.title = title
        self.urlString = urlString
        self.visitedAt = visitedAt
    }

    var host: String {
        URL(string: urlString)?.host?
            .replacingOccurrences(of: "^www\\.", with: "", options: .regularExpression)
            ?? urlString
    }
}

/// Tab đã đóng gần đây để mở lại nhanh (kiểu Orion)
struct ClosedTabRecord: Codable, Identifiable, Equatable {
    let id: UUID
    let config: BrowserTabConfig
    let closedAt: Date

    init(id: UUID = UUID(), config: BrowserTabConfig, closedAt: Date = Date()) {
        self.id = id
        self.config = config
        self.closedAt = closedAt
    }
}

extension Color {
    init?(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard cleaned.count == 6, let intVal = UInt64(cleaned, radix: 16) else { return nil }
        let r = Double((intVal >> 16) & 0xFF) / 255.0
        let g = Double((intVal >> 8) & 0xFF) / 255.0
        let b = Double(intVal & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}
