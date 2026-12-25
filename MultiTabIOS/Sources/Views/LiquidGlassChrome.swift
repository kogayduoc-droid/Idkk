import SwiftUI

/// Thanh điều hướng nổi Liquid Glass Neon (tím sâu & cam ấm):
/// - Tự chuyển sang 1 hàng gọn khi xoay ngang (Landscape) hoặc trên iPad
/// - Vuốt xuống để ẩn nhanh thanh điều hướng (hoặc nhấn nút Ẩn trong Menu)
/// - Đồng bộ `isURLFocusedBinding` để không bị đẩy lên giữa màn hình khi gõ trong trang web.
struct GlassBottomDock: View {
    @ObservedObject var tabManager: TabManager
    let activeTab: WebViewInstance?
    @Binding var isURLFocusedBinding: Bool

    let onToggleTabs: () -> Void
    let onToggleMenu: () -> Void
    let onHideDock: () -> Void
    let onOpenWebsiteSettings: () -> Void
    let onOpenBatchSheet: () -> Void
    let onShowToast: (String) -> Void

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.colorScheme) private var colorScheme
    @State private var urlText: String = ""
    @FocusState private var isURLFocused: Bool

    private var useSingleRowLayout: Bool {
        horizontalSizeClass == .regular || verticalSizeClass == .compact
    }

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
                .frame(maxWidth: useSingleRowLayout ? 540 : 460)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            if useSingleRowLayout {
                singleRowDock
            } else {
                portraitDock
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, verticalSizeClass == .compact ? 6 : 10)
        .onAppear { syncURLDisplay() }
        .onChange(of: isURLFocused) { focused in
            if isURLFocusedBinding != focused {
                isURLFocusedBinding = focused
            }
        }
        .onChange(of: isURLFocusedBinding) { externalFocused in
            if isURLFocused != externalFocused {
                isURLFocused = externalFocused
            }
        }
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

    // MARK: - iPhone Portrait Dock (2 hàng nổi tách cụm)

    private var portraitDock: some View {
        VStack(spacing: 8) {
            urlCapsule(height: 48)

            // Khi đang gõ URL, ẩn hàng nút dưới để bàn phím có không gian thoáng
            if !isURLFocused {
                HStack(spacing: 8) {
                    HStack(spacing: 2) {
                        if let activeTab {
                            DockBackForwardPair(tab: activeTab, compact: false)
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
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .frame(maxWidth: 460)
    }

    // MARK: - Landscape iPhone & iPad Single-Row Dock (gọn 1 hàng, không che màn hình khi xoay ngang)

    private var singleRowDock: some View {
        let barHeight: CGFloat = verticalSizeClass == .compact ? 46 : 54
        let btnSize: CGFloat = verticalSizeClass == .compact ? 40 : 46

        return HStack(spacing: 8) {
            if !isURLFocused {
                HStack(spacing: 0) {
                    if let activeTab {
                        DockBackForwardPair(tab: activeTab, compact: verticalSizeClass == .compact)
                    } else {
                        dockIconButton(systemName: "chevron.left", disabled: true) {}
                        dockIconButton(systemName: "chevron.right", disabled: true) {}
                    }
                }
                .padding(.horizontal, 4)
                .frame(height: barHeight)
                .liquidGlass(tier: .standard, cornerRadius: barHeight / 2, shadowRadius: 12)
            }

            urlCapsule(height: barHeight)
                .frame(maxWidth: isURLFocused ? 640 : 520)

            if !isURLFocused {
                HStack(spacing: 0) {
                    newTabMenuButton(size: btnSize, isStandaloneCircle: false)
                    splitButton(size: btnSize)
                    tabCountBadgeButton(size: btnSize)
                    hideDockButton(size: btnSize)
                    menuButton(size: btnSize)
                }
                .padding(.horizontal, 4)
                .frame(height: barHeight)
                .liquidGlass(tier: .standard, cornerRadius: barHeight / 2, shadowRadius: 12)
            }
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

            if isURLFocused {
                if !urlText.isEmpty {
                    Button {
                        urlText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                            .frame(width: 34, height: height)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                Button("Huỷ") {
                    isURLFocused = false
                    isURLFocusedBinding = false
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    syncURLDisplay()
                }
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundColor(accentColor)
                .padding(.horizontal, 10)
                .frame(height: height)
                .contentShape(Rectangle())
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
                        .fill(GlassTheme.neonGradient)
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
                    } else if value.translation.height > 35 {
                        tabManager.triggerLightHaptic()
                        onHideDock()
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
            Group {
                if isStandaloneCircle {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(GlassTheme.neonGradient)
                } else {
                    Image(systemName: "plus")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundColor(.primary)
                }
            }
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
                .font(.system(size: 15.5, weight: .semibold))
                .foregroundColor(isSplitActive ? .white : .primary)
                .frame(width: 36, height: 36)
                .background {
                    if isSplitActive {
                        Circle().fill(GlassTheme.neonGradient)
                    }
                }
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

    private func hideDockButton(size: CGFloat) -> some View {
        Button {
            tabManager.triggerLightHaptic()
            onHideDock()
        } label: {
            Image(systemName: "chevron.down")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.primary)
                .frame(width: size, height: size)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Ẩn thanh điều hướng")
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
                .font(.system(size: 16.5, weight: .semibold))
                .foregroundColor(disabled ? .primary.opacity(0.28) : .primary)
                .frame(width: 42, height: 46)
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
    let compact: Bool

    var body: some View {
        let w: CGFloat = compact ? 38 : 44
        let h: CGFloat = compact ? 44 : 48
        Group {
            Button {
                tab.goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: compact ? 15.5 : 17, weight: .semibold))
                    .foregroundColor(tab.canGoBack ? .primary : .primary.opacity(0.28))
                    .frame(width: w, height: h)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!tab.canGoBack)

            Button {
                tab.goForward()
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: compact ? 15.5 : 17, weight: .semibold))
                    .foregroundColor(tab.canGoForward ? .primary : .primary.opacity(0.28))
                    .frame(width: w, height: h)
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
