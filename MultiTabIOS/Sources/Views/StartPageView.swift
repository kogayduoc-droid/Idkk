import SwiftUI

/// Trang bắt đầu tối giản chuẩn GlassWeb iOS 26:
/// Đã bỏ thanh tìm kiếm thừa ở giữa màn hình và cho phép bật/tắt từng khối (Đồng hồ, Tác vụ nhanh, Yêu thích, Gần đây).
struct StartPageView: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    var isPopup: Bool = false
    let onOpenBatchSheet: () -> Void
    let onOpenBookmarks: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private let favColumns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    private var isPrivate: Bool {
        tab.config.isolationMode == .privateBrowsing
    }

    private var prefs: BrowserPreferences {
        tabManager.preferences
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 28) {
                // Khối Đồng hồ & Ngày (có thể bật/tắt trong Tuỳ chỉnh Màn hình chính)
                if prefs.startShowClock {
                    TimelineView(.periodic(from: .now, by: 1.0)) { context in
                        VStack(spacing: 6) {
                            Text(dateCaption(for: context.date))
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)

                            Text(clockString(for: context.date))
                                .font(.system(size: isPopup ? 44 : 66, weight: .heavy, design: .rounded))
                                .monospacedDigit()
                                .tracking(-2)
                                .foregroundColor(.primary)
                        }
                    }
                    .padding(.top, isPopup ? 16 : 44)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }

                // Các nút chip tác vụ nhanh (có thể bật/tắt)
                if !isPopup && prefs.startShowQuickActions {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            StartQuickChip(title: "Chia màn hình", icon: "rectangle.split.1x2") {
                                withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                                    tabManager.toggleSplitView()
                                }
                            }
                            StartQuickChip(title: "Cửa sổ Pop-up", icon: "macwindow.on.rectangle") {
                                withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                                    tabManager.toggleFloatingTab()
                                }
                            }
                            StartQuickChip(title: "Mở hàng loạt", icon: "square.stack.3d.up") {
                                onOpenBatchSheet()
                            }
                            StartQuickChip(
                                title: colorScheme == .dark ? "Giao diện Sáng" : "Giao diện Tối",
                                icon: colorScheme == .dark ? "sun.max.fill" : "moon.fill"
                            ) {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    tabManager.preferences.appearance = (colorScheme == .dark) ? .light : .dark
                                    if tabManager.preferences.appearance == .dark && !tabManager.preferences.wallpaper.prefersDarkTheme {
                                        tabManager.preferences.wallpaper = .darkAurora
                                    } else if tabManager.preferences.appearance == .light && tabManager.preferences.wallpaper.prefersDarkTheme {
                                        tabManager.preferences.wallpaper = .lightSilk
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                    .padding(.top, prefs.startShowClock ? 0 : 28)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                // Lưới Yêu thích (có thể bật/tắt)
                if prefs.startShowFavorites {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Yêu thích")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            Spacer()
                            Button(action: onOpenBookmarks) {
                                Text("Xem tất cả")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(GlassTheme.accent(for: colorScheme))
                                    .padding(.horizontal, 10)
                                    .frame(minHeight: 36)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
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
                                                .frame(width: 58, height: 58)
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
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 4)
                                    .contentShape(Rectangle())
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
                    .padding(.top, (!prefs.startShowClock && !prefs.startShowQuickActions) ? 32 : 0)
                    .transition(.opacity)
                }

                // Danh sách Gần đây (có thể bật/tắt, tự ẩn khi ở tab Ẩn danh)
                if !isPrivate && prefs.startShowRecentHistory {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Gần đây")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                            .padding(.horizontal, 4)

                        if tabManager.history.isEmpty {
                            Text("Chưa có lịch sử truy cập.")
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 6)
                        } else {
                            VStack(spacing: 0) {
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
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 16)
                                        .frame(minHeight: 54)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)

                                    if idx < recentItems.count - 1 {
                                        Divider().padding(.leading, 16)
                                    }
                                }
                            }
                            .liquidGlass(tier: .surface, cornerRadius: 24, shadowRadius: 8)
                        }
                    }
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, isPopup ? 24 : 152)
            .frame(maxWidth: 860)
            .frame(maxWidth: .infinity)
            .animation(.spring(response: 0.32, dampingFraction: 0.85), value: prefs.startShowClock)
            .animation(.spring(response: 0.32, dampingFraction: 0.85), value: prefs.startShowQuickActions)
            .animation(.spring(response: 0.32, dampingFraction: 0.85), value: prefs.startShowFavorites)
            .animation(.spring(response: 0.32, dampingFraction: 0.85), value: prefs.startShowRecentHistory)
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
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundColor(.primary)
            .padding(.horizontal, 16)
            .frame(minHeight: 42)
            .contentShape(Capsule())
            .liquidGlass(tier: .surface, cornerRadius: 21, shadowRadius: 6)
        }
        .buttonStyle(.plain)
    }
}
