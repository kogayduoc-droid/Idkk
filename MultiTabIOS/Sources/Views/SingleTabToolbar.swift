import SwiftUI

/// Thanh địa chỉ nổi kiểu Orion iOS: hỗ trợ vuốt trái/phải đổi tab, vuốt lên mở Tab Switcher,
/// gợi ý dấu trang/lịch sử khi nhập, nút AA/Shield mở Cài đặt trang web nhanh.
struct AddressBarView: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    @State private var urlText: String = ""
    @FocusState private var isFocused: Bool

    let onOpenWebsiteSettings: () -> Void
    let onOpenTabSwitcher: () -> Void
    let onOpenReaderMode: () -> Void

    private var isPrivate: Bool {
        tab.config.isolationMode == .privateBrowsing
    }

    private var suggestions: [(title: String, url: String, icon: String)] {
        guard isFocused else { return [] }
        let q = urlText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        var results: [(String, String, String)] = []
        for bm in tabManager.bookmarks where bm.title.lowercased().contains(q) || bm.urlString.lowercased().contains(q) {
            results.append((bm.title, bm.urlString, "star.fill"))
            if results.count >= 3 { break }
        }
        if !isPrivate {
            for h in tabManager.history where h.title.lowercased().contains(q) || h.urlString.lowercased().contains(q) {
                if !results.contains(where: { $0.1 == h.urlString }) {
                    results.append((h.title.isEmpty ? h.host : h.title, h.urlString, "clock"))
                }
                if results.count >= 6 { break }
            }
        }
        return results
    }

    var body: some View {
        VStack(spacing: 0) {
            // Gợi ý nhanh khi đang gõ địa chỉ (đặt phía trên nếu thanh ở dưới)
            if isFocused && !suggestions.isEmpty && tabManager.preferences.toolbarPosition == .bottom {
                suggestionList
            }

            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    // Nút Website Settings (AA / Shield kiểu Orion)
                    Button(action: onOpenWebsiteSettings) {
                        HStack(spacing: 4) {
                            Image(systemName: shieldIcon)
                                .font(.system(size: 12, weight: .semibold))
                            if tab.config.adBlockerEnabled {
                                Circle()
                                    .fill(Color.green)
                                    .frame(width: 5, height: 5)
                            }
                            if tab.config.userAgentPreset != .mobileSafari {
                                Text(tab.config.userAgentPreset.shortBadge)
                                    .font(.system(size: 9, weight: .bold))
                            }
                        }
                        .foregroundColor(shieldColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(shieldColor.opacity(0.14))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Cài đặt trang web")

                    // Khung nhập URL / Hiển thị tên miền
                    HStack(spacing: 6) {
                        if !isFocused && !tab.config.isStartPage {
                            Image(systemName: tab.isSecureHTTPS ? "lock.fill" : "exclamationmark.triangle.fill")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(tab.isSecureHTTPS ? .secondary : .orange)
                        }

                        TextField(
                            "Tìm trên \(tabManager.preferences.searchEngine.displayName) hoặc nhập URL",
                            text: $urlText
                        )
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .keyboardType(.webSearch)
                        .submitLabel(.go)
                        .font(.system(size: 14, weight: isFocused ? .regular : .medium))
                        .focused($isFocused)
                        .onChange(of: isFocused) { focused in
                            if focused {
                                urlText = tab.config.isStartPage ? "" : (tab.currentURL?.absoluteString ?? tab.config.urlString)
                            } else {
                                syncDisplayText()
                            }
                        }
                        .onSubmit {
                            let target = urlText.trimmingCharacters(in: .whitespacesAndNewlines)
                            isFocused = false
                            if !target.isEmpty {
                                tab.load(input: target)
                            } else {
                                syncDisplayText()
                            }
                        }

                        if isFocused && !urlText.isEmpty {
                            Button {
                                urlText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 15))
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                        } else if !tab.config.isStartPage {
                            Button(action: onOpenReaderMode) {
                                Image(systemName: "doc.plaintext")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Chế độ Đọc")

                            Button {
                                if tab.isLoading {
                                    tab.stopLoading()
                                } else {
                                    tab.reload()
                                }
                            } label: {
                                Image(systemName: tab.isLoading ? "xmark" : "arrow.clockwise")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(tab.isLoading ? "Dừng tải" : "Tải lại")
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(isPrivate ? Color.indigo.opacity(0.18) : Color(.secondarySystemBackground))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(
                                isFocused
                                    ? Color.accentColor.opacity(0.75)
                                    : (isPrivate ? Color.indigo.opacity(0.45) : Color(.separator).opacity(0.35)),
                                lineWidth: isFocused ? 1.4 : 0.8
                            )
                    )
                    .overlay(alignment: .bottom) {
                        if tab.isLoading {
                            GeometryReader { geo in
                                Capsule()
                                    .fill(Color.accentColor)
                                    .frame(width: geo.size.width * max(0.06, tab.estimatedProgress), height: 2.5)
                                    .animation(.linear(duration: 0.15), value: tab.estimatedProgress)
                            }
                            .frame(height: 2.5)
                            .padding(.horizontal, 8)
                        }
                    }
                    .gesture(
                        DragGesture(minimumDistance: 24)
                            .onEnded { value in
                                guard !isFocused else { return }
                                if abs(value.translation.width) > abs(value.translation.height) {
                                    if value.translation.width < -35 {
                                        tabManager.switchToNextTab()
                                    } else if value.translation.width > 35 {
                                        tabManager.switchToPreviousTab()
                                    }
                                } else if value.translation.height < -35 {
                                    tabManager.triggerLightHaptic()
                                    onOpenTabSwitcher()
                                }
                            }
                    )

                    if isFocused {
                        Button("Huỷ") {
                            isFocused = false
                            syncDisplayText()
                        }
                        .font(.subheadline.weight(.medium))
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
            }

            // Gợi ý nhanh khi thanh ở trên
            if isFocused && !suggestions.isEmpty && tabManager.preferences.toolbarPosition == .top {
                suggestionList
            }
        }
        .onAppear { syncDisplayText() }
        .onChange(of: tab.id) { _ in
            isFocused = false
            syncDisplayText()
        }
        .onChange(of: tab.currentURL) { _ in
            if !isFocused { syncDisplayText() }
        }
        .onChange(of: tab.config.isStartPage) { _ in
            if !isFocused { syncDisplayText() }
        }
    }

    private var suggestionList: some View {
        VStack(spacing: 0) {
            ForEach(Array(suggestions.enumerated()), id: \.offset) { idx, item in
                Button {
                    isFocused = false
                    tab.load(input: item.url)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: item.icon)
                            .font(.caption)
                            .foregroundColor(item.icon == "star.fill" ? .yellow : .secondary)
                            .frame(width: 18)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.title)
                                .font(.caption.weight(.semibold))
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
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if idx < suggestions.count - 1 {
                    Divider().padding(.leading, 40)
                }
            }
        }
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: Color.black.opacity(0.1), radius: 6, y: 2)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
    }

    private var shieldIcon: String {
        switch tab.config.isolationMode {
        case .isolated: return "shield.lefthalf.filled"
        case .shared: return "globe"
        case .privateBrowsing: return "eye.slash.fill"
        }
    }

    private var shieldColor: Color {
        switch tab.config.isolationMode {
        case .isolated: return .purple
        case .shared: return .blue
        case .privateBrowsing: return .indigo
        }
    }

    private func syncDisplayText() {
        if tab.config.isStartPage {
            urlText = ""
        } else {
            urlText = tab.displayHost
        }
    }
}

/// Thanh công cụ thao tác 1 tay kiểu Orion (Back/Forward, Chế độ lưới, Tab mới, Trình chuyển tab, Menu mở rộng).
struct BottomBrowserBar: View {
    @ObservedObject var tabManager: TabManager
    let activeTab: WebViewInstance?
    let onOpenTabSwitcher: () -> Void
    let onOpenBatchSheet: () -> Void
    let onOpenTabSettings: () -> Void
    let onOpenLibrary: () -> Void
    let onOpenAppSettings: () -> Void
    let onOpenReaderMode: () -> Void
    let onOpenFindOnPage: () -> Void
    let onExportPDF: () -> Void
    let onShareCurrentURL: () -> Void

    var body: some View {
        HStack(spacing: 2) {
            if let activeTab {
                NavigationButtonsPair(tab: activeTab)
            } else {
                Spacer().frame(width: 72)
            }

            Spacer()

            // Chuyển chế độ hiển thị Đa tab (1 Tab / 2 Tab / Lưới 2×2 / Lưới 2×3)
            Menu {
                ForEach(LayoutMode.allCases) { mode in
                    Button {
                        tabManager.layoutMode = mode
                        tabManager.triggerLightHaptic()
                    } label: {
                        HStack {
                            Label(mode.displayName, systemImage: mode.systemImage)
                            if tabManager.layoutMode == mode {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
                Divider()
                Button(action: onOpenBatchSheet) {
                    Label("Mở hàng loạt (2–12 tab)...", systemImage: "square.stack.3d.up")
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: tabManager.layoutMode.systemImage)
                        .font(.system(size: 13, weight: .semibold))
                    Text(tabManager.layoutMode.shortLabel)
                        .font(.system(size: 12, weight: .semibold))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.accentColor.opacity(0.13))
                .foregroundColor(.accentColor)
                .clipShape(Capsule())
            }

            Spacer()

            // Nút + mở nhanh tab mới (giữ lâu chọn loại phiên / mở hàng loạt)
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
                    Label("Mở hàng loạt nhiều tab...", systemImage: "square.stack.3d.up")
                }
                if !tabManager.recentlyClosedTabs.isEmpty {
                    Button {
                        tabManager.reopenLastClosedTab()
                    } label: {
                        Label("Mở lại tab vừa đóng", systemImage: "arrow.uturn.backward")
                    }
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .medium))
                    .frame(width: 36, height: 34)
            } primaryAction: {
                tabManager.triggerLightHaptic()
                tabManager.createTab(select: true)
            }
            .accessibilityLabel("Thêm tab mới")

            // Trình chuyển tab kèm số lượng (kiểu Orion)
            Button {
                tabManager.triggerLightHaptic()
                onOpenTabSwitcher()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(Color.primary, lineWidth: 1.6)
                        .frame(width: 22, height: 22)
                    Text("\(tabManager.tabs.count)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                }
                .frame(width: 36, height: 34)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Quản lý tab")

            // Menu Orion mở rộng (•••)
            Menu {
                if let activeTab, !activeTab.config.isStartPage {
                    Section("Trang hiện tại") {
                        Button {
                            tabManager.toggleBookmark(for: activeTab)
                        } label: {
                            let saved = tabManager.isBookmarked(urlString: activeTab.currentURL?.absoluteString ?? activeTab.config.urlString)
                            Label(saved ? "Xoá khỏi Dấu trang" : "Thêm vào Dấu trang", systemImage: saved ? "star.slash" : "star")
                        }

                        Button(action: onOpenReaderMode) {
                            Label("Chế độ Đọc (Reader Mode)", systemImage: "doc.plaintext")
                        }

                        Button(action: onOpenFindOnPage) {
                            Label("Tìm trong trang", systemImage: "magnifyingglass")
                        }

                        Button(action: onShareCurrentURL) {
                            Label("Chia sẻ liên kết", systemImage: "square.and.arrow.up")
                        }

                        Button(action: onExportPDF) {
                            Label("Chụp toàn trang (PDF)", systemImage: "doc.richtext")
                        }

                        Button(action: onOpenTabSettings) {
                            Label("Cài đặt trang web & Tab", systemImage: "slider.horizontal.3")
                        }
                    }
                }

                Section("Trải nghiệm Orion") {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            tabManager.isFocusMode.toggle()
                        }
                    } label: {
                        Label("Chế độ Tràn viền (Focus Mode)", systemImage: "arrow.up.left.and.arrow.down.right")
                    }

                    Button(action: onOpenLibrary) {
                        Label("Dấu trang & Lịch sử", systemImage: "book")
                    }

                    Button {
                        tabManager.reloadAllTabs()
                    } label: {
                        Label("Tải lại tất cả (\(tabManager.tabs.count) tab)", systemImage: "arrow.triangle.2.circlepath")
                    }

                    Toggle(isOn: $tabManager.keepScreenAwake) {
                        Label("Giữ sáng màn hình", systemImage: "sun.max.fill")
                    }

                    Button(action: onOpenAppSettings) {
                        Label("Cài đặt MultiTab", systemImage: "gearshape")
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 18))
                    .frame(width: 36, height: 34)
            }
            .accessibilityLabel("Menu mở rộng")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
    }
}

private struct NavigationButtonsPair: View {
    @ObservedObject var tab: WebViewInstance

    var body: some View {
        HStack(spacing: 2) {
            Button {
                tab.goBack()
            } label: {
                Image(systemName: "chevron.backward")
                    .font(.system(size: 17, weight: .medium))
                    .frame(width: 34, height: 34)
            }
            .disabled(!tab.canGoBack)
            .foregroundColor(tab.canGoBack ? .primary : .secondary.opacity(0.35))

            Button {
                tab.goForward()
            } label: {
                Image(systemName: "chevron.forward")
                    .font(.system(size: 17, weight: .medium))
                    .frame(width: 34, height: 34)
            }
            .disabled(!tab.canGoForward)
            .foregroundColor(tab.canGoForward ? .primary : .secondary.opacity(0.35))
        }
    }
}
