import SwiftUI

/// Cửa sổ nổi Pop-up chuẩn GlassWeb iOS 26:
/// 3 chấm đèn giao thông (Đỏ đóng, Vàng thu gọn thành chip, Xanh phóng to), tên miền monospace,
/// nút ↗ đưa về tab chính, kéo di chuyển tự do và tay nắm góc dưới phải để thay đổi kích thước.
struct FloatingTabPiPView: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    let containerSize: CGSize
    let onOpenSettings: (WebViewInstance) -> Void
    let onOpenBatchSheet: () -> Void
    let onOpenBookmarks: () -> Void

    @State private var windowWidth: CGFloat = 310
    @State private var windowHeight: CGFloat = 380
    @State private var committedOffset: CGSize = .zero
    @State private var dragOffset: CGSize = .zero
    @State private var resizeStartSize: CGSize?

    private var effectiveWidth: CGFloat {
        if tabManager.isFloatingMaximized {
            return max(280, containerSize.width - 24)
        }
        return min(max(260, windowWidth), max(280, containerSize.width - 20))
    }

    private var effectiveHeight: CGFloat {
        if tabManager.isFloatingMaximized {
            return max(260, containerSize.height - 134)
        }
        return min(max(240, windowHeight), max(260, containerSize.height - 150))
    }

    var body: some View {
        VStack(spacing: 0) {
            // Thanh tiêu đề Pop-up 42pt với 3 chấm đèn giao thông
            HStack(spacing: 7) {
                Button {
                    tabManager.closeFloatingTab()
                } label: {
                    Circle()
                        .fill(GlassTheme.trafficRed)
                        .frame(width: 13, height: 13)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đóng")

                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                        tabManager.isFloatingMinimized = true
                    }
                    tabManager.triggerLightHaptic()
                } label: {
                    Circle()
                        .fill(GlassTheme.trafficYellow)
                        .frame(width: 13, height: 13)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Thu gọn")

                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                        tabManager.isFloatingMaximized.toggle()
                    }
                    tabManager.triggerLightHaptic()
                } label: {
                    Circle()
                        .fill(GlassTheme.trafficGreen)
                        .frame(width: 13, height: 13)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Phóng to")

                Text(tab.displayHost)
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)

                Button {
                    tabManager.cycleFloatingTab()
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đổi tab nổi")

                Button {
                    tabManager.expandFloatingTab()
                } label: {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đưa về tab")
            }
            .padding(.horizontal, 12)
            .frame(height: 42)
            .overlay(Divider(), alignment: .bottom)
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { value in
                        guard !tabManager.isFloatingMaximized else { return }
                        dragOffset = value.translation
                    }
                    .onEnded { value in
                        guard !tabManager.isFloatingMaximized else { return }
                        let maxX = max(20, (containerSize.width - effectiveWidth) / 2 + 40)
                        let maxY = max(20, (containerSize.height - effectiveHeight) / 2)
                        committedOffset.width = min(max(committedOffset.width + value.translation.width, -maxX), maxX)
                        committedOffset.height = min(max(committedOffset.height + value.translation.height, -maxY), maxY)
                        dragOffset = .zero
                    }
            )

            // Nội dung WebView sống bên trong cửa sổ nổi
            ZStack(alignment: .bottomTrailing) {
                ZStack(alignment: .top) {
                    if tab.config.isStartPage {
                        StartPageView(
                            tabManager: tabManager,
                            tab: tab,
                            isPopup: true,
                            onOpenBatchSheet: onOpenBatchSheet,
                            onOpenBookmarks: onOpenBookmarks
                        )
                    } else {
                        WebViewContainer(webView: tab.webView)
                    }

                    if tab.isLoading {
                        ProgressView(value: max(0.05, tab.estimatedProgress))
                            .progressViewStyle(.linear)
                            .tint(.accentColor)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Tay nắm góc dưới phải để thay đổi kích thước cửa sổ
                if !tabManager.isFloatingMaximized {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                        .frame(width: 26, height: 26)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                        .padding(6)
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    if resizeStartSize == nil {
                                        resizeStartSize = CGSize(width: windowWidth, height: windowHeight)
                                    }
                                    if let start = resizeStartSize {
                                        windowWidth = min(max(260, start.width + value.translation.width), containerSize.width - 20)
                                        windowHeight = min(max(240, start.height + value.translation.height), containerSize.height - 150)
                                    }
                                }
                                .onEnded { _ in
                                    resizeStartSize = nil
                                }
                        )
                }
            }
        }
        .frame(width: effectiveWidth, height: effectiveHeight)
        .liquidGlass(tier: .strong, cornerRadius: 24, shadowRadius: 20)
        .offset(
            x: tabManager.isFloatingMaximized ? 0 : (committedOffset.width + dragOffset.width),
            y: tabManager.isFloatingMaximized ? 0 : (committedOffset.height + dragOffset.height)
        )
        .contextMenu {
            Button { onOpenSettings(tab) } label: {
                Label("Cài đặt trang web", systemImage: "slider.horizontal.3")
            }
            Button { tabManager.expandFloatingTab() } label: {
                Label("Đưa về tab chính", systemImage: "arrow.up.right")
            }
            Button(role: .destructive) { tabManager.closeFloatingTab() } label: {
                Label("Đóng cửa sổ nổi", systemImage: "xmark.circle")
            }
        }
    }
}

/// Chip thu gọn nổi phía trên thanh điều hướng khi người dùng nhấn chấm Vàng thu nhỏ Pop-up.
struct MinimizedPopupChipView: View {
    @ObservedObject var tab: WebViewInstance
    let onRestore: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onRestore) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(GlassTheme.trafficYellow)
                        .frame(width: 8, height: 8)
                    Text(tab.displayTitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                        .frame(maxWidth: 160)
                }
            }
            .buttonStyle(.plain)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.secondary)
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .frame(height: 36)
        .liquidGlass(tier: .standard, cornerRadius: 18, shadowRadius: 10)
    }
}
