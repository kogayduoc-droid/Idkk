import Foundation
import UIKit
import WebKit

/// Bộ quản lý trung tâm cho tất cả các tab, Split View (Đổi tab từng khung), Tab nổi (PiP live WebView),
/// dấu trang, lịch sử, chế độ lưới và cài đặt kiểu Orion + Liquid Glass.
@MainActor
final class TabManager: ObservableObject {
    @Published var tabs: [WebViewInstance] = []
    @Published var activeTabID: UUID?
    @Published var layoutMode: LayoutMode = .single {
        didSet {
            gridPageIndex = 0
            if layoutMode == .splitVertical {
                ensureSplitPanesValid()
            }
            saveSession()
        }
    }
    /// Hiển thị lưới "Các tab" trực tiếp trong vùng chính
    @Published var isShowingGridOverlay: Bool = false
    /// 2 ID tab đang hiển thị trong chế độ Chia đôi
    @Published var splitPaneTabIDs: [UUID] = []
    /// Tỉ lệ chia màn hình có thể kéo giãn (0.25 ... 0.75)
    @Published var splitRatio: CGFloat = 0.5
    /// ID tab đang mở dưới dạng cửa sổ Pop-up nổi (traffic lights: đóng / thu gọn chip / phóng to)
    @Published var floatingTabID: UUID?
    @Published var isFloatingMinimized: Bool = false
    @Published var isFloatingMaximized: Bool = false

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

    var isPrivateModeActive: Bool {
        activeTab?.config.isolationMode == .privateBrowsing
    }

    var normalTabs: [WebViewInstance] {
        tabs.filter { $0.config.isolationMode != .privateBrowsing }
    }

    var privateTabs: [WebViewInstance] {
        tabs.filter { $0.config.isolationMode == .privateBrowsing }
    }

    var floatingTab: WebViewInstance? {
        guard let floatingTabID else { return nil }
        return tabs.first(where: { $0.id == floatingTabID })
    }

    func tab(for id: UUID) -> WebViewInstance? {
        tabs.first(where: { $0.id == id })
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

    // MARK: - Haptics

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

    // MARK: - Split View & Floating Pop-up (GlassWeb iOS 26)

    func otherTabID(after id: UUID, excluding excludedID: UUID? = nil) -> UUID? {
        guard !tabs.isEmpty else { return nil }
        let startIndex = tabs.firstIndex(where: { $0.id == id }) ?? 0
        for offset in 1...tabs.count {
            let candidate = tabs[(startIndex + offset) % tabs.count].id
            if candidate != excludedID && candidate != id {
                return candidate
            }
        }
        for offset in 1...tabs.count {
            let candidate = tabs[(startIndex + offset) % tabs.count].id
            if candidate != excludedID {
                return candidate
            }
        }
        return tabs.first?.id
    }

    func ensureSplitPanesValid() {
        if tabs.count < 2 {
            createTab(select: false)
        }
        let firstID: UUID = {
            if let existing = splitPaneTabIDs.first, tabs.contains(where: { $0.id == existing }) {
                return existing
            }
            return activeTab?.id ?? tabs[0].id
        }()
        let secondID: UUID = {
            if splitPaneTabIDs.count > 1,
               tabs.contains(where: { $0.id == splitPaneTabIDs[1] }),
               splitPaneTabIDs[1] != firstID {
                return splitPaneTabIDs[1]
            }
            return otherTabID(after: firstID, excluding: firstID) ?? firstID
        }()
        splitPaneTabIDs = [firstID, secondID]
    }

    func toggleSplitView() {
        isShowingGridOverlay = false
        if layoutMode == .splitVertical {
            layoutMode = .single
        } else {
            floatingTabID = nil
            isFloatingMinimized = false
            isFloatingMaximized = false
            splitRatio = 0.5
            layoutMode = .splitVertical
            ensureSplitPanesValid()
        }
        triggerLightHaptic()
    }

    func openInSplit(secondaryTabID: UUID) {
        guard tabs.contains(where: { $0.id == secondaryTabID }) else { return }
        let primaryID: UUID
        if let cur = activeTabID, cur != secondaryTabID, tabs.contains(where: { $0.id == cur }) {
            primaryID = cur
        } else if let other = otherTabID(after: secondaryTabID, excluding: secondaryTabID), other != secondaryTabID {
            primaryID = other
        } else {
            let created = createTab(select: false)
            primaryID = created.id
        }
        floatingTabID = nil
        isFloatingMinimized = false
        isFloatingMaximized = false
        splitPaneTabIDs = [primaryID, secondaryTabID]
        splitRatio = 0.5
        layoutMode = .splitVertical
        isShowingGridOverlay = false
        activeTabID = secondaryTabID
        triggerLightHaptic()
    }

    func cycleSplitPane(at index: Int) {
        ensureSplitPanesValid()
        guard index >= 0 && index < splitPaneTabIDs.count else { return }
        let currentID = splitPaneTabIDs[index]
        let otherPaneID = splitPaneTabIDs[index == 0 ? 1 : 0]
        if let next = otherTabID(after: currentID, excluding: otherPaneID) {
            splitPaneTabIDs[index] = next
            activeTabID = next
            triggerSelectionHaptic()
        }
    }

    func openAsPopup(tabID: UUID) {
        guard tabs.contains(where: { $0.id == tabID }) else { return }
        if tabs.count < 2 {
            let backgroundTab = createTab(select: false)
            activeTabID = backgroundTab.id
        } else if activeTabID == tabID {
            if let other = otherTabID(after: tabID, excluding: tabID) {
                activeTabID = other
            }
        }

        let wasMultiLayout = (layoutMode != .single)
        isShowingGridOverlay = false
        isFloatingMinimized = false
        isFloatingMaximized = false

        if wasMultiLayout {
            // Tách rõ 2 nhịp để Split/Grid dismantle WebViewContainer cũ xong hẳn trước khi Pop-up mount lại WKWebView
            floatingTabID = nil
            layoutMode = .single
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.floatingTabID = tabID
                self.tab(for: tabID)?.webView.setNeedsLayout()
            }
        } else {
            floatingTabID = tabID
            tab(for: tabID)?.webView.setNeedsLayout()
        }
        triggerLightHaptic()
    }

    func toggleFloatingTab() {
        if floatingTabID != nil {
            floatingTabID = nil
            isFloatingMinimized = false
            isFloatingMaximized = false
        } else {
            if tabs.count < 2 {
                let created = createTab(select: false)
                floatingTabID = created.id
            } else if let cur = activeTab?.id {
                floatingTabID = otherTabID(after: cur, excluding: cur) ?? cur
            }
            if layoutMode == .splitVertical {
                layoutMode = .single
            }
            isFloatingMinimized = false
            isFloatingMaximized = false
            isShowingGridOverlay = false
        }
        triggerLightHaptic()
    }

    func cycleFloatingTab() {
        guard let currentFloat = floatingTabID else { return }
        if let next = otherTabID(after: currentFloat, excluding: activeTabID) {
            floatingTabID = next
            triggerSelectionHaptic()
        }
    }

    func expandFloatingTab() {
        guard let floatID = floatingTabID else { return }
        floatingTabID = nil
        isFloatingMinimized = false
        isFloatingMaximized = false
        layoutMode = .single
        isShowingGridOverlay = false
        selectTab(floatID)
        triggerLightHaptic()
    }

    func closeFloatingTab() {
        floatingTabID = nil
        isFloatingMinimized = false
        isFloatingMaximized = false
        triggerLightHaptic()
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
        let colorHex = TabPastelPalette.hex(forIndex: tabs.count)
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
            forceDarkMode: false,
            headerColorHex: colorHex
        )
        let instance = makeInstance(config: config, existingConfiguration: existingConfiguration)
        tabs.append(instance)
        sortPinnedTabs()
        if select || activeTabID == nil {
            activeTabID = instance.id
            isShowingGridOverlay = false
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
        isShowingGridOverlay = false

        if switchToGrid {
            floatingTabID = nil
            if clampedCount == 2 {
                layoutMode = .splitVertical
                ensureSplitPanesValid()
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
            isPinned: false,
            headerColorHex: TabPastelPalette.hex(forIndex: tabs.count)
        )
        let instance = makeInstance(config: newConfig)
        if let idx = tabs.firstIndex(where: { $0.id == tab.id }) {
            tabs.insert(instance, at: idx + 1)
        } else {
            tabs.append(instance)
        }
        activeTabID = instance.id
        isShowingGridOverlay = false
        saveSession()
    }

    func selectTab(_ id: UUID) {
        guard tabs.contains(where: { $0.id == id }) else { return }
        if floatingTabID == id {
            floatingTabID = nil
        }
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
        isShowingGridOverlay = false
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

        if floatingTabID == id {
            floatingTabID = nil
            isFloatingMinimized = false
            isFloatingMaximized = false
        }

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
            layoutMode = .single
            createTab()
            return
        }

        if activeTabID == id || activeTabID == nil || !tabs.contains(where: { $0.id == activeTabID }) {
            let nextIndex = min(index, tabs.count - 1)
            let candidate = tabs[nextIndex].id
            if candidate == floatingTabID, let other = otherTabID(after: candidate, excluding: floatingTabID) {
                activeTabID = other
            } else {
                activeTabID = candidate
            }
        }

        if layoutMode == .splitVertical {
            if tabs.count < 2 {
                layoutMode = .single
            } else {
                ensureSplitPanesValid()
            }
        }

        if gridPageIndex >= totalGridPages {
            gridPageIndex = max(0, totalGridPages - 1)
        }

        // Ép WKWebView đang hiển thị vẽ lại ngay sau khi đóng tab để tuyệt đối không bị màn hình đen
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.activeTab?.webView.setNeedsLayout()
            self.activeTab?.webView.setNeedsDisplay()
            if self.layoutMode == .splitVertical {
                for paneID in self.splitPaneTabIDs {
                    self.tab(for: paneID)?.webView.setNeedsLayout()
                    self.tab(for: paneID)?.webView.setNeedsDisplay()
                }
            }
        }

        saveSession()
    }

    func reopenLastClosedTab() {
        guard let record = recentlyClosedTabs.first else { return }
        recentlyClosedTabs.removeFirst()
        saveRecentlyClosed()
        let restoredConfig = record.config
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
            forceDarkMode: restoredConfig.forceDarkMode,
            headerColorHex: restoredConfig.headerColorHex
        ))
        tabs.append(reopened)
        activeTabID = reopened.id
        isShowingGridOverlay = false
        saveSession()
    }

    func closeAllTabs(keepPinned: Bool = true) {
        floatingTabID = nil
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
            floatingTab?.captureThumbnail(force: true)
        } else if layoutMode == .splitVertical {
            for id in splitPaneTabIDs {
                tab(for: id)?.captureThumbnail(force: true)
            }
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

    @discardableResult
    func toggleBookmark(for tab: WebViewInstance) -> Bool {
        guard !tab.config.isStartPage else { return false }
        let urlStr = tab.currentURL?.absoluteString ?? tab.config.urlString
        guard !urlStr.isEmpty else { return false }
        let added: Bool
        if let idx = bookmarks.firstIndex(where: { $0.urlString.lowercased() == urlStr.lowercased() }) {
            bookmarks.remove(at: idx)
            added = false
        } else {
            let palette = ["#3B82F6", "#8B5CF6", "#EC4899", "#F97316", "#10B981", "#06B6D4", "#6366F1"]
            let color = palette[abs(urlStr.hashValue) % palette.count]
            bookmarks.insert(BookmarkItem(title: tab.displayTitle, urlString: urlStr, accentHex: color), at: 0)
            added = true
        }
        saveBookmarks()
        triggerLightHaptic()
        return added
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
            tabs = savedConfigs.enumerated().map { idx, cfg in
                var mutable = cfg
                if mutable.headerColorHex.isEmpty {
                    mutable.headerColorHex = TabPastelPalette.hex(forIndex: idx)
                }
                return makeInstance(config: mutable)
            }
            sortPinnedTabs()
            if let activeStr = UserDefaults.standard.string(forKey: Keys.activeTabID),
               let savedActive = UUID(uuidString: activeStr),
               tabs.contains(where: { $0.id == savedActive }) {
                activeTabID = savedActive
            } else {
                activeTabID = tabs.first?.id
            }
            if layoutMode == .splitVertical {
                ensureSplitPanesValid()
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
