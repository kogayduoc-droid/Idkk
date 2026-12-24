import SwiftUI

/// Trang bắt đầu chuẩn Orion iOS: sạch, tối giản, có Dấu trang, tìm kiếm nhanh & khởi chạy Đa tab.
struct StartPageView: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    let onOpenBatchSheet: () -> Void
    let onOpenLibrary: () -> Void

    @State private var searchInput = ""
    @State private var showAddBookmark = false
    @State private var newBookmarkTitle = ""
    @State private var newBookmarkURL = ""

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 14), count: 4)

    private var isPrivate: Bool {
        tab.config.isolationMode == .privateBrowsing
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header gọn gàng kiểu Orion
                VStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: isPrivate
                                        ? [Color.purple.opacity(0.9), Color.indigo]
                                        : [Color.accentColor, Color.indigo],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 58, height: 58)
                            .shadow(color: (isPrivate ? Color.purple : Color.accentColor).opacity(0.35), radius: 10, y: 4)

                        Image(systemName: isPrivate ? "eye.slash.fill" : "square.stack.3d.up.fill")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(.white)
                    }

                    Text(isPrivate ? "Duyệt Ẩn danh" : "MultiTab")
                        .font(.title2.weight(.bold))

                    HStack(spacing: 6) {
                        Image(systemName: tab.config.isolationMode.systemImage)
                        Text(tab.config.isolationMode.displayName)
                    }
                    .font(.caption.weight(.medium))
                    .foregroundColor(badgeColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(badgeColor.opacity(0.12))
                    .clipShape(Capsule())
                }
                .padding(.top, 20)

                // Ô tìm kiếm nhanh ở giữa
                HStack(spacing: 10) {
                    Image(systemName: tabManager.preferences.searchEngine.systemImage)
                        .foregroundColor(.secondary)
                    TextField("Tìm trên \(tabManager.preferences.searchEngine.displayName) hoặc nhập URL...", text: $searchInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .keyboardType(.webSearch)
                        .submitLabel(.go)
                        .onSubmit {
                            let target = searchInput.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !target.isEmpty else { return }
                            searchInput = ""
                            tab.load(input: target)
                        }
                    if !searchInput.isEmpty {
                        Button {
                            searchInput = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color(.separator).opacity(0.5), lineWidth: 0.8)
                )
                .padding(.horizontal, 18)

                // Lưới dấu trang (Favorites)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Dấu trang")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.secondary)
                        Spacer()
                        Button {
                            showAddBookmark = true
                        } label: {
                            Label("Thêm", systemImage: "plus")
                                .font(.caption.weight(.semibold))
                        }
                    }
                    .padding(.horizontal, 20)

                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(tabManager.bookmarks) { item in
                            Button {
                                tab.load(input: item.urlString)
                            } label: {
                                VStack(spacing: 6) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                                            .fill(item.tintColor.gradient)
                                            .frame(width: 54, height: 54)
                                            .shadow(color: item.tintColor.opacity(0.22), radius: 5, y: 2)
                                        Text(item.monogram)
                                            .font(.title3.weight(.bold))
                                            .foregroundColor(.white)
                                    }
                                    Text(item.title)
                                        .font(.caption2.weight(.medium))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                }
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button {
                                    tabManager.createTab(urlString: item.urlString, isolationMode: .isolated, select: true)
                                } label: {
                                    Label("Mở ở tab tách Cookie mới", systemImage: "person.crop.rectangle.stack")
                                }
                                Button {
                                    tabManager.createTab(urlString: item.urlString, isolationMode: .privateBrowsing, select: true)
                                } label: {
                                    Label("Mở ở tab Ẩn danh", systemImage: "eye.slash")
                                }
                                Divider()
                                Button(role: .destructive) {
                                    tabManager.deleteBookmark(item.id)
                                } label: {
                                    Label("Xoá dấu trang", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                }

                // Tiện ích Đa Tab nhanh
                VStack(alignment: .leading, spacing: 10) {
                    Text("Tác vụ Đa Tab nhanh")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 20)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        QuickActionCard(
                            title: "Mở hàng loạt",
                            subtitle: "Mở 2–12 tab tách Cookie",
                            icon: "square.stack.3d.up.fill",
                            color: .purple,
                            action: onOpenBatchSheet
                        )
                        QuickActionCard(
                            title: "Chia lưới 2×2",
                            subtitle: "Xem 4 tab song song",
                            icon: "square.grid.2x2.fill",
                            color: .blue
                        ) {
                            tabManager.layoutMode = .grid2x2
                        }
                        QuickActionCard(
                            title: "Tab Ẩn danh",
                            subtitle: "Không lưu lịch sử & Cookie",
                            icon: "eye.slash.fill",
                            color: .indigo
                        ) {
                            tabManager.createTab(isolationMode: .privateBrowsing, select: true)
                        }
                        QuickActionCard(
                            title: "Thư viện & Lịch sử",
                            subtitle: "\(tabManager.history.count) trang đã xem",
                            icon: "clock.arrow.circlepath",
                            color: .teal,
                            action: onOpenLibrary
                        )
                    }
                    .padding(.horizontal, 18)
                }

                // Gợi ý lịch sử gần đây (ẩn khi đang ở tab Ẩn danh)
                if !isPrivate && !tabManager.history.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Truy cập gần đây")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 20)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(tabManager.history.prefix(8)) { entry in
                                    Button {
                                        tab.load(input: entry.urlString)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "clock")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                            Text(entry.title.isEmpty ? entry.host : entry.title)
                                                .font(.caption.weight(.medium))
                                                .lineLimit(1)
                                                .frame(maxWidth: 140)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(Color(.secondarySystemBackground))
                                        .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 18)
                        }
                    }
                }

                Spacer(minLength: 24)
            }
        }
        .background(isPrivate ? Color(.systemIndigo).opacity(0.08) : Color(.systemGroupedBackground))
        .alert("Thêm dấu trang", isPresented: $showAddBookmark) {
            TextField("Tên hiển thị", text: $newBookmarkTitle)
            TextField("URL (vd: github.com)", text: $newBookmarkURL)
            Button("Huỷ", role: .cancel) {
                newBookmarkTitle = ""
                newBookmarkURL = ""
            }
            Button("Lưu") {
                if !newBookmarkURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    tabManager.addBookmark(title: newBookmarkTitle, urlString: newBookmarkURL)
                }
                newBookmarkTitle = ""
                newBookmarkURL = ""
            }
        }
    }

    private var badgeColor: Color {
        switch tab.config.isolationMode {
        case .isolated: return .purple
        case .shared: return .blue
        case .privateBrowsing: return .indigo
        }
    }
}

private struct QuickActionCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(color)
                    .frame(width: 34, height: 34)
                    .background(color.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .shadow(color: Color.black.opacity(0.04), radius: 3, y: 1)
        }
        .buttonStyle(.plain)
    }
}
