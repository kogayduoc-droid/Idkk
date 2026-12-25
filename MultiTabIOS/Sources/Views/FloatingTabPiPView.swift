import SwiftUI

/// Cửa sổ nổi Pop-up chuẩn GlassWeb iOS 26:
/// - Kéo di chuyển & đổi kích thước bằng `coordinateSpace: .global` mượt 120fps, hoàn toàn không bị giật
/// - Hitbox rộng rãi cho 3 chấm đèn giao thông, nút đổi tab, đưa về tab và tay nắm resize.
struct FloatingTabPiPView: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    let containerSize: CGSize
    let onOpenSettings: (WebViewInstance) -> Void
    let onOpenBatchSheet: () -> Void
    let onOpenBookmarks: () -> Void

    @State private var windowWidth: CGFloat = 316
    @State private var windowHeight: CGFloat = 390
    @State private var committedOffset: CGSize = .zero
    @State private var dragTranslation: CGSize = .zero
    @State private var resizeStartSize: CGSize?

    private var effectiveWidth: CGFloat {
        if tabManager.isFloatingMaximized {
            return max(280, containerSize.width - 20)
        }
        return min(max(264, windowWidth), max(280, containerSize.width - 16))
    }

    private var effectiveHeight: CGFloat {
        if tabManager.isFloatingMaximized {
            return max(260, containerSize.height - 136)
        }
        return min(max(244, windowHeight), max(260, containerSize.height - 150))
    }

    var body: some View {
        VStack(spacing: 0) {
            // Thanh tiêu đề Pop-up 46pt với hitbox lớn cho 3 chấm đèn giao thông
            HStack(spacing: 0) {
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                        tabManager.closeFloatingTab()
                    }
                } label: {
                    Circle()
                        .fill(GlassTheme.trafficRed)
                        .frame(width: 14, height: 14)
                        .frame(width: 30, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đóng")

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.84)) {
                        tabManager.isFloatingMinimized = true
                    }
                    tabManager.triggerLightHaptic()
                } label: {
                    Circle()
                        .fill(GlassTheme.trafficYellow)
                        .frame(width: 14, height: 14)
                        .frame(width: 30, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Thu gọn")

                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                        tabManager.isFloatingMaximized.toggle()
                    }
                    tabManager.triggerLightHaptic()
                } label: {
                    Circle()
                        .fill(GlassTheme.trafficGreen)
                        .frame(width: 14, height: 14)
                        .frame(width: 30, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Phóng to")

                Text(tab.displayHost)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 4)

                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        tabManager.cycleFloatingTab()
                    }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.secondary)
                        .frame(width: 36, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đổi tab nổi")

                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                        tabManager.expandFloatingTab()
                    }
                } label: {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(width: 38, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đưa về tab")
            }
            .padding(.horizontal, 6)
            .frame(height: 46)
            .overlay(Divider(), alignment: .bottom)
            .contentShape(Rectangle())
            .gesture(
                // Dùng .global coordinateSpace để dịch chuyển hoàn toàn mượt, không bao giờ giật
                DragGesture(minimumDistance: 2, coordinateSpace: .global)
                    .onChanged { value in
                        guard !tabManager.isFloatingMaximized else { return }
                        dragTranslation = value.translation
                    }
                    .onEnded { value in
                        guard !tabManager.isFloatingMaximized else { return }
                        let maxX = max(24, (containerSize.width - effectiveWidth) / 2 + 44)
                        let maxY = max(24, (containerSize.height - effectiveHeight) / 2)
                        committedOffset.width = min(max(committedOffset.width + value.translation.width, -maxX), maxX)
                        committedOffset.height = min(max(committedOffset.height + value.translation.height, -maxY), maxY)
                        dragTranslation = .zero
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

                // Tay nắm đổi kích thước 40×40 (dùng .global tránh giật)
                if !tabManager.isFloatingMaximized {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.primary.opacity(0.8))
                        .frame(width: 32, height: 32)
                        .liquidGlass(tier: .strong, cornerRadius: 16, shadowRadius: 6)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 2, coordinateSpace: .global)
                                .onChanged { value in
                                    if resizeStartSize == nil {
                                        resizeStartSize = CGSize(width: windowWidth, height: windowHeight)
                                    }
                                    if let start = resizeStartSize {
                                        windowWidth = min(max(264, start.width + value.translation.width), containerSize.width - 16)
                                        windowHeight = min(max(244, start.height + value.translation.height), containerSize.height - 150)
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
        .liquidGlass(tier: .strong, cornerRadius: 26, shadowRadius: 22)
        .offset(
            x: tabManager.isFloatingMaximized ? 0 : (committedOffset.width + dragTranslation.width),
            y: tabManager.isFloatingMaximized ? 0 : (committedOffset.height + dragTranslation.height)
        )
        .onAppear {
            DispatchQueue.main.async {
                tab.webView.setNeedsLayout()
            }
        }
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
        HStack(spacing: 4) {
            Button(action: onRestore) {
                HStack(spacing: 7) {
                    Circle()
                        .fill(GlassTheme.trafficYellow)
                        .frame(width: 9, height: 9)
                    Text(tab.displayTitle)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                        .frame(maxWidth: 180)
                }
                .padding(.leading, 14)
                .padding(.trailing, 6)
                .frame(minHeight: 42)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.secondary)
                    .frame(width: 38, height: 42)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .liquidGlass(tier: .strong, cornerRadius: 21, shadowRadius: 12)
    }
}
