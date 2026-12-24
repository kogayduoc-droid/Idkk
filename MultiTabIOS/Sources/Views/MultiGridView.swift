import SwiftUI

/// Chế độ Chia đôi (Split View với nút "Đổi tab" từng khung chuẩn mockup) và Lưới đa tab (2×2 / 2×3) trên nền Liquid Glass.
struct MultiGridView: View {
    @ObservedObject var tabManager: TabManager
    let onOpenSettings: (WebViewInstance) -> Void
    let onOpenBatchSheet: () -> Void
    let onOpenLibrary: () -> Void

    private let spacing: CGFloat = 8

    var body: some View {
        if tabManager.layoutMode == .splitVertical {
            splitTwoPaneView
        } else {
            multiTileGridView
        }
    }

    // MARK: - Split View 2 khung dọc theo đúng mockup (mỗi khung có header pastel + nút "Đổi tab")

    private var splitTwoPaneView: some View {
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

            VStack(spacing: spacing) {
                ForEach(Array(paneTabs.enumerated()), id: \.offset) { paneIdx, tab in
                    SplitPaneCard(
                        tabManager: tabManager,
                        tab: tab,
                        isActive: tab.id == tabManager.activeTabID,
                        onSelect: { tabManager.selectTab(tab.id) },
                        onCycleTab: { tabManager.cycleSplitPane(at: paneIdx) },
                        onExpand: { tabManager.focusTabInSingleMode(tab.id) },
                        onSettings: { onOpenSettings(tab) },
                        onOpenBatchSheet: onOpenBatchSheet,
                        onOpenLibrary: onOpenLibrary
                    )
                }
            }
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
                                            onOpenLibrary: onOpenLibrary
                                        )
                                        .frame(width: cellWidth, height: cellHeight)
                                    } else {
                                        Button {
                                            tabManager.createTab(select: true)
                                        } label: {
                                            VStack(spacing: 6) {
                                                Image(systemName: "plus.circle.fill")
                                                    .font(.system(size: 26))
                                                    .foregroundColor(.accentColor)
                                                Text("Thêm tab mới")
                                                    .font(.caption.weight(.medium))
                                                    .foregroundColor(.secondary)
                                            }
                                            .frame(width: cellWidth, height: cellHeight)
                                            .liquidGlass(cornerRadius: 16, shadowRadius: 6)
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
                .liquidGlass(cornerRadius: 14, shadowRadius: 6)
                .padding(.top, 6)
            }
        }
    }
}

/// Khung chia đôi màn hình theo đúng mockup: bo góc 18pt, header màu pastel, nút "Đổi tab" đậm nét + WebView sống.
private struct SplitPaneCard: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    let isActive: Bool
    let onSelect: () -> Void
    let onCycleTab: () -> Void
    let onExpand: () -> Void
    let onSettings: () -> Void
    let onOpenBatchSheet: () -> Void
    let onOpenLibrary: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var headerColor: Color {
        TabPastelPalette.headerColor(
            hex: tab.config.headerColorHex,
            isPrivate: tab.config.isolationMode == .privateBrowsing,
            colorScheme: colorScheme
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: tab.config.isolationMode.systemImage)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.primary.opacity(0.75))

                Text(tab.displayTitle)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(1)

                if tab.config.autoRefreshInterval > 0 {
                    Text("\(tab.secondsUntilRefresh)s")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.green)
                }

                Spacer(minLength: 4)

                Button {
                    tab.reload()
                } label: {
                    Image(systemName: tab.isLoading ? "xmark" : "arrow.clockwise")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.primary.opacity(0.75))
                        .frame(width: 28, height: 38)
                }
                .buttonStyle(.plain)

                Button(action: onSettings) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.primary.opacity(0.75))
                        .frame(width: 28, height: 38)
                }
                .buttonStyle(.plain)

                Button(action: onExpand) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.primary.opacity(0.75))
                        .frame(width: 28, height: 38)
                }
                .buttonStyle(.plain)

                Button(action: onCycleTab) {
                    Text("Đổi tab")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 40)
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, 14)
            .padding(.trailing, 4)
            .frame(height: 42)
            .background(headerColor)
            .contentShape(Rectangle())
            .onTapGesture(perform: onSelect)

            ZStack(alignment: .top) {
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

                if tab.isLoading {
                    ProgressView(value: max(0.05, tab.estimatedProgress))
                        .progressViewStyle(.linear)
                        .tint(.accentColor)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .liquidGlass(
            cornerRadius: 18,
            borderColor: isActive ? (colorScheme == .dark ? Color.white.opacity(0.75) : Color(hex: "#17181C")!.opacity(0.7)) : nil,
            borderWidth: isActive ? 1.8 : 1,
            shadowRadius: 10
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
    let onOpenLibrary: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var headerColor: Color {
        TabPastelPalette.headerColor(
            hex: tab.config.headerColorHex,
            isPrivate: tab.config.isolationMode == .privateBrowsing,
            colorScheme: colorScheme
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Image(systemName: tab.config.isolationMode.systemImage)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.primary.opacity(0.75))

                Text(tab.displayTitle)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .lineLimit(1)

                Spacer(minLength: 2)

                if tab.config.autoRefreshInterval > 0 {
                    Text("\(tab.secondsUntilRefresh)s")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(.green)
                }

                Button {
                    tab.reload()
                } label: {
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
                        .foregroundColor(.primary)
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)
            .frame(height: 30)
            .background(headerColor)
            .contentShape(Rectangle())
            .onTapGesture(perform: onSelect)

            ZStack(alignment: .top) {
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

                if tab.isLoading {
                    ProgressView(value: max(0.05, tab.estimatedProgress))
                        .progressViewStyle(.linear)
                        .tint(.accentColor)
                }
            }
        }
        .liquidGlass(
            cornerRadius: 16,
            borderColor: isActive ? (colorScheme == .dark ? Color.white : Color(hex: "#17181C")) : nil,
            borderWidth: isActive ? 2 : 1,
            shadowRadius: 8
        )
    }
}
