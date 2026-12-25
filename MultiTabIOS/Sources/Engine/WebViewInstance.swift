import Combine
import Foundation
import UIKit
import WebKit

/// Quản lý một `WKWebView` sống cùng đầy đủ tính năng chuẩn Orion:
/// tách cookie, chặn quảng cáo native, dark mode web, find-on-page, reader mode, thumbnail, auto-refresh, deep link control.
@MainActor
final class WebViewInstance: NSObject, ObservableObject, Identifiable {
    let id: UUID
    let webView: WKWebView

    @Published var config: BrowserTabConfig
    @Published var currentURL: URL?
    @Published var title: String
    @Published var isLoading: Bool = false
    @Published var estimatedProgress: Double = 0
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var lastError: String?
    @Published var secondsUntilRefresh: Int = 0
    @Published var thumbnail: UIImage?

    // Trạng thái Tìm trong trang (Find on Page)
    @Published var findMatchCount: Int = 0
    @Published var findCurrentIndex: Int = 0

    var onOpenNewTab: ((URL?, WKWebViewConfiguration?) -> WKWebView?)?
    var onConfigChanged: (() -> Void)?
    var onDidVisitURL: ((String, String) -> Void)?
    var preferencesProvider: (() -> BrowserPreferences)?

    private var observations: [NSKeyValueObservation] = []
    private var cancellables: Set<AnyCancellable> = []
    private var refreshTimer: Timer?
    private var lastSnapshotTime: Date = .distantPast

    init(
        config: BrowserTabConfig,
        existingConfiguration: WKWebViewConfiguration? = nil,
        preferencesProvider: (() -> BrowserPreferences)? = nil
    ) {
        self.id = config.id
        self.config = config
        self.title = config.title.isEmpty ? (config.isStartPage ? "Trang bắt đầu" : "Tab mới") : config.title
        self.preferencesProvider = preferencesProvider

        let webConfig: WKWebViewConfiguration
        if let existingConfiguration {
            webConfig = existingConfiguration
        } else {
            webConfig = WKWebViewConfiguration()
            webConfig.allowsInlineMediaPlayback = true
            webConfig.mediaTypesRequiringUserActionForPlayback = []
            webConfig.defaultWebpagePreferences.allowsContentJavaScript = config.javaScriptEnabled
            webConfig.preferences.javaScriptCanOpenWindowsAutomatically = true

            switch config.isolationMode {
            case .shared:
                webConfig.websiteDataStore = .default()
            case .isolated:
                if #available(iOS 17.0, *) {
                    webConfig.websiteDataStore = WKWebsiteDataStore(forIdentifier: config.dataStoreIdentifier)
                } else {
                    webConfig.websiteDataStore = .nonPersistent()
                }
            case .privateBrowsing:
                webConfig.websiteDataStore = .nonPersistent()
            }
        }

        let view = WKWebView(frame: .zero, configuration: webConfig)
        view.allowsBackForwardNavigationGestures = true
        view.scrollView.contentInsetAdjustmentBehavior = .automatic
        view.isOpaque = true
        view.backgroundColor = .systemBackground
        view.scrollView.backgroundColor = .systemBackground
        if #available(iOS 16.4, *) {
            view.isInspectable = true
        }
        self.webView = view

        super.init()

        view.navigationDelegate = self
        view.uiDelegate = self

        applyUserAgent(reload: false)
        applyZoomScale()
        applyWebDarkMode()
        setupObservers()
        bindContentBlocker()
        configureAutoRefreshTimer()

        if existingConfiguration == nil && !config.isStartPage && !config.urlString.isEmpty {
            load(input: config.urlString)
        }
    }

    deinit {
        refreshTimer?.invalidate()
        observations.removeAll()
        cancellables.removeAll()
    }

    // MARK: - Navigation

    func load(input: String) {
        let engine = preferencesProvider?().searchEngine ?? .google
        let url = BrowserTabConfig.normalizeInputToURL(input, searchEngine: engine)
        load(url: url)
    }

    func load(url: URL) {
        lastError = nil
        config.isStartPage = false
        currentURL = url
        config.urlString = url.absoluteString
        var request = URLRequest(url: url)
        request.cachePolicy = .useProtocolCachePolicy
        webView.load(request)
        onConfigChanged?()
    }

    func goHomeToStartPage() {
        webView.stopLoading()
        config.isStartPage = true
        config.urlString = ""
        currentURL = nil
        title = "Trang bắt đầu"
        config.title = title
        lastError = nil
        thumbnail = nil
        onConfigChanged?()
    }

    func reload() {
        guard !config.isStartPage else { return }
        lastError = nil
        if webView.url != nil {
            webView.reload()
        } else if !config.urlString.isEmpty {
            load(input: config.urlString)
        }
    }

    func stopLoading() {
        webView.stopLoading()
    }

    func goBack() {
        if webView.canGoBack {
            webView.goBack()
        }
    }

    func goForward() {
        if webView.canGoForward {
            webView.goForward()
        }
    }

    // MARK: - Per-Tab Settings Updates

    func updateLabel(_ newLabel: String) {
        config.label = newLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        onConfigChanged?()
    }

    func updateUserAgent(preset: UserAgentPreset, custom: String? = nil) {
        config.userAgentPreset = preset
        if let custom {
            config.customUserAgent = custom
        }
        applyUserAgent(reload: !config.isStartPage)
        onConfigChanged?()
    }

    func updateZoomScale(_ scale: Double) {
        let clamped = min(max(scale, 0.5), 1.5)
        config.zoomScale = clamped
        applyZoomScale()
        onConfigChanged?()
    }

    func updateAutoRefresh(intervalSeconds: Int) {
        config.autoRefreshInterval = max(0, intervalSeconds)
        configureAutoRefreshTimer()
        onConfigChanged?()
    }

    func toggleMute() {
        config.isMuted.toggle()
        applyMuteState()
        onConfigChanged?()
    }

    func toggleAdBlocker() {
        config.adBlockerEnabled.toggle()
        applyContentBlocker()
        if !config.isStartPage {
            reload()
        }
        onConfigChanged?()
    }

    func toggleJavaScript() {
        config.javaScriptEnabled.toggle()
        if !config.isStartPage {
            reload()
        }
        onConfigChanged?()
    }

    func toggleForceDarkMode() {
        config.forceDarkMode.toggle()
        applyWebDarkMode()
        onConfigChanged?()
    }

    func refreshGlobalVisualRules() {
        applyWebDarkMode()
        applyBackgroundAudioHelper()
    }

    func clearWebsiteData(completion: (() -> Void)? = nil) {
        let dataStore = webView.configuration.websiteDataStore
        let allTypes = WKWebsiteDataStore.allWebsiteDataTypes()
        dataStore.removeData(ofTypes: allTypes, modifiedSince: .distantPast) { [weak self] in
            Task { @MainActor in
                if let self, !self.config.isStartPage {
                    self.reload()
                }
                completion?()
            }
        }
    }

    func runCustomJavaScript(_ script: String) async -> String {
        guard !config.isStartPage else { return "Tab đang ở Trang bắt đầu." }
        do {
            let result = try await webView.evaluateJavaScript(script)
            if let result {
                return String(describing: result)
            }
            return "Đã chạy thành công (undefined)."
        } catch {
            return "Lỗi JS: \(error.localizedDescription)"
        }
    }

    // MARK: - Find on Page

    func findOnPage(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !config.isStartPage else {
            clearFindOnPage()
            return
        }
        let escaped = trimmed
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "'", with: "\\'")
            .replacingOccurrences(of: "\n", with: " ")

        let js = """
        (function() {
            function clearMarks() {
                document.querySelectorAll('mark.__mt_find').forEach(function(m) {
                    var p = m.parentNode;
                    if (p) {
                        p.replaceChild(document.createTextNode(m.textContent), m);
                        p.normalize();
                    }
                });
            }
            clearMarks();
            var q = '\(escaped)'.toLowerCase();
            if (!q) return 0;
            var matches = [];
            var walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, {
                acceptNode: function(node) {
                    if (!node.parentNode) return NodeFilter.FILTER_REJECT;
                    var tag = node.parentNode.nodeName;
                    if (tag === 'SCRIPT' || tag === 'STYLE' || tag === 'NOSCRIPT') return NodeFilter.FILTER_REJECT;
                    return node.nodeValue.toLowerCase().indexOf(q) !== -1 ? NodeFilter.FILTER_ACCEPT : NodeFilter.FILTER_SKIP;
                }
            });
            var textNodes = [];
            while (walker.nextNode()) { textNodes.push(walker.currentNode); }
            textNodes.forEach(function(node) {
                var val = node.nodeValue;
                var lower = val.toLowerCase();
                var idx = 0, pos;
                var frag = document.createDocumentFragment();
                while ((pos = lower.indexOf(q, idx)) !== -1) {
                    if (pos > idx) frag.appendChild(document.createTextNode(val.slice(idx, pos)));
                    var mark = document.createElement('mark');
                    mark.className = '__mt_find';
                    mark.style.background = '#FDE047';
                    mark.style.color = '#111827';
                    mark.style.borderRadius = '2px';
                    mark.textContent = val.slice(pos, pos + q.length);
                    frag.appendChild(mark);
                    matches.push(mark);
                    idx = pos + q.length;
                }
                if (idx < val.length) frag.appendChild(document.createTextNode(val.slice(idx)));
                if (node.parentNode) node.parentNode.replaceChild(frag, node);
            });
            window.__mtFindMatches = matches;
            window.__mtFindIdx = 0;
            if (matches.length > 0) {
                matches[0].style.background = '#F97316';
                matches[0].style.color = '#FFFFFF';
                matches[0].scrollIntoView({ behavior: 'smooth', block: 'center' });
            }
            return matches.length;
        })();
        """

        webView.evaluateJavaScript(js) { [weak self] result, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let count = (result as? Int) ?? 0
                self.findMatchCount = count
                self.findCurrentIndex = count > 0 ? 1 : 0
            }
        }
    }

    func findNext() {
        stepFind(delta: 1)
    }

    func findPrevious() {
        stepFind(delta: -1)
    }

    private func stepFind(delta: Int) {
        guard findMatchCount > 0 else { return }
        let js = """
        (function() {
            var matches = window.__mtFindMatches || [];
            if (!matches.length) return 0;
            var oldIdx = window.__mtFindIdx || 0;
            if (matches[oldIdx]) {
                matches[oldIdx].style.background = '#FDE047';
                matches[oldIdx].style.color = '#111827';
            }
            var nextIdx = (oldIdx + (\(delta)) + matches.length) % matches.length;
            window.__mtFindIdx = nextIdx;
            matches[nextIdx].style.background = '#F97316';
            matches[nextIdx].style.color = '#FFFFFF';
            matches[nextIdx].scrollIntoView({ behavior: 'smooth', block: 'center' });
            return nextIdx + 1;
        })();
        """
        webView.evaluateJavaScript(js) { [weak self] result, _ in
            Task { @MainActor [weak self] in
                if let idx = result as? Int {
                    self?.findCurrentIndex = idx
                }
            }
        }
    }

    func clearFindOnPage() {
        findMatchCount = 0
        findCurrentIndex = 0
        let js = """
        (function() {
            document.querySelectorAll('mark.__mt_find').forEach(function(m) {
                var p = m.parentNode;
                if (p) {
                    p.replaceChild(document.createTextNode(m.textContent), m);
                    p.normalize();
                }
            });
            window.__mtFindMatches = [];
            window.__mtFindIdx = 0;
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    // MARK: - Snapshot & Full Page Capture (Orion style)

    func captureThumbnail(force: Bool = false) {
        guard !config.isStartPage, webView.bounds.width > 40, webView.bounds.height > 40 else { return }
        if !force && Date().timeIntervalSince(lastSnapshotTime) < 2.0 {
            return
        }
        lastSnapshotTime = Date()
        let snapshotConfig = WKSnapshotConfiguration()
        snapshotConfig.snapshotWidth = NSNumber(value: 320)
        webView.takeSnapshot(with: snapshotConfig) { [weak self] image, _ in
            Task { @MainActor [weak self] in
                if let image {
                    self?.thumbnail = image
                }
            }
        }
    }

    func exportFullPagePDF() async -> URL? {
        guard !config.isStartPage else { return nil }
        do {
            let pdfData = try await webView.pdf(configuration: WKPDFConfiguration())
            let safeName = displayHost.replacingOccurrences(of: "[^a-zA-Z0-9.-]", with: "_", options: .regularExpression)
            let fileURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("MultiTab-\(safeName)-\(Int(Date().timeIntervalSince1970)).pdf")
            try pdfData.write(to: fileURL)
            return fileURL
        } catch {
            return nil
        }
    }

    func cleanup() {
        refreshTimer?.invalidate()
        refreshTimer = nil
        observations.removeAll()
        cancellables.removeAll()
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
        webView.removeFromSuperview()
    }

    // MARK: - Computed Display Helpers

    var displayTitle: String {
        if !config.label.isEmpty {
            return config.label
        }
        if config.isStartPage {
            return "Trang bắt đầu"
        }
        if !title.isEmpty && title != "about:blank" {
            return title
        }
        return displayHost
    }

    var displayHost: String {
        if config.isStartPage {
            return "Trang bắt đầu"
        }
        if let host = (currentURL ?? URL(string: config.urlString))?.host, !host.isEmpty {
            return host.replacingOccurrences(of: "^www\\.", with: "", options: .regularExpression)
        }
        return "Tab mới"
    }

    var isSecureHTTPS: Bool {
        (currentURL ?? URL(string: config.urlString))?.scheme?.lowercased() == "https"
    }

    // MARK: - Private Helpers

    private func bindContentBlocker() {
        ContentBlockerEngine.shared.$compiledRuleList
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.applyContentBlocker()
            }
            .store(in: &cancellables)
        applyContentBlocker()
    }

    private func applyContentBlocker() {
        ContentBlockerEngine.shared.apply(
            enabled: config.adBlockerEnabled,
            to: webView.configuration.userContentController
        )
    }

    private func applyUserAgent(reload shouldReload: Bool) {
        webView.customUserAgent = config.userAgentPreset.resolvedUserAgent(customValue: config.customUserAgent)
        if shouldReload {
            reload()
        }
    }

    private func applyZoomScale() {
        webView.pageZoom = CGFloat(config.zoomScale)
    }

    private func applyWebDarkMode() {
        let prefs = preferencesProvider?()
        let globalDark = prefs?.forceWebDarkModeGlobal ?? false
        let shouldDark = config.forceDarkMode || globalDark

        // Đồng bộ giao diện gốc (prefers-color-scheme) của WKWebView
        if shouldDark || config.isolationMode == .privateBrowsing {
            webView.overrideUserInterfaceStyle = .dark
        } else {
            switch prefs?.appearance ?? .dark {
            case .dark:
                webView.overrideUserInterfaceStyle = .dark
            case .light:
                webView.overrideUserInterfaceStyle = .light
            case .system:
                webView.overrideUserInterfaceStyle = .unspecified
            }
        }

        guard !config.isStartPage else { return }

        if shouldDark {
            let smartDarkJS = """
            (function() {
                var existing = document.getElementById('__multitab_dark_mode');
                if (existing) existing.remove();

                function parseColor(str) {
                    if (!str || str === 'transparent') return null;
                    var srgb = str.match(/color\\(srgb\\s+([\\d.]+)\\s+([\\d.]+)\\s+([\\d.]+)(?:\\s*\\/\\s*([\\d.]+))?\\)/i);
                    if (srgb) {
                        var a0 = srgb[4] !== undefined ? parseFloat(srgb[4]) : 1;
                        if (a0 < 0.15) return null;
                        return { r: parseFloat(srgb[1]) * 255, g: parseFloat(srgb[2]) * 255, b: parseFloat(srgb[3]) * 255 };
                    }
                    var m = str.match(/rgba?\\(\\s*([\\d.]+)[,\\s]+([\\d.]+)[,\\s]+([\\d.]+)(?:\\s*[,\\/]\\s*([\\d.]+))?\\s*\\)/i);
                    if (!m) return null;
                    var a = m[4] !== undefined ? parseFloat(m[4]) : 1;
                    if (a < 0.15) return null;
                    return { r: parseFloat(m[1]), g: parseFloat(m[2]), b: parseFloat(m[3]) };
                }

                function lum(c) {
                    return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b;
                }

                var rootStyle = document.documentElement ? getComputedStyle(document.documentElement) : null;
                var bodyStyle = document.body ? getComputedStyle(document.body) : null;

                // 1) Kiểm tra màu chữ: trang đã ở Dark Mode gốc luôn có chữ sáng (lum > 145)
                var textRGB = parseColor(bodyStyle ? bodyStyle.color : null) || parseColor(rootStyle ? rootStyle.color : null);
                if (textRGB && lum(textRGB) > 145) {
                    return;
                }

                // 2) Kiểm tra màu nền của body, html hoặc container chính (Google, YouTube, GitHub...)
                var candidates = [document.body, document.documentElement];
                var mainEl = document.querySelector('main, #main, #cnt, #app, #root, [role="main"]');
                if (mainEl) candidates.unshift(mainEl);

                for (var i = 0; i < candidates.length; i++) {
                    var el = candidates[i];
                    if (!el) continue;
                    var bg = parseColor(getComputedStyle(el).backgroundColor);
                    if (bg) {
                        if (lum(bg) < 135) {
                            return;
                        }
                        break;
                    }
                }

                // 3) Kiểm tra khai báo color-scheme: dark
                var metaCS = document.querySelector('meta[name="color-scheme"]');
                var metaContent = metaCS ? (metaCS.getAttribute('content') || '').toLowerCase() : '';
                var computedCS = rootStyle ? (rootStyle.colorScheme || '').toLowerCase() : '';
                if (metaContent.indexOf('dark') !== -1 || computedCS.indexOf('dark') !== -1) {
                    if (!textRGB || lum(textRGB) > 125) return;
                }

                var style = document.createElement('style');
                style.id = '__multitab_dark_mode';
                style.textContent = [
                    'html { filter: invert(0.92) hue-rotate(180deg) !important; background-color: #111111 !important; color-scheme: dark !important; }',
                    'img, video, picture, canvas, iframe, embed, object, [style*="background-image"] { filter: invert(1) hue-rotate(180deg) !important; }',
                    'picture img, video video, img img { filter: none !important; }'
                ].join('\\n');
                (document.head || document.documentElement).appendChild(style);
            })();
            """
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
                guard let self else { return }
                let stillDark = self.config.forceDarkMode || (self.preferencesProvider?().forceWebDarkModeGlobal ?? false)
                guard stillDark else { return }
                self.webView.evaluateJavaScript(smartDarkJS, completionHandler: nil)
            }
        } else {
            let removeJS = """
            (function() {
                var style = document.getElementById('__multitab_dark_mode');
                if (style) style.remove();
            })();
            """
            webView.evaluateJavaScript(removeJS, completionHandler: nil)
        }
    }

    private func applyBackgroundAudioHelper() {
        let enabled = preferencesProvider?().backgroundAudioEnabled ?? true
        guard enabled else { return }
        let js = """
        (function() {
            if (window.__mtBgAudioPatched) return;
            window.__mtBgAudioPatched = true;
            try {
                Object.defineProperty(document, 'hidden', { get: function() { return false; }, configurable: true });
                Object.defineProperty(document, 'visibilityState', { get: function() { return 'visible'; }, configurable: true });
                document.addEventListener('visibilitychange', function(e) { e.stopImmediatePropagation(); }, true);
            } catch (e) {}
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    private func applyMuteState() {
        let mutedFlag = config.isMuted ? "true" : "false"
        let script = """
        (function() {
            window.__multiTabMuted = \(mutedFlag);
            function applyMute(root) {
                if (!root || !root.querySelectorAll) return;
                root.querySelectorAll('audio, video').forEach(function(el) {
                    el.muted = window.__multiTabMuted;
                });
            }
            applyMute(document);
            if (!window.__multiTabMuteObserver) {
                window.__multiTabMuteObserver = new MutationObserver(function() {
                    if (window.__multiTabMuted) applyMute(document);
                });
                if (document.documentElement) {
                    window.__multiTabMuteObserver.observe(document.documentElement, { childList: true, subtree: true });
                }
            }
        })();
        """
        webView.evaluateJavaScript(script, completionHandler: nil)
    }

    private func configureAutoRefreshTimer() {
        refreshTimer?.invalidate()
        refreshTimer = nil

        let interval = config.autoRefreshInterval
        guard interval > 0 else {
            secondsUntilRefresh = 0
            return
        }

        secondsUntilRefresh = interval
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                guard self.config.autoRefreshInterval > 0 else {
                    self.secondsUntilRefresh = 0
                    self.refreshTimer?.invalidate()
                    return
                }
                if self.secondsUntilRefresh <= 1 {
                    self.secondsUntilRefresh = self.config.autoRefreshInterval
                    self.reload()
                } else {
                    self.secondsUntilRefresh -= 1
                }
            }
        }
    }

    private func setupObservers() {
        observations = [
            webView.observe(\.title, options: [.new]) { [weak self] webView, _ in
                let newTitle = webView.title ?? ""
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if !newTitle.isEmpty {
                        self.title = newTitle
                        self.config.title = newTitle
                    }
                }
            },
            webView.observe(\.url, options: [.new]) { [weak self] webView, _ in
                let newURL = webView.url
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.currentURL = newURL
                    if let absolute = newURL?.absoluteString, !absolute.isEmpty, absolute != "about:blank" {
                        self.config.isStartPage = false
                        self.config.urlString = absolute
                    }
                }
            },
            webView.observe(\.isLoading, options: [.new]) { [weak self] webView, _ in
                let loading = webView.isLoading
                Task { @MainActor [weak self] in
                    self?.isLoading = loading
                }
            },
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
                let progress = webView.estimatedProgress
                Task { @MainActor [weak self] in
                    self?.estimatedProgress = progress
                }
            },
            webView.observe(\.canGoBack, options: [.new]) { [weak self] webView, _ in
                let back = webView.canGoBack
                Task { @MainActor [weak self] in
                    self?.canGoBack = back
                }
            },
            webView.observe(\.canGoForward, options: [.new]) { [weak self] webView, _ in
                let forward = webView.canGoForward
                Task { @MainActor [weak self] in
                    self?.canGoForward = forward
                }
            }
        ]
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
        let root = scenes.first?.windows.first(where: { $0.isKeyWindow })?.rootViewController
            ?? scenes.first?.windows.first?.rootViewController
        var current = root
        while let presented = current?.presentedViewController {
            current = presented
        }
        return current
    }
}

// MARK: - WKNavigationDelegate

extension WebViewInstance: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        lastError = nil
        findMatchCount = 0
        findCurrentIndex = 0
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        lastError = nil
        applyZoomScale()
        applyWebDarkMode()
        applyBackgroundAudioHelper()
        if config.isMuted {
            applyMuteState()
        }
        if let urlStr = webView.url?.absoluteString, !urlStr.isEmpty, urlStr != "about:blank" {
            onDidVisitURL?(title.isEmpty ? displayHost : title, urlStr)
        }
        onConfigChanged?()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            self?.captureThumbnail()
        }
    }

    private static func isIgnorableWebKitError(_ error: Error) -> Bool {
        let nsError = error as NSError
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            return true
        }
        // WebKitErrorDomain: 101 (Cancelled), 102 (Frame load interrupted by policy change), 204 (Plug-in handled load)
        if nsError.domain == "WebKitErrorDomain" && [101, 102, 204].contains(nsError.code) {
            return true
        }
        return false
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if Self.isIgnorableWebKitError(error) {
            return
        }
        lastError = error.localizedDescription
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if Self.isIgnorableWebKitError(error) {
            return
        }
        lastError = error.localizedDescription
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        preferences: WKWebpagePreferences,
        decisionHandler: @escaping (WKNavigationActionPolicy, WKWebpagePreferences) -> Void
    ) {
        preferences.preferredContentMode = config.userAgentPreset.prefersDesktopContentMode ? .desktop : .mobile
        preferences.allowsContentJavaScript = config.javaScriptEnabled

        // Kiểm soát Deep Link / mở app ngoài (chỉ áp dụng cho khung chính hoặc người dùng bấm link)
        if let url = navigationAction.request.url,
           let scheme = url.scheme?.lowercased(),
           !["http", "https", "about", "blob", "data", "javascript"].contains(scheme) {
            let isMainOrUserClick = (navigationAction.targetFrame?.isMainFrame ?? true)
                || navigationAction.navigationType == .linkActivated
            guard isMainOrUserClick else {
                decisionHandler(.cancel, preferences)
                return
            }
            let policy = preferencesProvider?().deepLinkPolicy ?? .askBeforeOpening
            switch policy {
            case .blockExternalApps:
                decisionHandler(.cancel, preferences)
                return
            case .allowAll:
                UIApplication.shared.open(url)
                decisionHandler(.cancel, preferences)
                return
            case .askBeforeOpening:
                decisionHandler(.cancel, preferences)
                if let presenter = Self.topViewController() {
                    let alert = UIAlertController(
                        title: "Mở ứng dụng ngoài?",
                        message: "Trang web muốn mở liên kết:\n\(url.absoluteString)",
                        preferredStyle: .alert
                    )
                    alert.addAction(UIAlertAction(title: "Ở lại trình duyệt", style: .cancel))
                    alert.addAction(UIAlertAction(title: "Mở ứng dụng", style: .default) { _ in
                        UIApplication.shared.open(url)
                    })
                    presenter.present(alert, animated: true)
                }
                return
            }
        }

        if navigationAction.shouldPerformDownload {
            decisionHandler(.download, preferences)
            return
        }

        decisionHandler(.allow, preferences)
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        if !navigationResponse.canShowMIMEType {
            decisionHandler(.download)
            return
        }

        if let httpResponse = navigationResponse.response as? HTTPURLResponse {
            let disposition = (httpResponse.value(forHTTPHeaderField: "Content-Disposition") ?? "").lowercased()
            if disposition.contains("attachment") {
                decisionHandler(.download)
                return
            }
        }

        if navigationResponse.isForMainFrame,
           let ext = navigationResponse.response.url?.pathExtension.lowercased(),
           ["ipa", "zip", "rar", "7z", "tar", "gz", "dmg", "pkg", "apk", "exe", "deb", "mp3", "m4a", "flac", "wav", "docx", "xlsx", "pptx", "epub", "bin"].contains(ext) {
            decisionHandler(.download)
            return
        }

        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        DownloadManager.shared.attach(download: download)
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        DownloadManager.shared.attach(download: download)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        if !config.isStartPage {
            webView.reload()
        }
    }
}

// MARK: - WKUIDelegate

extension WebViewInstance: WKUIDelegate {
    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let created = onOpenNewTab?(navigationAction.request.url, configuration) {
            return created
        }
        if let url = navigationAction.request.url {
            webView.load(URLRequest(url: url))
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        guard let presenter = Self.topViewController() else {
            completionHandler()
            return
        }
        let alert = UIAlertController(title: displayHost, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        presenter.present(alert, animated: true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        guard let presenter = Self.topViewController() else {
            completionHandler(false)
            return
        }
        let alert = UIAlertController(title: displayHost, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Huỷ", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "Đồng ý", style: .default) { _ in completionHandler(true) })
        presenter.present(alert, animated: true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        guard let presenter = Self.topViewController() else {
            completionHandler(nil)
            return
        }
        let alert = UIAlertController(title: displayHost, message: prompt, preferredStyle: .alert)
        alert.addTextField { field in
            field.text = defaultText
        }
        alert.addAction(UIAlertAction(title: "Huỷ", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completionHandler(alert.textFields?.first?.text)
        })
        presenter.present(alert, animated: true)
    }
}
