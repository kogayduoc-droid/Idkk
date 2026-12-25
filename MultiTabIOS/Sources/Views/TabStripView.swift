import SwiftUI

/// Thanh tab ngang phía trên: nền trong suốt hoàn toàn (xoá nền xám), các tab bo tròn mềm mại với hiệu ứng Liquid Glass.
struct TabStripView: View {
    @ObservedObject var tabManager: TabManager
    let onOpenSettings: (WebViewInstance) -> Void
    let onOpenBatchSheet: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 8) {
                        ForEach(tabManager.tabs) { tab in
                            TabStripPill(
                                tab: tab,
                                isActive: tab.id == tabManager.activeTabID,
                                onSelect: {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                        tabManager.selectTab(tab.id)
                                    }
                                },
                                onClose: {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                        tabManager.closeTab(tab.id)
                                    }
                                },
                                onPinToggle: { tabManager.togglePinTab(tab.id) },
                                onDuplicateIsolated: { tabManager.duplicateTab(tab, newIsolatedSession: true) },
                                onSettings: { onOpenSettings(tab) },
                                onClearData: { tab.clearWebsiteData() }
                            )
                            .id(tab.id)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                }
                .onChange(of: tabManager.activeTabID) { newID in
                    if let newID {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            proxy.scrollTo(newID, anchor: .center)
                        }
                    }
                }
            }

            Menu {
                Button {
                    tabManager.createTab(isolationMode: .isolated)
                } label: {
                    Label("Tab mới (Tách Cookie)", systemImage: "person.crop.rectangle.stack")
                }

                Button {
                    tabManager.createTab(isolationMode: .shared)
                } label: {
                    Label("Tab mới (Phiên chung)", systemImage: "globe")
                }

                Button {
                    tabManager.createTab(isolationMode: .privateBrowsing)
                } label: {
                    Label("Tab Ẩn danh mới", systemImage: "eye.slash")
                }

                Divider()

                Button(action: onOpenBatchSheet) {
                    Label("Mở hàng loạt nhiều tab...", systemImage: "square.stack.3d.up")
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(GlassTheme.neonGradient)
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
                    .liquidGlass(tier: .standard, cornerRadius: 18, shadowRadius: 8)
            } primaryAction: {
                tabManager.createTab()
            }
            .padding(.trailing, 12)
            .accessibilityLabel("Thêm tab mới")
        }
        .frame(height: 48)
        .background(Color.clear)
    }
}

private struct TabStripPill: View {
    @ObservedObject var tab: WebViewInstance
    let isActive: Bool
    let onSelect: () -> Void
    let onClose: () -> Void
    let onPinToggle: () -> Void
    let onDuplicateIsolated: () -> Void
    let onSettings: () -> Void
    let onClearData: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var iconName: String {
        switch tab.config.isolationMode {
        case .isolated: return "shield.lefthalf.filled"
        case .shared: return "globe"
        case .privateBrowsing: return "eye.slash.fill"
        }
    }

    private var iconColor: Color {
        switch tab.config.isolationMode {
        case .isolated: return GlassTheme.neonPurple
        case .shared: return GlassTheme.neonOrange
        case .privateBrowsing: return GlassTheme.privateAccent
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            HStack(spacing: 5) {
                if tab.config.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.orange)
                }

                if tab.isLoading {
                    ProgressView()
                        .scaleEffect(0.62)
                        .frame(width: 14, height: 14)
                } else {
                    Image(systemName: iconName)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(iconColor)
                }

                Text(tab.displayTitle)
                    .font(.system(size: 12.5, weight: isActive ? .bold : .medium))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .frame(maxWidth: tab.config.isPinned ? 72 : 116, alignment: .leading)

                if tab.config.autoRefreshInterval > 0 {
                    Text("\(tab.secondsUntilRefresh)s")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(Color.green.opacity(0.2))
                        .foregroundColor(.green)
                        .clipShape(Capsule())
                }
            }
            .padding(.leading, 12)
            .padding(.trailing, tab.config.isPinned ? 12 : 2)
            .frame(height: 36)
            .contentShape(Rectangle())
            .onTapGesture(perform: onSelect)
            .contextMenu {
                Button(action: onPinToggle) {
                    Label(tab.config.isPinned ? "Bỏ ghim tab" : "Ghim tab", systemImage: tab.config.isPinned ? "pin.slash" : "pin")
                }
                Button(action: onSettings) {
                    Label("Cài đặt trang web & Tab", systemImage: "slider.horizontal.3")
                }
                Button(action: onDuplicateIsolated) {
                    Label("Nhân bản", systemImage: "plus.square.on.square")
                }
                Button { tab.reload() } label: {
                    Label("Tải lại tab", systemImage: "arrow.clockwise")
                }
                Button(action: onClearData) {
                    Label("Xoá Cookie của tab này", systemImage: "trash")
                }
                Divider()
                Button(role: .destructive, action: onClose) {
                    Label("Đóng tab", systemImage: "xmark.circle")
                }
            }

            if !tab.config.isPinned {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(.secondary)
                        .frame(width: 28, height: 34)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.trailing, 4)
            }
        }
        .liquidGlass(
            tier: isActive ? .strong : .surface,
            cornerRadius: 18,
            borderColor: isActive ? GlassTheme.accent(for: colorScheme).opacity(0.85) : nil,
            borderWidth: isActive ? 1.5 : 1,
            shadowRadius: isActive ? 10 : 5
        )
    }
}
