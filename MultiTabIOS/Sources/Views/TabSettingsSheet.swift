import SwiftUI

/// Cài đặt trang web & Tab chuẩn Orion (`AA` Website Settings + điều khiển Đa Tab nâng cao).
struct TabSettingsSheet: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    let onOpenReaderMode: () -> Void
    let onExportPDF: () -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var labelText: String = ""
    @State private var customUA: String = ""
    @State private var zoom: Double = 1.0
    @State private var showClearedToast = false
    @State private var jsSnippet: String = ""
    @State private var jsOutput: String = ""

    var body: some View {
        NavigationStack {
            Form {
                // Bảng bật/tắt nhanh kiểu Website Settings trên Orion iOS
                Section("Điều khiển nhanh (Orion)") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        QuickToggleTile(
                            title: "Chặn QC",
                            icon: "shield.checkered",
                            isOn: tab.config.adBlockerEnabled,
                            activeColor: .green
                        ) {
                            tab.toggleAdBlocker()
                        }

                        QuickToggleTile(
                            title: "Web Tối",
                            icon: "moon.fill",
                            isOn: tab.config.forceDarkMode || tabManager.preferences.forceWebDarkModeGlobal,
                            activeColor: .indigo
                        ) {
                            if tabManager.preferences.forceWebDarkModeGlobal && !tab.config.forceDarkMode {
                                tabManager.preferences.forceWebDarkModeGlobal = false
                            } else if tabManager.preferences.forceWebDarkModeGlobal && tab.config.forceDarkMode {
                                tabManager.preferences.forceWebDarkModeGlobal = false
                                tab.toggleForceDarkMode()
                            } else {
                                tab.toggleForceDarkMode()
                            }
                        }

                        QuickToggleTile(
                            title: "Máy tính",
                            icon: "desktopcomputer",
                            isOn: tab.config.userAgentPreset.prefersDesktopContentMode,
                            activeColor: .blue
                        ) {
                            let next: UserAgentPreset = tab.config.userAgentPreset.prefersDesktopContentMode ? .mobileSafari : .desktopSafari
                            tab.updateUserAgent(preset: next)
                        }

                        QuickToggleTile(
                            title: "JavaScript",
                            icon: "curlybraces",
                            isOn: tab.config.javaScriptEnabled,
                            activeColor: .teal
                        ) {
                            tab.toggleJavaScript()
                        }

                        QuickToggleTile(
                            title: "Tắt tiếng",
                            icon: tab.config.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill",
                            isOn: tab.config.isMuted,
                            activeColor: .orange
                        ) {
                            tab.toggleMute()
                        }

                        QuickToggleTile(
                            title: "Ghim tab",
                            icon: "pin.fill",
                            isOn: tab.config.isPinned,
                            activeColor: .orange
                        ) {
                            tabManager.togglePinTab(tab.id)
                        }
                    }
                    .padding(.vertical, 4)

                    if !tab.config.isStartPage {
                        HStack(spacing: 10) {
                            Button(action: onOpenReaderMode) {
                                Label("Chế độ Đọc", systemImage: "doc.plaintext")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)

                            Button(action: onExportPDF) {
                                Label("Xuất PDF", systemImage: "doc.richtext")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section("Thông tin Tab") {
                    TextField("Đặt tên riêng cho tab (vd: Acc 1)", text: $labelText)
                        .onSubmit { tab.updateLabel(labelText) }

                    LabeledContent("Địa chỉ") {
                        Text(tab.config.isStartPage ? "Trang bắt đầu" : (tab.currentURL?.absoluteString ?? tab.config.urlString))
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.trailing)
                    }

                    if !tab.config.isStartPage {
                        Button {
                            tab.goHomeToStartPage()
                            dismiss()
                        } label: {
                            Label("Về Trang bắt đầu", systemImage: "house")
                        }
                    }
                }

                Section {
                    LabeledContent("Chế độ phiên") {
                        Label(tab.config.isolationMode.shortLabel, systemImage: tab.config.isolationMode.systemImage)
                            .foregroundColor(tab.config.isolationMode == .isolated ? .purple : (tab.config.isolationMode == .privateBrowsing ? .indigo : .blue))
                    }

                    Button {
                        tab.clearWebsiteData {
                            showClearedToast = true
                        }
                    } label: {
                        Label("Xoá Cookie & dữ liệu của tab này", systemImage: "trash")
                    }
                    .foregroundColor(.red)

                    Button {
                        tabManager.duplicateTab(tab, newIsolatedSession: true)
                        dismiss()
                    } label: {
                        Label("Nhân bản sang phiên tách riêng mới", systemImage: "plus.square.on.square")
                    }
                } header: {
                    Text("Cookie / Đa tài khoản")
                } footer: {
                    if showClearedToast {
                        Text("Đã xoá dữ liệu và tải lại tab.").foregroundColor(.green)
                    } else if tab.config.isolationMode == .isolated {
                        Text("Kho dữ liệu tách biệt: đăng nhập tài khoản khác mà không đụng tab khác.")
                    } else if tab.config.isolationMode == .privateBrowsing {
                        Text("Tab Ẩn danh: dữ liệu nằm trên RAM và biến mất hoàn toàn khi đóng tab.")
                    } else {
                        Text("Tab này dùng chung cookie với các tab \"Phiên chung\" khác.")
                    }
                }

                Section("User-Agent & Thu phóng") {
                    Picker("User-Agent", selection: Binding(
                        get: { tab.config.userAgentPreset },
                        set: { tab.updateUserAgent(preset: $0, custom: customUA) }
                    )) {
                        ForEach(UserAgentPreset.allCases) { preset in
                            Label(preset.displayName, systemImage: preset.systemImage).tag(preset)
                        }
                    }

                    if tab.config.userAgentPreset == .custom {
                        TextField("Chuỗi User-Agent tuỳ chỉnh", text: $customUA, axis: .vertical)
                            .font(.caption.monospaced())
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .lineLimit(2...5)
                        Button("Áp dụng User-Agent") {
                            tab.updateUserAgent(preset: .custom, custom: customUA)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Thu phóng trang")
                            Spacer()
                            Text("\(Int(zoom * 100))%")
                                .font(.callout.monospacedDigit())
                                .foregroundColor(.secondary)
                        }
                        Slider(value: $zoom, in: 0.5...1.5, step: 0.05) { editing in
                            if !editing { tab.updateZoomScale(zoom) }
                        }
                        HStack(spacing: 8) {
                            ForEach([0.65, 0.8, 1.0, 1.25], id: \.self) { preset in
                                Button("\(Int(preset * 100))%") {
                                    zoom = preset
                                    tab.updateZoomScale(preset)
                                }
                                .font(.caption.weight(.medium))
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                            }
                        }
                    }
                }

                Section {
                    Picker("Tự động tải lại", selection: Binding(
                        get: { AutoRefreshOption(rawValue: tab.config.autoRefreshInterval) ?? .off },
                        set: { tab.updateAutoRefresh(intervalSeconds: $0.rawValue) }
                    )) {
                        ForEach(AutoRefreshOption.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }
                } header: {
                    Text("Tự động tải lại (Auto-Refresh)")
                } footer: {
                    if tab.config.autoRefreshInterval > 0 {
                        Text("Lần tải lại kế tiếp sau \(tab.secondsUntilRefresh) giây.")
                    }
                }

                // Bộ chạy JavaScript tuỳ chỉnh cho người dùng nâng cao
                if !tab.config.isStartPage {
                    Section("Chạy mã JavaScript trên tab (Console)") {
                        TextField("vd: document.title", text: $jsSnippet, axis: .vertical)
                            .font(.caption.monospaced())
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .lineLimit(2...5)

                        Button {
                            let code = jsSnippet.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !code.isEmpty else { return }
                            Task {
                                jsOutput = await tab.runCustomJavaScript(code)
                            }
                        } label: {
                            Label("Chạy JavaScript", systemImage: "play.fill")
                        }
                        .disabled(jsSnippet.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                        if !jsOutput.isEmpty {
                            Text(jsOutput)
                                .font(.caption2.monospaced())
                                .foregroundColor(.secondary)
                                .textSelection(.enabled)
                        }
                    }
                }

                Section {
                    Button(role: .destructive) {
                        tabManager.closeTab(tab.id)
                        dismiss()
                    } label: {
                        Label("Đóng tab này", systemImage: "xmark.circle")
                    }
                }
            }
            .navigationTitle(tab.displayTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") {
                        commitPendingEdits()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                labelText = tab.config.label
                customUA = tab.config.customUserAgent
                zoom = tab.config.zoomScale
            }
            .onDisappear {
                commitPendingEdits()
            }
        }
    }

    private func commitPendingEdits() {
        if labelText != tab.config.label {
            tab.updateLabel(labelText)
        }
        if abs(zoom - tab.config.zoomScale) > 0.001 {
            tab.updateZoomScale(zoom)
        }
    }
}

private struct QuickToggleTile: View {
    let title: String
    let icon: String
    let isOn: Bool
    let activeColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(isOn ? activeColor.opacity(0.16) : Color(.secondarySystemBackground))
            .foregroundColor(isOn ? activeColor : .secondary)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isOn ? GlassTheme.neonPurple.opacity(0.65) : GlassTheme.neonPurple.opacity(0.20), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
