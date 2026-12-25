import SwiftUI

/// Màn hình Quản lý Tab phủ kính mờ chuẩn GlassWeb iOS 26:
/// Segmented pill `Tab (N) | Ẩn danh (M)` + nút `Xong`, lưới thẻ kính bo 24pt có ảnh chụp thật
/// cùng 2 nút `Chia` (mở Chia đôi) và `Pop-up` (mở cửa sổ nổi) trên từng thẻ.
struct InlineTabGridView: View {
    @ObservedObject var tabManager: TabManager
    let onOpenSettings: (WebViewInstance) -> Void
    let onOpenBatchSheet: () -> Void
    let onDismiss: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var showingPrivateGroup: Bool = false
    @State private var confirmCloseAll = false

    private let columns = [GridItem(.adaptive(minimum: 165), spacing: 14)]

    private var displayedTabs: [WebViewInstance] {
        showingPrivateGroup ? tabManager.privateTabs : tabManager.normalTabs
    }

    var body: some View {
        ZStack {
            // Nền kính mờ phủ toàn màn hình giống `.tab-overlay`
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    colorScheme == .dark
                        ? Color(hex: "#020617")!.opacity(0.62)
                        : Color(hex: "#E2E8F0")!.opacity(0.45)
                )
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Thanh đỉnh: Segmented pill `Tab (N) | Ẩn danh (M)` + nút `Xong`
                HStack(spacing: 10) {
                    HStack(spacing: 4) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                showingPrivateGroup = false
                            }
                        } label: {
                            Text("Tab (\(tabManager.normalTabs.count))")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(!showingPrivateGroup ? Color(hex: "#0F172A")! : .primary)
                                .padding(.horizontal, 14)
                                .frame(height: 34)
                                .background(!showingPrivateGroup ? Color.white : Color.clear)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                showingPrivateGroup = true
                            }
                        } label: {
                            Text("Ẩn danh (\(tabManager.privateTabs.count))")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(showingPrivateGroup ? .white : .primary)
                                .padding(.horizontal, 14)
                                .frame(height: 34)
                                .background(showingPrivateGroup ? GlassTheme.privateAccent : Color.clear)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(4)
                    .liquidGlass(tier: .standard, cornerRadius: 22, shadowRadius: 8)

                    Spacer()

                    Button(action: onDismiss) {
                        Text("Xong")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(GlassTheme.accent(for: colorScheme))
                            .padding(.horizontal, 18)
                            .frame(height: 38)
                            .liquidGlass(tier: .standard, cornerRadius: 19, shadowRadius: 8)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 10)

                // Lưới thẻ tab bo 24pt
                ScrollView(showsIndicators: false) {
                    if displayedTabs.isEmpty {
                        VStack(spacing: 14) {
                            Image(systemName: showingPrivateGroup ? "eye.slash" : "rectangle.stack")
                                .font(.system(size: 36))
                                .foregroundColor(.secondary)
                            Text(showingPrivateGroup ? "Chưa có tab Ẩn danh nào" : "Chưa có tab nào")
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(.secondary)
                            Button(showingPrivateGroup ? "Mở tab Ẩn danh mới" : "Mở tab mới") {
                                tabManager.createTab(
                                    isolationMode: showingPrivateGroup ? .privateBrowsing : tabManager.preferences.defaultIsolationMode,
                                    select: true
                                )
                                onDismiss()
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                            .frame(height: 38)
                            .background(showingPrivateGroup ? GlassTheme.privateAccent : GlassTheme.accent(for: colorScheme))
                            .clipShape(Capsule())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 64)
                    } else {
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(displayedTabs) { tab in
                                let isActive = tab.id == tabManager.activeTabID
                                    || (tabManager.layoutMode == .splitVertical && tabManager.splitPaneTabIDs.contains(tab.id))
                                GlassTabCard(
                                    tab: tab,
                                    isActive: isActive,
                                    onSelect: {
                                        tabManager.focusTabInSingleMode(tab.id)
                                        onDismiss()
                                    },
                                    onClose: {
                                        tabManager.closeTab(tab.id)
                                    },
                                    onSplit: {
                                        tabManager.openInSplit(secondaryTabID: tab.id)
                                        onDismiss()
                                    },
                                    onPopup: {
                                        tabManager.openAsPopup(tabID: tab.id)
                                        onDismiss()
                                    },
                                    onPin: { tabManager.togglePinTab(tab.id) },
                                    onDuplicate: { tabManager.duplicateTab(tab, newIsolatedSession: true) },
                                    onSettings: { onOpenSettings(tab) }
                                )
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 4)
                        .padding(.bottom, 96)
                    }
                }

                // Thanh thao tác đáy của Tab Switcher
                HStack(spacing: 10) {
                    Button {
                        confirmCloseAll = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(GlassTheme.trafficRed)
                            .frame(width: 42, height: 42)
                            .liquidGlass(tier: .standard, cornerRadius: 21, shadowRadius: 8)
                    }
                    .buttonStyle(.plain)

                    if !tabManager.recentlyClosedTabs.isEmpty {
                        Button {
                            tabManager.reopenLastClosedTab()
                            onDismiss()
                        } label: {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.primary)
                                .frame(width: 42, height: 42)
                                .liquidGlass(tier: .standard, cornerRadius: 21, shadowRadius: 8)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    Button(action: onOpenBatchSheet) {
                        HStack(spacing: 6) {
                            Image(systemName: "square.stack.3d.up")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Mở hàng loạt")
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        .foregroundColor(.primary)
                        .padding(.horizontal, 14)
                        .frame(height: 42)
                        .liquidGlass(tier: .standard, cornerRadius: 21, shadowRadius: 8)
                    }
                    .buttonStyle(.plain)

                    Button {
                        let mode: SessionIsolationMode = showingPrivateGroup ? .privateBrowsing : tabManager.preferences.defaultIsolationMode
                        tabManager.createTab(isolationMode: mode, select: true)
                        onDismiss()
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(showingPrivateGroup ? GlassTheme.privateAccent : GlassTheme.accent(for: colorScheme))
                            .clipShape(Circle())
                            .shadow(color: GlassTheme.accent(for: colorScheme).opacity(0.35), radius: 8, y: 3)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
            }
        }
        .onAppear {
            showingPrivateGroup = tabManager.isPrivateModeActive
        }
        .confirmationDialog("Đóng các tab đang mở?", isPresented: $confirmCloseAll, titleVisibility: .visible) {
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

private struct GlassTabCard: View {
    @ObservedObject var tab: WebViewInstance
    let isActive: Bool
    let onSelect: () -> Void
    let onClose: () -> Void
    let onSplit: () -> Void
    let onPopup: () -> Void
    let onPin: () -> Void
    let onDuplicate: () -> Void
    let onSettings: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var accentColor: Color {
        tab.config.isolationMode == .privateBrowsing
            ? GlassTheme.privateAccent
            : GlassTheme.accent(for: colorScheme)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header monospace: tên miền + nút ×
            HStack(spacing: 5) {
                if tab.config.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 9))
                        .foregroundColor(.orange)
                }
                Circle()
                    .fill(tab.config.isolationMode == .isolated ? Color.purple : (tab.config.isolationMode == .privateBrowsing ? GlassTheme.privateAccent : Color.blue))
                    .frame(width: 6, height: 6)

                Text(tab.displayHost)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.secondary)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .frame(height: 36)
            .overlay(Divider(), alignment: .bottom)

            // Thân thẻ: ảnh chụp thật của WebView hoặc biểu tượng chữ cái 44×44 chuẩn GlassWeb
            Button(action: onSelect) {
                ZStack {
                    if let snapshot = tab.thumbnail, !tab.config.isStartPage {
                        Image(uiImage: snapshot)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(maxWidth: .infinity, minHeight: 116, maxHeight: 116)
                            .clipped()
                    } else {
                        VStack(spacing: 8) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(accentColor.gradient)
                                    .frame(width: 44, height: 44)
                                Text(String(tab.displayTitle.prefix(1)).uppercased())
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            Text(tab.displayTitle)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.primary)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 10)
                        }
                        .frame(maxWidth: .infinity, minHeight: 116, maxHeight: 116)
                    }
                }
            }
            .buttonStyle(.plain)

            // 2 nút hành động đáy thẻ: Chia | Pop-up
            HStack(spacing: 6) {
                Button(action: onSplit) {
                    Text("Chia")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, minHeight: 30, maxHeight: 30)
                        .background(Color.primary.opacity(colorScheme == .dark ? 0.12 : 0.07))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                Button(action: onPopup) {
                    Text("Pop-up")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, minHeight: 30, maxHeight: 30)
                        .background(Color.primary.opacity(colorScheme == .dark ? 0.12 : 0.07))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
        .liquidGlass(
            tier: .strong,
            cornerRadius: 24,
            borderColor: isActive ? accentColor : nil,
            borderWidth: isActive ? 2 : 1,
            shadowRadius: 10
        )
        .contextMenu {
            Button(action: onPin) {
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
