import SwiftUI
import UIKit

/// Wrapper UIActivityViewController để chia sẻ liên kết hoặc file PDF chụp toàn trang.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
