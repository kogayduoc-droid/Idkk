import SwiftUI

/// Bảng màu chuẩn Liquid Glass iOS 26.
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

/// 3 cấp độ vật liệu kính lỏng iOS 26 (standard, strong, surface).
enum GlassTier {
    case standard
    case strong
    case surface
}

/// Hình nền hỗ trợ: Ảnh từ thư viện (PhotosPicker), 4 nền kính lỏng tĩnh, và chế độ Chuyển động mượt (Live Mesh).
struct GlassWallpaperView: View {
    let wallpaper: GlassWallpaper
    let isPrivateMode: Bool
    var customImage: UIImage? = nil
    var isAnimated: Bool = false
    var includeOverlay: Bool = true

    @Environment(\.colorScheme) private var colorScheme
    @State private var driftPhase: Bool = false

    private var effectiveWallpaper: GlassWallpaper {
        isPrivateMode ? .privateIndigo : wallpaper
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let maxSide = max(w, h)
            let shiftX: CGFloat = (isAnimated && driftPhase) ? w * 0.10 : -w * 0.06
            let shiftY: CGFloat = (isAnimated && driftPhase) ? h * 0.08 : -h * 0.05

            ZStack {
                if !isPrivateMode, let customImage {
                    Image(uiImage: customImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: w, height: h)
                        .scaleEffect(isAnimated ? (driftPhase ? 1.07 : 1.02) : 1.0)
                        .clipped()
                } else {
                    switch effectiveWallpaper {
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
                            .offset(x: -w * 0.30 + shiftX, y: -h * 0.32 + shiftY)
                        Circle()
                            .fill(Color(hex: "#C4B5FD")!.opacity(0.48))
                            .frame(width: maxSide * 0.78, height: maxSide * 0.78)
                            .blur(radius: 75)
                            .offset(x: w * 0.32 - shiftX, y: -h * 0.16 - shiftY)
                        Circle()
                            .fill(Color(hex: "#BAE6FD")!.opacity(0.70))
                            .frame(width: maxSide * 0.90, height: maxSide * 0.90)
                            .blur(radius: 80)
                            .offset(x: w * 0.12 + shiftX * 0.7, y: h * 0.36 - shiftY * 0.8)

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
                            .offset(x: shiftX, y: -h * 0.25 + shiftY)
                        Circle()
                            .fill(Color(hex: "#64748B")!.opacity(0.40))
                            .frame(width: maxSide * 0.85, height: maxSide * 0.85)
                            .blur(radius: 85)
                            .offset(x: -w * 0.28 - shiftX, y: h * 0.30 - shiftY)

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
                            .offset(x: -w * 0.26 + shiftX, y: -h * 0.26 + shiftY)
                        Circle()
                            .fill(Color(hex: "#14B8A6")!.opacity(0.32))
                            .frame(width: maxSide * 0.75, height: maxSide * 0.75)
                            .blur(radius: 80)
                            .offset(x: w * 0.30 - shiftX, y: h * 0.22 - shiftY)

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
                            .offset(x: -w * 0.22 + shiftX, y: -h * 0.28 + shiftY)
                        Circle()
                            .fill(Color(hex: "#475569")!.opacity(0.32))
                            .frame(width: maxSide * 0.72, height: maxSide * 0.72)
                            .blur(radius: 80)
                            .offset(x: w * 0.28 - shiftX, y: h * 0.28 - shiftY)
                    }
                }

                if includeOverlay {
                    (colorScheme == .dark || effectiveWallpaper.prefersDarkTheme
                        ? Color(hex: "#020617")!.opacity(customImage != nil && !isPrivateMode ? 0.38 : 0.28)
                        : Color.white.opacity(customImage != nil && !isPrivateMode ? 0.14 : 0.12))
                }
            }
            .clipped()
            .onAppear {
                updateAnimationState()
            }
            .onChange(of: isAnimated) { _ in
                updateAnimationState()
            }
        }
        .ignoresSafeArea()
    }

    private func updateAnimationState() {
        if isAnimated {
            withAnimation(.easeInOut(duration: 9.0).repeatForever(autoreverses: true)) {
                driftPhase = true
            }
        } else {
            withAnimation(.easeOut(duration: 0.4)) {
                driftPhase = false
            }
        }
    }
}

/// Hiệu ứng Liquid Glass chuẩn iOS 26:
/// - Trong suốt sâu hơn để ánh sáng nền khúc xạ rõ nét
/// - Lớp bóng gương phản chiếu phía trên (optical top sheen)
/// - Viền phản quang 3D (specular rim gradient sáng góc trên-trái & dưới-phải)
/// - Đổ bóng đa tầng tạo cảm giác thấu kính kính lỏng nổi trên màn hình.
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
                                    ? [Color.white.opacity(0.14), Color.white.opacity(0.04), Color.black.opacity(0.18)]
                                    : [Color.white.opacity(0.56), Color.white.opacity(0.24), Color.white.opacity(0.36)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    case .strong:
                        shape.fill(.regularMaterial)
                        shape.fill(
                            LinearGradient(
                                colors: isDark
                                    ? [Color.white.opacity(0.16), Color(red: 0.08, green: 0.10, blue: 0.15).opacity(0.68)]
                                    : [Color.white.opacity(0.76), Color(hex: "#F8FAFC")!.opacity(0.56)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    case .surface:
                        shape.fill(.ultraThinMaterial)
                        shape.fill(
                            LinearGradient(
                                colors: isDark
                                    ? [Color.white.opacity(0.10), Color.white.opacity(0.03)]
                                    : [Color.white.opacity(0.46), Color.white.opacity(0.22)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    }

                    // Lớp phản chiếu quang học ở nửa trên (iOS 26 specular dome sheen)
                    shape.fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isDark ? 0.16 : 0.42),
                                Color.white.opacity(0.0)
                            ],
                            startPoint: .top,
                            endPoint: .center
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
                    // Viền phản quang 3D chuẩn Liquid Glass iOS 26
                    shape.strokeBorder(
                        LinearGradient(
                            colors: isDark
                                ? [
                                    Color.white.opacity(0.46),
                                    Color.white.opacity(0.12),
                                    Color.white.opacity(0.05),
                                    Color.white.opacity(0.24)
                                ]
                                : [
                                    Color.white.opacity(0.96),
                                    Color.white.opacity(0.42),
                                    Color.white.opacity(0.24),
                                    Color.white.opacity(0.78)
                                ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: borderWidth
                    )
                }
            }
            .shadow(
                color: isDark
                    ? Color.black.opacity(tier == .surface ? 0.34 : 0.56)
                    : Color(hex: "#0F172A")!.opacity(tier == .surface ? 0.08 : 0.15),
                radius: shadowRadius,
                x: 0,
                y: shadowRadius * 0.42
            )
            .shadow(
                color: isDark
                    ? Color.black.opacity(0.22)
                    : Color(hex: "#0F172A")!.opacity(0.05),
                radius: 2,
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
