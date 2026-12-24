import SwiftUI

/// Màn hình lưới "Các tab" hiển thị trực tiếp ngay trên nền pastel Liquid Glass (theo đúng thiết kế mockup).
struct InlineTabGridView: View {
    @ObservedObject var tabManager: TabManager
    let onOpenSettings: (WebViewInstance) -> Void
    let onOpenBatchSheet: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedFilter: TabFilter = .all
    @State private var confirmCloseAll = false

    enum TabFilter: String, CaseIterable, Identifiable {
        case all = "Tất cả"
        case isolated = "Tách riêng"
        case shared = "Chung"
        case privateBrowsing = "Ẩn danh"
        var id: String { rawValue }
    }

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 12)]

    private var filteredTabs: [WebViewInstance] {
        switch selectedFilter {
        case .all:
            return tabManager.tabs
        case .isolated:
            return tabManager.tabs.filter { $0.config.isolationMode == .isolated }
        case .shared:
            return tabManager.tabs.filter { $0.config.isolationMode == .shared }
        case .privateBrowsing:
            return tabManager.tabs.filter { $0.config.isolationMode == .privateBrowsing }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Tiêu đề "{count} tab đang mở" + nút tiện ích nhỏ gọn
            HStack(spacing: 8) {
                Text("\(tabManager.tabs.count) tab đang mở")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)

                Spacer()

                if !tabManager.recentlyClosedTabs.isEmpty {
                    Button {
                        tabManager.reopenLastClosedTab()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 32, height: 32)
                            .liquidGlass(cornerRadius: 16, shadowRadius: 4)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Mở lại tab vừa đóng")
                }

                Button {
                    tabManager.preferences.tabSwitcherStyle =
                        (tabManager.preferences.tabSwitcherStyle == .thumbnails) ? .list : .thumbnails
                } label: {
                    Image(systemName: tabManager.preferences.tabSwitcherStyle == .thumbnails ? "list.bullet" : "square.grid.2x2")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 32, height: 32)
                        .liquidGlass(cornerRadius: 16, shadowRadius: 4)
                }
                .buttonStyle(.plain)

                Button(action: onOpenBatchSheet) {
                    Image(systemName: "square.stack.3d.up")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 32, height: 32)
                        .liquidGlass(cornerRadius: 16, shadowRadius: 4)
                }
                .buttonStyle(.plain)

                Button {
                    confirmCloseAll = true
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.red)
                        .frame(width: 32, height: 32)
                        .liquidGlass(cornerRadius: 16, shadowRadius: 4)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 2)

            // Bộ lọc nhóm phiên gọn
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(TabFilter.allCases) { filter in
                        let selected = selectedFilter == filter
                        Button {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                selectedFilter = filter
                            }
                        } label: {
                            Text(filter.rawValue)
                                .font(.system(size: 12, weight: selected ? .bold : .medium, design: .rounded))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .foregroundColor(selected ? (colorScheme == .dark ? .black : .white) : .primary)
                                .background(
                                    selected
                                        ? AnyShapeStyle(colorScheme == .dark ? Color.white : Color(hex: "#17181C")!)
                                        : AnyShapeStyle(Color.white.opacity(colorScheme == .dark ? 0.12 : 0.42))
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Nội dung lưới ảnh thẻ pastel hoặc danh sách gọn
            ScrollView(showsIndicators: false) {
                if filteredTabs.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "rectangle.stack.badge.plus")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary)
                        Text("Chưa có tab nào trong mục này")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Button("Mở tab mới") {
                            let mode: SessionIsolationMode = {
                                switch selectedFilter {
                                case .shared: return .shared
                                case .privateBrowsing: return .privateBrowsing
                                case .all, .isolated: return .isolated
                                }
                            }()
                            tabManager.createTab(isolationMode: mode, select: true)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 48)
                    .liquidGlass(cornerRadius: 20)
                } else if tabManager.preferences.tabSwitcherStyle == .thumbnails {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(filteredTabs) { tab in
                            PastelTabGridCard(
                                tab: tab,
                                isActive: tab.id == tabManager.activeTabID,
                                onOpen: {
                                    tabManager.focusTabInSingleMode(tab.id)
                                },
                                onClose: {
                                    tabManager.closeTab(tab.id)
                                },
                                onPin: { tabManager.togglePinTab(tab.id) },
                                onDuplicate: { tabManager.duplicateTab(tab, newIsolatedSession: true) },
                                onSettings: { onOpenSettings(tab) }
                            )
                        }
                    }
                    .padding(.vertical, 4)
                } else {
                    VStack(spacing: 8) {
                        ForEach(filteredTabs) { tab in
                            PastelTabListCard(
                                tab: tab,
                                isActive: tab.id == tabManager.activeTabID,
                                onOpen: { tabManager.focusTabInSingleMode(tab.id) },
                                onClose: { tabManager.closeTab(tab.id) },
                                onSettings: { onOpenSettings(tab) }
                            )
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .confirmationDialog("Đóng các tab đang mở?", isPresented: $confirmCloseAll, titleVisibility: .visible) {
            Button("Đóng tất cả (giữ tab ghim)", role: .destructive) {
                tabManager.closeAllTabs(keepPinned: true)
            }
            Button("Đóng sạch kể cả tab ghim", role: .destructive) {
                tabManager.closeAllTabs(keepPinned: false)
            }
            Button("Huỷ", role: .cancel) {}
        }
    }
}

private struct PastelTabGridCard: View {
    @ObservedObject var tab: WebViewInstance
    let isActive: Bool
    let onOpen: () -> Void
    let onClose: () -> Void
    let onPin: () -> Void
    let onDuplicate: () -> Void
    let onSettings: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var headerColor: Color {
        TabPastelPalette.headerColor(
            hex: tab.config.headerColorHex,
            isPrivate: tab.config.isolationMode == .privateBrowsing,
            colorScheme: colorScheme
        )
    }

    private var activeBorderColor: Color {
        if !isActive {
            return colorScheme == .dark ? Color.white.opacity(0.22) : Color.white.opacity(0.84)
        }
        return colorScheme == .dark ? Color.white : Color(hex: "#17181C")!
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header màu pastel + nút đóng 44×44 chuẩn mockup
            HStack(spacing: 5) {
                if tab.config.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                }

                Image(systemName: tab.config.isolationMode.systemImage)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.primary.opacity(0.75))

                Text(tab.displayTitle)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(1)

                Spacer(minLength: 2)

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(width: 40, height: 42)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đóng tab")
            }
            .padding(.leading, 12)
            .padding(.trailing, 2)
            .frame(height: 42)
            .background(headerColor)

            // Khung preview 120pt (ảnh chụp thật của WebView hoặc nút Mở tab này)
            Button(action: onOpen) {
                ZStack(alignment: .bottomLeading) {
                    if let snapshot = tab.thumbnail, !tab.config.isStartPage {
                        Image(uiImage: snapshot)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(maxWidth: .infinity, minHeight: 120, maxHeight: 120)
                            .clipped()
                    } else {
                        VStack(spacing: 6) {
                            Spacer()
                            Text(tab.config.isStartPage ? "Mở tab này" : tab.displayHost)
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 10)
                            Spacer()
                        }
                        .frame(maxWidth: .infinity, minHeight: 120, maxHeight: 120)
                    }

                    // Huy hiệu tự động reload / tắt tiếng / Desktop nếu bật
                    HStack(spacing: 4) {
                        if tab.config.autoRefreshInterval > 0 {
                            Badge(text: "\(tab.secondsUntilRefresh)s", systemImage: "timer", color: .green)
                        }
                        if tab.config.userAgentPreset != .mobileSafari {
                            Badge(text: tab.config.userAgentPreset.shortBadge, systemImage: tab.config.userAgentPreset.systemImage, color: .teal)
                        }
                        if tab.config.isMuted {
                            Badge(text: "", systemImage: "speaker.slash.fill", color: .orange)
                        }
                    }
                    .padding(6)
                }
            }
            .buttonStyle(.plain)
        }
        .liquidGlass(
            cornerRadius: 16,
            borderColor: activeBorderColor,
            borderWidth: isActive ? 2 : 1,
            shadowRadius: 10
        )
        .contextMenu {
            Button(action: onPin) {
                Label(tab.config.isPinned ? "Bỏ ghim tab" : "Ghim tab", systemImage: tab.config.isPinned ? "pin.slash" : "pin")
            }
            Button(action: onSettings) {
                Label("Cài đặt trang web & Tab", systemImage: "slider.horizontal.3")
            }
            Button(action: onDuplicate) {
                Label("Nhân bản (Tách Cookie mới)", systemImage: "plus.square.on.square")
            }
            Button { tab.reload() } label: {
                Label("Tải lại", systemImage: "arrow.clockwise")
            }
            Divider()
            Button(role: .destructive, action: onClose) {
                Label("Đóng tab", systemImage: "xmark.circle")
            }
        }
    }
}

private struct PastelTabListCard: View {
    @ObservedObject var tab: WebViewInstance
    let isActive: Bool
    let onOpen: () -> Void
    let onClose: () -> Void
    let onSettings: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(
                    TabPastelPalette.headerColor(
                        hex: tab.config.headerColorHex,
                        isPrivate: tab.config.isolationMode == .privateBrowsing,
                        colorScheme: colorScheme
                    )
                )
                .frame(width: 14, height: 14)

            VStack(alignment: .leading, spacing: 2) {
                Text(tab.displayTitle)
                    .font(.system(size: 14, weight: isActive ? .bold : .medium, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                Text(tab.displayHost)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button(action: onSettings) {
                Image(systemName: "slider.horizontal.3")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.primary)
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .liquidGlass(
            cornerRadius: 16,
            borderColor: isActive ? (colorScheme == .dark ? .white : Color(hex: "#17181C")) : nil,
            borderWidth: isActive ? 2 : 1,
            shadowRadius: 6
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
    }
}
