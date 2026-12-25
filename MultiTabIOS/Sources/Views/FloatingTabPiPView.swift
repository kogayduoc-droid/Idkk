import SwiftUI

/// Cửa sổ nổi Pop-up chuẩn Liquid Glass:
/// - Có thanh tìm kiếm/URL độc lập ngay trong Pop-up (tìm kiếm riêng biệt cả khi đang ở Trang chủ)
/// - Bỏ nút phóng to thừa ở góc dưới phải (chỉ giữ vạch kéo mép mảnh tinh tế)
/// - Khi bấm chấm Vàng thu gọn sẽ biến thành Bong bóng chat tròn giống Messenger (`MessengerChatBubbleView`).
struct FloatingTabPiPView: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    let containerSize: CGSize
    let onOpenSettings: (WebViewInstance) -> Void
    let onOpenBatchSheet: () -> Void
    let onOpenBookmarks: () -> Void

    @State private var windowWidth: CGFloat = 324
    @State private var windowHeight: CGFloat = 420
    @State private var committedOffset: CGSize = .zero
    @State private var dragTranslation: CGSize = .zero
    @State private var resizeStartSize: CGSize?

    @State private var popupURLText: String = ""
    @FocusState private var isPopupURLFocused: Bool

    private var effectiveWidth: CGFloat {
        if tabManager.isFloatingMaximized {
            return max(280, containerSize.width - 20)
        }
        return min(max(272, windowWidth), max(280, containerSize.width - 16))
    }

    private var effectiveHeight: CGFloat {
        if tabManager.isFloatingMaximized {
            return max(280, containerSize.height - 136)
        }
        return min(max(264, windowHeight), max(280, containerSize.height - 150))
    }

    var body: some View {
        VStack(spacing: 0) {
            // Thanh tiêu đề Pop-up (kéo di chuyển bằng .global mượt không giật)
            HStack(spacing: 0) {
                Button {
                    isPopupURLFocused = false
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                        tabManager.closeFloatingTab()
                    }
                } label: {
                    Circle()
                        .fill(GlassTheme.trafficRed)
                        .frame(width: 14, height: 14)
                        .frame(width: 30, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đóng")

                Button {
                    isPopupURLFocused = false
                    tab.captureThumbnail(force: true)
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        tabManager.isFloatingMinimized = true
                    }
                    tabManager.triggerLightHaptic()
                } label: {
                    Circle()
                        .fill(GlassTheme.trafficYellow)
                        .frame(width: 14, height: 14)
                        .frame(width: 30, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Thu thành bong bóng nổi")

                Button {
                    isPopupURLFocused = false
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                        tabManager.isFloatingMaximized.toggle()
                    }
                    tabManager.triggerLightHaptic()
                } label: {
                    Circle()
                        .fill(GlassTheme.trafficGreen)
                        .frame(width: 14, height: 14)
                        .frame(width: 30, height: 42)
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
                        .frame(width: 34, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đổi tab nổi")

                Button {
                    isPopupURLFocused = false
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                        tabManager.expandFloatingTab()
                    }
                } label: {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(width: 36, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đưa về tab")
            }
            .padding(.horizontal, 6)
            .frame(height: 42)
            .contentShape(Rectangle())
            .gesture(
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

            // Thanh địa chỉ / tìm kiếm ĐỘC LẬP của riêng cửa sổ Pop-up
            HStack(spacing: 4) {
                if tab.canGoBack && !isPopupURLFocused {
                    Button {
                        tab.goBack()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 30, height: 34)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)

                    TextField("Tìm kiếm hoặc nhập URL trong Pop-up...", text: $popupURLText)
                        .font(.system(size: 13))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                        .keyboardType(.webSearch)
                        .submitLabel(.go)
                        .focused($isPopupURLFocused)
                        .onChange(of: isPopupURLFocused) { focused in
                            if focused {
                                popupURLText = tab.config.isStartPage ? "" : (tab.currentURL?.absoluteString ?? "")
                            } else {
                                syncPopupURL()
                            }
                        }
                        .onSubmit {
                            let target = popupURLText.trimmingCharacters(in: .whitespacesAndNewlines)
                            isPopupURLFocused = false
                            if !target.isEmpty {
                                tab.load(input: target)
                            } else {
                                syncPopupURL()
                            }
                        }

                    if isPopupURLFocused && !popupURLText.isEmpty {
                        Button {
                            popupURLText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    } else if !tab.config.isStartPage && !isPopupURLFocused {
                        Button {
                            if tab.isLoading { tab.stopLoading() } else { tab.reload() }
                        } label: {
                            Image(systemName: tab.isLoading ? "xmark" : "arrow.clockwise")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.secondary)
                                .frame(width: 26, height: 30)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 34)
                .background(Color.primary.opacity(0.08))
                .clipShape(Capsule())

                if isPopupURLFocused {
                    Button("Huỷ") {
                        isPopupURLFocused = false
                        syncPopupURL()
                    }
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 6)
                    .frame(height: 34)
                }
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 8)
            .overlay(Divider(), alignment: .bottom)

            // Nội dung WebView / StartPage bên trong Pop-up (KHÔNG còn nút phóng to thừa ở dưới!)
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

                // Vạch kéo góc siêu mảnh ở mép dưới phải (không có nút tròn thừa)
                if !tabManager.isFloatingMaximized {
                    CornerResizeLines()
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 2, coordinateSpace: .global)
                                .onChanged { value in
                                    if resizeStartSize == nil {
                                        resizeStartSize = CGSize(width: windowWidth, height: windowHeight)
                                    }
                                    if let start = resizeStartSize {
                                        windowWidth = min(max(272, start.width + value.translation.width), containerSize.width - 16)
                                        windowHeight = min(max(264, start.height + value.translation.height), containerSize.height - 150)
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
            syncPopupURL()
            DispatchQueue.main.async {
                tab.webView.setNeedsLayout()
            }
        }
        .onChange(of: tab.id) { _ in syncPopupURL() }
        .onChange(of: tab.currentURL) { _ in
            if !isPopupURLFocused { syncPopupURL() }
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

    private func syncPopupURL() {
        popupURLText = tab.config.isStartPage ? "" : tab.displayHost
    }
}

/// 2 vạch chéo mảnh tinh tế ở góc dưới phải báo hiệu có thể kéo đổi kích thước.
private struct CornerResizeLines: View {
    var body: some View {
        Canvas { ctx, size in
            var p = Path()
            p.move(to: CGPoint(x: size.width - 12, y: size.height - 4))
            p.addLine(to: CGPoint(x: size.width - 4, y: size.height - 12))
            p.move(to: CGPoint(x: size.width - 7, y: size.height - 4))
            p.addLine(to: CGPoint(x: size.width - 4, y: size.height - 7))
            ctx.stroke(p, with: .color(.secondary.opacity(0.55)), lineWidth: 1.5)
        }
    }
}

/// Bong bóng chat nổi giống Facebook Messenger:
/// Kéo thả tự do khắp màn hình và tự hít mượt vào cạnh trái/phải, chạm 1 lần để bung lại Pop-up.
struct MessengerChatBubbleView: View {
    @ObservedObject var tab: WebViewInstance
    let containerSize: CGSize
    let onRestore: () -> Void
    let onClose: () -> Void

    @State private var position: CGPoint = .zero
    @State private var hasInitializedPosition = false
    @State private var dragTranslation: CGSize = .zero
    @State private var isDragging = false

    private let bubbleSize: CGFloat = 60

    var body: some View {
        let currentX = position.x + dragTranslation.width
        let currentY = position.y + dragTranslation.height

        ZStack(alignment: .topTrailing) {
            // Bong bóng tròn chính
            ZStack {
                if let snapshot = tab.thumbnail, !tab.config.isStartPage {
                    Image(uiImage: snapshot)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: bubbleSize - 6, height: bubbleSize - 6)
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(GlassTheme.neonGradient)
                        .frame(width: bubbleSize - 6, height: bubbleSize - 6)
                    Text(String(tab.displayTitle.prefix(1)).uppercased())
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
            }
            .frame(width: bubbleSize, height: bubbleSize)
            .liquidGlass(tier: .strong, cornerRadius: bubbleSize / 2, borderWidth: 1.6, shadowRadius: 14)
            .overlay(
                Circle()
                    .strokeBorder(GlassTheme.neonGradient, lineWidth: 1.8)
            )
            .scaleEffect(isDragging ? 1.08 : 1.0)
            .contentShape(Circle())
            .onTapGesture {
                onRestore()
            }
            .gesture(
                DragGesture(minimumDistance: 4, coordinateSpace: .global)
                    .onChanged { value in
                        if !isDragging {
                            withAnimation(.spring(response: 0.22, dampingFraction: 0.8)) {
                                isDragging = true
                            }
                        }
                        dragTranslation = value.translation
                    }
                    .onEnded { value in
                        let rawX = position.x + value.translation.width
                        let rawY = position.y + value.translation.height
                        let margin: CGFloat = bubbleSize / 2 + 10
                        let snapX: CGFloat = (rawX < containerSize.width / 2) ? margin : (containerSize.width - margin)
                        let clampedY = min(max(rawY, 80), max(120, containerSize.height - 150))

                        withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                            position = CGPoint(x: snapX, y: clampedY)
                            dragTranslation = .zero
                            isDragging = false
                        }
                    }
            )

            // Nút × nhỏ gọn ở góc trên phải bong bóng để đóng nhanh
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundColor(.white)
                    .frame(width: 22, height: 22)
                    .background(GlassTheme.trafficRed)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.28), radius: 3, y: 1)
                    .frame(width: 32, height: 32)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .offset(x: 9, y: -9)
            .accessibilityLabel("Đóng bong bóng nổi")
        }
        .position(x: currentX, y: currentY)
        .onAppear {
            if !hasInitializedPosition {
                let margin: CGFloat = bubbleSize / 2 + 10
                position = CGPoint(x: containerSize.width - margin, y: max(160, containerSize.height * 0.56))
                hasInitializedPosition = true
            }
        }
        .onChange(of: containerSize) { newSize in
            let margin: CGFloat = bubbleSize / 2 + 10
            let onRight = position.x >= newSize.width / 2
            position = CGPoint(
                x: onRight ? (newSize.width - margin) : margin,
                y: min(max(position.y, 80), max(120, newSize.height - 150))
            )
        }
    }
}
