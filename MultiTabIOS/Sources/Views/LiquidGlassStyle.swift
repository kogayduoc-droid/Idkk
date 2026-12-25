import SwiftUI

/// Bảng màu và bề mặt kính lỏng chuẩn GlassWeb Liquid Glass iOS 26.
enum GlassTheme {
    static func accent(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color(hex: "#60A5FA")! : Color(hex: "#2563EB")!
    }

    static let privateAccent = Color(hex: "#6366F1")!
    static let starAmber = Color(hex: "#F59E0B")!
    static let trafficRed = Color(hex: "#F43F5E")!
    static let trafficYellow = Color(hex: "#FBBF24")!
    static let trafficGreen = Color(hex: "#10B981")!
}

/// Giữ tương thích với màu nhận diện tab đã lưu.
enum TabPastelPalette {
    static let lightHeaders: [String] = [
        "#2563EB",
        "#0EA5E9",
        "#4F46E5",
        "#0D9488",
        "#6366F1",
        "#334155"
    ]

    static func hex(forIndex index: Int) -> String {
        lightHeaders[abs(index) % lightHeaders.count]
    }
}

/// 3 cấp độ kính lỏng giống hệt `.glass`, `.glass-strong`, `.glass-surface` của GlassWeb iOS 26.
enum GlassTier {
    case standard
    case strong
    case surface
}

/// Hình nền động 4 chủ đề (Lụa Kính, Sương Biển, Cực Quang Đêm, Kính Khói) có thể dùng làm nền toàn màn hình hoặc swatch chọn nền.
struct GlassWallpaperView: View {
    let wallpaper: GlassWallpaper
    let isPrivateMode: Bool
    var includeOverlay: Bool = true

    @Environment(\.colorScheme) private var colorScheme

    private var effectiveWallpaper: GlassWallpaper {
        isPrivateMode ? .privateIndigo : wallpaper
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let maxSide = max(w, h)

            ZStack {
                switch effectiveWallpaper {
                case .lightSilk:
                    LinearGradient(
                        colors: [Color(hex: "#F8FAFC")!, Color(hex: "#E2E8F0")!, Color(hex: "#EEF2FF")!],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RadialGradient(
                        colors: [Color(hex: "#93C5FD")!.opacity(0.65), .clear],
                        center: UnitPoint(x: 0.18, y: 0.18),
                        startRadius: 0,
                        endRadius: maxSide * 0.58
                    )
                    RadialGradient(
                        colors: [Color(hex: "#C4B5FD")!.opacity(0.42), .clear],
                        center: UnitPoint(x: 0.84, y: 0.28),
                        startRadius: 0,
                        endRadius: maxSide * 0.56
                    )
                    RadialGradient(
                        colors: [Color(hex: "#BAE6FD")!.opacity(0.68), .clear],
                        center: UnitPoint(x: 0.62, y: 0.88),
                        startRadius: 0,
                        endRadius: maxSide * 0.62
                    )

                case .oceanMist:
                    LinearGradient(
                        colors: [Color(hex: "#DBE4EE")!, Color(hex: "#B8C6D8")!, Color(hex: "#9AAABD")!],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    RadialGradient(
                        colors: [Color.white.opacity(0.82), .clear],
                        center: UnitPoint(x: 0.50, y: 0.24),
                        startRadius: 0,
                        endRadius: maxSide * 0.55
                    )
                    RadialGradient(
                        colors: [Color(hex: "#94A3B8")!.opacity(0.48), .clear],
                        center: UnitPoint(x: 0.20, y: 0.80),
                        startRadius: 0,
                        endRadius: maxSide * 0.58
                    )

                case .darkAurora:
                    LinearGradient(
                        colors: [Color(hex: "#0B1120")!, Color(hex: "#0F172A")!, Color(hex: "#090D16")!],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RadialGradient(
                        colors: [Color(hex: "#2563EB")!.opacity(0.36), .clear],
                        center: UnitPoint(x: 0.22, y: 0.24),
                        startRadius: 0,
                        endRadius: maxSide * 0.55
                    )
                    RadialGradient(
                        colors: [Color(hex: "#14B8A6")!.opacity(0.26), .clear],
                        center: UnitPoint(x: 0.82, y: 0.68),
                        startRadius: 0,
                        endRadius: maxSide * 0.52
                    )

                case .privateIndigo:
                    LinearGradient(
                        colors: [Color(hex: "#0A0C14")!, Color(hex: "#111626")!, Color(hex: "#07090F")!],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RadialGradient(
                        colors: [Color(hex: "#6366F1")!.opacity(0.32), .clear],
                        center: UnitPoint(x: 0.25, y: 0.20),
                        startRadius: 0,
                        endRadius: maxSide * 0.55
                    )
                    RadialGradient(
                        colors: [Color(hex: "#475569")!.opacity(0.30), .clear],
                        center: UnitPoint(x: 0.80, y: 0.78),
                        startRadius: 0,
                        endRadius: maxSide * 0.50
                    )
                }

                if includeOverlay {
                    (colorScheme == .dark || effectiveWallpaper.prefersDarkTheme
                        ? Color(hex: "#020617")!.opacity(0.32)
                        : Color.white.opacity(0.16))
                }
            }
        }
        .ignoresSafeArea()
    }
}

/// Modifier tạo hiệu ứng Liquid Glass iOS 26 với viền sáng phản quang phía trên và đổ bóng mềm.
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
                                    ? [Color(red: 0.11, green: 0.13, blue: 0.18).opacity(0.68), Color(red: 0.06, green: 0.08, blue: 0.12).opacity(0.56)]
                                    : [Color.white.opacity(0.72), Color.white.opacity(0.46)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    case .strong:
                        shape.fill(.regularMaterial)
                        shape.fill(
                            LinearGradient(
                                colors: isDark
                                    ? [Color(red: 0.09, green: 0.11, blue: 0.16).opacity(0.86), Color(red: 0.06, green: 0.07, blue: 0.11).opacity(0.80)]
                                    : [Color.white.opacity(0.86), Color(hex: "#F8FAFC")!.opacity(0.76)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    case .surface:
                        shape.fill(.thinMaterial)
                        shape.fill(
                            isDark
                                ? Color(red: 0.09, green: 0.11, blue: 0.15).opacity(0.54)
                                : Color.white.opacity(0.54)
                        )
                    }
                }
            }
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(
                    borderColor ?? (isDark ? Color.white.opacity(0.16) : Color.white.opacity(0.76)),
                    lineWidth: borderWidth
                )
            }
            .shadow(
                color: isDark
                    ? Color.black.opacity(tier == .surface ? 0.32 : 0.56)
                    : Color(hex: "#0F172A")!.opacity(tier == .surface ? 0.09 : 0.14),
                radius: shadowRadius,
                x: 0,
                y: shadowRadius * 0.42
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
