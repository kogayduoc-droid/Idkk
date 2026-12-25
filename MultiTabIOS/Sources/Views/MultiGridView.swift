import SwiftUI

/// Chế độ Chia màn hình kéo giãn được (Splitter Bar chuẩn GlassWeb iOS 26) và Lưới 2×2 / 2×3.
struct MultiGridView: View {
    @ObservedObject var tabManager: TabManager
    var bottomReserveHeight: CGFloat = 124
    let onOpenSettings: (WebViewInstance) -> Void
    let onOpenBatchSheet: () -> Void
    let onOpenBookmarks: () -> Void

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.colorScheme) private var colorScheme
    @State private var dragStartRatio: CGFloat?

    private let spacing: CGFloat = 8

    private var useVerticalSplit: Bool {
        // Khi xoay ngang iPhone (verticalSizeClass == .compact), tự chia Trái/Phải cực thoáng
        if verticalSizeClass == .compact {
            return false
        }
        if horizontalSizeClass == .compact {
            return true
        }
        return tabManager.preferences.splitOrientation == .vertical
    }

    var body: some View {
        if tabManager.layoutMode == .splitVertical {
            resizableSplitView
        } else {
            multiTileGridView
        }
    }

    // MARK: - Resizable Split Screen (2 khung kính bo 24pt + thanh kéo Splitter ở giữa)

    private var resizableSplitView: some View {
        let paneTabs: [WebViewInstance] = tabManager.splitPaneTabIDs.compactMap { tabManager.tab(for: $0) }
        let shownIDs = Set(paneTabs.map { $0.id })
        let hiddenTabs = tabManager.tabs.filter { !shownIDs.contains($0.id) && $0.id != tabManager.floatingTabID }

        return ZStack {
            ForEach(hiddenTabs) { hiddenTab in
                if !hiddenTab.config.isStartPage {
                    WebViewContainer(webView: hiddenTab.webView)
                        .frame(width: 1, height: 1)
                        .opacity(0.01)
                        .allowsHitTesting(false)
                }
            }

            GeometryReader { geo in
                if paneTabs.count >= 2 {
                    let primary = paneTabs[0]
                    let secondary = paneTabs[1]
                    let splitterThickness: CGFloat = 14

                    if useVerticalSplit {
                        let availableH = max(200, geo.size.height - splitterThickness)
                        let firstH = availableH * tabManager.splitRatio
                        let secondH = max(100, availableH - firstH)

                        VStack(spacing: 0) {
                            SplitPaneCard(
                                tabManager: tabManager,
                                tab: primary,
                                isFocused: primary.id == tabManager.activeTabID,
                                isSecondary: false,
                                onSelect: { tabManager.selectTab(primary.id) },
                                onCycleTab: { tabManager.cycleSplitPane(at: 0) },
                                onOpenPopup: { tabManager.openAsPopup(tabID: primary.id) },
                                onCloseSplit: { tabManager.toggleSplitView() },
                                onSettings: { onOpenSettings(primary) },
                                onOpenBatchSheet: onOpenBatchSheet,
                                onOpenBookmarks: onOpenBookmarks
                            )
                            .frame(height: firstH)

                            // Thanh kéo Splitter dọc (dùng .global không giật)
                            ZStack {
                                Capsule()
                                    .fill(Color(hex: "#94A3B8")!.opacity(0.75))
                                    .frame(width: 52, height: 4.5)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: splitterThickness)
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 1, coordinateSpace: .global)
                                    .onChanged { value in
                                        if dragStartRatio == nil { dragStartRatio = tabManager.splitRatio }
                                        if let start = dragStartRatio {
                                            let delta = value.translation.height / availableH
                                            tabManager.splitRatio = min(max(start + delta, 0.25), 0.75)
                                        }
                                    }
                                    .onEnded { _ in dragStartRatio = nil }
                            )

                            SplitPaneCard(
                                tabManager: tabManager,
                                tab: secondary,
                                isFocused: secondary.id == tabManager.activeTabID,
                                isSecondary: true,
                                onSelect: { tabManager.selectTab(secondary.id) },
                                onCycleTab: { tabManager.cycleSplitPane(at: 1) },
                                onOpenPopup: { tabManager.openAsPopup(tabID: secondary.id) },
                                onCloseSplit: { tabManager.toggleSplitView() },
                                onSettings: { onOpenSettings(secondary) },
                                onOpenBatchSheet: onOpenBatchSheet,
                                onOpenBookmarks: onOpenBookmarks
                            )
                            .frame(height: secondH)
                        }
                    } else {
                        let availableW = max(200, geo.size.width - splitterThickness)
                        let firstW = availableW * tabManager.splitRatio
                        let secondW = max(100, availableW - firstW)

                        HStack(spacing: 0) {
                            SplitPaneCard(
                                tabManager: tabManager,
                                tab: primary,
                                isFocused: primary.id == tabManager.activeTabID,
                                isSecondary: false,
                                onSelect: { tabManager.selectTab(primary.id) },
                                onCycleTab: { tabManager.cycleSplitPane(at: 0) },
                                onOpenPopup: { tabManager.openAsPopup(tabID: primary.id) },
                                onCloseSplit: { tabManager.toggleSplitView() },
                                onSettings: { onOpenSettings(primary) },
                                onOpenBatchSheet: onOpenBatchSheet,
                                onOpenBookmarks: onOpenBookmarks
                            )
                            .frame(width: firstW)

                            // Thanh kéo Splitter ngang (dùng .global không giật)
                            ZStack {
                                Capsule()
                                    .fill(Color(hex: "#94A3B8")!.opacity(0.75))
                                    .frame(width: 4.5, height: 52)
                            }
                            .frame(width: splitterThickness)
                            .frame(maxHeight: .infinity)
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 1, coordinateSpace: .global)
                                    .onChanged { value in
                                        if dragStartRatio == nil { dragStartRatio = tabManager.splitRatio }
                                        if let start = dragStartRatio {
                                            let delta = value.translation.width / availableW
                                            tabManager.splitRatio = min(max(start + delta, 0.25), 0.75)
                                        }
                                    }
                                    .onEnded { _ in dragStartRatio = nil }
                            )

                            SplitPaneCard(
                                tabManager: tabManager,
                                tab: secondary,
                                isFocused: secondary.id == tabManager.activeTabID,
                                isSecondary: true,
                                onSelect: { tabManager.selectTab(secondary.id) },
                                onCycleTab: { tabManager.cycleSplitPane(at: 1) },
                                onOpenPopup: { tabManager.openAsPopup(tabID: secondary.id) },
                                onCloseSplit: { tabManager.toggleSplitView() },
                                onSettings: { onOpenSettings(secondary) },
                                onOpenBatchSheet: onOpenBatchSheet,
                                onOpenBookmarks: onOpenBookmarks
                            )
                            .frame(width: secondW)
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 8)
            .padding(.bottom, max(8, bottomReserveHeight))
        }
    }

    // MARK: - Lưới 2×2 / 2×3 nhiều tab song song

    private var multiTileGridView: some View {
        let visibleTabs = tabManager.visibleGridTabs
        let visibleIDs = Set(visibleTabs.map { $0.id })
        let hiddenTabs = tabManager.tabs.filter { !visibleIDs.contains($0.id) && $0.id != tabManager.floatingTabID }

        return VStack(spacing: 0) {
            ZStack {
                ForEach(hiddenTabs) { hiddenTab in
                    if !hiddenTab.config.isStartPage {
                        WebViewContainer(webView: hiddenTab.webView)
                            .frame(width: 1, height: 1)
                            .opacity(0.01)
                            .allowsHitTesting(false)
                    }
                }

                GeometryReader { geo in
                    let cols = tabManager.layoutMode.columns
                    let rows = max(1, Int(ceil(Double(max(1, visibleTabs.count)) / Double(cols))))
                    let totalHSpacing = spacing * CGFloat(max(0, cols - 1))
                    let totalVSpacing = spacing * CGFloat(max(0, rows - 1))
                    let cellWidth = max(80, (geo.size.width - totalHSpacing) / CGFloat(cols))
                    let cellHeight = max(110, (geo.size.height - totalVSpacing) / CGFloat(rows))

                    VStack(spacing: spacing) {
                        ForEach(0..<rows, id: \.self) { row in
                            HStack(spacing: spacing) {
                                ForEach(0..<cols, id: \.self) { col in
                                    let idx = row * cols + col
                                    if idx < visibleTabs.count {
                                        let tab = visibleTabs[idx]
                                        GridTabTile(
                                            tabManager: tabManager,
                                            tab: tab,
                                            isActive: tab.id == tabManager.activeTabID,
                                            onSelect: { tabManager.selectTab(tab.id) },
                                            onExpand: { tabManager.focusTabInSingleMode(tab.id) },
                                            onSettings: { onOpenSettings(tab) },
                                            onClose: { tabManager.closeTab(tab.id) },
                                            onOpenBatchSheet: onOpenBatchSheet,
                                            onOpenBookmarks: onOpenBookmarks
                                        )
                                        .frame(width: cellWidth, height: cellHeight)
                                    } else {
                                        Button {
                                            tabManager.createTab(select: true)
                                        } label: {
                                            VStack(spacing: 6) {
                                                Image(systemName: "plus.circle.fill")
                                                    .font(.system(size: 26))
                                                    .foregroundColor(GlassTheme.accent(for: colorScheme))
                                                Text("Thêm tab mới")
                                                    .font(.caption.weight(.medium))
                                                    .foregroundColor(.secondary)
                                            }
                                            .frame(width: cellWidth, height: cellHeight)
                                            .liquidGlass(tier: .surface, cornerRadius: 20, shadowRadius: 6)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            if tabManager.totalGridPages > 1 {
                HStack(spacing: 16) {
                    Button {
                        tabManager.previousGridPage()
                    } label: {
                        Label("Trang trước", systemImage: "chevron.left")
                            .font(.caption.weight(.semibold))
                    }
                    .disabled(tabManager.gridPageIndex == 0)

                    Text("Trang \(tabManager.gridPageIndex + 1) / \(tabManager.totalGridPages) • \(tabManager.tabs.count) tab")
                        .font(.caption.monospacedDigit())
                        .foregroundColor(.secondary)

                    Button {
                        tabManager.nextGridPage()
                    } label: {
                        HStack(spacing: 4) {
                            Text("Trang sau")
                            Image(systemName: "chevron.right")
                        }
                        .font(.caption.weight(.semibold))
                    }
                    .disabled(tabManager.gridPageIndex + 1 >= tabManager.totalGridPages)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .liquidGlass(tier: .standard, cornerRadius: 16, shadowRadius: 6)
                .padding(.top, 6)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, max(8, bottomReserveHeight))
    }
}

/// Khung chia đôi chuẩn GlassWeb: bo 24pt `.glass-surface`, viền focus màu xanh nhấn, header 40pt có Đổi tab / Pop-up / Đóng chia.
private struct SplitPaneCard: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    let isFocused: Bool
    let isSecondary: Bool
    let onSelect: () -> Void
    let onCycleTab: () -> Void
    let onOpenPopup: () -> Void
    let onCloseSplit: () -> Void
    let onSettings: () -> Void
    let onOpenBatchSheet: () -> Void
    let onOpenBookmarks: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Circle()
                    .fill(isFocused ? GlassTheme.accent(for: colorScheme) : Color.secondary.opacity(0.4))
                    .frame(width: 7, height: 7)

                Text(tab.displayTitle)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Button(action: onCycleTab) {
                    Text("Đổi tab")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(GlassTheme.accent(for: colorScheme))
                        .padding(.horizontal, 10)
                        .frame(height: 32)
                        .background(GlassTheme.accent(for: colorScheme).opacity(0.14))
                        .clipShape(Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)

                Button(action: onOpenPopup) {
                    Image(systemName: "macwindow.on.rectangle")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 36, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Mở Pop-up")

                Button(action: onSettings) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 36, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if isSecondary {
                    Button(action: onCloseSplit) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.secondary)
                            .frame(width: 36, height: 42)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Đóng chia")
                }
            }
            .padding(.leading, 12)
            .padding(.trailing, 4)
            .frame(height: 44)
            .overlay(Divider(), alignment: .bottom)
            .contentShape(Rectangle())
            .onTapGesture(perform: onSelect)

            ZStack(alignment: .top) {
                if tab.config.isStartPage {
                    StartPageView(
                        tabManager: tabManager,
                        tab: tab,
                        isPopup: true,
                        onOpenBatchSheet: onOpenBatchSheet,
                        onOpenBookmarks: onOpenBookmarks
                    )
                } else {
                    WebViewContainer(webView: tab.webView)
                }

                if tab.isLoading {
                    ProgressView(value: max(0.05, tab.estimatedProgress))
                        .progressViewStyle(.linear)
                        .tint(GlassTheme.accent(for: colorScheme))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .liquidGlass(
            tier: .surface,
            cornerRadius: 24,
            borderColor: isFocused ? GlassTheme.accent(for: colorScheme).opacity(0.75) : nil,
            borderWidth: isFocused ? 2 : 1,
            shadowRadius: 8
        )
    }
}

private struct GridTabTile: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    let isActive: Bool
    let onSelect: () -> Void
    let onExpand: () -> Void
    let onSettings: () -> Void
    let onClose: () -> Void
    let onOpenBatchSheet: () -> Void
    let onOpenBookmarks: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Image(systemName: tab.config.isolationMode.systemImage)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.secondary)

                Text(tab.displayTitle)
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)

                Spacer(minLength: 2)

                if tab.config.autoRefreshInterval > 0 {
                    Text("\(tab.secondsUntilRefresh)s")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(.green)
                }

                Button { tab.reload() } label: {
                    Image(systemName: tab.isLoading ? "xmark" : "arrow.clockwise")
                        .font(.system(size: 10, weight: .semibold))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)

                Button(action: onSettings) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 10, weight: .semibold))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)

                Button(action: onExpand) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 10, weight: .semibold))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)
            .frame(height: 32)
            .overlay(Divider(), alignment: .bottom)
            .contentShape(Rectangle())
            .onTapGesture(perform: onSelect)

            ZStack(alignment: .top) {
                if tab.config.isStartPage {
                    StartPageView(
                        tabManager: tabManager,
                        tab: tab,
                        isPopup: true,
                        onOpenBatchSheet: onOpenBatchSheet,
                        onOpenBookmarks: onOpenBookmarks
                    )
                } else {
                    WebViewContainer(webView: tab.webView)
                }

                if tab.isLoading {
                    ProgressView(value: max(0.05, tab.estimatedProgress))
                        .progressViewStyle(.linear)
                        .tint(GlassTheme.accent(for: colorScheme))
                }
            }
        }
        .liquidGlass(
            tier: .surface,
            cornerRadius: 20,
            borderColor: isActive ? GlassTheme.accent(for: colorScheme) : nil,
            borderWidth: isActive ? 2 : 1,
            shadowRadius: 8
        )
    }
}
