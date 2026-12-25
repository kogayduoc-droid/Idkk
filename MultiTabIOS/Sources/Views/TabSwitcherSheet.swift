import SwiftUI

/// Trình quản lý tab chuẩn Orion iOS: chuyển đổi giữa Lưới ảnh thu nhỏ & Danh sách gọn,
/// lọc theo nhóm phiên (Tất cả / Tách riêng / Chung / Ẩn danh) và mở lại tab vừa đóng.
struct TabSwitcherSheet: View {
    @ObservedObject var tabManager: TabManager
    let onOpenSettings: (WebViewInstance) -> Void
    let onOpenBatchSheet: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var selectedFilter: TabFilter = .all
    @State private var confirmCloseAll = false

    enum TabFilter: String, CaseIterable, Identifiable {
        case all = "Tất cả"
        case isolated = "Tách riêng"
        case shared = "Chung"
        case privateBrowsing = "Ẩn danh"
        var id: String { rawValue }
    }

    private let columns = [GridItem(.adaptive(minimum: 155), spacing: 12)]

    private var filteredTabs: [WebViewInstance] {
        let base: [WebViewInstance]
        switch selectedFilter {
        case .all:
            base = tabManager.tabs
        case .isolated:
            base = tabManager.tabs.filter { $0.config.isolationMode == .isolated }
        case .shared:
            base = tabManager.tabs.filter { $0.config.isolationMode == .shared }
        case .privateBrowsing:
            base = tabManager.tabs.filter { $0.config.isolationMode == .privateBrowsing }
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return base }
        return base.filter { tab in
            tab.displayTitle.lowercased().contains(query)
                || (tab.currentURL?.absoluteString.lowercased().contains(query) ?? false)
                || tab.config.label.lowercased().contains(query)
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Bộ lọc nhóm phiên (Tất cả / Tách riêng / Chung / Ẩn danh)
                Picker("Nhóm tab", selection: $selectedFilter) {
                    ForEach(TabFilter.allCases) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.systemGroupedBackground))

                if filteredTabs.isEmpty {
                    VStack(spacing: 12) {
                        Spacer()
                        Image(systemName: "rectangle.stack.badge.minus")
                            .font(.system(size: 38))
                            .foregroundColor(.secondary)
                        Text("Không có tab nào trong mục này")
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
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                    .background(Color(.systemGroupedBackground))
                } else if tabManager.preferences.tabSwitcherStyle == .thumbnails {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(filteredTabs) { tab in
                                TabThumbnailCard(
                                    tab: tab,
                                    index: (tabManager.tabs.firstIndex(where: { $0.id == tab.id }) ?? 0) + 1,
                                    isActive: tab.id == tabManager.activeTabID,
                                    onSelect: {
                                        tabManager.focusTabInSingleMode(tab.id)
                                        dismiss()
                                    },
                                    onClose: { tabManager.closeTab(tab.id) },
                                    onPinToggle: { tabManager.togglePinTab(tab.id) },
                                    onDuplicate: { tabManager.duplicateTab(tab, newIsolatedSession: true) },
                                    onSettings: { onOpenSettings(tab) }
                                )
                            }
                        }
                        .padding(12)
                    }
                    .background(Color(.systemGroupedBackground))
                } else {
                    List {
                        ForEach(filteredTabs) { tab in
                            TabListRow(
                                tab: tab,
                                isActive: tab.id == tabManager.activeTabID,
                                onSelect: {
                                    tabManager.focusTabInSingleMode(tab.id)
                                    dismiss()
                                },
                                onClose: { tabManager.closeTab(tab.id) },
                                onPinToggle: { tabManager.togglePinTab(tab.id) },
                                onDuplicate: { tabManager.duplicateTab(tab, newIsolatedSession: true) },
                                onSettings: { onOpenSettings(tab) }
                            )
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .searchable(text: $searchText, prompt: "Tìm theo tên hoặc URL")
            .navigationTitle("\(tabManager.tabs.count) tab đang chạy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 12) {
                        Button {
                            tabManager.preferences.tabSwitcherStyle =
                                (tabManager.preferences.tabSwitcherStyle == .thumbnails) ? .list : .thumbnails
                        } label: {
                            Image(systemName: tabManager.preferences.tabSwitcherStyle == .thumbnails ? "list.bullet" : "square.grid.2x2")
                        }
                        .accessibilityLabel("Đổi kiểu hiển thị lưới / danh sách")

                        if !tabManager.recentlyClosedTabs.isEmpty {
                            Button {
                                tabManager.reopenLastClosedTab()
                                dismiss()
                            } label: {
                                Image(systemName: "arrow.uturn.backward.circle")
                            }
                            .accessibilityLabel("Mở lại tab vừa đóng")
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") { dismiss() }
                        .fontWeight(.semibold)
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button("Đóng tất cả", role: .destructive) {
                        confirmCloseAll = true
                    }
                    .foregroundColor(.red)

                    Spacer()

                    Button(action: onOpenBatchSheet) {
                        Label("Mở hàng loạt", systemImage: "square.stack.3d.up")
                    }

                    Spacer()

                    Menu {
                        Button {
                            tabManager.createTab(isolationMode: .isolated, select: true)
                            dismiss()
                        } label: {
                            Label("Tab mới (Tách Cookie)", systemImage: "person.crop.rectangle.stack")
                        }
                        Button {
                            tabManager.createTab(isolationMode: .shared, select: true)
                            dismiss()
                        } label: {
                            Label("Tab mới (Phiên chung)", systemImage: "globe")
                        }
                        Button {
                            tabManager.createTab(isolationMode: .privateBrowsing, select: true)
                            dismiss()
                        } label: {
                            Label("Tab Ẩn danh mới", systemImage: "eye.slash")
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    } primaryAction: {
                        let mode: SessionIsolationMode = (selectedFilter == .privateBrowsing) ? .privateBrowsing : .isolated
                        tabManager.createTab(isolationMode: mode, select: true)
                        dismiss()
                    }
                }
            }
            .confirmationDialog(
                "Đóng toàn bộ tab (giữ lại tab đã ghim)?",
                isPresented: $confirmCloseAll,
                titleVisibility: .visible
            ) {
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
}

private struct TabThumbnailCard: View {
    @ObservedObject var tab: WebViewInstance
    let index: Int
    let isActive: Bool
    let onSelect: () -> Void
    let onClose: () -> Void
    let onPinToggle: () -> Void
    let onDuplicate: () -> Void
    let onSettings: () -> Void

    private var modeColor: Color {
        switch tab.config.isolationMode {
        case .isolated: return .purple
        case .shared: return .blue
        case .privateBrowsing: return .indigo
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header thẻ
            HStack(spacing: 5) {
                if tab.config.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 9))
                        .foregroundColor(.orange)
                }
                Image(systemName: tab.config.isolationMode.systemImage)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(modeColor)

                Text(tab.displayTitle)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)

                Spacer(minLength: 2)

                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background(Color(.secondarySystemBackground))

            // Ảnh thu nhỏ (Live Snapshot) hoặc placeholder Trang bắt đầu
            ZStack(alignment: .bottomLeading) {
                if let snapshot = tab.thumbnail, !tab.config.isStartPage {
                    Image(uiImage: snapshot)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(height: 118)
                        .clipped()
                } else {
                    ZStack {
                        LinearGradient(
                            colors: [modeColor.opacity(0.16), Color(.systemBackground)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        VStack(spacing: 5) {
                            Image(systemName: tab.config.isStartPage ? "sparkles" : tab.config.isolationMode.systemImage)
                                .font(.title2)
                                .foregroundColor(modeColor)
                            Text(tab.displayHost)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                                .padding(.horizontal, 8)
                        }
                    }
                    .frame(height: 118)
                }

                // Các huy hiệu nhanh ở góc dưới ảnh
                HStack(spacing: 4) {
                    Badge(text: "#\(index)", systemImage: "number", color: .accentColor)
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
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isActive ? GlassTheme.neonPurple : GlassTheme.neonPurple.opacity(0.28), lineWidth: isActive ? 2.2 : 1)
        )
        .shadow(color: Color.black.opacity(0.06), radius: 4, y: 2)
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .contextMenu {
            Button(action: onPinToggle) {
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

private struct TabListRow: View {
    @ObservedObject var tab: WebViewInstance
    let isActive: Bool
    let onSelect: () -> Void
    let onClose: () -> Void
    let onPinToggle: () -> Void
    let onDuplicate: () -> Void
    let onSettings: () -> Void

    private var modeColor: Color {
        switch tab.config.isolationMode {
        case .isolated: return .purple
        case .shared: return .blue
        case .privateBrowsing: return .indigo
        }
    }

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 10) {
                Image(systemName: tab.config.isolationMode.systemImage)
                    .foregroundColor(modeColor)
                    .frame(width: 22)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        if tab.config.isPinned {
                            Image(systemName: "pin.fill")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                        Text(tab.displayTitle)
                            .font(.subheadline.weight(isActive ? .bold : .medium))
                            .foregroundColor(isActive ? .accentColor : .primary)
                            .lineLimit(1)
                    }
                    Text(tab.displayHost)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                if tab.config.autoRefreshInterval > 0 {
                    Badge(text: "\(tab.secondsUntilRefresh)s", systemImage: "timer", color: .green)
                }

                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive, action: onClose) {
                Label("Đóng", systemImage: "xmark")
            }
        }
        .swipeActions(edge: .leading) {
            Button(action: onPinToggle) {
                Label(tab.config.isPinned ? "Bỏ ghim" : "Ghim", systemImage: "pin")
            }
            .tint(.orange)
        }
        .contextMenu {
            Button(action: onSettings) { Label("Cài đặt tab", systemImage: "slider.horizontal.3") }
            Button(action: onDuplicate) { Label("Nhân bản (Tách Cookie mới)", systemImage: "plus.square.on.square") }
            Button(role: .destructive, action: onClose) { Label("Đóng tab", systemImage: "xmark.circle") }
        }
    }
}

struct Badge: View {
    let text: String
    let systemImage: String
    let color: Color

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: systemImage)
            if !text.isEmpty {
                Text(text)
            }
        }
        .font(.system(size: 9, weight: .semibold))
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .background(.ultraThinMaterial)
        .overlay(Capsule().fill(color.opacity(0.18)))
        .foregroundColor(color)
        .clipShape(Capsule())
    }
}
