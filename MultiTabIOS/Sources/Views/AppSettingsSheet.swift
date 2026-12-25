import SwiftUI

/// Cài đặt nâng cao của MultiTab (gọn gàng, kèm kiểm tra cập nhật GitHub).
struct AppSettingsSheet: View {
    @ObservedObject var tabManager: TabManager
    @StateObject private var updater = GitHubUpdateChecker.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var confirmClearAll = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Giao diện & Bố cục") {
                    Picker("Giao diện ứng dụng", selection: $tabManager.preferences.appearance) {
                        ForEach(AppAppearance.allCases) { appearance in
                            Text(appearance.displayName).tag(appearance)
                        }
                    }
                    .onChange(of: tabManager.preferences.appearance) { newAppearance in
                        if !tabManager.preferences.useCustomPhotoWallpaper {
                            if newAppearance == .light && tabManager.preferences.wallpaper.prefersDarkTheme {
                                tabManager.preferences.wallpaper = .lightSilk
                            } else if newAppearance == .dark && !tabManager.preferences.wallpaper.prefersDarkTheme {
                                tabManager.preferences.wallpaper = .neonSunset
                            }
                        }
                    }

                    Picker("Hình nền kính lỏng", selection: $tabManager.preferences.wallpaper) {
                        ForEach(GlassWallpaper.allCases) { wp in
                            Text(wp.displayName).tag(wp)
                        }
                    }

                    Picker("Hướng chia màn hình", selection: $tabManager.preferences.splitOrientation) {
                        ForEach(SplitOrientation.allCases) { ori in
                            Text(ori.displayName).tag(ori)
                        }
                    }

                    Toggle("Hiển thị thanh tab ngang phía trên", isOn: $tabManager.preferences.showTopTabStrip)

                    Toggle("Phản hồi rung khi vuốt chuyển tab", isOn: $tabManager.preferences.hapticFeedbackEnabled)
                }

                Section("Màn hình chính") {
                    Toggle("Hiện đồng hồ & ngày", isOn: $tabManager.preferences.startShowClock)
                    Toggle("Hiện nút tác vụ nhanh", isOn: $tabManager.preferences.startShowQuickActions)
                    Toggle("Hiện mục Yêu thích", isOn: $tabManager.preferences.startShowFavorites)
                    Toggle("Hiện mục Gần đây", isOn: $tabManager.preferences.startShowRecentHistory)
                }

                Section {
                    Toggle(isOn: $tabManager.preferences.adBlockerEnabledByDefault) {
                        Label("Chặn quảng cáo & trình theo dõi", systemImage: "shield.checkered")
                    }

                    Picker("Phiên mặc định cho tab mới", selection: $tabManager.preferences.defaultIsolationMode) {
                        ForEach(SessionIsolationMode.allCases) { mode in
                            Label(mode.shortLabel, systemImage: mode.systemImage).tag(mode)
                        }
                    }

                    Picker("Kiểm soát mở ứng dụng ngoài", selection: $tabManager.preferences.deepLinkPolicy) {
                        ForEach(DeepLinkPolicy.allCases) { policy in
                            Text(policy.displayName).tag(policy)
                        }
                    }
                } header: {
                    Text("Quyền riêng tư & Bảo vệ")
                } footer: {
                    Text("Chế độ Phiên riêng dùng kho Cookie tách biệt giúp đăng nhập nhiều tài khoản trên cùng một trang web.")
                }

                Section("Trải nghiệm duyệt web") {
                    Picker("Công cụ tìm kiếm", selection: $tabManager.preferences.searchEngine) {
                        ForEach(SearchEngine.allCases) { engine in
                            Label(engine.displayName, systemImage: engine.systemImage).tag(engine)
                        }
                    }

                    Toggle(isOn: $tabManager.preferences.forceWebDarkModeGlobal) {
                        Label("Chế độ Tối cho mọi trang web", systemImage: "moon.stars.fill")
                    }

                    Toggle(isOn: $tabManager.preferences.backgroundAudioEnabled) {
                        Label("Phát âm thanh nền", systemImage: "waveform")
                    }

                    Toggle(isOn: $tabManager.keepScreenAwake) {
                        Label("Giữ sáng màn hình khi chạy đa tab", systemImage: "sun.max.fill")
                    }
                }

                Section("Cập nhật từ GitHub") {
                    Button {
                        Task { await updater.checkForUpdates() }
                    } label: {
                        HStack {
                            Label("Kiểm tra bản cập nhật mới", systemImage: "arrow.triangle.2.circlepath")
                            Spacer()
                            if case .checking = updater.state {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(updater.state == .checking)

                    switch updater.state {
                    case .idle:
                        EmptyView()
                    case .checking:
                        Text("Đang kiểm tra GitHub (\(updater.repoSlug))...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    case .upToDate(let latestTag):
                        Label("Bạn đang dùng bản mới nhất (\(latestTag))", systemImage: "checkmark.seal.fill")
                            .font(.subheadline)
                            .foregroundColor(.green)
                    case .updateAvailable(let info):
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Có bản mới: \(info.tagName)", systemImage: "sparkles")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(GlassTheme.neonPurple)
                            HStack(spacing: 12) {
                                if let ipaURL = info.ipaDownloadURL {
                                    Button("Tải file .ipa") {
                                        DownloadManager.shared.startDirectDownload(from: ipaURL)
                                        dismiss()
                                    }
                                    .buttonStyle(.borderedProminent)
                                }
                                Button("Xem Release") {
                                    openURL(info.releasePageURL)
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding(.vertical, 4)
                    case .failed(let message):
                        Label(message, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Section("Dữ liệu duyệt web") {
                    Button(role: .destructive) {
                        tabManager.clearHistory()
                    } label: {
                        Label("Xoá toàn bộ lịch sử", systemImage: "clock.badge.xmark")
                    }

                    Button(role: .destructive) {
                        confirmClearAll = true
                    } label: {
                        Label("Xoá toàn bộ Cookie & Cache mọi tab", systemImage: "trash")
                    }
                }

                Section("Thông tin") {
                    LabeledContent("Phiên bản", value: updater.currentVersion)
                    LabeledContent("Kho GitHub", value: updater.repoSlug)
                    LabeledContent("Động cơ", value: "WebKit + Content Blocker")
                    LabeledContent("Tab đang mở", value: "\(tabManager.tabs.count)")
                }
            }
            .navigationTitle("Cài đặt nâng cao")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .confirmationDialog("Xoá toàn bộ Cookie & dữ liệu mọi tab?", isPresented: $confirmClearAll, titleVisibility: .visible) {
                Button("Xoá tất cả", role: .destructive) {
                    tabManager.clearAllWebsiteData()
                }
                Button("Huỷ", role: .cancel) {}
            }
        }
    }
}
