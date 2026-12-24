import Foundation
import UIKit
import WebKit

/// Bộ quản lý trung tâm cho tất cả các tab, dấu trang, lịch sử, chế độ lưới và cài đặt kiểu Orion.
@MainActor
final class TabManager: ObservableObject {
    @Published var tabs: [WebViewInstance] = []
    @Published var activeTabID: UUID?
    @Published var layoutMode: LayoutMode = .single {
        didSet {
            gridPageIndex = 0
            saveSession()
        }
    }
    @Published var keepScreenAwake: Bool = false {
        didSet {
            UIApplication.shared.isIdleTimerDisabled = keepScreenAwake
            UserDefaults.standard.set(keepScreenAwake, forKey: Keys.keepAwake)
        }
    }
    @Published var isFocusMode: Bool = false
    @Published var gridPageIndex: Int = 0

    @Published var preferences: BrowserPreferences = BrowserPreferences() {
        didSet {
            savePreferences()
            AudioSessionManager.configure(backgroundAudioEnabled: preferences.backgroundAudioEnabled)
            for tab in tabs {
                tab.refreshGlobalVisualRules()
            }
        }
    }
    @Published var bookmarks: [BookmarkItem] = []
    @Published var history: [HistoryEntry] = []
    @Published var recentlyClosedTabs: [ClosedTabRecord] = []

    private enum Keys {
        static let savedTabs = "multitab.savedTabs.v2"
        static let activeTabID = "multitab.activeTabID.v2"
        static let layoutMode = "multitab.layoutMode.v2"
        static let keepAwake = "multitab.keepAwake.v2"
        static let preferences = "multitab.preferences.v2"
        static let bookmarks = "multitab.bookmarks.v2"
        static let history = "multitab.history.v2"
        static let recentlyClosed = "multitab.recentlyClosed.v2"
    }

    init() {
        _ = ContentBlockerEngine.shared
        restorePreferencesAndLibrary()
        AudioSessionManager.configure(backgroundAudioEnabled: preferences.backgroundAudioEnabled)
        restoreSession()
    }

    var activeTab: WebViewInstance? {
        if let activeTabID, let found = tabs.first(where: { $0.id == activeTabID }) {
            return found
        }
        return tabs.first
    }

    var totalGridPages: Int {
        let perPage = max(1, layoutMode.maxVisibleTiles)
        return max(1, Int(ceil(Double(tabs.count) / Double(perPage))))
    }

    var visibleGridTabs: [WebViewInstance] {
        let perPage = max(1, layoutMode.maxVisibleTiles)
        let clampedPage = min(max(0, gridPageIndex), totalGridPages - 1)
        let start = clampedPage * perPage
        guard start < tabs.count else { return [] }
        let end = min(start + perPage, tabs.count)
        return Array(tabs[start..<end])
    }

    // MARK: - Haptics (Orion tactile feel)

    func triggerLightHaptic() {
        guard preferences.hapticFeedbackEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    func triggerSelectionHaptic() {
        guard preferences.hapticFeedbackEnabled else { return }
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }

    // MARK: - Tab Lifecycle

    @discardableResult
    func createTab(
        urlString: String = "",
        isolationMode: SessionIsolationMode? = nil,
        userAgentPreset: UserAgentPreset = .mobileSafari,
        autoRefreshInterval: Int = 0,
        label: String = "",
        select: Bool = true,
        existingConfiguration: WKWebViewConfiguration? = nil
    ) -> WebViewInstance {
        let resolvedIsolation = isolationMode ?? preferences.defaultIsolationMode
        let isStart = urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && existingConfiguration == nil
        let config = BrowserTabConfig(
            label: label,
            urlString: urlString,
            title: isStart ? "Trang bắt đầu" : "Tab mới",
            isStartPage: isStart,
            isolationMode: resolvedIsolation,
            userAgentPreset: userAgentPreset,
            autoRefreshInterval: autoRefreshInterval,
            adBlockerEnabled: preferences.adBlockerEnabledByDefault,
            javaScriptEnabled: true,
            forceDarkMode: false
        )
        let instance = makeInstance(config: config, existingConfiguration: existingConfiguration)
        tabs.append(instance)
        sortPinnedTabs()
        if select || activeTabID == nil {
            activeTabID = instance.id
        }
        saveSession()
        return instance
    }

    func batchCreateTabs(
        urlString: String,
        count: Int,
        isolationMode: SessionIsolationMode,
        userAgentPreset: UserAgentPreset,
        autoRefreshInterval: Int,
        labelPrefix: String,
        switchToGrid: Bool
    ) {
        let clampedCount = min(max(count, 1), 12)
        var firstCreatedID: UUID?
        let baseIndex = tabs.count

        for i in 1...clampedCount {
            let trimmedPrefix = labelPrefix.trimmingCharacters(in: .whitespacesAndNewlines)
            let label = trimmedPrefix.isEmpty ? "Tab #\(baseIndex + i)" : "\(trimmedPrefix) \(i)"
            let tab = createTab(
                urlString: urlString,
                isolationMode: isolationMode,
                userAgentPreset: userAgentPreset,
                autoRefreshInterval: autoRefreshInterval,
                label: label,
                select: false
            )
            if firstCreatedID == nil {
                firstCreatedID = tab.id
            }
        }

        if let firstCreatedID {
            activeTabID = firstCreatedID
        }

        if switchToGrid {
            if clampedCount == 2 {
                layoutMode = .splitVertical
            } else if clampedCount <= 4 {
                layoutMode = .grid2x2
            } else {
                layoutMode = .grid2x3
            }
            if let firstCreatedID, let idx = tabs.firstIndex(where: { $0.id == firstCreatedID }) {
                gridPageIndex = idx / max(1, layoutMode.maxVisibleTiles)
            }
        }

        saveSession()
    }

    func duplicateTab(_ tab: WebViewInstance, newIsolatedSession: Bool) {
        let newConfig = BrowserTabConfig(
            label: tab.config.label.isEmpty ? "" : "\(tab.config.label) (bản sao)",
            urlString: tab.currentURL?.absoluteString ?? tab.config.urlString,
            title: tab.title,
            isStartPage: tab.config.isStartPage,
            isolationMode: newIsolatedSession ? .isolated : tab.config.isolationMode,
            dataStoreIdentifier: newIsolatedSession ? UUID() : tab.config.dataStoreIdentifier,
            userAgentPreset: tab.config.userAgentPreset,
            customUserAgent: tab.config.customUserAgent,
            zoomScale: tab.config.zoomScale,
            autoRefreshInterval: tab.config.autoRefreshInterval,
            isMuted: tab.config.isMuted,
            adBlockerEnabled: tab.config.adBlockerEnabled,
            javaScriptEnabled: tab.config.javaScriptEnabled,
            forceDarkMode: tab.config.forceDarkMode,
            isPinned: false
        )
        let instance = makeInstance(config: newConfig)
        if let idx = tabs.firstIndex(where: { $0.id == tab.id }) {
            tabs.insert(instance, at: idx + 1)
        } else {
            tabs.append(instance)
        }
        activeTabID = instance.id
        saveSession()
    }

    func selectTab(_ id: UUID) {
        guard tabs.contains(where: { $0.id == id }) else { return }
        if activeTabID != id {
            activeTab?.captureThumbnail()
            activeTabID = id
            triggerSelectionHaptic()
            saveSession()
        }
    }

    func switchToNextTab() {
        guard tabs.count > 1, let current = activeTabID,
              let idx = tabs.firstIndex(where: { $0.id == current }) else { return }
        let next = tabs[(idx + 1) % tabs.count]
        selectTab(next.id)
    }

    func switchToPreviousTab() {
        guard tabs.count > 1, let current = activeTabID,
              let idx = tabs.firstIndex(where: { $0.id == current }) else { return }
        let prev = tabs[(idx - 1 + tabs.count) % tabs.count]
        selectTab(prev.id)
    }

    func focusTabInSingleMode(_ id: UUID) {
        selectTab(id)
        layoutMode = .single
    }

    func togglePinTab(_ id: UUID) {
        guard let tab = tabs.first(where: { $0.id == id }) else { return }
        tab.config.isPinned.toggle()
        sortPinnedTabs()
        saveSession()
    }

    func closeTab(_ id: UUID) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        let removed = tabs.remove(at: index)

        // Lưu vào danh sách tab vừa đóng (trừ tab Ẩn danh hoặc Trang bắt đầu)
        if removed.config.isolationMode != .privateBrowsing && !removed.config.isStartPage && !removed.config.urlString.isEmpty {
            recentlyClosedTabs.insert(ClosedTabRecord(config: removed.config), at: 0)
            if recentlyClosedTabs.count > 20 {
                recentlyClosedTabs = Array(recentlyClosedTabs.prefix(20))
            }
            saveRecentlyClosed()
        }

        let wasIsolated = removed.config.isolationMode == .isolated
        let storeID = removed.config.dataStoreIdentifier
        removed.cleanup()

        if wasIsolated {
            if #available(iOS 17.0, *) {
                let stillInUse = tabs.contains { $0.config.isolationMode == .isolated && $0.config.dataStoreIdentifier == storeID }
                if !stillInUse {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        WKWebsiteDataStore.remove(forIdentifier: storeID) { _ in }
                    }
                }
            }
        }

        if tabs.isEmpty {
            createTab()
            return
        }

        if activeTabID == id {
            let nextIndex = min(index, tabs.count - 1)
            activeTabID = tabs[nextIndex].id
        }

        if gridPageIndex >= totalGridPages {
            gridPageIndex = max(0, totalGridPages - 1)
        }

        saveSession()
    }

    func reopenLastClosedTab() {
        guard let record = recentlyClosedTabs.first else { return }
        recentlyClosedTabs.removeFirst()
        saveRecentlyClosed()
        var restoredConfig = record.config
        restoredConfig.dataStoreIdentifier = UUID()
        let reopened = makeInstance(config: BrowserTabConfig(
            label: restoredConfig.label,
            urlString: restoredConfig.urlString,
            title: restoredConfig.title,
            isStartPage: false,
            isolationMode: restoredConfig.isolationMode,
            userAgentPreset: restoredConfig.userAgentPreset,
            customUserAgent: restoredConfig.customUserAgent,
            zoomScale: restoredConfig.zoomScale,
            autoRefreshInterval: restoredConfig.autoRefreshInterval,
            isMuted: restoredConfig.isMuted,
            adBlockerEnabled: restoredConfig.adBlockerEnabled,
            javaScriptEnabled: restoredConfig.javaScriptEnabled,
            forceDarkMode: restoredConfig.forceDarkMode
        ))
        tabs.append(reopened)
        activeTabID = reopened.id
        saveSession()
    }

    func closeAllTabs(keepPinned: Bool = true) {
        let toKeep = keepPinned ? tabs.filter { $0.config.isPinned } : []
        let toClose = tabs.filter { tab in !toKeep.contains(where: { $0.id == tab.id }) }
        tabs = toKeep

        for tab in toClose {
            let isIsolated = tab.config.isolationMode == .isolated
            let storeID = tab.config.dataStoreIdentifier
            tab.cleanup()
            if isIsolated, #available(iOS 17.0, *) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    WKWebsiteDataStore.remove(forIdentifier: storeID) { _ in }
                }
            }
        }
        gridPageIndex = 0
        if tabs.isEmpty {
            layoutMode = .single
            createTab()
        } else {
            activeTabID = tabs.first?.id
            saveSession()
        }
    }

    func reloadAllTabs() {
        for tab in tabs where !tab.config.isStartPage {
            tab.reload()
        }
    }

    func clearAllWebsiteData() {
        let allTypes = WKWebsiteDataStore.allWebsiteDataTypes()
        WKWebsiteDataStore.default().removeData(ofTypes: allTypes, modifiedSince: .distantPast) {}
        for tab in tabs {
            tab.clearWebsiteData()
        }
    }

    func captureActiveThumbnails() {
        if layoutMode == .single {
            activeTab?.captureThumbnail(force: true)
        } else {
            for tab in visibleGridTabs {
                tab.captureThumbnail(force: true)
            }
        }
    }

    func nextGridPage() {
        guard gridPageIndex + 1 < totalGridPages else { return }
        gridPageIndex += 1
    }

    func previousGridPage() {
        guard gridPageIndex > 0 else { return }
        gridPageIndex -= 1
    }

    // MARK: - Bookmarks & History

    func isBookmarked(urlString: String) -> Bool {
        let normalized = urlString.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return bookmarks.contains { $0.urlString.lowercased() == normalized }
    }

    func toggleBookmark(for tab: WebViewInstance) {
        guard !tab.config.isStartPage else { return }
        let urlStr = tab.currentURL?.absoluteString ?? tab.config.urlString
        guard !urlStr.isEmpty else { return }
        if let idx = bookmarks.firstIndex(where: { $0.urlString.lowercased() == urlStr.lowercased() }) {
            bookmarks.remove(at: idx)
        } else {
            let palette = ["#3B82F6", "#8B5CF6", "#EC4899", "#F97316", "#10B981", "#06B6D4", "#6366F1"]
            let color = palette[abs(urlStr.hashValue) % palette.count]
            bookmarks.insert(BookmarkItem(title: tab.displayTitle, urlString: urlStr, accentHex: color), at: 0)
        }
        saveBookmarks()
        triggerLightHaptic()
    }

    func addBookmark(title: String, urlString: String) {
        let url = BrowserTabConfig.normalizeInputToURL(urlString, searchEngine: preferences.searchEngine)
        let palette = ["#3B82F6", "#8B5CF6", "#EC4899", "#F97316", "#10B981", "#06B6D4"]
        let color = palette[abs(url.absoluteString.hashValue) % palette.count]
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        bookmarks.append(BookmarkItem(
            title: cleanTitle.isEmpty ? (url.host ?? "Dấu trang") : cleanTitle,
            urlString: url.absoluteString,
            accentHex: color
        ))
        saveBookmarks()
    }

    func deleteBookmark(_ id: UUID) {
        bookmarks.removeAll { $0.id == id }
        saveBookmarks()
    }

    func recordHistory(title: String, urlString: String) {
        guard !urlString.isEmpty, urlString != "about:blank" else { return }
        if let first = history.first, first.urlString == urlString {
            return
        }
        history.insert(HistoryEntry(title: title, urlString: urlString), at: 0)
        if history.count > 200 {
            history = Array(history.prefix(200))
        }
        saveHistory()
    }

    func clearHistory() {
        history.removeAll()
        saveHistory()
    }

    // MARK: - Persistence

    func saveSession() {
        // Không lưu tab Ẩn danh vào đĩa (chuẩn bảo mật Orion)
        let persistable = tabs.filter { $0.config.isolationMode != .privateBrowsing }.map { $0.config }
        if let encoded = try? JSONEncoder().encode(persistable) {
            UserDefaults.standard.set(encoded, forKey: Keys.savedTabs)
        }
        if let activeTabID {
            UserDefaults.standard.set(activeTabID.uuidString, forKey: Keys.activeTabID)
        }
        UserDefaults.standard.set(layoutMode.rawValue, forKey: Keys.layoutMode)
    }

    private func savePreferences() {
        if let data = try? JSONEncoder().encode(preferences) {
            UserDefaults.standard.set(data, forKey: Keys.preferences)
        }
    }

    private func saveBookmarks() {
        if let data = try? JSONEncoder().encode(bookmarks) {
            UserDefaults.standard.set(data, forKey: Keys.bookmarks)
        }
    }

    private func saveHistory() {
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: Keys.history)
        }
    }

    private func saveRecentlyClosed() {
        if let data = try? JSONEncoder().encode(recentlyClosedTabs) {
            UserDefaults.standard.set(data, forKey: Keys.recentlyClosed)
        }
    }

    private func restorePreferencesAndLibrary() {
        if let data = UserDefaults.standard.data(forKey: Keys.preferences),
           let decoded = try? JSONDecoder().decode(BrowserPreferences.self, from: data) {
            preferences = decoded
        }

        if let data = UserDefaults.standard.data(forKey: Keys.bookmarks),
           let decoded = try? JSONDecoder().decode([BookmarkItem].self, from: data) {
            bookmarks = decoded
        } else {
            bookmarks = BookmarkItem.defaults
            saveBookmarks()
        }

        if let data = UserDefaults.standard.data(forKey: Keys.history),
           let decoded = try? JSONDecoder().decode([HistoryEntry].self, from: data) {
            history = decoded
        }

        if let data = UserDefaults.standard.data(forKey: Keys.recentlyClosed),
           let decoded = try? JSONDecoder().decode([ClosedTabRecord].self, from: data) {
            recentlyClosedTabs = decoded
        }
    }

    private func restoreSession() {
        keepScreenAwake = UserDefaults.standard.bool(forKey: Keys.keepAwake)
        UIApplication.shared.isIdleTimerDisabled = keepScreenAwake

        if let rawLayout = UserDefaults.standard.string(forKey: Keys.layoutMode),
           let mode = LayoutMode(rawValue: rawLayout) {
            layoutMode = mode
        }

        if let data = UserDefaults.standard.data(forKey: Keys.savedTabs),
           let savedConfigs = try? JSONDecoder().decode([BrowserTabConfig].self, from: data),
           !savedConfigs.isEmpty {
            tabs = savedConfigs.map { makeInstance(config: $0) }
            sortPinnedTabs()
            if let activeStr = UserDefaults.standard.string(forKey: Keys.activeTabID),
               let savedActive = UUID(uuidString: activeStr),
               tabs.contains(where: { $0.id == savedActive }) {
                activeTabID = savedActive
            } else {
                activeTabID = tabs.first?.id
            }
        } else {
            createTab(urlString: "", isolationMode: preferences.defaultIsolationMode, label: "")
        }
    }

    private func sortPinnedTabs() {
        let pinned = tabs.filter { $0.config.isPinned }
        let unpinned = tabs.filter { !$0.config.isPinned }
        tabs = pinned + unpinned
    }

    private func makeInstance(
        config: BrowserTabConfig,
        existingConfiguration: WKWebViewConfiguration? = nil
    ) -> WebViewInstance {
        let instance = WebViewInstance(
            config: config,
            existingConfiguration: existingConfiguration,
            preferencesProvider: { [weak self] in
                self?.preferences ?? BrowserPreferences()
            }
        )
        instance.onConfigChanged = { [weak self] in
            self?.saveSession()
        }
        instance.onDidVisitURL = { [weak self, weak instance] title, urlString in
            guard let self, let instance else { return }
            if instance.config.isolationMode != .privateBrowsing {
                self.recordHistory(title: title, urlString: urlString)
            }
        }
        instance.onOpenNewTab = { [weak self, weak instance] url, popupConfig in
            guard let self else { return nil }
            let parentIsolation = instance?.config.isolationMode ?? self.preferences.defaultIsolationMode
            let newTab = self.createTab(
                urlString: url?.absoluteString ?? "about:blank",
                isolationMode: parentIsolation,
                userAgentPreset: instance?.config.userAgentPreset ?? .mobileSafari,
                select: true,
                existingConfiguration: popupConfig
            )
            return newTab.webView
        }
        return instance
    }
}
