import SwiftUI

/// Thanh tab ngang gọn gàng phía trên (có thể bật/tắt trong Cài đặt giống Orion iOS/iPadOS).
struct TabStripView: View {
    @ObservedObject var tabManager: TabManager
    let onOpenSettings: (WebViewInstance) -> Void
    let onOpenBatchSheet: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 6) {
                        ForEach(tabManager.tabs) { tab in
                            TabStripPill(
                                tab: tab,
                                isActive: tab.id == tabManager.activeTabID,
                                onSelect: { tabManager.selectTab(tab.id) },
                                onClose: { tabManager.closeTab(tab.id) },
                                onPinToggle: { tabManager.togglePinTab(tab.id) },
                                onDuplicateIsolated: { tabManager.duplicateTab(tab, newIsolatedSession: true) },
                                onSettings: { onOpenSettings(tab) },
                                onClearData: { tab.clearWebsiteData() }
                            )
                            .id(tab.id)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                }
                .onChange(of: tabManager.activeTabID) { newID in
                    if let newID {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            proxy.scrollTo(newID, anchor: .center)
                        }
                    }
                }
            }

            Menu {
                Button {
                    tabManager.createTab(isolationMode: .isolated)
                } label: {
                    Label("Tab mới (Tách Cookie)", systemImage: "person.crop.rectangle.stack")
                }

                Button {
                    tabManager.createTab(isolationMode: .shared)
                } label: {
                    Label("Tab mới (Phiên chung)", systemImage: "globe")
                }

                Button {
                    tabManager.createTab(isolationMode: .privateBrowsing)
                } label: {
                    Label("Tab Ẩn danh mới", systemImage: "eye.slash")
                }

                Divider()

                Button(action: onOpenBatchSheet) {
                    Label("Mở hàng loạt nhiều tab...", systemImage: "square.stack.3d.up")
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.accentColor)
                    .frame(width: 28, height: 28)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(Circle())
            } primaryAction: {
                tabManager.createTab()
            }
            .padding(.trailing, 8)
            .accessibilityLabel("Thêm tab mới")
        }
        .frame(height: 38)
        .background(.bar)
    }
}

private struct TabStripPill: View {
    @ObservedObject var tab: WebViewInstance
    let isActive: Bool
    let onSelect: () -> Void
    let onClose: () -> Void
    let onPinToggle: () -> Void
    let onDuplicateIsolated: () -> Void
    let onSettings: () -> Void
    let onClearData: () -> Void

    private var iconName: String {
        switch tab.config.isolationMode {
        case .isolated: return "shield.lefthalf.filled"
        case .shared: return "globe"
        case .privateBrowsing: return "eye.slash.fill"
        }
    }

    private var iconColor: Color {
        switch tab.config.isolationMode {
        case .isolated: return .purple
        case .shared: return .blue
        case .privateBrowsing: return .indigo
        }
    }

    var body: some View {
        HStack(spacing: 5) {
            if tab.config.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.orange)
            }

            if tab.isLoading {
                ProgressView()
                    .scaleEffect(0.62)
                    .frame(width: 13, height: 13)
            } else {
                Image(systemName: iconName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(iconColor)
            }

            Text(tab.displayTitle)
                .font(.system(size: 12, weight: isActive ? .semibold : .regular))
                .lineLimit(1)
                .frame(maxWidth: tab.config.isPinned ? 68 : 112, alignment: .leading)

            if tab.config.autoRefreshInterval > 0 {
                Text("\(tab.secondsUntilRefresh)s")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(Color.green.opacity(0.18))
                    .foregroundColor(.green)
                    .clipShape(Capsule())
            }

            if tab.config.isMuted {
                Image(systemName: "speaker.slash.fill")
                    .font(.system(size: 9))
                    .foregroundColor(.orange)
            }

            if !tab.config.isPinned {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(.secondary)
                        .frame(width: 17, height: 17)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            isActive
                ? (tab.config.isolationMode == .privateBrowsing ? Color.indigo.opacity(0.18) : Color(.systemBackground))
                : Color(.secondarySystemBackground).opacity(0.7)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(isActive ? (tab.config.isolationMode == .privateBrowsing ? Color.indigo : Color.accentColor).opacity(0.65) : Color.clear, lineWidth: 1.2)
        )
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .shadow(color: isActive ? Color.black.opacity(0.06) : .clear, radius: 2, y: 1)
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .contextMenu {
            Button(action: onPinToggle) {
                Label(tab.config.isPinned ? "Bỏ ghim tab" : "Ghim tab", systemImage: tab.config.isPinned ? "pin.slash" : "pin")
            }
            Button(action: onSettings) {
                Label("Cài đặt trang web & Tab", systemImage: "slider.horizontal.3")
            }
            Button(action: onDuplicateIsolated) {
                Label("Nhân bản (Tách Cookie mới)", systemImage: "plus.square.on.square")
            }
            Button { tab.reload() } label: {
                Label("Tải lại tab", systemImage: "arrow.clockwise")
            }
            Button(action: onClearData) {
                Label("Xoá Cookie của tab này", systemImage: "trash")
            }
            Divider()
            Button(role: .destructive, action: onClose) {
                Label("Đóng tab", systemImage: "xmark.circle")
            }
        }
    }
}
