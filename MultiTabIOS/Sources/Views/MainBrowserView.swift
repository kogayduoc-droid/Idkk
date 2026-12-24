import SwiftUI

/// Màn hình trình duyệt chính chuẩn Orion iOS: hỗ trợ thanh địa chỉ Dưới/Trên, Chế độ Tràn viền (Focus Mode),
/// Chế độ Đọc (Reader Mode), Tìm trong trang, Thư viện, Cài đặt toàn cục và Đa Tab song song.
struct MainBrowserView: View {
    @ObservedObject var tabManager: TabManager

    @State private var showingTabSwitcher = false
    @State private var showingBatchSheet = false
    @State private var showingLibrary = false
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
        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
                if !tabManager.isFocusMode {
                    // Banner giữ sáng màn hình
                    if tabManager.keepScreenAwake {
                        HStack(spacing: 6) {
                            Image(systemName: "sun.max.fill")
                                .font(.caption2)
                                .foregroundColor(.orange)
                            Text("Giữ sáng màn hình • \(tabManager.tabs.count) tab đang chạy")
                                .font(.caption2.weight(.medium))
                                .foregroundColor(.secondary)
                            Spacer()
                            Button("Tắt") {
                                tabManager.keepScreenAwake = false
                            }
                            .font(.caption2.weight(.bold))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.1))
                    }

                    // Thanh tab ngang (bật/tắt tuỳ ý như Orion)
                    if tabManager.preferences.showTopTabStrip {
                        TabStripView(
                            tabManager: tabManager,
                            onOpenSettings: { tab in settingsTargetTab = tab },
                            onOpenBatchSheet: { showingBatchSheet = true }
                        )
                    }

                    // Thanh địa chỉ ở trên nếu người dùng chọn kiểu Cổ điển
                    if tabManager.preferences.toolbarPosition == .top, let activeTab = tabManager.activeTab {
                        AddressBarView(
                            tabManager: tabManager,
                            tab: activeTab,
                            onOpenWebsiteSettings: { settingsTargetTab = activeTab },
                            onOpenTabSwitcher: openTabSwitcher,
                            onOpenReaderMode: { openReaderMode(for: activeTab) }
                        )
                        .background(.bar)
                        Divider()
                    }
                }

                // Nội dung trình duyệt chính (1 tab hoặc chia lưới đa tab)
                Group {
                    if tabManager.layoutMode == .single {
                        SingleTabWebStack(
                            tabManager: tabManager,
                            onOpenBatchSheet: { showingBatchSheet = true },
                            onOpenLibrary: { showingLibrary = true }
                        )
                    } else {
                        MultiGridView(
                            tabManager: tabManager,
                            onOpenSettings: { tab in settingsTargetTab = tab },
                            onOpenBatchSheet: { showingBatchSheet = true },
                            onOpenLibrary: { showingLibrary = true }
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Thanh Tìm trong trang (Find on Page)
                if showingFindBar, let activeTab = tabManager.activeTab {
                    FindOnPageBar(tab: activeTab, isPresented: $showingFindBar)
                }

                // Khối thanh công cụ dưới chuẩn Orion (Address Bar nổi + Thanh thao tác 1 tay)
                if !tabManager.isFocusMode {
                    VStack(spacing: 0) {
                        Divider()
                        if tabManager.preferences.toolbarPosition == .bottom, let activeTab = tabManager.activeTab {
                            AddressBarView(
                                tabManager: tabManager,
                                tab: activeTab,
                                onOpenWebsiteSettings: { settingsTargetTab = activeTab },
                                onOpenTabSwitcher: openTabSwitcher,
                                onOpenReaderMode: { openReaderMode(for: activeTab) }
                            )
                        }

                        BottomBrowserBar(
                            tabManager: tabManager,
                            activeTab: tabManager.activeTab,
                            onOpenTabSwitcher: openTabSwitcher,
                            onOpenBatchSheet: { showingBatchSheet = true },
                            onOpenTabSettings: { settingsTargetTab = tabManager.activeTab },
                            onOpenLibrary: { showingLibrary = true },
                            onOpenAppSettings: { showingAppSettings = true },
                            onOpenReaderMode: {
                                if let activeTab = tabManager.activeTab {
                                    openReaderMode(for: activeTab)
                                }
                            },
                            onOpenFindOnPage: {
                                showingFindBar = true
                            },
                            onExportPDF: {
                                if let activeTab = tabManager.activeTab {
                                    exportPDF(for: activeTab)
                                }
                            },
                            onShareCurrentURL: {
                                if let activeTab = tabManager.activeTab,
                                   let url = activeTab.currentURL ?? URL(string: activeTab.config.urlString) {
                                    sharePayload = SharePayload(items: [url])
                                }
                            }
                        )
                    }
                    .background(.ultraThinMaterial)
                }
            }

            // Nút nổi thoát Chế độ Tràn viền (Focus Mode - kiểu Orion)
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
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .shadow(color: Color.black.opacity(0.18), radius: 6, y: 2)
                }
                .padding(.trailing, 14)
                .padding(.bottom, 16)
            }

            // Thông báo nhanh (Toast)
            if let toastMessage {
                Text(toastMessage)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.78))
                    .clipShape(Capsule())
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, tabManager.isFocusMode ? 60 : 112)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .sheet(isPresented: $showingTabSwitcher) {
            TabSwitcherSheet(
                tabManager: tabManager,
                onOpenSettings: { tab in
                    showingTabSwitcher = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        settingsTargetTab = tab
                    }
                },
                onOpenBatchSheet: {
                    showingTabSwitcher = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        showingBatchSheet = true
                    }
                }
            )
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

    private func openTabSwitcher() {
        tabManager.captureActiveThumbnails()
        showingTabSwitcher = true
    }

    private func openReaderMode(for tab: WebViewInstance) {
        guard !tab.config.isStartPage else {
            showToast("Mở một bài viết trước khi dùng Chế độ Đọc.")
            return
        }
        Task {
            if let article = await ReaderModeExtractor.extract(from: tab.webView) {
                readerArticle = article
            } else {
                showToast("Trang này không có đủ nội dung văn bản cho Chế độ Đọc.")
            }
        }
    }

    private func exportPDF(for tab: WebViewInstance) {
        guard !tab.config.isStartPage else { return }
        showToast("Đang tạo file PDF toàn trang...")
        Task {
            if let url = await tab.exportFullPagePDF() {
                sharePayload = SharePayload(items: [url])
            } else {
                showToast("Không thể xuất PDF cho trang này.")
            }
        }
    }

    private func showToast(_ message: String) {
        withAnimation {
            toastMessage = message
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation {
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
    let onOpenLibrary: () -> Void

    var body: some View {
        ZStack {
            ForEach(tabManager.tabs) { tab in
                let isSelected = tab.id == tabManager.activeTabID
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
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .shadow(radius: 4)
                .padding(12)
            }
        }
    }
}
