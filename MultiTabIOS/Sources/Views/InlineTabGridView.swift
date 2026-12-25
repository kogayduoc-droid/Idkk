import SwiftUI

/// Màn hình Quản lý Tab phủ kính mờ chuẩn GlassWeb iOS 26:
/// - Nút xoá tab `×` tách riêng với vùng chạm 44×44 cực nhạy, không bị contextMenu/nút mở tab nuốt chạm
/// - Hiệu ứng animation mượt khi đóng/mở/lọc tab.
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
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    colorScheme == .dark
                        ? Color(hex: "#020617")!.opacity(0.60)
                        : Color(hex: "#E2E8F0")!.opacity(0.42)
                )
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Thanh đỉnh: Segmented pill `Tab (N) | Ẩn danh (M)` + nút `Xong`
                HStack(spacing: 10) {
                    HStack(spacing: 4) {
                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                                showingPrivateGroup = false
                            }
                        } label: {
                            Text("Tab (\(tabManager.normalTabs.count))")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(!showingPrivateGroup ? Color(hex: "#0F172A")! : .primary)
                                .padding(.horizontal, 16)
                                .frame(height: 38)
                                .background(!showingPrivateGroup ? Color.white : Color.clear)
                                .clipShape(Capsule())
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                                showingPrivateGroup = true
                            }
                        } label: {
                            Text("Ẩn danh (\(tabManager.privateTabs.count))")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(showingPrivateGroup ? .white : .primary)
                                .padding(.horizontal, 16)
                                .frame(height: 38)
                                .background(showingPrivateGroup ? GlassTheme.privateAccent : Color.clear)
                                .clipShape(Capsule())
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(4)
                    .liquidGlass(tier: .standard, cornerRadius: 24, shadowRadius: 10)

                    Spacer()

                    Button(action: onDismiss) {
                        Text("Xong")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(GlassTheme.accent(for: colorScheme))
                            .padding(.horizontal, 20)
                            .frame(height: 44)
                            .contentShape(Capsule())
                            .liquidGlass(tier: .standard, cornerRadius: 22, shadowRadius: 10)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 10)

                // Lưới thẻ tab bo 24pt
                ScrollView(showsIndicators: false) {
                    if displayedTabs.isEmpty {
                        VStack(spacing: 14) {
                            Image(systemName: showingPrivateGroup ? "eye.slash" : "rectangle.stack")
                                .font(.system(size: 38))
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
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 22)
                            .frame(height: 44)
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
                                        withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                                            tabManager.focusTabInSingleMode(tab.id)
                                            onDismiss()
                                        }
                                    },
                                    onClose: {
                                        tabManager.triggerLightHaptic()
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                                            tabManager.closeTab(tab.id)
                                        }
                                    },
                                    onSplit: {
                                        withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                                            tabManager.openInSplit(secondaryTabID: tab.id)
                                            onDismiss()
                                        }
                                    },
                                    onPopup: {
                                        withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                                            tabManager.openAsPopup(tabID: tab.id)
                                            onDismiss()
                                        }
                                    },
                                    onPin: { tabManager.togglePinTab(tab.id) },
                                    onDuplicate: { tabManager.duplicateTab(tab, newIsolatedSession: true) },
                                    onSettings: { onOpenSettings(tab) }
                                )
                                .transition(.scale(scale: 0.88).combined(with: .opacity))
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 100)
                        .animation(.spring(response: 0.32, dampingFraction: 0.85), value: displayedTabs.map(\.id))
                    }
                }

                // Thanh thao tác đáy của Tab Switcher (hitbox >= 46pt)
                HStack(spacing: 10) {
                    Button {
                        confirmCloseAll = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(GlassTheme.trafficRed)
                            .frame(width: 48, height: 48)
                            .contentShape(Circle())
                            .liquidGlass(tier: .standard, cornerRadius: 24, shadowRadius: 10)
                    }
                    .buttonStyle(.plain)

                    if !tabManager.recentlyClosedTabs.isEmpty {
                        Button {
                            tabManager.reopenLastClosedTab()
                            onDismiss()
                        } label: {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.primary)
                                .frame(width: 48, height: 48)
                                .contentShape(Circle())
                                .liquidGlass(tier: .standard, cornerRadius: 24, shadowRadius: 10)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    Button(action: onOpenBatchSheet) {
                        HStack(spacing: 6) {
                            Image(systemName: "square.stack.3d.up")
                                .font(.system(size: 14, weight: .semibold))
                            Text("Mở hàng loạt")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundColor(.primary)
                        .padding(.horizontal, 16)
                        .frame(height: 48)
                        .contentShape(Capsule())
                        .liquidGlass(tier: .standard, cornerRadius: 24, shadowRadius: 10)
                    }
                    .buttonStyle(.plain)

                    Button {
                        let mode: SessionIsolationMode = showingPrivateGroup ? .privateBrowsing : tabManager.preferences.defaultIsolationMode
                        tabManager.createTab(isolationMode: mode, select: true)
                        onDismiss()
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 50, height: 50)
                            .background(showingPrivateGroup ? GlassTheme.privateAccent : GlassTheme.accent(for: colorScheme))
                            .clipShape(Circle())
                            .shadow(color: GlassTheme.accent(for: colorScheme).opacity(0.35), radius: 8, y: 3)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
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
            // Header monospace với nút xoá × hitbox 42×42 riêng biệt, dễ bấm
            HStack(spacing: 4) {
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
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                .padding(.leading, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture(perform: onSelect)

                Button(action: onClose) {
                    ZStack {
                        Circle()
                            .fill(Color.primary.opacity(colorScheme == .dark ? 0.14 : 0.08))
                            .frame(width: 26, height: 26)
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.primary)
                    }
                    .frame(width: 42, height: 42)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đóng tab")
            }
            .frame(height: 42)
            .overlay(Divider(), alignment: .bottom)

            // Thân thẻ: chạm mở tab, giữ lâu hiện menu nâng cao (không gắn contextMenu lên nút ×)
            ZStack {
                if let snapshot = tab.thumbnail, !tab.config.isStartPage {
                    Image(uiImage: snapshot)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(maxWidth: .infinity, minHeight: 114, maxHeight: 114)
                        .clipped()
                } else {
                    VStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(accentColor.gradient)
                                .frame(width: 46, height: 46)
                            Text(String(tab.displayTitle.prefix(1)).uppercased())
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                        }
                        Text(tab.displayTitle)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 10)
                    }
                    .frame(maxWidth: .infinity, minHeight: 114, maxHeight: 114)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onSelect)
            .contextMenu {
                Button(action: onPin) {
                    Label(tab.config.isPinned ? "Bỏ ghim tab" : "Ghim tab", systemImage: tab.config.isPinned ? "pin.slash" : "pin")
                }
                Button(action: onSettings) {
                    Label("Cài đặt trang web & Tab", systemImage: "slider.horizontal.3")
                }
                Button(action: onDuplicate) {
                    Label("Nhân bản", systemImage: "plus.square.on.square")
                }
                Button { tab.reload() } label: {
                    Label("Tải lại", systemImage: "arrow.clockwise")
                }
                Divider()
                Button(role: .destructive, action: onClose) {
                    Label("Đóng tab", systemImage: "xmark.circle")
                }
            }

            // 2 nút hành động đáy thẻ: Chia | Pop-up (hitbox 36pt cao)
            HStack(spacing: 8) {
                Button(action: onSplit) {
                    Text("Chia")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, minHeight: 36, maxHeight: 36)
                        .background(Color.primary.opacity(colorScheme == .dark ? 0.14 : 0.08))
                        .clipShape(Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)

                Button(action: onPopup) {
                    Text("Pop-up")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, minHeight: 36, maxHeight: 36)
                        .background(Color.primary.opacity(colorScheme == .dark ? 0.14 : 0.08))
                        .clipShape(Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
        .liquidGlass(
            tier: .strong,
            cornerRadius: 24,
            borderColor: GlassTheme.purpleBorder(for: colorScheme, active: isActive),
            borderWidth: isActive ? 2 : 1,
            shadowRadius: 12
        )
    }
}
