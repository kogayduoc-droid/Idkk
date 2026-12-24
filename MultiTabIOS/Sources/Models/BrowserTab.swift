import Foundation

/// Chế độ tách dữ liệu / cookie cho mỗi tab
enum SessionIsolationMode: String, Codable, CaseIterable, Identifiable {
    case isolated
    case shared
    case privateBrowsing

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .isolated: return "Phiên riêng (tách Cookie / đa tài khoản)"
        case .shared: return "Phiên chung (dùng chung Cookie)"
        case .privateBrowsing: return "Ẩn danh (không lưu Cookie & lịch sử)"
        }
    }

    var shortLabel: String {
        switch self {
        case .isolated: return "Tách riêng"
        case .shared: return "Chung"
        case .privateBrowsing: return "Ẩn danh"
        }
    }

    var systemImage: String {
        switch self {
        case .isolated: return "person.crop.rectangle.stack"
        case .shared: return "globe"
        case .privateBrowsing: return "eye.slash.fill"
        }
    }
}

/// Dữ liệu lưu trữ của một tab trình duyệt
struct BrowserTabConfig: Codable, Identifiable, Equatable {
    let id: UUID
    var label: String
    var urlString: String
    var title: String
    var isStartPage: Bool
    var isolationMode: SessionIsolationMode
    /// Định danh kho dữ liệu riêng cho iOS 17+ (`WKWebsiteDataStore(forIdentifier:)`)
    var dataStoreIdentifier: UUID
    var userAgentPreset: UserAgentPreset
    var customUserAgent: String
    var zoomScale: Double
    /// Chu kỳ tự động tải lại (tính bằng giây, 0 = tắt)
    var autoRefreshInterval: Int
    var isMuted: Bool
    var adBlockerEnabled: Bool
    var javaScriptEnabled: Bool
    var forceDarkMode: Bool
    var isPinned: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        label: String = "",
        urlString: String = "",
        title: String = "Trang bắt đầu",
        isStartPage: Bool? = nil,
        isolationMode: SessionIsolationMode = .isolated,
        dataStoreIdentifier: UUID = UUID(),
        userAgentPreset: UserAgentPreset = .mobileSafari,
        customUserAgent: String = "",
        zoomScale: Double = 1.0,
        autoRefreshInterval: Int = 0,
        isMuted: Bool = false,
        adBlockerEnabled: Bool = true,
        javaScriptEnabled: Bool = true,
        forceDarkMode: Bool = false,
        isPinned: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.label = label
        self.urlString = urlString
        let trimmedURL = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedStartPage = isStartPage ?? (trimmedURL.isEmpty || trimmedURL == "about:blank")
        self.isStartPage = resolvedStartPage
        self.title = title.isEmpty ? (resolvedStartPage ? "Trang bắt đầu" : "Tab mới") : title
        self.isolationMode = isolationMode
        self.dataStoreIdentifier = dataStoreIdentifier
        self.userAgentPreset = userAgentPreset
        self.customUserAgent = customUserAgent
        self.zoomScale = zoomScale
        self.autoRefreshInterval = autoRefreshInterval
        self.isMuted = isMuted
        self.adBlockerEnabled = adBlockerEnabled
        self.javaScriptEnabled = javaScriptEnabled
        self.forceDarkMode = forceDarkMode
        self.isPinned = isPinned
        self.createdAt = createdAt
    }

    /// Chuẩn hoá chuỗi người dùng nhập thành URL hợp lệ hoặc tìm kiếm theo công cụ đã chọn
    static func normalizeInputToURL(_ raw: String, searchEngine: SearchEngine = .google) -> URL {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return URL(string: "https://www.google.com")!
        }

        if let direct = URL(string: trimmed),
           let scheme = direct.scheme?.lowercased(),
           ["http", "https", "about"].contains(scheme) {
            return direct
        }

        let hasNoSpaces = !trimmed.contains(" ")
        let looksLikeHost = trimmed.contains(".") || trimmed.hasPrefix("localhost")
        if hasNoSpaces && looksLikeHost {
            if let httpsURL = URL(string: "https://\(trimmed)") {
                return httpsURL
            }
        }

        return searchEngine.searchURL(for: trimmed)
    }
}

/// Các mốc thời gian auto-refresh cài sẵn
enum AutoRefreshOption: Int, CaseIterable, Identifiable {
    case off = 0
    case sec10 = 10
    case sec30 = 30
    case min1 = 60
    case min3 = 180
    case min5 = 300
    case min10 = 600

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .off: return "Tắt"
        case .sec10: return "10 giây"
        case .sec30: return "30 giây"
        case .min1: return "1 phút"
        case .min3: return "3 phút"
        case .min5: return "5 phút"
        case .min10: return "10 phút"
        }
    }
}
