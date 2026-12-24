import SwiftUI

/// Chế độ hiển thị nhiều tab chạy song song cùng lúc trên 1 màn hình (chia đôi, lưới 2×2, lưới 2×3).
struct MultiGridView: View {
    @ObservedObject var tabManager: TabManager
    let onOpenSettings: (WebViewInstance) -> Void
    let onOpenBatchSheet: () -> Void
    let onOpenLibrary: () -> Void

    private let spacing: CGFloat = 6

    var body: some View {
        let visibleTabs = tabManager.visibleGridTabs
        let visibleIDs = Set(visibleTabs.map { $0.id })
        let hiddenTabs = tabManager.tabs.filter { !visibleIDs.contains($0.id) }

        VStack(spacing: 0) {
            ZStack {
                // Giữ các tab ở trang lưới khác vẫn gắn trong view hierarchy để WebKit không đóng băng tiến trình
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
                    let totalHSpacing = spacing * CGFloat(cols + 1)
                    let totalVSpacing = spacing * CGFloat(rows + 1)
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
                                            .background(Color(.secondarySystemBackground).opacity(0.6))
                                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [5]))
                                                    .foregroundColor(.secondary.opacity(0.4))
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                    .padding(spacing)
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

                    Text("Trang \(tabManager.gridPageIndex + 1) / \(tabManager.totalGridPages) • Tổng \(tabManager.tabs.count) tab")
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
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
                .background(Color(.secondarySystemBackground))
            }
        }
        .background(Color(.systemGroupedBackground))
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

    private var iconName: String {
        switch tab.config.isolationMode {
        case .isolated: return "shield.lefthalf.filled"
        case .shared: return "globe"
        case .privateBrowsing: return "eye.slash.fill"
        }
    }

    private var iconColor: Color {
        switch tab.config.isolationMode {
        case .isolated: return .purple
        case .shared: return .blue
        case .privateBrowsing: return .indigo
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Image(systemName: iconName)
                    .font(.system(size: 10))
                    .foregroundColor(iconColor)

                Text(tab.displayTitle)
                    .font(.system(size: 11, weight: .semibold))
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
                        .foregroundColor(.secondary)
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 6)
            .frame(height: 28)
            .background(isActive ? Color.accentColor.opacity(0.15) : Color(.secondarySystemBackground))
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
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(isActive ? Color.accentColor : Color(.separator), lineWidth: isActive ? 2 : 0.8)
        )
        .shadow(color: Color.black.opacity(0.05), radius: 2, y: 1)
    }
}
