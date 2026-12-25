import SwiftUI

/// Màn hình chính chuẩn GlassWeb Browser — Liquid Glass iOS 26:
/// Duyệt web tràn viền trên 4 hình nền kính lỏng, thanh điều hướng nổi tách cụm ở đáy,
/// Chia màn hình kéo giãn được, Cửa sổ Pop-up đèn giao thông thu gọn thành chip,
/// Trình chuyển Tab kính mờ (Tab / Ẩn danh) và Ngăn kéo Menu nhanh + Hình nền.
struct MainBrowserView: View {
    @ObservedObject var tabManager: TabManager

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var drawerPage: GlassDrawerPage?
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

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Hình nền kính lỏng 4 chủ đề (tự chuyển Kính Khói khi ở tab Ẩn danh)
                GlassWallpaperView(
                    wallpaper: tabManager.preferences.wallpaper,
                    isPrivateMode: tabManager.isPrivateModeActive
                )

                // Khu vực nội dung chính tràn viền
                VStack(spacing: 0) {
                    if !tabManager.isFocusMode && tabManager.preferences.showTopTabStrip {
                        TabStripView(
                            tabManager: tabManager,
                            onOpenSettings: { tab in settingsTargetTab = tab },
                            onOpenBatchSheet: { showingBatchSheet = true }
                        )
                    }

                    Group {
                        if tabManager.layoutMode == .single {
                            SingleTabWebStack(
                                tabManager: tabManager,
                                onOpenBatchSheet: { showingBatchSheet = true },
                                onOpenBookmarks: {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                        drawerPage = .bookmarks
                                    }
                                }
                            )
                        } else {
                            MultiGridView(
                                tabManager: tabManager,
                                onOpenSettings: { tab in settingsTargetTab = tab },
                                onOpenBatchSheet: { showingBatchSheet = true },
                                onOpenBookmarks: {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                        drawerPage = .bookmarks
                                    }
                                }
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                // Lớp cửa sổ Pop-up nổi (traffic lights + kéo di chuyển + resize)
                if let floatTab = tabManager.floatingTab, !tabManager.isFloatingMinimized, !tabManager.isShowingGridOverlay {
                    FloatingTabPiPView(
                        tabManager: tabManager,
                        tab: floatTab,
                        containerSize: geo.size,
                        onOpenSettings: { tab in settingsTargetTab = tab },
                        onOpenBatchSheet: { showingBatchSheet = true },
                        onOpenBookmarks: {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                drawerPage = .bookmarks
                            }
                        }
                    )
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
                    .zIndex(30)
                }

                // Khối đáy: Chip Pop-up thu gọn + Toast + Find Bar + Thanh điều hướng nổi tách cụm
                VStack(spacing: 8) {
                    Spacer()

                    // Chip Pop-up thu gọn (khi bấm chấm Vàng trên Pop-up)
                    if let floatTab = tabManager.floatingTab, tabManager.isFloatingMinimized, !tabManager.isShowingGridOverlay {
                        MinimizedPopupChipView(
                            tab: floatTab,
                            onRestore: {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                                    tabManager.isFloatingMinimized = false
                                }
                            },
                            onClose: {
                                tabManager.closeFloatingTab()
                            }
                        )
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    // Toast kính lỏng nổi
                    if let toastMessage {
                        Text(toastMessage)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.primary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 9)
                            .liquidGlass(tier: .strong, cornerRadius: 20, shadowRadius: 12)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    // Thanh Tìm trong trang
                    if showingFindBar, let activeTab = tabManager.activeTab {
                        FindOnPageBar(tab: activeTab, isPresented: $showingFindBar)
                            .padding(.horizontal, 12)
                    }

                    // Split Floating Bottom Dock
                    if !tabManager.isFocusMode && !tabManager.isShowingGridOverlay {
                        GlassBottomDock(
                            tabManager: tabManager,
                            activeTab: tabManager.activeTab,
                            onToggleTabs: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                                    drawerPage = nil
                                    tabManager.captureActiveThumbnails()
                                    tabManager.isShowingGridOverlay.toggle()
                                }
                            },
                            onToggleMenu: {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                    drawerPage = (drawerPage == nil) ? .menu : nil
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
                    }
                }
                .zIndex(40)

                // Nút thoát Chế độ Tràn viền (Focus Mode)
                if tabManager.isFocusMode {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    tabManager.isFocusMode = false
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "arrow.down.right.and.arrow.up.left")
                                    Text("Thoát toàn màn hình")
                                        .font(.caption.weight(.semibold))
                                }
                                .foregroundColor(.primary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .liquidGlass(tier: .strong, cornerRadius: 20, shadowRadius: 10)
                            }
                            .padding(.trailing, 14)
                            .padding(.bottom, 16)
                        }
                    }
                    .zIndex(45)
                }

                // Lớp phủ Quản lý Tab (Tab / Ẩn danh + Chia / Pop-up)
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
                    .transition(.opacity)
                    .zIndex(65)
                }

                // Ngăn kéo Menu nhanh / Cài đặt hình nền / Dấu trang / Lịch sử
                GlassQuickDrawer(
                    tabManager: tabManager,
                    currentPage: $drawerPage,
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
                    onOpenFullSettings: { showingAppSettings = true },
                    onShowToast: showToast
                )
                .zIndex(60)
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
                        onOpenBatchSheet: onOpenBatchSheet,
                        onOpenBookmarks: onOpenBookmarks
                    )
                    .opacity(isSelected ? 1 : 0)
                    .allowsHitTesting(isSelected)
                    .zIndex(isSelected ? 1 : 0)
                }
            }
        }
    }
}

private struct SingleTabContentView: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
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
                WebViewContainer(webView: tab.webView)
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
