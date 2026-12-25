import SwiftUI

/// Bảng màu Liquid Glass Neon (tím sâu & cam ấm rực rỡ, độ tương phản cao, phản chiếu bóng mượt).
enum GlassTheme {
    static func accent(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color(hex: "#FB923C")! : Color(hex: "#7C3AED")!
    }

    static let neonPurple = Color(hex: "#7C3AED")!
    static let neonDeepPurple = Color(hex: "#2E1065")!
    static let neonOrange = Color(hex: "#F97316")!
    static let neonWarmAmber = Color(hex: "#FDBA74")!

    static var neonGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "#8B5CF6")!, Color(hex: "#EC4899")!, Color(hex: "#F97316")!],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static let privateAccent = Color(hex: "#818CF8")!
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

/// Hình nền hỗ trợ: Ảnh từ thư viện, 5 chủ đề kính lỏng (nổi bật Tím Cam Neon) và chế độ Chuyển động mượt.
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
                    case .neonSunset:
                        // Bảng màu Tím sâu + Cam ấm rực rỡ theo prompt Liquid Glass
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
                            .offset(x: -w * 0.28 + shiftX, y: -h * 0.30 + shiftY)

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
                            .offset(x: w * 0.32 - shiftX, y: h * 0.22 - shiftY)

                        Circle()
                            .fill(Color(hex: "#C026D3")!.opacity(0.45))
                            .frame(width: maxSide * 0.72, height: maxSide * 0.72)
                            .blur(radius: 75)
                            .offset(x: w * 0.14 + shiftX * 0.6, y: -h * 0.12 - shiftY * 0.5)

                        Circle()
                            .fill(Color(hex: "#FDBA74")!.opacity(0.32))
                            .frame(width: maxSide * 0.55, height: maxSide * 0.55)
                            .blur(radius: 65)
                            .offset(x: -w * 0.24 - shiftX * 0.5, y: h * 0.36 + shiftY * 0.6)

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
                        ? Color(hex: "#090412")!.opacity(customImage != nil && !isPrivateMode ? 0.36 : 0.16)
                        : Color.white.opacity(customImage != nil && !isPrivateMode ? 0.14 : 0.10))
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

/// Hiệu ứng Liquid Glass bóng mượt (frosted glass + glossy highlights + subtle neon purple/orange reflections + soft depth).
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
                                        Color(hex: "#A855F7")!.opacity(0.14),
                                        Color.white.opacity(0.06),
                                        Color(hex: "#F97316")!.opacity(0.11)
                                    ]
                                    : [
                                        Color.white.opacity(0.62),
                                        Color.white.opacity(0.28),
                                        Color(hex: "#FDBA74")!.opacity(0.16)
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
                                        Color(red: 0.08, green: 0.06, blue: 0.14).opacity(0.72),
                                        Color(hex: "#7C2D12")!.opacity(0.28)
                                    ]
                                    : [
                                        Color.white.opacity(0.80),
                                        Color(hex: "#FAF5FF")!.opacity(0.66)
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
                                    : [Color.white.opacity(0.50), Color.white.opacity(0.24)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    }

                    // Phản chiếu bóng gương sắc nét ở nửa trên (glossy liquid highlight)
                    shape.fill(
                        LinearGradient(
                            stops: [
                                .init(color: Color.white.opacity(isDark ? 0.28 : 0.58), location: 0.0),
                                .init(color: Color.white.opacity(isDark ? 0.06 : 0.16), location: 0.24),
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
                    // Viền phản quang 3D pha ánh tím sâu & cam ấm tinh tế
                    shape.strokeBorder(
                        LinearGradient(
                            colors: isDark
                                ? [
                                    Color.white.opacity(0.58),
                                    Color(hex: "#C084FC")!.opacity(0.32),
                                    Color.white.opacity(0.10),
                                    Color(hex: "#FB923C")!.opacity(0.42)
                                ]
                                : [
                                    Color.white.opacity(0.98),
                                    Color(hex: "#E9D5FF")!.opacity(0.65),
                                    Color.white.opacity(0.35),
                                    Color(hex: "#FED7AA")!.opacity(0.75)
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
                    ? Color(hex: "#1E0538")!.opacity(tier == .surface ? 0.45 : 0.65)
                    : Color(hex: "#1E1B4B")!.opacity(tier == .surface ? 0.08 : 0.14),
                radius: shadowRadius,
                x: 0,
                y: shadowRadius * 0.42
            )
            .shadow(
                color: isDark
                    ? Color(hex: "#F97316")!.opacity(0.10)
                    : Color.white.opacity(0.25),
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
