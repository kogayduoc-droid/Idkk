import SwiftUI

/// Thanh đỉnh tối giản chuẩn mockup Liquid Glass:
/// Nút tròn + (44×44) bên trái | Pill tên miền gọn ở giữa | Thanh tìm kiếm mở rộng mượt (44×44 → toàn chiều rộng) bên phải.
struct LiquidTopHeaderBar: View {
    @ObservedObject var tabManager: TabManager
    let activeTab: WebViewInstance?
    @Binding var isSearching: Bool

    let onOpenWebsiteSettings: () -> Void
    let onOpenBatchSheet: () -> Void
    let onSearchSubmit: (String) -> Void

    @State private var searchText: String = ""
    @FocusState private var isFieldFocused: Bool

    private var suggestions: [(title: String, url: String, icon: String)] {
        guard isSearching else { return [] }
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        var out: [(String, String, String)] = []
        for bm in tabManager.bookmarks where bm.title.lowercased().contains(q) || bm.urlString.lowercased().contains(q) {
            out.append((bm.title, bm.urlString, "star.fill"))
            if out.count >= 3 { break }
        }
        let isPrivate = activeTab?.config.isolationMode == .privateBrowsing
        if !isPrivate {
            for h in tabManager.history where h.title.lowercased().contains(q) || h.urlString.lowercased().contains(q) {
                if !out.contains(where: { $0.1 == h.urlString }) {
                    out.append((h.title.isEmpty ? h.host : h.title, h.urlString, "clock"))
                }
                if out.count >= 6 { break }
            }
        }
        return out
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                // Nút tròn + (44×44) mở tab mới (giữ lâu chọn loại phiên / mở hàng loạt)
                Menu {
                    Button {
                        tabManager.createTab(isolationMode: .isolated, select: true)
                    } label: {
                        Label("Tab mới (Tách Cookie)", systemImage: "person.crop.rectangle.stack")
                    }
                    Button {
                        tabManager.createTab(isolationMode: .shared, select: true)
                    } label: {
                        Label("Tab mới (Phiên chung)", systemImage: "globe")
                    }
                    Button {
                        tabManager.createTab(isolationMode: .privateBrowsing, select: true)
                    } label: {
                        Label("Tab Ẩn danh mới", systemImage: "eye.slash")
                    }
                    Divider()
                    Button(action: onOpenBatchSheet) {
                        Label("Mở hàng loạt (2–12 tab)...", systemImage: "square.stack.3d.up")
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .regular))
                        .foregroundColor(.primary)
                        .frame(width: 44, height: 44)
                        .liquidGlass(cornerRadius: 22, shadowRadius: 10)
                } primaryAction: {
                    tabManager.triggerLightHaptic()
                    tabManager.createTab(select: true)
                }
                .accessibilityLabel("Mở tab mới")

                // Pill tên miền & trạng thái gọn ở giữa (chỉ hiện khi không đang mở ô tìm kiếm)
                if !isSearching {
                    if let activeTab, !tabManager.isShowingGridOverlay {
                        ActiveDomainCapsule(
                            tab: activeTab,
                            onTapDomain: {
                                openSearchPrefilled(with: activeTab)
                            },
                            onTapSettings: onOpenWebsiteSettings
                        )
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                    } else {
                        Spacer(minLength: 0)
                    }
                }

                // Thanh tìm kiếm / nhập URL mở rộng mượt từ 44×44 ra toàn hàng (y hệt mockup!)
                HStack(spacing: 0) {
                    if isSearching {
                        TextField("Tìm hoặc nhập địa chỉ", text: $searchText)
                            .font(.system(size: 15, design: .rounded))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .keyboardType(.webSearch)
                            .submitLabel(.go)
                            .focused($isFieldFocused)
                            .padding(.leading, 14)
                            .frame(height: 44)
                            .onSubmit {
                                let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    isSearching = false
                                    isFieldFocused = false
                                }
                                if !trimmed.isEmpty {
                                    onSearchSubmit(trimmed)
                                }
                                searchText = ""
                            }
                    }

                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            if isSearching {
                                isSearching = false
                                isFieldFocused = false
                                searchText = ""
                            } else {
                                isSearching = true
                                if let activeTab, !activeTab.config.isStartPage {
                                    searchText = activeTab.currentURL?.absoluteString ?? ""
                                } else {
                                    searchText = ""
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                                    isFieldFocused = true
                                }
                            }
                        }
                    } label: {
                        Image(systemName: isSearching ? "xmark" : "magnifyingglass")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.primary)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isSearching ? "Đóng tìm kiếm" : "Mở tìm kiếm")
                }
                .frame(maxWidth: isSearching ? .infinity : 44, minHeight: 44, maxHeight: 44)
                .liquidGlass(cornerRadius: 22, shadowRadius: 10)
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 4)

            // Gợi ý nhanh khi đang gõ tìm kiếm
            if isSearching && !suggestions.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(suggestions.enumerated()), id: \.offset) { idx, item in
                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                isSearching = false
                                isFieldFocused = false
                            }
                            searchText = ""
                            onSearchSubmit(item.url)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: item.icon)
                                    .font(.caption)
                                    .foregroundColor(item.icon == "star.fill" ? .orange : .secondary)
                                    .frame(width: 18)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.title)
                                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                    Text(item.url)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: "arrow.up.left")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if idx < suggestions.count - 1 {
                            Divider().padding(.leading, 40)
                        }
                    }
                }
                .liquidGlass(cornerRadius: 18, shadowRadius: 12)
                .padding(.horizontal, 14)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private func openSearchPrefilled(with tab: WebViewInstance) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            isSearching = true
            searchText = tab.config.isStartPage ? "" : (tab.currentURL?.absoluteString ?? "")
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            isFieldFocused = true
        }
    }
}

private struct ActiveDomainCapsule: View {
    @ObservedObject var tab: WebViewInstance
    let onTapDomain: () -> Void
    let onTapSettings: () -> Void

    private var shieldColor: Color {
        switch tab.config.isolationMode {
        case .isolated: return .purple
        case .shared: return .blue
        case .privateBrowsing: return .indigo
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Button(action: onTapSettings) {
                HStack(spacing: 3) {
                    Image(systemName: tab.config.isolationMode.systemImage)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(shieldColor)
                    if tab.config.adBlockerEnabled {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 5, height: 5)
                    }
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 6)
                .background(shieldColor.opacity(0.12))
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button(action: onTapDomain) {
                HStack(spacing: 4) {
                    if !tab.config.isStartPage {
                        Image(systemName: tab.isSecureHTTPS ? "lock.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 9))
                            .foregroundColor(tab.isSecureHTTPS ? .secondary : .orange)
                    }
                    Text(tab.displayTitle)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    if tab.config.autoRefreshInterval > 0 {
                        Text("\(tab.secondsUntilRefresh)s")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundColor(.green)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            Button(action: onTapSettings) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .frame(height: 44)
        .overlay(alignment: .bottom) {
            if tab.isLoading {
                GeometryReader { geo in
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: geo.size.width * max(0.06, tab.estimatedProgress), height: 2.5)
                        .animation(.linear(duration: 0.15), value: tab.estimatedProgress)
                }
                .frame(height: 2.5)
                .padding(.horizontal, 14)
            }
        }
        .liquidGlass(cornerRadius: 22, shadowRadius: 8)
    }
}

/// Khay nổi "Thêm" (More Popover) phía trên thanh công cụ dưới:
/// Hàng 1 giữ đúng 4 nút chuẩn mockup (Chia đôi, Tab nổi, Chia sẻ, Lưu) + Hàng 2 mở nhanh tiện ích Orion & Đa tab.
struct LiquidMorePopoverBar: View {
    @ObservedObject var tabManager: TabManager
    let activeTab: WebViewInstance?

    let onSplitToggle: () -> Void
    let onFloatingToggle: () -> Void
    let onShare: () -> Void
    let onSaveBookmark: () -> Void
    let onGrid2x2: () -> Void
    let onBatchOpen: () -> Void
    let onReaderMode: () -> Void
    let onFindOnPage: () -> Void
    let onLibrary: () -> Void
    let onFocusMode: () -> Void
    let onExportPDF: () -> Void
    let onAppSettings: () -> Void

    private var isBookmarked: Bool {
        guard let activeTab, !activeTab.config.isStartPage else { return false }
        let urlStr = activeTab.currentURL?.absoluteString ?? activeTab.config.urlString
        return tabManager.isBookmarked(urlString: urlStr)
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            // Hàng 1: Đúng 4 nút cốt lõi từ mockup (Chia đôi, Tab nổi, Chia sẻ, Lưu)
            HStack(spacing: 4) {
                MoreActionButton(
                    title: "Chia đôi",
                    icon: "rectangle.split.1x2",
                    isActive: tabManager.layoutMode == .splitVertical,
                    action: onSplitToggle
                )
                MoreActionButton(
                    title: "Tab nổi",
                    icon: "pip",
                    isActive: tabManager.floatingTabID != nil,
                    action: onFloatingToggle
                )
                MoreActionButton(
                    title: "Chia sẻ",
                    icon: "square.and.arrow.up",
                    isActive: false,
                    action: onShare
                )
                MoreActionButton(
                    title: isBookmarked ? "Đã lưu" : "Lưu",
                    icon: isBookmarked ? "bookmark.fill" : "bookmark",
                    isActive: isBookmarked,
                    action: onSaveBookmark
                )
            }

            Divider().padding(.horizontal, 6)

            // Hàng 2: Tiện ích chuẩn Orion & Đa tab nâng cao
            HStack(spacing: 4) {
                MoreActionButton(
                    title: "Lưới 4",
                    icon: "square.grid.2x2",
                    isActive: tabManager.layoutMode == .grid2x2,
                    action: onGrid2x2
                )
                MoreActionButton(
                    title: "Hàng loạt",
                    icon: "square.stack.3d.up",
                    isActive: false,
                    action: onBatchOpen
                )
                MoreActionButton(
                    title: "Chế độ Đọc",
                    icon: "doc.plaintext",
                    isActive: false,
                    action: onReaderMode
                )
                MoreActionButton(
                    title: "Tìm trang",
                    icon: "magnifyingglass",
                    isActive: false,
                    action: onFindOnPage
                )
            }

            // Hàng 3 dạng chip nhỏ: Thư viện, Tràn viền, Giữ sáng, PDF, Cài đặt
            HStack(spacing: 6) {
                MiniGlassChip(title: "Thư viện", icon: "book", isActive: false, action: onLibrary)
                MiniGlassChip(title: "Tràn viền", icon: "arrow.up.left.and.arrow.down.right", isActive: tabManager.isFocusMode, action: onFocusMode)
                MiniGlassChip(title: "Giữ sáng", icon: "sun.max.fill", isActive: tabManager.keepScreenAwake) {
                    tabManager.keepScreenAwake.toggle()
                }
                MiniGlassChip(title: "PDF", icon: "doc.richtext", isActive: false, action: onExportPDF)
                MiniGlassChip(title: "Cài đặt", icon: "gearshape", isActive: false, action: onAppSettings)
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 2)
        }
        .padding(8)
        .liquidGlass(cornerRadius: 20, shadowRadius: 14)
    }
}

private struct MoreActionButton: View {
    let title: String
    let icon: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .medium))
                Text(title)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .lineLimit(1)
            }
            .foregroundColor(isActive ? .accentColor : .primary)
            .frame(minWidth: 62, minHeight: 48)
            .background(isActive ? Color.accentColor.opacity(0.14) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct MiniGlassChip: View {
    let title: String
    let icon: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                Text(title)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
            }
            .foregroundColor(isActive ? .accentColor : .primary)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(isActive ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.06))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// Thanh công cụ nổi Liquid Glass phía dưới đúng chuẩn 5 nút mockup:
/// Lùi | Tiến | Tải lại | Các tab | Thêm — hỗ trợ vuốt ngang đổi tab & vuốt lên mở lưới tab.
struct LiquidBottomDock: View {
    @ObservedObject var tabManager: TabManager
    let activeTab: WebViewInstance?
    @Binding var showMore: Bool
    let onReload: () -> Void
    let onToggleGrid: () -> Void

    var body: some View {
        HStack(spacing: 2) {
            if let activeTab {
                DockNavButtons(tab: activeTab, onReload: onReload)
            } else {
                DockButton(title: "Lùi", icon: "chevron.backward", isDisabled: true, isActive: false) {}
                DockButton(title: "Tiến", icon: "chevron.forward", isDisabled: true, isActive: false) {}
                DockButton(title: "Tải lại", icon: "arrow.clockwise", isDisabled: true, isActive: false) {}
            }

            // Nút "Các tab" kèm số lượng tab đang mở
            Button(action: onToggleGrid) {
                VStack(spacing: 2) {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "square.on.square")
                            .font(.system(size: 18, weight: .medium))
                        Text("\(tabManager.tabs.count)")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Color.accentColor)
                            .clipShape(Capsule())
                            .offset(x: 8, y: -5)
                    }
                    Text("Các tab")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                }
                .foregroundColor(tabManager.isShowingGridOverlay ? .accentColor : .primary)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(tabManager.isShowingGridOverlay ? Color.accentColor.opacity(0.12) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)

            // Nút "Thêm" mở khay Liquid Glass phía trên
            DockButton(
                title: "Thêm",
                icon: "ellipsis",
                isDisabled: false,
                isActive: showMore
            ) {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                    showMore.toggle()
                }
                tabManager.triggerLightHaptic()
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .liquidGlass(cornerRadius: 28, shadowRadius: 14)
        .padding(.horizontal, 10)
        .padding(.bottom, 8)
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { value in
                    if abs(value.translation.width) > abs(value.translation.height) {
                        if value.translation.width < -36 {
                            tabManager.switchToNextTab()
                        } else if value.translation.width > 36 {
                            tabManager.switchToPreviousTab()
                        }
                    } else if value.translation.height < -36 {
                        onToggleGrid()
                    }
                }
        )
    }
}

private struct DockNavButtons: View {
    @ObservedObject var tab: WebViewInstance
    let onReload: () -> Void

    var body: some View {
        Group {
            DockButton(
                title: "Lùi",
                icon: "chevron.backward",
                isDisabled: !tab.canGoBack,
                isActive: false
            ) {
                tab.goBack()
            }

            DockButton(
                title: "Tiến",
                icon: "chevron.forward",
                isDisabled: !tab.canGoForward,
                isActive: false
            ) {
                tab.goForward()
            }

            DockButton(
                title: tab.isLoading ? "Dừng" : "Tải lại",
                icon: tab.isLoading ? "xmark" : "arrow.clockwise",
                isDisabled: false,
                isActive: false
            ) {
                if tab.isLoading {
                    tab.stopLoading()
                } else {
                    onReload()
                }
            }
        }
    }
}

private struct DockButton: View {
    let title: String
    let icon: String
    let isDisabled: Bool
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                Text(title)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .lineLimit(1)
            }
            .foregroundColor(isDisabled ? .secondary.opacity(0.4) : (isActive ? .accentColor : .primary))
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(isActive ? Color.accentColor.opacity(0.12) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
    }
}
