import SwiftUI

/// Trang bắt đầu chuẩn GlassWeb iOS 26: đồng hồ số lớn, ngày tiếng Việt, thanh tìm kiếm kính lỏng,
/// các nút tác vụ nhanh, lưới Yêu thích 58×58 và danh sách Gần đây.
struct StartPageView: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    var isPopup: Bool = false
    let onOpenBatchSheet: () -> Void
    let onOpenBookmarks: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var searchInput = ""

    private let favColumns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    private var isPrivate: Bool {
        tab.config.isolationMode == .privateBrowsing
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 28) {
                // Khối đồng hồ & tìm kiếm căn giữa
                VStack(spacing: 14) {
                    TimelineView(.periodic(from: .now, by: 1.0)) { context in
                        VStack(spacing: 6) {
                            Text(dateCaption(for: context.date))
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)

                            Text(clockString(for: context.date))
                                .font(.system(size: isPopup ? 44 : 62, weight: .heavy, design: .rounded))
                                .monospacedDigit()
                                .tracking(-2)
                                .foregroundColor(.primary)
                        }
                    }

                    // Thanh tìm kiếm kính lỏng bo tròn viên thuốc
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.secondary)

                        TextField("Tìm kiếm hoặc nhập địa chỉ web...", text: $searchInput)
                            .font(.system(size: 15))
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
                    .padding(.horizontal, 18)
                    .frame(maxWidth: 560, minHeight: 52, maxHeight: 52)
                    .liquidGlass(tier: .standard, cornerRadius: 26, shadowRadius: 14)

                    // Các nút chip tác vụ nhanh (ẩn khi ở trong cửa sổ Pop-up)
                    if !isPopup {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                StartQuickChip(title: "Chia màn hình", icon: "rectangle.split.1x2") {
                                    tabManager.toggleSplitView()
                                }
                                StartQuickChip(title: "Cửa sổ Pop-up", icon: "macwindow.on.rectangle") {
                                    tabManager.toggleFloatingTab()
                                }
                                StartQuickChip(title: "Mở hàng loạt", icon: "square.stack.3d.up") {
                                    onOpenBatchSheet()
                                }
                                StartQuickChip(
                                    title: colorScheme == .dark ? "Giao diện Sáng" : "Giao diện Tối",
                                    icon: colorScheme == .dark ? "sun.max.fill" : "moon.fill"
                                ) {
                                    tabManager.preferences.appearance = (colorScheme == .dark) ? .light : .dark
                                    if tabManager.preferences.appearance == .dark && !tabManager.preferences.wallpaper.prefersDarkTheme {
                                        tabManager.preferences.wallpaper = .darkAurora
                                    } else if tabManager.preferences.appearance == .light && tabManager.preferences.wallpaper.prefersDarkTheme {
                                        tabManager.preferences.wallpaper = .lightSilk
                                    }
                                }
                            }
                            .padding(.horizontal, 4)
                        }
                    }
                }
                .padding(.top, isPopup ? 16 : 36)

                // Lưới Yêu thích (Favorites)
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Yêu thích")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                        Spacer()
                        Button("Xem tất cả", action: onOpenBookmarks)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(GlassTheme.accent(for: colorScheme))
                    }
                    .padding(.horizontal, 4)

                    LazyVGrid(columns: favColumns, spacing: 14) {
                        ForEach(tabManager.bookmarks.prefix(8)) { item in
                            Button {
                                tab.load(input: item.urlString)
                            } label: {
                                VStack(spacing: 8) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .fill(item.tintColor.gradient)
                                            .frame(width: 56, height: 56)
                                            .shadow(color: item.tintColor.opacity(0.32), radius: 8, y: 4)
                                        Text(item.monogram)
                                            .font(.system(size: 20, weight: .bold, design: .rounded))
                                            .foregroundColor(.white)
                                    }
                                    Text(item.title)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                }
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button {
                                    tabManager.createTab(urlString: item.urlString, isolationMode: .isolated, select: true)
                                } label: {
                                    Label("Mở tab tách Cookie mới", systemImage: "person.crop.rectangle.stack")
                                }
                                Button {
                                    let created = tabManager.createTab(urlString: item.urlString, isolationMode: .isolated, select: false)
                                    tabManager.openAsPopup(tabID: created.id)
                                } label: {
                                    Label("Mở dạng Pop-up", systemImage: "macwindow.on.rectangle")
                                }
                                Button {
                                    tabManager.createTab(urlString: item.urlString, isolationMode: .privateBrowsing, select: true)
                                } label: {
                                    Label("Mở tab Ẩn danh", systemImage: "eye.slash")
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
                }

                // Danh sách Gần đây (ẩn khi ở tab Ẩn danh)
                if !isPrivate {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Gần đây")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                            .padding(.horizontal, 4)

                        VStack(spacing: 0) {
                            if tabManager.history.isEmpty {
                                Text("Chưa có lịch sử truy cập.")
                                    .font(.system(size: 13))
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(18)
                            } else {
                                let recentItems = Array(tabManager.history.prefix(4))
                                ForEach(Array(recentItems.enumerated()), id: \.element.id) { idx, entry in
                                    Button {
                                        tab.load(input: entry.urlString)
                                    } label: {
                                        HStack(spacing: 12) {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(entry.title.isEmpty ? entry.host : entry.title)
                                                    .font(.system(size: 14, weight: .semibold))
                                                    .foregroundColor(.primary)
                                                    .lineLimit(1)
                                                Text(entry.host)
                                                    .font(.system(size: 12))
                                                    .foregroundColor(.secondary)
                                                    .lineLimit(1)
                                            }
                                            Spacer()
                                            Image(systemName: "arrow.up.right")
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 13)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)

                                    if idx < recentItems.count - 1 {
                                        Divider().padding(.leading, 16)
                                    }
                                }
                            }
                        }
                        .liquidGlass(tier: .surface, cornerRadius: 24, shadowRadius: 8)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, isPopup ? 20 : 126)
            .frame(maxWidth: 860)
            .frame(maxWidth: .infinity)
        }
        .background(Color.clear)
    }

    private func clockString(for date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    private func dateCaption(for date: Date) -> String {
        if isPrivate {
            return "Chế độ ẩn danh · Không lưu lịch sử khi đóng tab"
        }
        let cal = Calendar.current
        let weekday = cal.component(.weekday, from: date)
        let days = ["", "Chủ nhật", "Thứ hai", "Thứ ba", "Thứ tư", "Thứ năm", "Thứ sáu", "Thứ bảy"]
        let dayName = (weekday >= 1 && weekday < days.count) ? days[weekday] : ""
        let day = cal.component(.day, from: date)
        let month = cal.component(.month, from: date)
        return "\(dayName), \(day) tháng \(month)"
    }
}

private struct StartQuickChip: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(.primary)
            .padding(.horizontal, 14)
            .frame(height: 36)
            .liquidGlass(tier: .surface, cornerRadius: 18, shadowRadius: 6)
        }
        .buttonStyle(.plain)
    }
}
