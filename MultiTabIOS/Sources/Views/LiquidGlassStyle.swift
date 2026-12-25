import SwiftUI

/// Bảng màu Liquid Glass thuần Tím sang trọng (chỉ giữ sắc tím, loại bỏ toàn bộ viền cam/hồng đa sắc).
enum GlassTheme {
    static func accent(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color(hex: "#A855F7")! : Color(hex: "#7C3AED")!
    }

    static let neonPurple = Color(hex: "#9333EA")!
    static let neonLightPurple = Color(hex: "#C084FC")!
    static let neonDeepPurple = Color(hex: "#2E1065")!
    static let neonOrange = Color(hex: "#9333EA")!
    static let neonWarmAmber = Color(hex: "#C084FC")!

    static func purpleBorder(for colorScheme: ColorScheme, active: Bool = false) -> Color {
        if active {
            return colorScheme == .dark ? Color(hex: "#C084FC")!.opacity(0.90) : Color(hex: "#7C3AED")!.opacity(0.88)
        }
        return colorScheme == .dark ? Color(hex: "#A855F7")!.opacity(0.45) : Color(hex: "#7C3AED")!.opacity(0.32)
    }

    static var neonGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "#C084FC")!, Color(hex: "#9333EA")!, Color(hex: "#7C3AED")!],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static let privateAccent = Color(hex: "#A855F7")!
    static let starAmber = Color(hex: "#FBBF24")!
    static let trafficRed = Color(hex: "#F43F5E")!
    static let trafficYellow = Color(hex: "#FBBF24")!
    static let trafficGreen = Color(hex: "#10B981")!
}

enum TabPastelPalette {
    static let lightHeaders: [String] = [
        "#8B5CF6",
        "#F97316",
        "#EC4899",
        "#6366F1",
        "#FB923C",
        "#0EA5E9"
    ]

    static func hex(forIndex index: Int) -> String {
        lightHeaders[abs(index) % lightHeaders.count]
    }
}

/// 3 cấp độ kính lỏng iOS 26 có phản chiếu bóng mượt (glossy highlights).
enum GlassTier {
    case standard
    case strong
    case surface
}

/// Hình nền hỗ trợ: Ảnh tĩnh, Ảnh động GIF, Video lặp từ Thư viện hoặc 5 chủ đề kính lỏng.
struct GlassWallpaperView: View {
    let wallpaper: GlassWallpaper
    let isPrivateMode: Bool
    var customMediaType: CustomWallpaperMediaType = .none
    var customImage: UIImage? = nil
    var customGIFData: Data? = nil
    var customVideoURL: URL? = nil
    var includeOverlay: Bool = true

    @Environment(\.colorScheme) private var colorScheme

    private var effectiveWallpaper: GlassWallpaper {
        isPrivateMode ? .privateIndigo : wallpaper
    }

    private var hasCustomMedia: Bool {
        guard !isPrivateMode else { return false }
        switch customMediaType {
        case .image: return customImage != nil
        case .gif: return customGIFData != nil
        case .video: return customVideoURL != nil
        case .none: return false
        }
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let maxSide = max(w, h)

            ZStack {
                if !isPrivateMode, customMediaType == .video, let videoURL = customVideoURL {
                    VideoWallpaperView(url: videoURL)
                        .frame(width: w, height: h)
                        .clipped()
                } else if !isPrivateMode, customMediaType == .gif, let gifData = customGIFData {
                    AnimatedGIFView(data: gifData)
                        .frame(width: w, height: h)
                        .clipped()
                } else if !isPrivateMode, customMediaType == .image, let customImage {
                    Image(uiImage: customImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: w, height: h)
                        .clipped()
                } else {
                    switch effectiveWallpaper {
                    case .neonSunset:
                        LinearGradient(
                            colors: [
                                Color(hex: "#120622")!,
                                Color(hex: "#230B3E")!,
                                Color(hex: "#190B24")!
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color(hex: "#7C3AED")!.opacity(0.88), Color(hex: "#4C1D95")!.opacity(0.35), .clear],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: maxSide * 0.52
                                )
                            )
                            .frame(width: maxSide * 0.95, height: maxSide * 0.95)
                            .blur(radius: 55)
                            .offset(x: -w * 0.28, y: -h * 0.30)

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color(hex: "#FB923C")!.opacity(0.85), Color(hex: "#EA580C")!.opacity(0.45), .clear],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: maxSide * 0.48
                                )
                            )
                            .frame(width: maxSide * 0.88, height: maxSide * 0.88)
                            .blur(radius: 60)
                            .offset(x: w * 0.32, y: h * 0.22)

                        Circle()
                            .fill(Color(hex: "#C026D3")!.opacity(0.45))
                            .frame(width: maxSide * 0.72, height: maxSide * 0.72)
                            .blur(radius: 75)
                            .offset(x: w * 0.14, y: -h * 0.12)

                        Circle()
                            .fill(Color(hex: "#FDBA74")!.opacity(0.32))
                            .frame(width: maxSide * 0.55, height: maxSide * 0.55)
                            .blur(radius: 65)
                            .offset(x: -w * 0.24, y: h * 0.36)

                    case .lightSilk:
                        LinearGradient(
                            colors: [Color(hex: "#F8FAFC")!, Color(hex: "#E2E8F0")!, Color(hex: "#EEF2FF")!],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        Circle()
                            .fill(Color(hex: "#93C5FD")!.opacity(0.65))
                            .frame(width: maxSide * 0.85, height: maxSide * 0.85)
                            .blur(radius: 70)
                            .offset(x: -w * 0.30, y: -h * 0.32)
                        Circle()
                            .fill(Color(hex: "#C4B5FD")!.opacity(0.48))
                            .frame(width: maxSide * 0.78, height: maxSide * 0.78)
                            .blur(radius: 75)
                            .offset(x: w * 0.32, y: -h * 0.16)
                        Circle()
                            .fill(Color(hex: "#BAE6FD")!.opacity(0.70))
                            .frame(width: maxSide * 0.90, height: maxSide * 0.90)
                            .blur(radius: 80)
                            .offset(x: w * 0.12, y: h * 0.36)

                    case .oceanMist:
                        LinearGradient(
                            colors: [Color(hex: "#DBE4EE")!, Color(hex: "#B8C6D8")!, Color(hex: "#9AAABD")!],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        Circle()
                            .fill(Color.white.opacity(0.82))
                            .frame(width: maxSide * 0.85, height: maxSide * 0.85)
                            .blur(radius: 75)
                            .offset(x: 0, y: -h * 0.25)
                        Circle()
                            .fill(Color(hex: "#64748B")!.opacity(0.40))
                            .frame(width: maxSide * 0.85, height: maxSide * 0.85)
                            .blur(radius: 85)
                            .offset(x: -w * 0.28, y: h * 0.30)

                    case .darkAurora:
                        LinearGradient(
                            colors: [Color(hex: "#0B1120")!, Color(hex: "#0F172A")!, Color(hex: "#090D16")!],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        Circle()
                            .fill(Color(hex: "#2563EB")!.opacity(0.42))
                            .frame(width: maxSide * 0.80, height: maxSide * 0.80)
                            .blur(radius: 80)
                            .offset(x: -w * 0.26, y: -h * 0.26)
                        Circle()
                            .fill(Color(hex: "#14B8A6")!.opacity(0.32))
                            .frame(width: maxSide * 0.75, height: maxSide * 0.75)
                            .blur(radius: 80)
                            .offset(x: w * 0.30, y: h * 0.22)

                    case .privateIndigo:
                        LinearGradient(
                            colors: [Color(hex: "#0A0C14")!, Color(hex: "#111626")!, Color(hex: "#07090F")!],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        Circle()
                            .fill(Color(hex: "#6366F1")!.opacity(0.36))
                            .frame(width: maxSide * 0.78, height: maxSide * 0.78)
                            .blur(radius: 80)
                            .offset(x: -w * 0.22, y: -h * 0.28)
                        Circle()
                            .fill(Color(hex: "#475569")!.opacity(0.32))
                            .frame(width: maxSide * 0.72, height: maxSide * 0.72)
                            .blur(radius: 80)
                            .offset(x: w * 0.28, y: h * 0.28)
                    }
                }

                if includeOverlay {
                    (colorScheme == .dark || effectiveWallpaper.prefersDarkTheme
                        ? Color(hex: "#090412")!.opacity(hasCustomMedia ? 0.30 : 0.16)
                        : Color.white.opacity(hasCustomMedia ? 0.12 : 0.10))
                }
            }
            .clipped()
        }
        .ignoresSafeArea()
    }
}

/// Hiệu ứng Liquid Glass bóng mượt với viền thuần tím tinh tế.
struct LiquidGlassModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let tier: GlassTier
    let cornerRadius: CGFloat
    let borderColor: Color?
    let borderWidth: CGFloat
    let shadowRadius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let isDark = colorScheme == .dark

        content
            .background {
                ZStack {
                    switch tier {
                    case .standard:
                        shape.fill(.ultraThinMaterial)
                        shape.fill(
                            LinearGradient(
                                colors: isDark
                                    ? [
                                        Color(hex: "#9333EA")!.opacity(0.14),
                                        Color.white.opacity(0.05),
                                        Color(hex: "#6B21A8")!.opacity(0.12)
                                    ]
                                    : [
                                        Color.white.opacity(0.68),
                                        Color(hex: "#FAF5FF")!.opacity(0.42),
                                        Color(hex: "#E9D5FF")!.opacity(0.18)
                                    ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    case .strong:
                        shape.fill(.regularMaterial)
                        shape.fill(
                            LinearGradient(
                                colors: isDark
                                    ? [
                                        Color(hex: "#3B0764")!.opacity(0.45),
                                        Color(red: 0.08, green: 0.06, blue: 0.14).opacity(0.74),
                                        Color(hex: "#581C87")!.opacity(0.32)
                                    ]
                                    : [
                                        Color.white.opacity(0.84),
                                        Color(hex: "#FAF5FF")!.opacity(0.70)
                                    ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    case .surface:
                        shape.fill(.ultraThinMaterial)
                        shape.fill(
                            LinearGradient(
                                colors: isDark
                                    ? [Color(hex: "#7C3AED")!.opacity(0.12), Color.white.opacity(0.04)]
                                    : [Color.white.opacity(0.56), Color(hex: "#F3E8FF")!.opacity(0.24)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    }

                    // Phản chiếu bóng gương nhẹ ở nửa trên (glossy liquid highlight)
                    shape.fill(
                        LinearGradient(
                            stops: [
                                .init(color: Color.white.opacity(isDark ? 0.24 : 0.56), location: 0.0),
                                .init(color: Color.white.opacity(isDark ? 0.05 : 0.14), location: 0.24),
                                .init(color: Color.clear, location: 0.55)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .padding(1)
                }
            }
            .clipShape(shape)
            .overlay {
                if let borderColor {
                    shape.strokeBorder(borderColor, lineWidth: borderWidth)
                } else {
                    // Chỉ để viền màu tím thuần nhất
                    shape.strokeBorder(
                        GlassTheme.purpleBorder(for: colorScheme, active: false),
                        lineWidth: borderWidth
                    )
                }
            }
            .shadow(
                color: isDark
                    ? Color(hex: "#1E0538")!.opacity(tier == .surface ? 0.42 : 0.60)
                    : Color(hex: "#3B0764")!.opacity(tier == .surface ? 0.08 : 0.14),
                radius: shadowRadius,
                x: 0,
                y: shadowRadius * 0.42
            )
            .shadow(
                color: isDark
                    ? Color(hex: "#9333EA")!.opacity(0.12)
                    : Color(hex: "#9333EA")!.opacity(0.08),
                radius: 4,
                x: 0,
                y: 1
            )
    }
}

extension View {
    func liquidGlass(
        tier: GlassTier = .standard,
        cornerRadius: CGFloat = 24,
        borderColor: Color? = nil,
        borderWidth: CGFloat = 1,
        shadowRadius: CGFloat = 14
    ) -> some View {
        modifier(
            LiquidGlassModifier(
                tier: tier,
                cornerRadius: cornerRadius,
                borderColor: borderColor,
                borderWidth: borderWidth,
                shadowRadius: shadowRadius
            )
        )
    }
}
