import SwiftUI

/// Màn hình chính chuẩn Liquid Glass iOS 26 (Neon Purple-Orange):
/// - Tự ẩn thanh điều hướng khi gõ phím trong trang web (sửa triệt để lỗi bàn phím đẩy dock lên giữa màn hình)
/// - Cho phép ẩn/hiện thanh điều hướng bằng vuốt xuống hoặc nút trong Menu (hiện nút nhỏ gọn ở góc phải dưới để mở lại)
/// - Tự đồng bộ `bottomInset` cho WKWebView & Split View theo hướng xoay màn hình để dock không bao giờ che nội dung tab.
struct MainBrowserView: View {
    @ObservedObject var tabManager: TabManager
    @StateObject private var wallpaperStore = CustomWallpaperStore.shared
    @StateObject private var downloadManager = DownloadManager.shared
    @StateObject private var keyboard = KeyboardObserver()

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.colorScheme) private var colorScheme

    @State private var drawerPage: GlassDrawerPage?
    @State private var isDockHidden = false
    @State private var isURLFocused = false
    @State private var showingBatchSheet = false
    @State private var showingAppSettings = false
    @State private var showingFindBar = false
    @State private var settingsTargetTab: WebViewInstance?
    @State private var readerArticle: ReaderArticle?
    @State private var sharePayload: SharePayload?
    @State private var toastMessage: String?

    private struct SharePayload: Identifiable {
        let id = UUID()
        let items: [Any]
    }

    private var isDockVisible: Bool {
        !tabManager.isFocusMode && !tabManager.isShowingGridOverlay && !isDockHidden
    }

    private var isCompactLandscape: Bool {
        verticalSizeClass == .compact
    }

    /// Khoảng đệm đáy dành cho WKWebView / Split View để cuộn qua được thanh điều hướng mà không bị che nút
    private var dockReserveHeight: CGFloat {
        guard isDockVisible else { return 0 }
        if isCompactLandscape || horizontalSizeClass == .regular {
            return 66
        }
        return 124
    }

    var body: some View {
        ZStack {
            // Lớp nền, WebView, Chia đôi, Pop-up & Bong bóng chat: giữ nguyên kích thước màn hình khi mở bàn phím
            GeometryReader { geo in
                ZStack {
                    // Hình nền kính lỏng (Tím Cam Neon, Ảnh tĩnh, GIF hoặc Video lặp)
                    GlassWallpaperView(
                        wallpaper: tabManager.preferences.wallpaper,
                        isPrivateMode: tabManager.isPrivateModeActive,
                        customMediaType: tabManager.preferences.useCustomPhotoWallpaper ? wallpaperStore.mediaType : .none,
                        customImage: wallpaperStore.staticImage,
                        customGIFData: wallpaperStore.gifData,
                        customVideoURL: wallpaperStore.videoURL
                    )

                    // Khu vực nội dung chính tràn viền
                    VStack(spacing: 0) {
                        if !tabManager.isFocusMode && tabManager.preferences.showTopTabStrip {
                            TabStripView(
                                tabManager: tabManager,
                                onOpenSettings: { tab in settingsTargetTab = tab },
                                onOpenBatchSheet: { showingBatchSheet = true }
                            )
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        Group {
                            if tabManager.layoutMode == .single {
                                SingleTabWebStack(
                                    tabManager: tabManager,
                                    bottomInset: dockReserveHeight,
                                    onOpenBatchSheet: { showingBatchSheet = true },
                                    onOpenBookmarks: {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                            drawerPage = .bookmarks
                                        }
                                    }
                                )
                                .transition(.opacity.combined(with: .scale(scale: 0.98)))
                            } else {
                                MultiGridView(
                                    tabManager: tabManager,
                                    bottomReserveHeight: dockReserveHeight,
                                    onOpenSettings: { tab in settingsTargetTab = tab },
                                    onOpenBatchSheet: { showingBatchSheet = true },
                                    onOpenBookmarks: {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                            drawerPage = .bookmarks
                                        }
                                    }
                                )
                                .transition(.opacity.combined(with: .scale(scale: 0.97)))
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .animation(.spring(response: 0.36, dampingFraction: 0.86), value: tabManager.layoutMode)
                    }

                    // Lớp cửa sổ Pop-up nổi (traffic lights + thanh tìm kiếm riêng + kéo mượt không giật + resize)
                    if let floatTab = tabManager.floatingTab, !tabManager.isFloatingMinimized, !tabManager.isShowingGridOverlay {
                        FloatingTabPiPView(
                            tabManager: tabManager,
                            tab: floatTab,
                            containerSize: geo.size,
                            onOpenSettings: { tab in settingsTargetTab = tab },
                            onOpenBatchSheet: { showingBatchSheet = true },
                            onOpenBookmarks: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    drawerPage = .bookmarks
                                }
                            }
                        )
                        .id(floatTab.id)
                        .transition(.scale(scale: 0.88).combined(with: .opacity))
                        .zIndex(30)
                    }

                    // Lớp gradient đen mềm ở đáy tách biệt rõ ràng cụm thanh công cụ khỏi nền/trang web
                    if isDockVisible && !keyboard.isVisible {
                        VStack(spacing: 0) {
                            Spacer()
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: 0.0),
                                    .init(color: Color.black.opacity(colorScheme == .dark ? 0.38 : 0.16), location: 0.45),
                                    .init(color: Color.black.opacity(colorScheme == .dark ? 0.74 : 0.44), location: 1.0)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: (isCompactLandscape || horizontalSizeClass == .regular) ? 104 : 172)
                        }
                        .ignoresSafeArea(edges: .bottom)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                        .zIndex(35)
                    }

                    // Bong bóng chat nổi kiểu Messenger khi thu gọn cửa sổ Pop-up (tự hút vào mép trái/phải)
                    if let floatTab = tabManager.floatingTab, tabManager.isFloatingMinimized, !tabManager.isShowingGridOverlay {
                        MessengerChatBubbleView(
                            tab: floatTab,
                            containerSize: geo.size,
                            onRestore: {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                                    tabManager.isFloatingMinimized = false
                                }
                            },
                            onClose: {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                    tabManager.closeFloatingTab()
                                }
                            }
                        )
                        .transition(.scale(scale: 0.6).combined(with: .opacity))
                        .zIndex(42)
                    }
                }
            }
            .ignoresSafeArea(.keyboard)

            // Chạm bất kỳ đâu bên ngoài khi đang nhập thanh tìm kiếm để hạ bàn phím ngay lập tức
            if isURLFocused {
                Color.black.opacity(0.001)
                    .ignoresSafeArea()
                    .onTapGesture {
                        isURLFocused = false
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                    .zIndex(38)
            }

            // Khối đáy: Toast + Find Bar + Thanh điều hướng nổi
            // Đẩy chính xác bằng keyboard.effectiveHeight (tính theo UIWindow, không bị lệch bởi GeometryReader)
            VStack(spacing: 8) {
                Spacer()

                if let toastMessage {
                    Text(toastMessage)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .liquidGlass(tier: .strong, cornerRadius: 20, shadowRadius: 12)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                if showingFindBar, let activeTab = tabManager.activeTab {
                    FindOnPageBar(tab: activeTab, isPresented: $showingFindBar)
                        .padding(.horizontal, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                if isDockVisible {
                    GlassBottomDock(
                        tabManager: tabManager,
                        activeTab: tabManager.activeTab,
                        isURLFocusedBinding: $isURLFocused,
                        onToggleTabs: {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                                drawerPage = nil
                                tabManager.captureActiveThumbnails()
                                tabManager.isShowingGridOverlay.toggle()
                            }
                        },
                        onToggleMenu: {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                                drawerPage = (drawerPage == nil) ? .menu : nil
                            }
                        },
                        onHideDock: {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                                isDockHidden = true
                            }
                        },
                        onOpenWebsiteSettings: {
                            settingsTargetTab = tabManager.activeTab
                        },
                        onOpenBatchSheet: {
                            showingBatchSheet = true
                        },
                        onShowToast: showToast
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.bottom, keyboard.effectiveHeight)
            .ignoresSafeArea(.keyboard, edges: .bottom)
            .animation(.easeOut(duration: max(0.18, keyboard.animationDuration)), value: keyboard.effectiveHeight)
            .animation(.spring(response: 0.32, dampingFraction: 0.86), value: isDockVisible)
            .zIndex(40)

            // Nút kính lỏng nhỏ gọn ở góc phải dưới để hiện lại Thanh điều hướng (hoặc thoát Tràn viền)
            if (isDockHidden || tabManager.isFocusMode) && !tabManager.isShowingGridOverlay && !keyboard.isVisible {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button {
                            tabManager.triggerLightHaptic()
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                                isDockHidden = false
                                tabManager.isFocusMode = false
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "chevron.up")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(GlassTheme.neonGradient)
                                Text("\(tabManager.tabs.count)")
                                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                    .foregroundColor(.primary)
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 40)
                            .contentShape(Capsule())
                            .liquidGlass(tier: .strong, cornerRadius: 20, shadowRadius: 12)
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, 14)
                        .padding(.bottom, 12)
                        .accessibilityLabel("Hiện thanh điều hướng")
                    }
                }
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .transition(.scale(scale: 0.85).combined(with: .opacity))
                .zIndex(45)
            }

            // Lớp phủ Quản lý Tab
            if tabManager.isShowingGridOverlay {
                InlineTabGridView(
                    tabManager: tabManager,
                    onOpenSettings: { tab in
                        tabManager.isShowingGridOverlay = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                            settingsTargetTab = tab
                        }
                    },
                    onOpenBatchSheet: {
                        tabManager.isShowingGridOverlay = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                            showingBatchSheet = true
                        }
                    },
                    onDismiss: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                            tabManager.isShowingGridOverlay = false
                        }
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                .zIndex(65)
            }

            // Ngăn kéo Menu nhanh / Hình nền / Dấu trang / Lịch sử / Tệp tải xuống
            GlassQuickDrawer(
                tabManager: tabManager,
                wallpaperStore: wallpaperStore,
                downloadManager: downloadManager,
                currentPage: $drawerPage,
                keyboardBottomOffset: keyboard.effectiveHeight,
                onOpenBatchSheet: { showingBatchSheet = true },
                onOpenWebsiteSettings: { settingsTargetTab = tabManager.activeTab },
                onOpenReaderMode: {
                    if let activeTab = tabManager.activeTab {
                        openReaderMode(for: activeTab)
                    }
                },
                onOpenFindOnPage: {
                    if let activeTab = tabManager.activeTab, !activeTab.config.isStartPage {
                        showingFindBar = true
                    } else {
                        showToast("Mở một trang web để tìm kiếm nội dung")
                    }
                },
                onExportPDF: {
                    if let activeTab = tabManager.activeTab {
                        exportPDF(for: activeTab)
                    }
                },
                onShareCurrentURL: {
                    if let activeTab = tabManager.activeTab,
                       !activeTab.config.isStartPage,
                       let url = activeTab.currentURL ?? URL(string: activeTab.config.urlString) {
                        sharePayload = SharePayload(items: [url])
                    } else {
                        showToast("Mở một trang web để chia sẻ liên kết")
                    }
                },
                onShareFileURL: { fileURL in
                    sharePayload = SharePayload(items: [fileURL])
                },
                onHideDock: {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        isDockHidden = true
                    }
                },
                onOpenFullSettings: { showingAppSettings = true },
                onShowToast: showToast
            )
            .zIndex(60)
        }
        .onChange(of: downloadManager.latestToast) { msg in
            if let msg {
                showToast(msg)
            }
        }
        .onChange(of: downloadManager.latestCompletedFileURL) { url in
            if let url {
                sharePayload = SharePayload(items: [url])
                downloadManager.latestCompletedFileURL = nil
            }
        }
        .sheet(isPresented: $showingBatchSheet) {
            BatchOpenSheet(tabManager: tabManager)
        }
        .sheet(isPresented: $showingAppSettings) {
            AppSettingsSheet(tabManager: tabManager)
        }
        .sheet(item: $settingsTargetTab) { tab in
            TabSettingsSheet(
                tabManager: tabManager,
                tab: tab,
                onOpenReaderMode: {
                    settingsTargetTab = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        openReaderMode(for: tab)
                    }
                },
                onExportPDF: {
                    settingsTargetTab = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        exportPDF(for: tab)
                    }
                }
            )
        }
        .sheet(item: $readerArticle) { article in
            ReaderModeView(article: article)
        }
        .sheet(item: $sharePayload) { payload in
            ShareSheet(items: payload.items)
        }
    }

    private func openReaderMode(for tab: WebViewInstance) {
        guard !tab.config.isStartPage else {
            showToast("Mở một bài viết trước khi dùng Chế độ Đọc")
            return
        }
        Task {
            if let article = await ReaderModeExtractor.extract(from: tab.webView) {
                readerArticle = article
            } else {
                showToast("Trang này không đủ văn bản cho Chế độ Đọc")
            }
        }
    }

    private func exportPDF(for tab: WebViewInstance) {
        guard !tab.config.isStartPage else {
            showToast("Mở một trang web trước khi xuất PDF")
            return
        }
        showToast("Đang tạo file PDF toàn trang...")
        Task {
            if let url = await tab.exportFullPagePDF() {
                sharePayload = SharePayload(items: [url])
            } else {
                showToast("Không thể xuất PDF cho trang này")
            }
        }
    }

    private func showToast(_ message: String) {
        withAnimation(.easeInOut(duration: 0.18)) {
            toastMessage = message
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation(.easeInOut(duration: 0.25)) {
                if toastMessage == message {
                    toastMessage = nil
                }
            }
        }
    }
}

/// Giữ toàn bộ các tab đang mở sống song song trong ZStack để chuyển tab tức thì không bị tải lại.
private struct SingleTabWebStack: View {
    @ObservedObject var tabManager: TabManager
    let bottomInset: CGFloat
    let onOpenBatchSheet: () -> Void
    let onOpenBookmarks: () -> Void

    var body: some View {
        ZStack {
            ForEach(tabManager.tabs) { tab in
                let isSelected = tab.id == tabManager.activeTabID
                let isInFloatingPiP = tab.id == tabManager.floatingTabID && !tabManager.isFloatingMinimized

                if isInFloatingPiP {
                    if isSelected {
                        VStack(spacing: 12) {
                            Image(systemName: "macwindow.on.rectangle")
                                .font(.largeTitle)
                                .foregroundColor(.accentColor)
                            Text("\"\(tab.displayTitle)\" đang mở ở cửa sổ Pop-up")
                                .font(.headline)
                            Button("Đưa lại màn hình chính") {
                                tabManager.expandFloatingTab()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                } else {
                    SingleTabContentView(
                        tabManager: tabManager,
                        tab: tab,
                        bottomInset: bottomInset,
                        onOpenBatchSheet: onOpenBatchSheet,
                        onOpenBookmarks: onOpenBookmarks
                    )
                    .opacity(isSelected ? 1 : 0)
                    .allowsHitTesting(isSelected)
                    .zIndex(isSelected ? 1 : 0)
                }
            }
        }
        .onChange(of: tabManager.activeTabID) { _ in
            DispatchQueue.main.async {
                tabManager.activeTab?.webView.setNeedsLayout()
                tabManager.activeTab?.webView.setNeedsDisplay()
            }
        }
    }
}

private struct SingleTabContentView: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    let bottomInset: CGFloat
    let onOpenBatchSheet: () -> Void
    let onOpenBookmarks: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            if tab.config.isStartPage {
                StartPageView(
                    tabManager: tabManager,
                    tab: tab,
                    onOpenBatchSheet: onOpenBatchSheet,
                    onOpenBookmarks: onOpenBookmarks
                )
            } else {
                WebViewContainer(webView: tab.webView, bottomInset: bottomInset)
                    .ignoresSafeArea(edges: .bottom)
            }

            if let errorMessage = tab.lastError, !tab.config.isStartPage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text(errorMessage)
                        .font(.caption)
                        .lineLimit(2)
                    Spacer()
                    Button("Thử lại") {
                        tab.reload()
                    }
                    .font(.caption.weight(.bold))
                }
                .padding(12)
                .liquidGlass(tier: .strong, cornerRadius: 16, shadowRadius: 8)
                .padding(.horizontal, 14)
                .padding(.top, 12)
            }
        }
    }
}
