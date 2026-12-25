import SwiftUI

/// Màn hình chính chuẩn GlassWeb Browser — Liquid Glass iOS 26:
/// Duyệt web tràn viền trên 4 hình nền kính lỏng, thanh điều hướng nổi tách cụm ở đáy,
/// Chia màn hình kéo giãn được, Cửa sổ Pop-up đèn giao thông thu gọn thành chip,
/// Trình chuyển Tab kính mờ (Tab / Ẩn danh) và Ngăn kéo Menu nhanh + Hình nền.
struct MainBrowserView: View {
    @ObservedObject var tabManager: TabManager
    @StateObject private var wallpaperStore = CustomWallpaperStore.shared

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.colorScheme) private var colorScheme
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
                // Hình nền kính lỏng (hỗ trợ ảnh từ thư viện & hiệu ứng chuyển động)
                GlassWallpaperView(
                    wallpaper: tabManager.preferences.wallpaper,
                    isPrivateMode: tabManager.isPrivateModeActive,
                    customImage: tabManager.preferences.useCustomPhotoWallpaper ? wallpaperStore.image : nil,
                    isAnimated: tabManager.preferences.animatedWallpaper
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

                // Lớp cửa sổ Pop-up nổi (traffic lights + kéo di chuyển mượt không giật + resize)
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
                if !tabManager.isFocusMode && !tabManager.isShowingGridOverlay {
                    VStack(spacing: 0) {
                        Spacer()
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0.0),
                                .init(color: Color.black.opacity(colorScheme == .dark ? 0.36 : 0.16), location: 0.45),
                                .init(color: Color.black.opacity(colorScheme == .dark ? 0.72 : 0.42), location: 1.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: horizontalSizeClass == .compact ? 176 : 124)
                    }
                    .ignoresSafeArea(edges: .bottom)
                    .allowsHitTesting(false)
                    .transition(.opacity)
                    .zIndex(35)
                }

                // Khối đáy: Chip Pop-up thu gọn + Toast + Find Bar + Thanh điều hướng nổi tách cụm
                VStack(spacing: 8) {
                    Spacer()

                    if let floatTab = tabManager.floatingTab, tabManager.isFloatingMinimized, !tabManager.isShowingGridOverlay {
                        MinimizedPopupChipView(
                            tab: floatTab,
                            onRestore: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                                    tabManager.isFloatingMinimized = false
                                }
                            },
                            onClose: {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                    tabManager.closeFloatingTab()
                                }
                            }
                        )
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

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

                    if !tabManager.isFocusMode && !tabManager.isShowingGridOverlay {
                        GlassBottomDock(
                            tabManager: tabManager,
                            activeTab: tabManager.activeTab,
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
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .zIndex(65)
                }

                // Ngăn kéo Menu nhanh / Cài đặt hình nền / Dấu trang / Lịch sử
                GlassQuickDrawer(
                    tabManager: tabManager,
                    wallpaperStore: wallpaperStore,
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
