import SwiftUI

/// Cài đặt toàn ứng dụng chuẩn Orion iOS.
struct AppSettingsSheet: View {
    @ObservedObject var tabManager: TabManager
    @Environment(\.dismiss) private var dismiss
    @State private var confirmClearAll = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Giao diện & Bố cục (Orion)") {
                    Picker("Vị trí thanh địa chỉ", selection: $tabManager.preferences.toolbarPosition) {
                        ForEach(ToolbarPosition.allCases) { pos in
                            Text(pos.displayName).tag(pos)
                        }
                    }

                    Toggle("Hiển thị thanh tab ngang phía trên", isOn: $tabManager.preferences.showTopTabStrip)

                    Picker("Giao diện ứng dụng", selection: $tabManager.preferences.appearance) {
                        ForEach(AppAppearance.allCases) { appearance in
                            Text(appearance.displayName).tag(appearance)
                        }
                    }

                    Picker("Kiểu trình quản lý tab", selection: $tabManager.preferences.tabSwitcherStyle) {
                        ForEach(TabSwitcherStyle.allCases) { style in
                            Label(style.displayName, systemImage: style.systemImage).tag(style)
                        }
                    }

                    Toggle("Phản hồi rung (Haptics) khi vuốt chuyển tab", isOn: $tabManager.preferences.hapticFeedbackEnabled)
                }

                Section {
                    Toggle(isOn: $tabManager.preferences.adBlockerEnabledByDefault) {
                        Label("Chặn quảng cáo & Tracker gốc WebKit", systemImage: "shield.checkered")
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
                    Text("Chế độ Phiên riêng dùng WKWebsiteDataStore tách biệt giúp đăng nhập nhiều tài khoản trên cùng 1 trang web (lưu bền vững trên iOS 17+).")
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
                        Label("Phát âm thanh nền (Background Audio)", systemImage: "waveform")
                    }

                    Toggle(isOn: $tabManager.keepScreenAwake) {
                        Label("Giữ sáng màn hình khi chạy đa tab", systemImage: "sun.max.fill")
                    }
                }

                Section("Dữ liệu duyệt web") {
                    Button(role: .destructive) {
                        tabManager.clearHistory()
                    } label: {
                        Label("Xoá toàn bộ lịch sử (\(tabManager.history.count))", systemImage: "clock.badge.xmark")
                    }

                    Button(role: .destructive) {
                        confirmClearAll = true
                    } label: {
                        Label("Xoá toàn bộ Cookie & Cache mọi tab", systemImage: "trash")
                    }
                }

                Section("Thông tin") {
                    LabeledContent("Phiên bản", value: "1.0.0")
                    LabeledContent("Động cơ", value: "Native WebKit + Content Blocker")
                    LabeledContent("Tab đang mở", value: "\(tabManager.tabs.count)")
                }
            }
            .navigationTitle("Cài đặt MultiTab")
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
