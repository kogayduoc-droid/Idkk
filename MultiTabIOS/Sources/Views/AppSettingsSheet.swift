import SwiftUI

/// Cài đặt nâng cao của MultiTab (gọn gàng, không chú thích thừa trong ngoặc).
struct AppSettingsSheet: View {
    @ObservedObject var tabManager: TabManager
    @Environment(\.dismiss) private var dismiss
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

                    Picker("Hình nền kính lỏng", selection: $tabManager.preferences.wallpaper) {
                        ForEach(GlassWallpaper.allCases) { wp in
                            Text(wp.displayName).tag(wp)
                        }
                    }

                    Toggle("Hình nền chuyển động", isOn: $tabManager.preferences.animatedWallpaper)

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
                    LabeledContent("Phiên bản", value: "2.2.0")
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
