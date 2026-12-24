import SwiftUI

/// Cửa sổ "Tab nổi" (Picture-in-Picture Live WebView) theo đúng thiết kế mockup Liquid Glass:
/// nổi phía trên thanh công cụ, có thể kéo di chuyển tự do, hỗ trợ "Đổi tab" và "Mở lớn".
struct FloatingTabPiPView: View {
    @ObservedObject var tabManager: TabManager
    @ObservedObject var tab: WebViewInstance
    let onOpenSettings: (WebViewInstance) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var dragOffset: CGSize = .zero
    @State private var committedOffset: CGSize = .zero

    private var headerColor: Color {
        TabPastelPalette.headerColor(
            hex: tab.config.headerColorHex,
            isPrivate: tab.config.isolationMode == .privateBrowsing,
            colorScheme: colorScheme
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            // Thanh tiêu đề pastel kéo di chuyển được + nút đóng ×
            HStack(spacing: 6) {
                Image(systemName: tab.config.isolationMode.systemImage)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.primary.opacity(0.75))

                Text(tab.displayTitle)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Button {
                    tab.reload()
                } label: {
                    Image(systemName: tab.isLoading ? "xmark" : "arrow.clockwise")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.primary.opacity(0.75))
                        .frame(width: 28, height: 34)
                }
                .buttonStyle(.plain)

                Button {
                    tabManager.closeFloatingTab()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                        .frame(width: 34, height: 36)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đóng tab nổi")
            }
            .padding(.leading, 12)
            .padding(.trailing, 4)
            .frame(height: 38)
            .background(headerColor)
            .gesture(
                DragGesture()
                    .onChanged { value in
                        dragOffset = value.translation
                    }
                    .onEnded { value in
                        committedOffset.width = min(max(committedOffset.width + value.translation.width, -150), 14)
                        committedOffset.height = min(max(committedOffset.height + value.translation.height, -380), 40)
                        dragOffset = .zero
                    }
            )

            // Nội dung WebView sống trực tiếp (hoặc thẻ tóm tắt Trang bắt đầu)
            ZStack(alignment: .top) {
                if tab.config.isStartPage {
                    VStack(spacing: 8) {
                        Spacer()
                        Image(systemName: "sparkles")
                            .font(.title3)
                            .foregroundColor(.accentColor)
                        Text("Xem nhanh \(tab.displayTitle) mà không rời trang.")
                            .font(.system(size: 12, design: .rounded))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                        HStack(spacing: 6) {
                            ForEach(tabManager.bookmarks.prefix(3)) { bm in
                                Button(bm.title) {
                                    tab.load(input: bm.urlString)
                                }
                                .font(.system(size: 10, weight: .semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(bm.tintColor.opacity(0.18))
                                .foregroundColor(bm.tintColor)
                                .clipShape(Capsule())
                            }
                        }
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    WebViewContainer(webView: tab.webView)
                }

                if tab.isLoading {
                    ProgressView(value: max(0.05, tab.estimatedProgress))
                        .progressViewStyle(.linear)
                        .tint(.accentColor)
                }
            }
            .frame(height: 168)

            // Thanh 2 nút Đổi tab | Mở lớn đúng chuẩn mockup
            HStack(spacing: 0) {
                Button {
                    tabManager.cycleFloatingTab()
                } label: {
                    Text("Đổi tab")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, minHeight: 42)
                }
                .buttonStyle(.plain)

                Divider().frame(height: 24)

                Button {
                    tabManager.expandFloatingTab()
                } label: {
                    Text("Mở lớn")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .background(Color.white.opacity(colorScheme == .dark ? 0.08 : 0.35))
                }
                .buttonStyle(.plain)
            }
            .overlay(Divider(), alignment: .top)
        }
        .frame(width: 242)
        .liquidGlass(cornerRadius: 18, shadowRadius: 18)
        .offset(
            x: committedOffset.width + dragOffset.width,
            y: committedOffset.height + dragOffset.height
        )
        .contextMenu {
            Button { onOpenSettings(tab) } label: {
                Label("Cài đặt tab nổi", systemImage: "slider.horizontal.3")
            }
            Button { tabManager.expandFloatingTab() } label: {
                Label("Mở toàn màn hình", systemImage: "arrow.up.left.and.arrow.down.right")
            }
            Button(role: .destructive) { tabManager.closeFloatingTab() } label: {
                Label("Đóng tab nổi", systemImage: "xmark.circle")
            }
        }
    }
}
