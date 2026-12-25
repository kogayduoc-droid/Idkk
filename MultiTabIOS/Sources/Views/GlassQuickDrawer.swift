import SwiftUI

enum GlassDrawerPage: String, Equatable {
    case menu
    case settings
    case bookmarks
    case history

    var title: String {
        switch self {
        case .menu: return "Menu nhanh"
        case .settings: return "Cài đặt"
        case .bookmarks: return "Dấu trang"
        case .history: return "Lịch sử duyệt web"
        }
    }
}

/// Ngăn kéo kính lỏng chuẩn GlassWeb iOS 26 (`.drawer.glass-strong`):
/// Chuyển mượt giữa Menu nhanh, Cài đặt (kèm 4 swatch Hình nền trực quan), Dấu trang và Lịch sử duyệt web.
struct GlassQuickDrawer: View {
    @ObservedObject var tabManager: TabManager
    @Binding var currentPage: GlassDrawerPage?

    let onOpenBatchSheet: () -> Void
    let onOpenWebsiteSettings: () -> Void
    let onOpenReaderMode: () -> Void
    let onOpenFindOnPage: () -> Void
    let onExportPDF: () -> Void
    let onShareCurrentURL: () -> Void
    let onOpenFullSettings: () -> Void
    let onShowToast: (String) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var newBookmarkURL: String = ""

    private var accentColor: Color {
        GlassTheme.accent(for: colorScheme)
    }

    var body: some View {
        if let page = currentPage {
            ZStack(alignment: .bottom) {
                // Lớp nền mờ đóng khi chạm ngoài
                Color(hex: "#0F172A")!.opacity(0.32)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                            currentPage = nil
                        }
                    }

                VStack(spacing: 0) {
                    // Header ngăn kéo
                    HStack(spacing: 8) {
                        if page != .menu {
                            Button {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    currentPage = .menu
                                }
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.primary)
                                    .frame(width: 30, height: 30)
                            }
                            .buttonStyle(.plain)
                        }

                        Text(page.title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)

                        Spacer()

                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                                currentPage = nil
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.secondary)
                                .frame(width: 30, height: 30)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .overlay(Divider(), alignment: .bottom)

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 12) {
                            switch page {
                            case .menu:
                                menuContent
                            case .settings:
                                settingsContent
                            case .bookmarks:
                                bookmarksContent
                            case .history:
                                historyContent
                            }
                        }
                        .padding(16)
                    }
                    .frame(maxHeight: 520)
                }
                .liquidGlass(tier: .strong, cornerRadius: 28, shadowRadius: 22)
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
                .frame(maxWidth: 460)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    // MARK: - Menu nhanh (2×2 Tiles + Orion/MultiTab Chips + List Box)

    private var menuContent: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                DrawerTileButton(
                    icon: "eye.slash.fill",
                    iconColor: GlassTheme.privateAccent,
                    title: "Tab ẩn danh mới"
                ) {
                    tabManager.createTab(isolationMode: .privateBrowsing, select: true)
                    currentPage = nil
                    onShowToast("Đã mở tab Ẩn danh")
                }

                DrawerTileButton(
                    icon: "rectangle.split.2x1",
                    iconColor: accentColor,
                    title: tabManager.layoutMode == .splitVertical ? "Thoát chia đôi" : "Chia màn hình"
                ) {
                    currentPage = nil
                    tabManager.toggleSplitView()
                    onShowToast(tabManager.layoutMode == .splitVertical ? "Đã chia đôi màn hình" : "Đã thoát chia màn hình")
                }

                DrawerTileButton(
                    icon: "macwindow.on.rectangle",
                    iconColor: .teal,
                    title: "Mở dạng Pop-up"
                ) {
                    currentPage = nil
                    if let cur = tabManager.activeTab {
                        tabManager.openAsPopup(tabID: cur.id)
                    } else {
                        tabManager.toggleFloatingTab()
                    }
                    onShowToast("Đã mở cửa sổ nổi Pop-up")
                }

                DrawerTileButton(
                    icon: colorScheme == .dark ? "sun.max.fill" : "moon.fill",
                    iconColor: colorScheme == .dark ? .orange : .indigo,
                    title: colorScheme == .dark ? "Chuyển Sáng" : "Chuyển Tối"
                ) {
                    toggleTheme()
                }
            }

            // Hàng công cụ nâng cao MultiTab & Orion
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    DrawerActionPill(icon: "square.stack.3d.up", title: "Hàng loạt") {
                        currentPage = nil
                        onOpenBatchSheet()
                    }
                    DrawerActionPill(icon: "square.grid.2x2", title: tabManager.layoutMode == .grid2x2 ? "1 Tab" : "Lưới 4") {
                        currentPage = nil
                        tabManager.layoutMode = (tabManager.layoutMode == .grid2x2) ? .single : .grid2x2
                    }
                    DrawerActionPill(icon: "doc.plaintext", title: "Chế độ Đọc") {
                        currentPage = nil
                        onOpenReaderMode()
                    }
                    DrawerActionPill(icon: "magnifyingglass", title: "Tìm trang") {
                        currentPage = nil
                        onOpenFindOnPage()
                    }
                    DrawerActionPill(icon: "slider.horizontal.3", title: "Trang web") {
                        currentPage = nil
                        onOpenWebsiteSettings()
                    }
                    DrawerActionPill(icon: "square.and.arrow.up", title: "Chia sẻ") {
                        currentPage = nil
                        onShareCurrentURL()
                    }
                    DrawerActionPill(icon: "doc.richtext", title: "PDF") {
                        currentPage = nil
                        onExportPDF()
                    }
                    DrawerActionPill(icon: "arrow.up.left.and.arrow.down.right", title: "Tràn viền") {
                        currentPage = nil
                        withAnimation(.easeInOut(duration: 0.2)) {
                            tabManager.isFocusMode = true
                        }
                    }
                }
            }

            // Hộp danh sách glass-surface chuẩn GlassWeb
            VStack(spacing: 0) {
                DrawerListRow(title: "Dấu trang", trailing: "\(tabManager.bookmarks.count)") {
                    withAnimation(.easeInOut(duration: 0.18)) { currentPage = .bookmarks }
                }
                Divider().padding(.leading, 16)
                DrawerListRow(title: "Lịch sử duyệt web", trailing: "\(tabManager.history.count)") {
                    withAnimation(.easeInOut(duration: 0.18)) { currentPage = .history }
                }
                Divider().padding(.leading, 16)
                DrawerListRow(title: "Cài đặt giao diện & hình nền", trailing: "›") {
                    withAnimation(.easeInOut(duration: 0.18)) { currentPage = .settings }
                }
                Divider().padding(.leading, 16)
                DrawerListRow(title: "Cài đặt nâng cao (Orion & Đa tab)", trailing: "›") {
                    currentPage = nil
                    onOpenFullSettings()
                }
            }
            .liquidGlass(tier: .surface, cornerRadius: 20, shadowRadius: 6)
        }
    }

    // MARK: - Cài đặt giao diện & Hình nền (2×2 Wallpaper Swatches chuẩn GlassWeb)

    private var settingsContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                themeTogglePill(title: "Sáng", icon: "sun.max.fill", target: .light)
                themeTogglePill(title: "Tối", icon: "moon.fill", target: .dark)
            }

            Text("Hình nền")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 4)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(GlassWallpaper.allCases) { wp in
                    let isSelected = tabManager.preferences.wallpaper == wp
                    Button {
                        tabManager.preferences.wallpaper = wp
                        tabManager.preferences.appearance = wp.prefersDarkTheme ? .dark : .light
                        tabManager.triggerSelectionHaptic()
                    } label: {
                        ZStack(alignment: .bottomLeading) {
                            GlassWallpaperView(wallpaper: wp, isPrivateMode: false, includeOverlay: false)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(wp.displayName)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(wp.prefersDarkTheme ? .white : Color(hex: "#0F172A")!)
                                Text(wp.tagLabel)
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundColor(wp.prefersDarkTheme ? .white.opacity(0.75) : Color(hex: "#334155")!)
                            }
                            .padding(10)
                        }
                        .frame(height: 66)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(isSelected ? accentColor : Color.white.opacity(0.4), lineWidth: isSelected ? 2.5 : 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Tuỳ chọn nhanh
            VStack(spacing: 0) {
                Toggle(isOn: $tabManager.preferences.adBlockerEnabledByDefault) {
                    Label("Chặn quảng cáo & Tracker", systemImage: "shield.checkered")
                        .font(.system(size: 13.5, weight: .medium))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)

                Divider().padding(.leading, 14)

                Toggle(isOn: $tabManager.keepScreenAwake) {
                    Label("Giữ sáng màn hình", systemImage: "sun.max")
                        .font(.system(size: 13.5, weight: .medium))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
            .liquidGlass(tier: .surface, cornerRadius: 18, shadowRadius: 4)

            Button {
                tabManager.clearHistory()
                tabManager.closeAllTabs(keepPinned: false)
                currentPage = nil
                onShowToast("Đã xóa dữ liệu")
            } label: {
                Text("Xóa lịch sử & làm mới tab")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(Color(hex: "#E11D48")!)
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(Color(hex: "#F43F5E")!.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Dấu trang

    private var bookmarksContent: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                TextField("Nhập URL thêm dấu trang...", text: $newBookmarkURL)
                    .font(.system(size: 13))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .keyboardType(.URL)
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .background(Color.primary.opacity(colorScheme == .dark ? 0.12 : 0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button("Lưu") {
                    let trimmed = newBookmarkURL.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    tabManager.addBookmark(title: "", urlString: trimmed)
                    newBookmarkURL = ""
                    onShowToast("Đã lưu dấu trang")
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .frame(height: 38)
                .background(accentColor)
                .clipShape(Capsule())
            }

            VStack(spacing: 0) {
                if tabManager.bookmarks.isEmpty {
                    Text("Chưa có dấu trang nào.")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .padding(18)
                } else {
                    ForEach(Array(tabManager.bookmarks.enumerated()), id: \.element.id) { idx, bm in
                        HStack(spacing: 10) {
                            Button {
                                tabManager.activeTab?.load(input: bm.urlString)
                                currentPage = nil
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(bm.title)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                    Text(bm.host)
                                        .font(.system(size: 11.5))
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)

                            Button {
                                tabManager.deleteBookmark(bm.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Color(hex: "#E11D48")!)
                                    .frame(width: 28, height: 28)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)

                        if idx < tabManager.bookmarks.count - 1 {
                            Divider().padding(.leading, 14)
                        }
                    }
                }
            }
            .liquidGlass(tier: .surface, cornerRadius: 20, shadowRadius: 6)
        }
    }

    // MARK: - Lịch sử duyệt web

    private var historyContent: some View {
        VStack(spacing: 12) {
            if !tabManager.history.isEmpty {
                Button {
                    tabManager.clearHistory()
                    onShowToast("Đã xóa toàn bộ lịch sử")
                } label: {
                    Text("Xóa toàn bộ lịch sử")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(Color(hex: "#E11D48")!)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(Color(hex: "#F43F5E")!.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: 0) {
                if tabManager.history.isEmpty {
                    Text("Lịch sử trống.")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18)
                } else {
                    let entries = Array(tabManager.history.prefix(40))
                    ForEach(Array(entries.enumerated()), id: \.element.id) { idx, h in
                        Button {
                            tabManager.activeTab?.load(input: h.urlString)
                            currentPage = nil
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(h.title.isEmpty ? h.host : h.title)
                                        .font(.system(size: 13.5, weight: .semibold))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                    Text(h.host)
                                        .font(.system(size: 11.5))
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if idx < entries.count - 1 {
                            Divider().padding(.leading, 14)
                        }
                    }
                }
            }
            .liquidGlass(tier: .surface, cornerRadius: 20, shadowRadius: 6)
        }
    }

    // MARK: - Helpers

    private func themeTogglePill(title: String, icon: String, target: AppAppearance) -> some View {
        let isSelected = (target == .dark && colorScheme == .dark) || (target == .light && colorScheme == .light)
        return Button {
            tabManager.preferences.appearance = target
            if target == .dark && !tabManager.preferences.wallpaper.prefersDarkTheme {
                tabManager.preferences.wallpaper = .darkAurora
            } else if target == .light && tabManager.preferences.wallpaper.prefersDarkTheme {
                tabManager.preferences.wallpaper = .lightSilk
            }
            tabManager.triggerSelectionHaptic()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundColor(isSelected ? .white : .primary)
            .frame(maxWidth: .infinity, minHeight: 40)
            .background(isSelected ? accentColor : Color.clear)
            .clipShape(Capsule())
            .overlay {
                if !isSelected {
                    Capsule().stroke(Color.primary.opacity(0.12), lineWidth: 1)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func toggleTheme() {
        let next: AppAppearance = (colorScheme == .dark) ? .light : .dark
        tabManager.preferences.appearance = next
        if next == .dark && !tabManager.preferences.wallpaper.prefersDarkTheme {
            tabManager.preferences.wallpaper = .darkAurora
        } else if next == .light && tabManager.preferences.wallpaper.prefersDarkTheme {
            tabManager.preferences.wallpaper = .lightSilk
        }
        tabManager.triggerLightHaptic()
    }
}

private struct DrawerTileButton: View {
    let icon: String
    let iconColor: Color
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(iconColor)
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .liquidGlass(tier: .surface, cornerRadius: 18, shadowRadius: 6)
        }
        .buttonStyle(.plain)
    }
}

private struct DrawerActionPill: View {
    let icon: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
            }
            .foregroundColor(.primary)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .liquidGlass(tier: .surface, cornerRadius: 17, shadowRadius: 4)
        }
        .buttonStyle(.plain)
    }
}

private struct DrawerListRow: View {
    let title: String
    let trailing: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary)
                Spacer()
                Text(trailing)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
