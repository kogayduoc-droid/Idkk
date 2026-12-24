import SwiftUI

/// Hệ thống thiết kế Liquid Glass tối giản theo mockup iOS (nền pastel mesh + bề mặt kính mờ nổi + header pastel theo tab).
enum TabPastelPalette {
    static let lightHeaders: [String] = [
        "#FFD9C7", // Đào (Peach)
        "#C9E7D8", // Bạc hà (Mint)
        "#FFE79A", // Vàng bơ (Butter)
        "#D6DCFF"  // Xanh tím nhạt (Periwinkle)
    ]

    static func hex(forIndex index: Int) -> String {
        lightHeaders[abs(index) % lightHeaders.count]
    }

    static func headerColor(hex: String, isPrivate: Bool, colorScheme: ColorScheme) -> Color {
        if isPrivate {
            return colorScheme == .dark
                ? Color(red: 0.24, green: 0.19, blue: 0.42).opacity(0.88)
                : Color(red: 0.84, green: 0.80, blue: 0.98)
        }
        let base = Color(hex: hex) ?? Color(hex: "#D6DCFF")!
        if colorScheme == .dark {
            return base.opacity(0.32)
        }
        return base
    }
}

/// Nền gradient pastel 4 góc lấy trực tiếp từ thiết kế mockup iOS (tự thích ứng Sáng & Tối).
struct PastelMeshBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let radius = max(w, h) * 0.62

            ZStack {
                (colorScheme == .dark
                    ? Color(red: 0.08, green: 0.09, blue: 0.14)
                    : Color(red: 0.914, green: 0.925, blue: 0.961))

                RadialGradient(
                    colors: [
                        Color(hex: "#FFB38A")!.opacity(colorScheme == .dark ? 0.24 : 0.85),
                        .clear
                    ],
                    center: UnitPoint(x: 0.12, y: 0.18),
                    startRadius: 0,
                    endRadius: radius * 0.82
                )

                RadialGradient(
                    colors: [
                        Color(hex: "#8FB8FF")!.opacity(colorScheme == .dark ? 0.28 : 0.88),
                        .clear
                    ],
                    center: UnitPoint(x: 0.92, y: 0.34),
                    startRadius: 0,
                    endRadius: radius * 0.92
                )

                RadialGradient(
                    colors: [
                        Color(hex: "#C79BFF")!.opacity(colorScheme == .dark ? 0.26 : 0.84),
                        .clear
                    ],
                    center: UnitPoint(x: 0.25, y: 0.88),
                    startRadius: 0,
                    endRadius: radius * 0.86
                )

                RadialGradient(
                    colors: [
                        Color(hex: "#7FE0C4")!.opacity(colorScheme == .dark ? 0.22 : 0.82),
                        .clear
                    ],
                    center: UnitPoint(x: 0.85, y: 0.92),
                    startRadius: 0,
                    endRadius: radius * 0.80
                )
            }
        }
        .ignoresSafeArea()
    }
}

/// Bề mặt Liquid Glass: kính mờ ultraThinMaterial + phủ trắng trong + viền sáng cạnh trên + bóng mềm.
struct LiquidGlassModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let cornerRadius: CGFloat
    let borderColor: Color?
    let borderWidth: CGFloat
    let shadowRadius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(
                        colorScheme == .dark
                            ? Color.white.opacity(0.08)
                            : Color.white.opacity(0.42)
                    )
                }
            }
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(
                    borderColor ?? (colorScheme == .dark ? Color.white.opacity(0.24) : Color.white.opacity(0.84)),
                    lineWidth: borderWidth
                )
            }
            .shadow(
                color: colorScheme == .dark
                    ? Color.black.opacity(0.42)
                    : Color(red: 0.118, green: 0.118, blue: 0.275).opacity(0.16),
                radius: shadowRadius,
                x: 0,
                y: shadowRadius * 0.45
            )
    }
}

extension View {
    func liquidGlass(
        cornerRadius: CGFloat = 22,
        borderColor: Color? = nil,
        borderWidth: CGFloat = 1,
        shadowRadius: CGFloat = 12
    ) -> some View {
        modifier(
            LiquidGlassModifier(
                cornerRadius: cornerRadius,
                borderColor: borderColor,
                borderWidth: borderWidth,
                shadowRadius: shadowRadius
            )
        )
    }
}
