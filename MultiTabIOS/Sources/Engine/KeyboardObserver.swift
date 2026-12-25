import Combine
import SwiftUI
import UIKit

/// Theo dõi chiều cao bàn phím iOS để thanh điều hướng không bao giờ bị đẩy lên giữa màn hình che trang web khi nhập liệu trong WKWebView.
@MainActor
final class KeyboardObserver: ObservableObject {
    @Published var height: CGFloat = 0

    var isVisible: Bool {
        height > 0
    }

    private var cancellables: Set<AnyCancellable> = []

    init() {
        NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)
            .merge(with: NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification))
            .receive(on: RunLoop.main)
            .sink { [weak self] notification in
                guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
                    return
                }
                let screenH = UIScreen.main.bounds.height
                let overlap = max(0, screenH - frame.origin.y)
                withAnimation(.easeOut(duration: 0.22)) {
                    self?.height = overlap
                }
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                withAnimation(.easeOut(duration: 0.22)) {
                    self?.height = 0
                }
            }
            .store(in: &cancellables)
    }
}
