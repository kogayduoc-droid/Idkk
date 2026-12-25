import PhotosUI
import SwiftUI

enum GlassDrawerPage: String, Equatable {
    case menu
    case settings
    case bookmarks
    case history
    case downloads

    var title: String {
        switch self {
        case .menu: return "Menu nhanh"
        case .settings: return "Cài đặt"
        case .bookmarks: return "Dấu trang"
        case .history: return "Lịch sử duyệt web"
        case .downloads: return "Tệp tải xuống"
        }
    }
}

/// Ngăn kéo kính lỏng chuẩn GlassWeb iOS 26:
/// - Chọn Ảnh tĩnh, Ảnh động GIF hoặc Video lặp làm hình nền từ Thư viện Ảnh
/// - Quản lý Tệp tải xuống thực tế (lưu trong Documents/Downloads + mở/lưu vào Tệp)
/// - Kiểm tra cập nhật trực tiếp từ GitHub Releases
/// - Các câu thông báo trống hiển thị gọn trực tiếp không đóng hộp bo góc thừa.
struct GlassQuickDrawer: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var wallpaperStore: CustomWallpaperStore
    @ObservedObject var downloadManager: DownloadManager
    @StateObject private var updater = GitHubUpdateChecker.shared
    @Binding var currentPage: GlassDrawerPage?
    var keyboardBottomOffset: CGFloat = 0

    let onOpenBatchSheet: () -> Void
    let onOpenWebsiteSettings: () -> Void
    let onOpenReaderMode: () -> Void
    let onOpenFindOnPage: () -> Void
    let onExportPDF: () -> Void
    let onShareCurrentURL: () -> Void
    let onShareFileURL: (URL) -> Void
    let onHideDock: () -> Void
    let onOpenFullSettings: () -> Void
    let onShowToast: (String) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL
    @State private var newBookmarkURL: String = ""
    @State private var selectedPhotoItem: PhotosPickerItem?

    private var accentColor: Color {
        GlassTheme.accent(for: colorScheme)
    }

    var body: some View {
        if let page = currentPage {
            ZStack(alignment: .bottom) {
                Color(hex: "#0F172A")!.opacity(0.36)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                            currentPage = nil
                        }
                    }

                VStack(spacing: 0) {
                    // Header ngăn kéo (hitbox 44×44)
                    HStack(spacing: 4) {
                        if page != .menu {
                            Button {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                    currentPage = .menu
                                }
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(.primary)
                                    .frame(width: 40, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }

                        Text(page.title)
                            .font(.system(size: 16.5, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)
                            .padding(.leading, page == .menu ? 6 : 0)

                        Spacer()

                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                                currentPage = nil
                            }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.secondary)
                                .frame(width: 42, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 52)
                    .overlay(Divider(), alignment: .bottom)

                    ScrollView(showsIndicators: false) {
                        Group {
                            switch page {
                            case .menu:
                                menuContent
                            case .settings:
                                settingsContent
                            case .bookmarks:
                                bookmarksContent
                            case .history:
                                historyContent
                            case .downloads:
                                downloadsContent
                            }
                        }
                        .padding(16)
                        .id(page)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                    }
                    .frame(maxHeight: 540)
                }
                .liquidGlass(tier: .strong, cornerRadius: 28, shadowRadius: 24)
                .padding(.horizontal, 10)
                .padding(.bottom, 10 + keyboardBottomOffset)
                .frame(maxWidth: 460)
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            .onChange(of: selectedPhotoItem) { newItem in
                guard let newItem else { return }
                Task {
                    if let movie = try? await newItem.loadTransferable(type: PickedVideoMovie.self) {
                        wallpaperStore.saveVideo(from: movie.url)
                        tabManager.preferences.useCustomPhotoWallpaper = true
                        onShowToast("Đã đổi hình nền Video")
                    } else if let data = try? await newItem.loadTransferable(type: Data.self) {
                        wallpaperStore.saveImageOrGIF(data: data)
                        tabManager.preferences.useCustomPhotoWallpaper = true
                        onShowToast(wallpaperStore.mediaType == .gif ? "Đã đổi hình nền GIF" : "Đã đổi ảnh nền")
                    }
                    selectedPhotoItem = nil
                }
            }
        }
    }

    // MARK: - Menu nhanh

    private var menuContent: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                DrawerTileButton(
                    icon: "eye.slash.fill",
                    iconColor: GlassTheme.privateAccent,
                    title: "Tab ẩn danh mới"
                ) {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                        tabManager.createTab(isolationMode: .privateBrowsing, select: true)
                        currentPage = nil
                    }
                    onShowToast("Đã mở tab Ẩn danh")
                }

                DrawerTileButton(
                    icon: "rectangle.split.2x1",
                    iconColor: accentColor,
                    title: tabManager.layoutMode == .splitVertical ? "Thoát chia đôi" : "Chia màn hình"
                ) {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                        currentPage = nil
                        tabManager.toggleSplitView()
                    }
                    onShowToast(tabManager.layoutMode == .splitVertical ? "Đã chia đôi màn hình" : "Đã thoát chia màn hình")
                }

                DrawerTileButton(
                    icon: "macwindow.on.rectangle",
                    iconColor: .teal,
                    title: "Mở dạng Pop-up"
                ) {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                        currentPage = nil
                        if let cur = tabManager.activeTab {
                            tabManager.openAsPopup(tabID: cur.id)
                        } else {
                            tabManager.toggleFloatingTab()
                        }
                    }
                    onShowToast("Đã mở cửa sổ nổi Pop-up")
                }

                DrawerTileButton(
                    icon: colorScheme == .dark ? "sun.max.fill" : "moon.fill",
                    iconColor: colorScheme == .dark ? .orange : .indigo,
                    title: colorScheme == .dark ? "Chuyển Sáng" : "Chuyển Tối"
                ) {
                    toggleTheme()
                }
            }

            // Hàng công cụ nâng cao (hitbox 40pt cao)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    DrawerActionPill(icon: "square.stack.3d.up", title: "Hàng loạt") {
                        currentPage = nil
                        onOpenBatchSheet()
                    }
                    DrawerActionPill(icon: "square.grid.2x2", title: tabManager.layoutMode == .grid2x2 ? "1 Tab" : "Lưới 4") {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                            currentPage = nil
                            tabManager.layoutMode = (tabManager.layoutMode == .grid2x2) ? .single : .grid2x2
                        }
                    }
                    DrawerActionPill(icon: "doc.plaintext", title: "Chế độ Đọc") {
                        currentPage = nil
                        onOpenReaderMode()
                    }
                    DrawerActionPill(icon: "magnifyingglass", title: "Tìm trang") {
                        currentPage = nil
                        onOpenFindOnPage()
                    }
                    DrawerActionPill(icon: "slider.horizontal.3", title: "Trang web") {
                        currentPage = nil
                        onOpenWebsiteSettings()
                    }
                    DrawerActionPill(icon: "square.and.arrow.up", title: "Chia sẻ") {
                        currentPage = nil
                        onShareCurrentURL()
                    }
                    DrawerActionPill(icon: "doc.richtext", title: "PDF") {
                        currentPage = nil
                        onExportPDF()
                    }
                    DrawerActionPill(icon: "chevron.down.circle", title: "Ẩn thanh") {
                        currentPage = nil
                        onHideDock()
                    }
                    DrawerActionPill(icon: "arrow.up.left.and.arrow.down.right", title: "Tràn viền") {
                        currentPage = nil
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            tabManager.isFocusMode = true
                        }
                    }
                }
            }

            VStack(spacing: 0) {
                DrawerListRow(
                    title: "Tệp tải xuống",
                    trailing: downloadManager.activeDownloadCount > 0
                        ? "Đang tải (\(downloadManager.activeDownloadCount))"
                        : "\(downloadManager.items.count)"
                ) {
                    downloadManager.reloadExistingFilesFromDisk()
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) { currentPage = .downloads }
                }
                Divider().padding(.leading, 16)
                DrawerListRow(title: "Dấu trang", trailing: "\(tabManager.bookmarks.count)") {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) { currentPage = .bookmarks }
                }
                Divider().padding(.leading, 16)
                DrawerListRow(title: "Lịch sử duyệt web", trailing: "\(tabManager.history.count)") {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) { currentPage = .history }
                }
                Divider().padding(.leading, 16)
                DrawerListRow(title: "Giao diện, hình nền & màn hình chính", trailing: "›") {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) { currentPage = .settings }
                }
                Divider().padding(.leading, 16)
                DrawerListRow(title: "Cài đặt nâng cao", trailing: "›") {
                    currentPage = nil
                    onOpenFullSettings()
                }
            }
            .liquidGlass(tier: .surface, cornerRadius: 20, shadowRadius: 6)
        }
    }

    // MARK: - Cài đặt giao diện, Hình nền Ảnh/GIF/Video & Tuỳ chọn Màn hình chính

    private var settingsContent: some View {
        let hasCustomMedia = (wallpaperStore.hasCustomMedia && tabManager.preferences.useCustomPhotoWallpaper)
        let mediaButtonTitle: String = {
            if !hasCustomMedia { return "Chọn Ảnh / GIF / Video nền" }
            switch wallpaperStore.mediaType {
            case .video: return "Đổi nền (Đang dùng Video)"
            case .gif: return "Đổi nền (Đang dùng GIF)"
            case .image: return "Đổi nền (Đang dùng Ảnh)"
            case .none: return "Chọn Ảnh / GIF / Video nền"
            }
        }()

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                themeTogglePill(title: "Sáng", icon: "sun.max.fill", target: .light)
                themeTogglePill(title: "Tối", icon: "moon.fill", target: .dark)
            }

            // Hình nền: Ảnh / GIF / Video từ Thư viện + 5 nền kính lỏng
            HStack {
                Text("Hình nền (Ảnh / GIF / Video)")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(.secondary)
                Spacer()
                if hasCustomMedia {
                    Button("Dùng nền mặc định") {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            tabManager.preferences.useCustomPhotoWallpaper = false
                            wallpaperStore.clear()
                        }
                        onShowToast("Đã quay về nền kính lỏng")
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(GlassTheme.trafficRed)
                }
            }
            .padding(.horizontal, 4)

            PhotosPicker(selection: $selectedPhotoItem, matching: .any(of: [.images, .videos])) {
                HStack(spacing: 8) {
                    Image(systemName: "photo.stack.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(GlassTheme.neonGradient)
                    Text(mediaButtonTitle)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, minHeight: 46)
                .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .liquidGlass(tier: .surface, cornerRadius: 16, shadowRadius: 4)
            }
            .buttonStyle(.plain)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(GlassWallpaper.allCases) { wp in
                    let isSelected = !tabManager.preferences.useCustomPhotoWallpaper && tabManager.preferences.wallpaper == wp
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            tabManager.preferences.useCustomPhotoWallpaper = false
                            tabManager.preferences.wallpaper = wp
                            tabManager.preferences.appearance = wp.prefersDarkTheme ? .dark : .light
                        }
                        tabManager.triggerSelectionHaptic()
                    } label: {
                        ZStack(alignment: .bottomLeading) {
                            GlassWallpaperView(wallpaper: wp, isPrivateMode: false, includeOverlay: false)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(wp.displayName)
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundColor(wp.prefersDarkTheme ? .white : Color(hex: "#0F172A")!)
                                Text(wp.tagLabel)
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundColor(wp.prefersDarkTheme ? .white.opacity(0.78) : Color(hex: "#334155")!)
                            }
                            .padding(10)
                        }
                        .frame(height: 68)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(
                                    GlassTheme.purpleBorder(for: colorScheme, active: isSelected),
                                    lineWidth: isSelected ? 2.5 : 1
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Tuỳ chọn Màn hình chính
            Text("Tuỳ chọn màn hình chính")
                .font(.system(size: 12.5, weight: .bold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                Toggle("Hiện đồng hồ & ngày", isOn: $tabManager.preferences.startShowClock)
                    .font(.system(size: 13.5, weight: .medium))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 46)
                Divider().padding(.leading, 14)
                Toggle("Hiện nút tác vụ nhanh", isOn: $tabManager.preferences.startShowQuickActions)
                    .font(.system(size: 13.5, weight: .medium))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 46)
                Divider().padding(.leading, 14)
                Toggle("Hiện mục Yêu thích", isOn: $tabManager.preferences.startShowFavorites)
                    .font(.system(size: 13.5, weight: .medium))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 46)
                Divider().padding(.leading, 14)
                Toggle("Hiện mục Gần đây", isOn: $tabManager.preferences.startShowRecentHistory)
                    .font(.system(size: 13.5, weight: .medium))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 46)
            }
            .liquidGlass(tier: .surface, cornerRadius: 18, shadowRadius: 4)

            // Kiểm tra cập nhật GitHub nhanh
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    Task { await updater.checkForUpdates() }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(GlassTheme.neonGradient)
                        Text("Kiểm tra cập nhật GitHub (v\(updater.currentVersion))")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundColor(.primary)
                        Spacer()
                        if case .checking = updater.state {
                            ProgressView()
                                .scaleEffect(0.85)
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 46)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(updater.state == .checking)

                switch updater.state {
                case .idle, .checking:
                    EmptyView()
                case .upToDate(let latestTag):
                    Text("Bạn đang dùng bản mới nhất (\(latestTag)).")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.green)
                        .padding(.horizontal, 14)
                        .padding(.bottom, 10)
                case .updateAvailable(let info):
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Có bản mới \(info.tagName) trên GitHub!")
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundColor(GlassTheme.neonPurple)
                        HStack(spacing: 8) {
                            if let ipaURL = info.ipaDownloadURL {
                                Button("Tải .ipa") {
                                    downloadManager.startDirectDownload(from: ipaURL)
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                                        currentPage = .downloads
                                    }
                                }
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 14)
                                .frame(height: 34)
                                .background(accentColor)
                                .clipShape(Capsule())
                            }
                            Button("Xem Release") { openURL(info.releasePageURL) }
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(.primary)
                                .padding(.horizontal, 14)
                                .frame(height: 34)
                                .background(Color.primary.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
                case .failed(let msg):
                    Text(msg)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 14)
                        .padding(.bottom, 10)
                }
            }
            .liquidGlass(tier: .surface, cornerRadius: 18, shadowRadius: 4)

            Button {
                tabManager.clearHistory()
                tabManager.closeAllTabs(keepPinned: false)
                currentPage = nil
                onShowToast("Đã xóa dữ liệu")
            } label: {
                Text("Xóa lịch sử & làm mới tab")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: "#E11D48")!)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Color(hex: "#F43F5E")!.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Dấu trang

    private var bookmarksContent: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                TextField("Nhập URL thêm dấu trang...", text: $newBookmarkURL)
                    .font(.system(size: 13.5))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .keyboardType(.URL)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .background(Color.primary.opacity(colorScheme == .dark ? 0.12 : 0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                Button("Lưu") {
                    let trimmed = newBookmarkURL.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    tabManager.addBookmark(title: "", urlString: trimmed)
                    newBookmarkURL = ""
                    onShowToast("Đã lưu dấu trang")
                }
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 18)
                .frame(height: 44)
                .background(accentColor)
                .clipShape(Capsule())
            }

            if tabManager.bookmarks.isEmpty {
                Text("Chưa có dấu trang nào.")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 18)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(tabManager.bookmarks.enumerated()), id: \.element.id) { idx, bm in
                        HStack(spacing: 8) {
                            Button {
                                tabManager.activeTab?.load(input: bm.urlString)
                                currentPage = nil
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(bm.title)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                    Text(bm.host)
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                withAnimation {
                                    tabManager.deleteBookmark(bm.id)
                                }
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(Color(hex: "#E11D48")!)
                                    .frame(width: 40, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.leading, 14)
                        .padding(.trailing, 4)

                        if idx < tabManager.bookmarks.count - 1 {
                            Divider().padding(.leading, 14)
                        }
                    }
                }
                .liquidGlass(tier: .surface, cornerRadius: 20, shadowRadius: 6)
            }
        }
    }

    // MARK: - Lịch sử duyệt web

    private var historyContent: some View {
        VStack(spacing: 12) {
            if tabManager.history.isEmpty {
                Text("Lịch sử trống.")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                Button {
                    tabManager.clearHistory()
                    onShowToast("Đã xóa toàn bộ lịch sử")
                } label: {
                    Text("Xóa toàn bộ lịch sử")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color(hex: "#E11D48")!)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Color(hex: "#F43F5E")!.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)

                VStack(spacing: 0) {
                    let entries = Array(tabManager.history.prefix(40))
                    ForEach(Array(entries.enumerated()), id: \.element.id) { idx, h in
                        Button {
                            tabManager.activeTab?.load(input: h.urlString)
                            currentPage = nil
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(h.title.isEmpty ? h.host : h.title)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)
                                    Text(h.host)
                                        .font(.system(size: 12))
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 14)
                            .frame(minHeight: 52)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if idx < entries.count - 1 {
                            Divider().padding(.leading, 14)
                        }
                    }
                }
                .liquidGlass(tier: .surface, cornerRadius: 20, shadowRadius: 6)
            }
        }
    }

    // MARK: - Tệp tải xuống

    private var downloadsContent: some View {
        VStack(spacing: 12) {
            if downloadManager.items.isEmpty {
                Text("Chưa có tệp tải xuống nào.")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                Button {
                    downloadManager.clearAllDownloads()
                    onShowToast("Đã xóa toàn bộ tệp tải xuống")
                } label: {
                    Text("Xóa toàn bộ tệp tải xuống")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color(hex: "#E11D48")!)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Color(hex: "#F43F5E")!.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)

                VStack(spacing: 0) {
                    ForEach(Array(downloadManager.items.enumerated()), id: \.element.id) { idx, item in
                        HStack(spacing: 10) {
                            Button {
                                if let url = item.localURL, item.state == .completed {
                                    currentPage = nil
                                    onShareFileURL(url)
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.filename)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.primary)
                                        .lineLimit(1)

                                    switch item.state {
                                    case .downloading:
                                        ProgressView(value: max(0.04, item.progress))
                                            .tint(accentColor)
                                        Text(item.formattedSize)
                                            .font(.system(size: 11.5))
                                            .foregroundColor(.secondary)
                                    case .completed:
                                        Text("\(item.formattedSize) · Chạm để mở / lưu vào Tệp")
                                            .font(.system(size: 11.5))
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    case .failed(let msg):
                                        Text("Lỗi: \(msg)")
                                            .font(.system(size: 11.5))
                                            .foregroundColor(GlassTheme.trafficRed)
                                            .lineLimit(2)
                                    }
                                }
                                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            if let url = item.localURL, item.state == .completed {
                                Button {
                                    currentPage = nil
                                    onShareFileURL(url)
                                } label: {
                                    Image(systemName: "square.and.arrow.up")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(accentColor)
                                        .frame(width: 36, height: 44)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }

                            Button {
                                withAnimation {
                                    downloadManager.deleteItem(item.id)
                                }
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(Color(hex: "#E11D48")!)
                                    .frame(width: 36, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.leading, 14)
                        .padding(.trailing, 4)
                        .padding(.vertical, 4)

                        if idx < downloadManager.items.count - 1 {
                            Divider().padding(.leading, 14)
                        }
                    }
                }
                .liquidGlass(tier: .surface, cornerRadius: 20, shadowRadius: 6)
            }
        }
    }

    // MARK: - Helpers

    private func themeTogglePill(title: String, icon: String, target: AppAppearance) -> some View {
        let isSelected = (target == .dark && colorScheme == .dark) || (target == .light && colorScheme == .light)
        return Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                tabManager.preferences.appearance = target
                if target == .dark && !tabManager.preferences.wallpaper.prefersDarkTheme {
                    tabManager.preferences.wallpaper = .darkAurora
                } else if target == .light && tabManager.preferences.wallpaper.prefersDarkTheme {
                    tabManager.preferences.wallpaper = .lightSilk
                }
            }
            tabManager.triggerSelectionHaptic()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
            }
            .foregroundColor(isSelected ? .white : .primary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(isSelected ? accentColor : Color.clear)
            .clipShape(Capsule())
            .overlay {
                if !isSelected {
                    Capsule().stroke(GlassTheme.purpleBorder(for: colorScheme, active: false), lineWidth: 1)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func toggleTheme() {
        withAnimation(.easeInOut(duration: 0.25)) {
            let next: AppAppearance = (colorScheme == .dark) ? .light : .dark
            tabManager.preferences.appearance = next
            if next == .dark && !tabManager.preferences.wallpaper.prefersDarkTheme {
                tabManager.preferences.wallpaper = .darkAurora
            } else if next == .light && tabManager.preferences.wallpaper.prefersDarkTheme {
                tabManager.preferences.wallpaper = .lightSilk
            }
        }
        tabManager.triggerLightHaptic()
    }
}

private struct DrawerTileButton: View {
    let icon: String
    let iconColor: Color
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(iconColor)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 74, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .liquidGlass(tier: .surface, cornerRadius: 18, shadowRadius: 6)
        }
        .buttonStyle(.plain)
    }
}

private struct DrawerActionPill: View {
    let icon: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
            }
            .foregroundColor(.primary)
            .padding(.horizontal, 14)
            .frame(height: 40)
            .contentShape(Capsule())
            .liquidGlass(tier: .surface, cornerRadius: 20, shadowRadius: 4)
        }
        .buttonStyle(.plain)
    }
}

private struct DrawerListRow: View {
    let title: String
    let trailing: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundColor(.primary)
                Spacer()
                Text(trailing)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
