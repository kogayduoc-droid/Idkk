import Combine
import SwiftUI
import UIKit

/// Theo dõi chiều cao bàn phím chính xác theo toạ độ `UIWindow` (trừ đúng phần safeArea đáy vật lý của máy)
/// để thanh điều hướng luôn đẩy lên sát mép trên bàn phím mượt mà trên mọi iPhone/iPad & mọi hướng xoay.
@MainActor
final class KeyboardObserver: ObservableObject {
    @Published var height: CGFloat = 0
    @Published var effectiveHeight: CGFloat = 0
    @Published var animationDuration: Double = 0.25

    var isVisible: Bool {
        height > 20
    }

    private var cancellables: Set<AnyCancellable> = []

    init() {
        NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)
            .merge(with: NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification))
            .receive(on: RunLoop.main)
            .sink { [weak self] notification in
                self?.handleKeyboardFrameNotification(notification)
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)
            .merge(with: NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification))
            .receive(on: RunLoop.main)
            .sink { [weak self] notification in
                let duration = (notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.25
                withAnimation(.easeOut(duration: max(0.16, duration))) {
                    self?.animationDuration = duration
                    self?.height = 0
                    self?.effectiveHeight = 0
                }
            }
            .store(in: &cancellables)
    }

    private func handleKeyboardFrameNotification(_ notification: Notification) {
        guard let endFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
            return
        }
        let duration = (notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double) ?? 0.25

        let keyWindow = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })
            ?? UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first

        let windowHeight = keyWindow?.bounds.height ?? UIScreen.main.bounds.height
        let bottomSafeInset = keyWindow?.safeAreaInsets.bottom ?? 0
        let frameInWindow = keyWindow?.convert(endFrame, from: nil) ?? endFrame
        let rawOverlap = max(0, windowHeight - frameInWindow.origin.y)
        let effective = rawOverlap > 20 ? max(0, rawOverlap - bottomSafeInset) : 0

        withAnimation(.easeOut(duration: max(0.16, duration))) {
            self.animationDuration = duration
            self.height = rawOverlap
            self.effectiveHeight = effective
        }
    }
}
