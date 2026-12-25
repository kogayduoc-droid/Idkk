import SwiftUI

/// Thanh điều hướng nổi tách cụm chuẩn GlassWeb Liquid Glass iOS 26 với hitbox lớn (>= 44×44pt theo chuẩn Apple HIG).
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
        VStack(spacing: 8) {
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
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.system(size: 13.5, weight: .semibold))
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
                            .frame(minHeight: 48)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if idx < suggestions.count - 1 {
                            Divider().padding(.leading, 42)
                        }
                    }
                }
                .liquidGlass(tier: .strong, cornerRadius: 22, shadowRadius: 14)
                .frame(maxWidth: horizontalSizeClass == .regular ? 540 : 460)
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

    // MARK: - iPhone Split Floating Dock (hitbox 44–52pt thoải mái 1 tay)

    private var mobileDock: some View {
        VStack(spacing: 8) {
            urlCapsule(height: 48)

            HStack(spacing: 8) {
                HStack(spacing: 2) {
                    if let activeTab {
                        DockBackForwardPair(tab: activeTab)
                    } else {
                        dockIconButton(systemName: "chevron.left", disabled: true) {}
                        dockIconButton(systemName: "chevron.right", disabled: true) {}
                    }
                }
                .padding(.horizontal, 4)
                .frame(height: 52)
                .liquidGlass(tier: .standard, cornerRadius: 26, shadowRadius: 14)

                Spacer(minLength: 4)

                newTabMenuButton(size: 52, isStandaloneCircle: true)

                Spacer(minLength: 4)

                HStack(spacing: 2) {
                    splitButton(size: 46)
                    tabCountBadgeButton(size: 46)
                    menuButton(size: 46)
                }
                .padding(.horizontal, 4)
                .frame(height: 52)
                .liquidGlass(tier: .standard, cornerRadius: 26, shadowRadius: 14)
            }
        }
        .frame(maxWidth: 460)
    }

    // MARK: - iPad Single-Row Dock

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
            .frame(height: 56)
            .liquidGlass(tier: .standard, cornerRadius: 28, shadowRadius: 14)

            urlCapsule(height: 56)
                .frame(maxWidth: 540)

            HStack(spacing: 2) {
                newTabMenuButton(size: 46, isStandaloneCircle: false)
                splitButton(size: 46)
                tabCountBadgeButton(size: 46)
                menuButton(size: 46)
            }
            .padding(.horizontal, 6)
            .frame(height: 56)
            .liquidGlass(tier: .standard, cornerRadius: 28, shadowRadius: 14)
        }
        .frame(maxWidth: 880)
    }

    // MARK: - URL Capsule

    private func urlCapsule(height: CGFloat) -> some View {
        let isBookmarked: Bool = {
            guard let activeTab, !activeTab.config.isStartPage else { return false }
            let urlStr = activeTab.currentURL?.absoluteString ?? activeTab.config.urlString
            return tabManager.isBookmarked(urlString: urlStr)
        }()

        return HStack(spacing: 4) {
            Button(action: onOpenWebsiteSettings) {
                Group {
                    if let activeTab, !activeTab.config.isStartPage {
                        Image(systemName: activeTab.config.isolationMode == .privateBrowsing ? "eye.slash.fill" : (activeTab.isSecureHTTPS ? "lock.fill" : "exclamationmark.triangle.fill"))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(activeTab.config.isolationMode == .privateBrowsing ? GlassTheme.privateAccent : (activeTab.isSecureHTTPS ? .secondary : .orange))
                    } else {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                .frame(width: 40, height: height)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Cài đặt trang web")

            TextField("Tìm kiếm hoặc nhập địa chỉ web", text: $urlText)
                .font(isURLFocused ? .system(size: 13.5, design: .monospaced) : .system(size: 14.5, weight: .medium))
                .multilineTextAlignment(isURLFocused ? .leading : .center)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .keyboardType(.webSearch)
                .submitLabel(.go)
                .focused($isURLFocused)
                .frame(maxHeight: .infinity)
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
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .frame(width: 40, height: height)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    guard let activeTab, !activeTab.config.isStartPage else {
                        onShowToast("Mở một trang web để lưu dấu trang")
                        return
                    }
                    let saved = tabManager.toggleBookmark(for: activeTab)
                    onShowToast(saved ? "Đã lưu dấu trang" : "Đã bỏ lưu dấu trang")
                } label: {
                    Image(systemName: isBookmarked ? "star.fill" : "star")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(isBookmarked ? GlassTheme.starAmber : .primary.opacity(0.85))
                        .frame(width: 38, height: height)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Lưu dấu trang")

                if let activeTab {
                    DockReloadButton(tab: activeTab, height: height) {
                        onShowToast("Đã tải lại trang")
                    }
                }
            }
        }
        .padding(.horizontal, 6)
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
                .padding(.horizontal, 20)
            }
        }
        .liquidGlass(tier: .standard, cornerRadius: height / 2, shadowRadius: 14)
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { value in
                    guard !isURLFocused else { return }
                    if abs(value.translation.width) > abs(value.translation.height) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            if value.translation.width < -35 {
                                tabManager.switchToNextTab()
                            } else if value.translation.width > 35 {
                                tabManager.switchToPreviousTab()
                            }
                        }
                    } else if value.translation.height < -35 {
                        tabManager.triggerLightHaptic()
                        onToggleTabs()
                    }
                }
        )
    }

    // MARK: - Cluster Buttons (Hitbox 46–52pt)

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
                .font(.system(size: isStandaloneCircle ? 22 : 20, weight: .semibold))
                .foregroundColor(isStandaloneCircle ? accentColor : .primary)
                .frame(width: size, height: size)
                .contentShape(Circle())
                .modifier(ConditionalCircleGlass(enabled: isStandaloneCircle, size: size))
        } primaryAction: {
            tabManager.triggerLightHaptic()
            withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                let mode: SessionIsolationMode = tabManager.isPrivateModeActive ? .privateBrowsing : tabManager.preferences.defaultIsolationMode
                tabManager.createTab(isolationMode: mode, select: true)
            }
            onShowToast("Đã mở tab mới")
        }
        .accessibilityLabel("Tab mới")
    }

    private func splitButton(size: CGFloat) -> some View {
        Button {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                tabManager.toggleSplitView()
            }
            onShowToast(tabManager.layoutMode == .splitVertical ? "Đã chia đôi màn hình" : "Đã thoát chia màn hình")
        } label: {
            Image(systemName: "rectangle.split.2x1")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(isSplitActive ? .white : .primary)
                .frame(width: 38, height: 38)
                .background(isSplitActive ? accentColor : Color.clear)
                .clipShape(Circle())
                .frame(width: size, height: size)
                .contentShape(Rectangle())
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
                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                .foregroundColor(.primary)
                .frame(width: 24, height: 24)
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(Color.primary, lineWidth: 1.8)
                )
                .frame(width: size, height: size)
                .contentShape(Rectangle())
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
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.primary)
                .frame(width: size, height: size)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Menu cài đặt")
    }

    private func dockIconButton(systemName: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(disabled ? .primary.opacity(0.28) : .primary)
                .frame(width: 44, height: 48)
                .contentShape(Rectangle())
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
            content.liquidGlass(tier: .standard, cornerRadius: size / 2, shadowRadius: 14)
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
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(tab.canGoBack ? .primary : .primary.opacity(0.28))
                    .frame(width: 44, height: 48)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!tab.canGoBack)

            Button {
                tab.goForward()
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(tab.canGoForward ? .primary : .primary.opacity(0.28))
                    .frame(width: 44, height: 48)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!tab.canGoForward)
        }
    }
}

private struct DockReloadButton: View {
    @ObservedObject var tab: WebViewInstance
    let height: CGFloat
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
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundColor(.primary.opacity(0.85))
                .frame(width: 38, height: height)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.isLoading ? "Dừng tải" : "Tải lại")
    }
}
