import SwiftUI

/// Chế độ Đọc (Reader Mode - chuẩn Orion iOS): lọc nội dung sạch, tuỳ chỉnh cỡ chữ, font và màu giấy.
struct ReaderModeView: View {
    let article: ReaderArticle
    @Environment(\.dismiss) private var dismiss

    @State private var fontSize: CGFloat = 17
    @State private var useSerif: Bool = true
    @State private var paperTheme: PaperTheme = .light

    enum PaperTheme: String, CaseIterable, Identifiable {
        case light, sepia, dark
        var id: String { rawValue }

        var background: Color {
            switch self {
            case .light: return Color(.systemBackground)
            case .sepia: return Color(red: 0.97, green: 0.94, blue: 0.87)
            case .dark: return Color(red: 0.09, green: 0.09, blue: 0.11)
            }
        }

        var foreground: Color {
            switch self {
            case .light: return Color(.label)
            case .sepia: return Color(red: 0.24, green: 0.18, blue: 0.12)
            case .dark: return Color(red: 0.91, green: 0.91, blue: 0.93)
            }
        }

        var secondary: Color {
            switch self {
            case .light: return .secondary
            case .sepia: return Color(red: 0.48, green: 0.40, blue: 0.31)
            case .dark: return Color(red: 0.62, green: 0.62, blue: 0.66)
            }
        }

        var label: String {
            switch self {
            case .light: return "Sáng"
            case .sepia: return "Giấy vàng"
            case .dark: return "Tối"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Text(article.siteName.uppercased())
                                .font(.caption.weight(.bold))
                            Text("•")
                            Text("\(article.estimatedMinutes) phút đọc")
                                .font(.caption)
                        }
                        .foregroundColor(paperTheme.secondary)

                        Text(article.title)
                            .font(.system(size: fontSize + 7, weight: .bold, design: useSerif ? .serif : .default))
                            .foregroundColor(paperTheme.foreground)

                        if !article.byline.isEmpty {
                            Text(article.byline)
                                .font(.subheadline)
                                .foregroundColor(paperTheme.secondary)
                        }
                    }

                    Divider()

                    ForEach(Array(article.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                        Text(paragraph)
                            .font(.system(size: fontSize, design: useSerif ? .serif : .default))
                            .lineSpacing(7)
                            .foregroundColor(paperTheme.foreground)
                            .textSelection(.enabled)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 20)
            }
            .background(paperTheme.background.ignoresSafeArea())
            .navigationTitle("Chế độ Đọc")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Section("Màu nền") {
                            ForEach(PaperTheme.allCases) { theme in
                                Button {
                                    paperTheme = theme
                                } label: {
                                    HStack {
                                        Text(theme.label)
                                        if paperTheme == theme {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        }
                        Section("Kiểu chữ") {
                            Button {
                                useSerif = true
                            } label: {
                                Label("Có chân (Serif)", systemImage: useSerif ? "checkmark" : "textformat")
                            }
                            Button {
                                useSerif = false
                            } label: {
                                Label("Không chân (Sans)", systemImage: !useSerif ? "checkmark" : "textformat")
                            }
                        }
                        Section("Cỡ chữ: \(Int(fontSize))pt") {
                            Button("Tăng cỡ chữ (+)") { fontSize = min(28, fontSize + 2) }
                            Button("Giảm cỡ chữ (-)") { fontSize = max(13, fontSize - 2) }
                        }
                    } label: {
                        Label("Tuỳ chỉnh chữ", systemImage: "textformat.size")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }
}
