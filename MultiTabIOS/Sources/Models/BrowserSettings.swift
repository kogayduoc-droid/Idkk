import Foundation
import SwiftUI

/// Công cụ tìm kiếm mặc định (giống Orion iOS)
enum SearchEngine: String, Codable, CaseIterable, Identifiable {
    case google
    case duckDuckGo
    case kagi
    case brave
    case bing

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .google: return "Google"
        case .duckDuckGo: return "DuckDuckGo"
        case .kagi: return "Kagi"
        case .brave: return "Brave Search"
        case .bing: return "Bing"
        }
    }

    var systemImage: String {
        switch self {
        case .google: return "magnifyingglass"
        case .duckDuckGo: return "shield.checkerboard"
        case .kagi: return "sparkles"
        case .brave: return "flame"
        case .bing: return "globe"
        }
    }

    func searchURL(for query: String) -> URL {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let template: String
        switch self {
        case .google: template = "https://www.google.com/search?q=\(encoded)"
        case .duckDuckGo: template = "https://duckduckgo.com/?q=\(encoded)"
        case .kagi: template = "https://kagi.com/search?q=\(encoded)"
        case .brave: template = "https://search.brave.com/search?q=\(encoded)"
        case .bing: template = "https://www.bing.com/search?q=\(encoded)"
        }
        return URL(string: template) ?? URL(string: "https://www.google.com")!
    }
}

/// Vị trí thanh địa chỉ & điều khiển chính (mặc định đặt dưới chuẩn Orion iOS)
enum ToolbarPosition: String, Codable, CaseIterable, Identifiable {
    case bottom
    case top

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .bottom: return "Dưới (Dễ bấm 1 tay - kiểu Orion)"
        case .top: return "Trên (Cổ điển)"
        }
    }
}

/// Giao diện sáng / tối của ứng dụng
enum AppAppearance: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "Theo hệ thống"
        case .light: return "Sáng"
        case .dark: return "Tối"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Kiểu hiển thị trình quản lý tab (Lưới ảnh chụp hoặc Danh sách gọn - kiểu Orion)
enum TabSwitcherStyle: String, Codable, CaseIterable, Identifiable {
    case thumbnails
    case list

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .thumbnails: return "Lưới ảnh thu nhỏ"
        case .list: return "Danh sách gọn"
        }
    }

    var systemImage: String {
        switch self {
        case .thumbnails: return "square.grid.2x2"
        case .list: return "list.bullet"
        }
    }
}

/// Kiểm soát mở ứng dụng ngoài khi bấm liên kết (Deep Link Control - kiểu Orion)
enum DeepLinkPolicy: String, Codable, CaseIterable, Identifiable {
    case askBeforeOpening
    case blockExternalApps
    case allowAll

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .askBeforeOpening: return "Hỏi trước khi mở app ngoài"
        case .blockExternalApps: return "Luôn chặn mở app ngoài"
        case .allowAll: return "Cho phép mở app ngoài"
        }
    }
}

/// 5 hình nền chuẩn Liquid Glass iOS 26 (nổi bật với Tím Cam Neon)
enum GlassWallpaper: String, Codable, CaseIterable, Identifiable {
    case neonSunset = "neon-sunset"
    case lightSilk = "light-silk"
    case oceanMist = "ocean-mist"
    case darkAurora = "dark-aurora"
    case privateIndigo = "private-indigo"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .neonSunset: return "Tím Cam Neon"
        case .lightSilk: return "Lụa Kính"
        case .oceanMist: return "Sương Biển"
        case .darkAurora: return "Cực Quang Đêm"
        case .privateIndigo: return "Kính Khói"
        }
    }

    var tagLabel: String {
        switch self {
        case .neonSunset: return "Neon"
        case .lightSilk: return "Sáng"
        case .oceanMist: return "Trung tính"
        case .darkAurora: return "Tối"
        case .privateIndigo: return "Riêng tư"
        }
    }

    var prefersDarkTheme: Bool {
        switch self {
        case .neonSunset, .darkAurora, .privateIndigo: return true
        case .lightSilk, .oceanMist: return false
        }
    }
}

/// Hướng chia đôi màn hình (Dọc trên iPhone, Ngang/Dọc trên iPad)
enum SplitOrientation: String, Codable, CaseIterable, Identifiable {
    case vertical
    case horizontal

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .vertical: return "Chia dọc (Trên / Dưới)"
        case .horizontal: return "Chia ngang (Trái / Phải)"
        }
    }
}

/// Cài đặt toàn cục của trình duyệt
struct BrowserPreferences: Codable, Equatable {
    var searchEngine: SearchEngine = .google
    var toolbarPosition: ToolbarPosition = .bottom
    var showTopTabStrip: Bool = false
    var appearance: AppAppearance = .dark
    var wallpaper: GlassWallpaper = .neonSunset
    var animatedWallpaper: Bool = true
    var useCustomPhotoWallpaper: Bool = false
    var splitOrientation: SplitOrientation = .vertical
    var adBlockerEnabledByDefault: Bool = true
    var forceWebDarkModeGlobal: Bool = false
    var backgroundAudioEnabled: Bool = true
    var deepLinkPolicy: DeepLinkPolicy = .askBeforeOpening
    var tabSwitcherStyle: TabSwitcherStyle = .thumbnails
    var hapticFeedbackEnabled: Bool = true
    var defaultIsolationMode: SessionIsolationMode = .isolated

    // Tuỳ chọn hiển thị Màn hình chính (Start Page)
    var startShowClock: Bool = true
    var startShowQuickActions: Bool = true
    var startShowFavorites: Bool = true
    var startShowRecentHistory: Bool = true

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        searchEngine = try c.decodeIfPresent(SearchEngine.self, forKey: .searchEngine) ?? .google
        toolbarPosition = try c.decodeIfPresent(ToolbarPosition.self, forKey: .toolbarPosition) ?? .bottom
        showTopTabStrip = try c.decodeIfPresent(Bool.self, forKey: .showTopTabStrip) ?? false
        appearance = try c.decodeIfPresent(AppAppearance.self, forKey: .appearance) ?? .dark
        wallpaper = try c.decodeIfPresent(GlassWallpaper.self, forKey: .wallpaper) ?? .neonSunset
        animatedWallpaper = try c.decodeIfPresent(Bool.self, forKey: .animatedWallpaper) ?? true
        useCustomPhotoWallpaper = try c.decodeIfPresent(Bool.self, forKey: .useCustomPhotoWallpaper) ?? false
        splitOrientation = try c.decodeIfPresent(SplitOrientation.self, forKey: .splitOrientation) ?? .vertical
        adBlockerEnabledByDefault = try c.decodeIfPresent(Bool.self, forKey: .adBlockerEnabledByDefault) ?? true
        forceWebDarkModeGlobal = try c.decodeIfPresent(Bool.self, forKey: .forceWebDarkModeGlobal) ?? false
        backgroundAudioEnabled = try c.decodeIfPresent(Bool.self, forKey: .backgroundAudioEnabled) ?? true
        deepLinkPolicy = try c.decodeIfPresent(DeepLinkPolicy.self, forKey: .deepLinkPolicy) ?? .askBeforeOpening
        tabSwitcherStyle = try c.decodeIfPresent(TabSwitcherStyle.self, forKey: .tabSwitcherStyle) ?? .thumbnails
        hapticFeedbackEnabled = try c.decodeIfPresent(Bool.self, forKey: .hapticFeedbackEnabled) ?? true
        defaultIsolationMode = try c.decodeIfPresent(SessionIsolationMode.self, forKey: .defaultIsolationMode) ?? .isolated
        startShowClock = try c.decodeIfPresent(Bool.self, forKey: .startShowClock) ?? true
        startShowQuickActions = try c.decodeIfPresent(Bool.self, forKey: .startShowQuickActions) ?? true
        startShowFavorites = try c.decodeIfPresent(Bool.self, forKey: .startShowFavorites) ?? true
        startShowRecentHistory = try c.decodeIfPresent(Bool.self, forKey: .startShowRecentHistory) ?? true
    }
}
