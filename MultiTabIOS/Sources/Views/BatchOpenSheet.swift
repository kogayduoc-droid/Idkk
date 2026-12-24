import SwiftUI

/// Mở hàng loạt nhiều tab cùng một URL (mỗi tab có thể tách cookie riêng để đăng nhập nhiều tài khoản).
struct BatchOpenSheet: View {
    @ObservedObject var tabManager: TabManager
    @Environment(\.dismiss) private var dismiss

    @State private var urlString: String = "https://"
    @State private var count: Int = 4
    @State private var isolationMode: SessionIsolationMode = .isolated
    @State private var userAgentPreset: UserAgentPreset = .mobileSafari
    @State private var autoRefresh: AutoRefreshOption = .off
    @State private var labelPrefix: String = ""
    @State private var switchToGrid: Bool = true

    private var isURLValid: Bool {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed != "https://" && trimmed != "http://"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("vd: facebook.com hoặc https://...", text: $urlString)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .keyboardType(.URL)

                    HStack(spacing: 8) {
                        ForEach(["google.com", "facebook.com", "youtube.com", "tiktok.com"], id: \.self) { quick in
                            Button(quick.replacingOccurrences(of: ".com", with: "")) {
                                urlString = "https://\(quick)"
                            }
                            .font(.caption.weight(.medium))
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                    }
                } header: {
                    Text("Địa chỉ web")
                }

                Section {
                    Stepper(value: $count, in: 1...12) {
                        HStack {
                            Text("Số lượng tab")
                            Spacer()
                            Text("\(count)")
                                .font(.headline.monospacedDigit())
                                .foregroundColor(.accentColor)
                        }
                    }

                    TextField("Tiền tố tên tab (vd: Acc)", text: $labelPrefix)
                } header: {
                    Text("Số lượng")
                } footer: {
                    Text("Tối đa 12 tab mỗi lần. Mở quá nhiều tab có thể khiến iOS giải phóng bộ nhớ và tải lại trang.")
                }

                Section {
                    Picker("Phiên đăng nhập", selection: $isolationMode) {
                        ForEach(SessionIsolationMode.allCases) { mode in
                            Label(mode.displayName, systemImage: mode.systemImage).tag(mode)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text("Cookie / Tài khoản")
                } footer: {
                    switch isolationMode {
                    case .isolated:
                        Text("Mỗi tab có kho cookie riêng: đăng nhập tài khoản khác nhau trên cùng 1 trang web. (Lưu lại sau khi tắt app trên iOS 17+; iOS 16 chỉ giữ trong phiên.)")
                    case .shared:
                        Text("Các tab dùng chung cookie như Safari.")
                    case .privateBrowsing:
                        Text("Tab Ẩn danh: không lưu lịch sử và xoá sạch cookie ngay khi đóng.")
                    }
                }

                Section("Tuỳ chọn") {
                    Picker("Chế độ hiển thị trang", selection: $userAgentPreset) {
                        ForEach(UserAgentPreset.allCases.filter { $0 != .custom }) { preset in
                            Label(preset.displayName, systemImage: preset.systemImage).tag(preset)
                        }
                    }

                    Picker("Tự động tải lại", selection: $autoRefresh) {
                        ForEach(AutoRefreshOption.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }

                    if count > 1 {
                        Toggle("Hiển thị dạng lưới sau khi mở", isOn: $switchToGrid)
                    }
                }
            }
            .navigationTitle("Mở hàng loạt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Mở \(count) tab") {
                        tabManager.batchCreateTabs(
                            urlString: BrowserTabConfig.normalizeInputToURL(
                                urlString,
                                searchEngine: tabManager.preferences.searchEngine
                            ).absoluteString,
                            count: count,
                            isolationMode: isolationMode,
                            userAgentPreset: userAgentPreset,
                            autoRefreshInterval: autoRefresh.rawValue,
                            labelPrefix: labelPrefix,
                            switchToGrid: switchToGrid && count > 1
                        )
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(!isURLValid)
                }
            }
        }
    }
}
