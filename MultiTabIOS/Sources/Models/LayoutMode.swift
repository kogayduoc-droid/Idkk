import Foundation

/// Chế độ hiển thị các tab trên màn hình
enum LayoutMode: String, Codable, CaseIterable, Identifiable {
    case single
    case splitVertical
    case grid2x2
    case grid2x3

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .single: return "1 Tab (Toàn màn hình)"
        case .splitVertical: return "Chia đôi (2 Tab)"
        case .grid2x2: return "Lưới 2×2 (4 Tab)"
        case .grid2x3: return "Lưới 2×3 (6 Tab)"
        }
    }

    var shortLabel: String {
        switch self {
        case .single: return "1 Tab"
        case .splitVertical: return "2 Tab"
        case .grid2x2: return "4 Tab"
        case .grid2x3: return "6 Tab"
        }
    }

    var systemImage: String {
        switch self {
        case .single: return "rectangle"
        case .splitVertical: return "rectangle.split.1x2"
        case .grid2x2: return "square.grid.2x2"
        case .grid2x3: return "square.grid.3x2"
        }
    }

    var columns: Int {
        switch self {
        case .single, .splitVertical: return 1
        case .grid2x2, .grid2x3: return 2
        }
    }

    var maxVisibleTiles: Int {
        switch self {
        case .single: return 1
        case .splitVertical: return 2
        case .grid2x2: return 4
        case .grid2x3: return 6
        }
    }
}
