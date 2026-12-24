import SwiftUI

/// Màn hình chính theo đúng thiết kế Liquid Glass tối giản (nền pastel mesh, nút + & thanh tìm kiếm mở rộng ở đỉnh,
/// thẻ trang web bo góc 28pt, lưới "Các tab" trực tiếp, Chia đôi có "Đổi tab", "Tab nổi" PiP kéo thả được,
/// khay "Thêm" nổi và thanh công cụ 5 nút ở đáy), tích hợp trọn bộ tính năng Orion Browser & Đa Tab.
struct MainBrowserView: View {
    @ObservedObject var tabManager: TabManager

    @State private var isSearching = false
    @State private var showMore = false
    @State private var showingBatchSheet = false
    @State private var showingLibrary = false
    @State private var showingAppSettings = false
    @State private var showingFindBar = false
    @State private var settingsTargetTab: WebViewInstance?
    @State private var readerArticle: ReaderArticle?
    @State private var sharePayload: SharePayload?
    @State private var statusNote: String?

    private struct SharePayload: Identifiable {
        let id = UUID()
        let items: [Any]
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            // Nền pastel mesh 4 góc chuẩn mockup
            PastelMeshBackground()

            VStack(spacing: 0) {
                if !tabManager.isFocusMode {
                    // Banner giữ sáng màn hình nếu bật
                    if tabManager.keepScreenAwake {
                        HStack(spacing: 6) {
                            Image(systemName: "sun.max.fill")
                                .font(.caption2)
                                .foregroundColor(.orange)
                            Text("Giữ sáng màn hình • \(tabManager.tabs.count) tab đang chạy")
                                .font(.caption2.weight(.medium))
                                .foregroundColor(.primary.opacity(0.8))
                            Spacer()
                            Button("Tắt") {
                                tabManager.keepScreenAwake = false
                            }
                            .font(.caption2.weight(.bold))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 4)
                    }

                    // Thanh tab ngang tuỳ chọn (tắt mặc định để giữ đúng giao diện tối giản của mockup)
                    if tabManager.preferences.showTopTabStrip {
                        TabStripView(
                            tabManager: tabManager,
                            onOpenSettings: { tab in settingsTargetTab = tab },
                            onOpenBatchSheet: { showingBatchSheet = true }
                        )
                    }

                    // Thanh đỉnh Liquid Glass: Nút + tròn (44×44) + Domain Pill + Thanh tìm kiếm mở rộng
                    LiquidTopHeaderBar(
                        tabManager: tabManager,
                        activeTab: tabManager.activeTab,
                        isSearching: $isSearching,
                        onOpenWebsiteSettings: {
                            settingsTargetTab = tabManager.activeTab
                        },
                        onOpenBatchSheet: {
                            showingBatchSheet = true
                        },
                        onSearchSubmit: { query in
                            showMore = false
                            if tabManager.isShowingGridOverlay {
                                tabManager.createTab(
                                    urlString: BrowserTabConfig.normalizeInputToURL(
                                        query,
                                        searchEngine: tabManager.preferences.searchEngine
                                    ).absoluteString,
                                    select: true
                                )
                            } else if let active = tabManager.activeTab {
                                active.load(input: query)
                            } else {
                                tabManager.createTab(urlString: query, select: true)
                            }
                        }
                    )
                }

                // Dòng thông báo trạng thái nhẹ nhàng (role="status" như mockup)
                if let statusNote, !tabManager.isFocusMode {
                    Text(statusNote)
                        .font(.system(size: 12.5, weight: .medium, design: .rounded))
                        .foregroundColor(.primary.opacity(0.75))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 18)
                        .padding(.bottom, 4)
                        .transition(.opacity)
                }

                // Vùng nội dung chính: Lưới Các tab | Trang đơn bo 28pt | Chia đôi / Lưới đa tab
                Group {
                    if tabManager.isShowingGridOverlay {
                        InlineTabGridView(
                            tabManager: tabManager,
                            onOpenSettings: { tab in settingsTargetTab = tab },
                            onOpenBatchSheet: { showingBatchSheet = true }
                        )
                    } else if tabManager.layoutMode == .single {
                        SingleTabWebStack(
                            tabManager: tabManager,
                            onOpenBatchSheet: { showingBatchSheet = true },
                            onOpenLibrary: { showingLibrary = true }
                        )
                        .liquidGlass(cornerRadius: tabManager.isFocusMode ? 0 : 28, shadowRadius: tabManager.isFocusMode ? 0 : 12)
                    } else {
                        MultiGridView(
                            tabManager: tabManager,
                            onOpenSettings: { tab in settingsTargetTab = tab },
                            onOpenBatchSheet: { showingBatchSheet = true },
                            onOpenLibrary: { showingLibrary = true }
                        )
                    }
                }
                .padding(.horizontal, tabManager.isFocusMode ? 0 : 14)
                .padding(.top, tabManager.isFocusMode ? 0 : 4)
                .padding(.bottom, tabManager.isFocusMode ? 0 : 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Thanh Tìm trong trang (Find on Page)
                if showingFindBar, let activeTab = tabManager.activeTab {
                    FindOnPageBar(tab: activeTab, isPresented: $showingFindBar)
                        .padding(.horizontal, 10)
                        .padding(.bottom, 6)
                }

                // Khay "Thêm" nổi phía trên thanh công cụ (Chia đôi, Tab nổi, Chia sẻ, Lưu + Orion tools)
                if showMore && !tabManager.isFocusMode {
                    HStack {
                        Spacer()
                        LiquidMorePopoverBar(
                            tabManager: tabManager,
                            activeTab: tabManager.activeTab,
                            onSplitToggle: {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                    showMore = false
                                    tabManager.toggleSplitView()
                                }
                            },
                            onFloatingToggle: {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                    showMore = false
                                    tabManager.toggleFloatingTab()
                                }
                            },
                            onShare: {
                                showMore = false
                                if let activeTab = tabManager.activeTab,
                                   !activeTab.config.isStartPage,
                                   let url = activeTab.currentURL ?? URL(string: activeTab.config.urlString) {
                                    sharePayload = SharePayload(items: [url])
                                } else {
                                    showStatus("Mở một trang web để chia sẻ liên kết.")
                                }
                            },
                            onSaveBookmark: {
                                showMore = false
                                if let activeTab = tabManager.activeTab, !activeTab.config.isStartPage {
                                    let added = tabManager.toggleBookmark(for: activeTab)
                                    showStatus(added ? "Đã lưu vào dấu trang." : "Đã bỏ lưu khỏi dấu trang.")
                                } else {
                                    showStatus("Mở một trang web trước khi lưu dấu trang.")
                                }
                            },
                            onGrid2x2: {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                    showMore = false
                                    tabManager.isShowingGridOverlay = false
                                    tabManager.floatingTabID = nil
                                    tabManager.layoutMode = (tabManager.layoutMode == .grid2x2) ? .single : .grid2x2
                                }
                            },
                            onBatchOpen: {
                                showMore = false
                                showingBatchSheet = true
                            },
                            onReaderMode: {
                                showMore = false
                                if let activeTab = tabManager.activeTab {
                                    openReaderMode(for: activeTab)
                                }
                            },
                            onFindOnPage: {
                                showMore = false
                                if let activeTab = tabManager.activeTab, !activeTab.config.isStartPage {
                                    showingFindBar = true
                                } else {
                                    showStatus("Mở một trang web để tìm kiếm nội dung.")
                                }
                            },
                            onLibrary: {
                                showMore = false
                                showingLibrary = true
                            },
                            onFocusMode: {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    showMore = false
                                    tabManager.isShowingGridOverlay = false
                                    tabManager.isFocusMode = true
                                }
                            },
                            onExportPDF: {
                                showMore = false
                                if let activeTab = tabManager.activeTab {
                                    exportPDF(for: activeTab)
                                }
                            },
                            onAppSettings: {
                                showMore = false
                                showingAppSettings = true
                            }
                        )
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 8)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                // Thanh công cụ nổi Liquid Glass 5 nút chuẩn mockup: Lùi | Tiến | Tải lại | Các tab | Thêm
                if !tabManager.isFocusMode {
                    LiquidBottomDock(
                        tabManager: tabManager,
                        activeTab: tabManager.activeTab,
                        showMore: $showMore,
                        onReload: {
                            showMore = false
                            if let activeTab = tabManager.activeTab {
                                activeTab.reload()
                                showStatus("Đang tải lại \(activeTab.displayTitle)...")
                            }
                        },
                        onToggleGrid: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                showMore = false
                                isSearching = false
                                if !tabManager.isShowingGridOverlay {
                                    tabManager.captureActiveThumbnails()
                                }
                                tabManager.isShowingGridOverlay.toggle()
                            }
                            tabManager.triggerLightHaptic()
                        }
                    )
                }
            }

            // Cửa sổ "Tab nổi" (PiP Live WebView) nổi ở góc dưới phải phía trên thanh công cụ
            if let floatTab = tabManager.floatingTab, !tabManager.isShowingGridOverlay {
                FloatingTabPiPView(
                    tabManager: tabManager,
                    tab: floatTab,
                    onOpenSettings: { tab in settingsTargetTab = tab }
                )
                .padding(.trailing, 14)
                .padding(.bottom, tabManager.isFocusMode ? 70 : (showMore ? 228 : 88))
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }

            // Nút thoát Chế độ Tràn viền (Focus Mode)
            if tabManager.isFocusMode {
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
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .liquidGlass(cornerRadius: 20, shadowRadius: 8)
                }
                .padding(.trailing, 14)
                .padding(.bottom, 16)
            }
        }
        .sheet(isPresented: $showingBatchSheet) {
            BatchOpenSheet(tabManager: tabManager)
        }
        .sheet(isPresented: $showingLibrary) {
            LibrarySheet(tabManager: tabManager)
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
            showStatus("Mở một bài viết trước khi dùng Chế độ Đọc.")
            return
        }
        Task {
            if let article = await ReaderModeExtractor.extract(from: tab.webView) {
                readerArticle = article
            } else {
                showStatus("Trang này không đủ văn bản cho Chế độ Đọc.")
            }
        }
    }

    private func exportPDF(for tab: WebViewInstance) {
        guard !tab.config.isStartPage else {
            showStatus("Mở một trang web trước khi xuất PDF.")
            return
        }
        showStatus("Đang tạo file PDF toàn trang...")
        Task {
            if let url = await tab.exportFullPagePDF() {
                sharePayload = SharePayload(items: [url])
            } else {
                showStatus("Không thể xuất PDF cho trang này.")
            }
        }
    }

    private func showStatus(_ message: String) {
        withAnimation(.easeInOut(duration: 0.18)) {
            statusNote = message
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation(.easeInOut(duration: 0.25)) {
                if statusNote == message {
                    statusNote = nil
                }
            }
        }
    }
}

/// Giữ toàn bộ các tab đang mở sống song song trong ZStack để chuyển tab tức thì không bị tải lại.
/// Tránh tranh chấp superview nếu tab đó đang được hiển thị trong cửa sổ "Tab nổi" (PiP).
private struct SingleTabWebStack: View {
    @ObservedObject var tabManager: TabManager
    let onOpenBatchSheet: () -> Void
    let onOpenLibrary: () -> Void

    var body: some View {
        ZStack {
            ForEach(tabManager.tabs) { tab in
                let isSelected = tab.id == tabManager.activeTabID
                let isInFloatingPiP = tab.id == tabManager.floatingTabID

                if isInFloatingPiP {
                    if isSelected {
                        VStack(spacing: 12) {
                            Image(systemName: "pip.fill")
                                .font(.largeTitle)
                                .foregroundColor(.accentColor)
                            Text("\"\(tab.displayTitle)\" đang mở ở Tab nổi")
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
                        onOpenLibrary: onOpenLibrary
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
    let onOpenLibrary: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            if tab.config.isStartPage {
                StartPageView(
                    tabManager: tabManager,
                    tab: tab,
                    onOpenBatchSheet: onOpenBatchSheet,
                    onOpenLibrary: onOpenLibrary
                )
            } else {
                WebViewContainer(webView: tab.webView)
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
                .padding(10)
                .liquidGlass(cornerRadius: 14, shadowRadius: 6)
                .padding(12)
            }
        }
    }
}
