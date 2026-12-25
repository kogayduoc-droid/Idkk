import SwiftUI

/// Thanh điều hướng nổi tách cụm chuẩn GlassWeb Liquid Glass iOS 26:
/// - iPhone (compact): 2 hàng nổi — Hàng 1 là URL Capsule (tên miền căn giữa + Sao + Tải lại);
///   Hàng 2 gồm cụm `[‹ ›]`, nút tròn `(+)` màu nhấn ở giữa, và cụm `[◫ | [N] | ⋯]`.
/// - iPad (regular): 1 hàng duy nhất `[‹ ›]` — URL Capsule — `[+ | ◫ | [N] | ⋯]`.
struct GlassBottomDock: View {
    @ObservedObject var tabManager: TabManager
    let activeTab: WebViewInstance?

    let onToggleTabs: () -> Void
    let onToggleMenu: () -> Void
    let onOpenWebsiteSettings: () -> Void
    let onOpenBatchSheet: () -> Void
    let onShowToast: (String) -> Void

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.colorScheme) private var colorScheme
    @State private var urlText: String = ""
    @FocusState private var isURLFocused: Bool

    private var accentColor: Color {
        GlassTheme.accent(for: colorScheme)
    }

    private var isSplitActive: Bool {
        tabManager.layoutMode != .single
    }

    private var modeTabCount: Int {
        if tabManager.isPrivateModeActive {
            return max(1, tabManager.privateTabs.count)
        }
        return max(1, tabManager.normalTabs.count)
    }

    private var suggestions: [(title: String, url: String, icon: String)] {
        guard isURLFocused else { return [] }
        let q = urlText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        var out: [(String, String, String)] = []
        for bm in tabManager.bookmarks where bm.title.lowercased().contains(q) || bm.urlString.lowercased().contains(q) {
            out.append((bm.title, bm.urlString, "star.fill"))
            if out.count >= 3 { break }
        }
        if !tabManager.isPrivateModeActive {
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
            // Gợi ý tìm kiếm nổi phía trên dock khi đang gõ URL
            if isURLFocused && !suggestions.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(suggestions.enumerated()), id: \.offset) { idx, item in
                        Button {
                            isURLFocused = false
                            activeTab?.load(input: item.url)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: item.icon)
                                    .font(.caption)
                                    .foregroundColor(item.icon == "star.fill" ? GlassTheme.starAmber : .secondary)
                                    .frame(width: 18)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.title)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                    Text(item.url)
                                        .font(.system(size: 11, design: .monospaced))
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
                .liquidGlass(tier: .strong, cornerRadius: 20, shadowRadius: 14)
                .frame(maxWidth: horizontalSizeClass == .regular ? 520 : 440)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            if horizontalSizeClass == .regular {
                desktopDock
            } else {
                mobileDock
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .onAppear { syncURLDisplay() }
        .onChange(of: activeTab?.id) { _ in
            isURLFocused = false
            syncURLDisplay()
        }
        .onChange(of: activeTab?.currentURL) { _ in
            if !isURLFocused { syncURLDisplay() }
        }
        .onChange(of: activeTab?.config.isStartPage) { _ in
            if !isURLFocused { syncURLDisplay() }
        }
    }

    // MARK: - iPhone Split Floating Dock (2 hàng chuẩn glassweb-liquid-ios26-ui.html)

    private var mobileDock: some View {
        VStack(spacing: 7) {
            urlCapsule(height: 44)

            HStack(spacing: 8) {
                // Cụm trái: Lùi / Tiến
                HStack(spacing: 2) {
                    if let activeTab {
                        DockBackForwardPair(tab: activeTab)
                    } else {
                        dockIconButton(systemName: "chevron.left", disabled: true) {}
                        dockIconButton(systemName: "chevron.right", disabled: true) {}
                    }
                }
                .padding(.horizontal, 4)
                .frame(height: 48)
                .liquidGlass(tier: .standard, cornerRadius: 24, shadowRadius: 12)

                Spacer(minLength: 4)

                // Nút tròn + ở chính giữa (chạm = tab mới, giữ lâu = chọn phiên / mở hàng loạt)
                newTabMenuButton(size: 48, isStandaloneCircle: true)

                Spacer(minLength: 4)

                // Cụm phải: Chia màn hình | Badge số tab | Menu ⋯
                HStack(spacing: 2) {
                    splitButton(size: 40)
                    tabCountBadgeButton(size: 40)
                    menuButton(size: 40)
                }
                .padding(.horizontal, 4)
                .frame(height: 48)
                .liquidGlass(tier: .standard, cornerRadius: 24, shadowRadius: 12)
            }
        }
        .frame(maxWidth: 440)
    }

    // MARK: - iPad / Regular Single-Row Dock

    private var desktopDock: some View {
        HStack(spacing: 10) {
            HStack(spacing: 2) {
                if let activeTab {
                    DockBackForwardPair(tab: activeTab)
                } else {
                    dockIconButton(systemName: "chevron.left", disabled: true) {}
                    dockIconButton(systemName: "chevron.right", disabled: true) {}
                }
            }
            .padding(.horizontal, 6)
            .frame(height: 54)
            .liquidGlass(tier: .standard, cornerRadius: 27, shadowRadius: 14)

            urlCapsule(height: 54)
                .frame(maxWidth: 520)

            HStack(spacing: 2) {
                newTabMenuButton(size: 42, isStandaloneCircle: false)
                splitButton(size: 42)
                tabCountBadgeButton(size: 42)
                menuButton(size: 42)
            }
            .padding(.horizontal, 6)
            .frame(height: 54)
            .liquidGlass(tier: .standard, cornerRadius: 27, shadowRadius: 14)
        }
        .frame(maxWidth: 860)
    }

    // MARK: - URL Capsule

    private func urlCapsule(height: CGFloat) -> some View {
        let isBookmarked: Bool = {
            guard let activeTab, !activeTab.config.isStartPage else { return false }
            let urlStr = activeTab.currentURL?.absoluteString ?? activeTab.config.urlString
            return tabManager.isBookmarked(urlString: urlStr)
        }()

        return HStack(spacing: 6) {
            // Biểu tượng bảo mật / Cài đặt trang web (tap để mở Website Settings)
            Button(action: onOpenWebsiteSettings) {
                Group {
                    if let activeTab, !activeTab.config.isStartPage {
                        Image(systemName: activeTab.config.isolationMode == .privateBrowsing ? "eye.slash.fill" : (activeTab.isSecureHTTPS ? "lock.fill" : "exclamationmark.triangle.fill"))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(activeTab.config.isolationMode == .privateBrowsing ? GlassTheme.privateAccent : (activeTab.isSecureHTTPS ? .secondary : .orange))
                    } else {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Cài đặt trang web")

            // Ô nhập URL / tên miền căn giữa (chuyển sang monospace căn trái khi focus giống mockup)
            TextField("Tìm kiếm hoặc nhập URL", text: $urlText)
                .font(isURLFocused ? .system(size: 13, design: .monospaced) : .system(size: 14, weight: .medium))
                .multilineTextAlignment(isURLFocused ? .leading : .center)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .keyboardType(.webSearch)
                .submitLabel(.go)
                .focused($isURLFocused)
                .onChange(of: isURLFocused) { focused in
                    if focused {
                        if let activeTab, !activeTab.config.isStartPage {
                            urlText = activeTab.currentURL?.absoluteString ?? activeTab.config.urlString
                        } else {
                            urlText = ""
                        }
                    } else {
                        syncURLDisplay()
                    }
                }
                .onSubmit {
                    let trimmed = urlText.trimmingCharacters(in: .whitespacesAndNewlines)
                    isURLFocused = false
                    if !trimmed.isEmpty {
                        if let activeTab {
                            activeTab.load(input: trimmed)
                        } else {
                            tabManager.createTab(urlString: trimmed, select: true)
                        }
                    } else {
                        syncURLDisplay()
                    }
                }

            if isURLFocused && !urlText.isEmpty {
                Button {
                    urlText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundColor(.secondary)
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
            } else {
                // Nút Sao lưu dấu trang
                Button {
                    guard let activeTab, !activeTab.config.isStartPage else {
                        onShowToast("Mở một trang web để lưu dấu trang")
                        return
                    }
                    let saved = tabManager.toggleBookmark(for: activeTab)
                    onShowToast(saved ? "Đã lưu dấu trang" : "Đã bỏ lưu dấu trang")
                } label: {
                    Image(systemName: isBookmarked ? "star.fill" : "star")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(isBookmarked ? GlassTheme.starAmber : .primary.opacity(0.8))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Lưu dấu trang")

                // Nút Tải lại / Dừng
                if let activeTab {
                    DockReloadButton(tab: activeTab, onReloaded: {
                        onShowToast("Đã tải lại trang")
                    })
                }
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 8)
        .frame(height: height)
        .overlay(alignment: .bottom) {
            if let activeTab, activeTab.isLoading {
                GeometryReader { geo in
                    Capsule()
                        .fill(accentColor)
                        .frame(width: geo.size.width * max(0.06, activeTab.estimatedProgress), height: 2.5)
                        .animation(.linear(duration: 0.15), value: activeTab.estimatedProgress)
                }
                .frame(height: 2.5)
                .padding(.horizontal, 18)
            }
        }
        .liquidGlass(tier: .standard, cornerRadius: height / 2, shadowRadius: 12)
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { value in
                    guard !isURLFocused else { return }
                    if abs(value.translation.width) > abs(value.translation.height) {
                        if value.translation.width < -35 {
                            tabManager.switchToNextTab()
                        } else if value.translation.width > 35 {
                            tabManager.switchToPreviousTab()
                        }
                    } else if value.translation.height < -35 {
                        tabManager.triggerLightHaptic()
                        onToggleTabs()
                    }
                }
        )
    }

    // MARK: - Cluster Buttons

    private func newTabMenuButton(size: CGFloat, isStandaloneCircle: Bool) -> some View {
        Menu {
            Button {
                tabManager.createTab(isolationMode: .isolated, select: true)
                onShowToast("Đã mở tab mới (Tách Cookie)")
            } label: {
                Label("Tab mới (Tách Cookie)", systemImage: "person.crop.rectangle.stack")
            }
            Button {
                tabManager.createTab(isolationMode: .shared, select: true)
                onShowToast("Đã mở tab mới (Phiên chung)")
            } label: {
                Label("Tab mới (Phiên chung)", systemImage: "globe")
            }
            Button {
                tabManager.createTab(isolationMode: .privateBrowsing, select: true)
                onShowToast("Đã mở tab Ẩn danh")
            } label: {
                Label("Tab Ẩn danh mới", systemImage: "eye.slash")
            }
            Divider()
            Button(action: onOpenBatchSheet) {
                Label("Mở hàng loạt (2–12 tab)...", systemImage: "square.stack.3d.up")
            }
        } label: {
            Image(systemName: "plus")
                .font(.system(size: isStandaloneCircle ? 21 : 19, weight: .semibold))
                .foregroundColor(isStandaloneCircle ? accentColor : .primary)
                .frame(width: size, height: size)
                .modifier(ConditionalCircleGlass(enabled: isStandaloneCircle, size: size))
        } primaryAction: {
            tabManager.triggerLightHaptic()
            let mode: SessionIsolationMode = tabManager.isPrivateModeActive ? .privateBrowsing : tabManager.preferences.defaultIsolationMode
            tabManager.createTab(isolationMode: mode, select: true)
            onShowToast("Đã mở tab mới")
        }
        .accessibilityLabel("Tab mới")
    }

    private func splitButton(size: CGFloat) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                tabManager.toggleSplitView()
            }
            onShowToast(tabManager.layoutMode == .splitVertical ? "Đã chia đôi màn hình" : "Đã thoát chia màn hình")
        } label: {
            Image(systemName: "rectangle.split.2x1")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(isSplitActive ? .white : .primary)
                .frame(width: size - 4, height: size - 4)
                .background(isSplitActive ? accentColor : Color.clear)
                .clipShape(Circle())
                .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Chia màn hình")
    }

    private func tabCountBadgeButton(size: CGFloat) -> some View {
        Button {
            tabManager.triggerLightHaptic()
            onToggleTabs()
        } label: {
            Text("\(modeTabCount)")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(.primary)
                .frame(width: 22, height: 22)
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(Color.primary, lineWidth: 1.75)
                )
                .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Quản lý tab")
    }

    private func menuButton(size: CGFloat) -> some View {
        Button {
            tabManager.triggerLightHaptic()
            onToggleMenu()
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.primary)
                .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Menu cài đặt")
    }

    private func dockIconButton(systemName: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(disabled ? .primary.opacity(0.28) : .primary)
                .frame(width: 40, height: 40)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private func syncURLDisplay() {
        guard let activeTab else {
            urlText = ""
            return
        }
        urlText = activeTab.config.isStartPage ? "" : activeTab.displayHost
    }
}

private struct ConditionalCircleGlass: ViewModifier {
    let enabled: Bool
    let size: CGFloat

    func body(content: Content) -> some View {
        if enabled {
            content.liquidGlass(tier: .standard, cornerRadius: size / 2, shadowRadius: 12)
        } else {
            content
        }
    }
}

private struct DockBackForwardPair: View {
    @ObservedObject var tab: WebViewInstance

    var body: some View {
        Group {
            Button {
                tab.goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(tab.canGoBack ? .primary : .primary.opacity(0.28))
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
            .disabled(!tab.canGoBack)

            Button {
                tab.goForward()
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(tab.canGoForward ? .primary : .primary.opacity(0.28))
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
            .disabled(!tab.canGoForward)
        }
    }
}

private struct DockReloadButton: View {
    @ObservedObject var tab: WebViewInstance
    let onReloaded: () -> Void

    var body: some View {
        Button {
            if tab.isLoading {
                tab.stopLoading()
            } else {
                tab.reload()
                onReloaded()
            }
        } label: {
            Image(systemName: tab.isLoading ? "xmark" : "arrow.clockwise")
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundColor(.primary.opacity(0.8))
                .frame(width: 32, height: 32)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.isLoading ? "Dừng tải" : "Tải lại")
    }
}
