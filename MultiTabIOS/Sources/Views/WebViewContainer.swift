import SwiftUI
import UIKit
import WebKit

/// Container UIView giữ `WKWebView` cố định, tự đồng bộ frame & `contentInset.bottom`
/// để trang web cuộn qua được thanh điều hướng nổi mà không bị che nút dưới đáy.
final class WebViewHostUIView: UIView {
    weak var hostedWebView: WKWebView?

    func attach(_ webView: WKWebView, bottomInset: CGFloat) {
        if webView.superview !== self {
            webView.removeFromSuperview()
            webView.translatesAutoresizingMaskIntoConstraints = true
            webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            webView.frame = bounds
            addSubview(webView)
        }
        hostedWebView = webView
        webView.isHidden = false
        webView.alpha = 1.0
        if bounds.width > 0 && bounds.height > 0 && webView.frame != bounds {
            webView.frame = bounds
        }
        applyBottomInset(bottomInset, to: webView)
        webView.setNeedsLayout()
        webView.setNeedsDisplay()
    }

    func applyBottomInset(_ bottomInset: CGFloat, to webView: WKWebView) {
        let clamped = max(0, bottomInset)
        if abs(webView.scrollView.contentInset.bottom - clamped) > 0.5 {
            var inset = webView.scrollView.contentInset
            inset.bottom = clamped
            webView.scrollView.contentInset = inset

            var indInset = webView.scrollView.verticalScrollIndicatorInsets
            indInset.bottom = clamped
            webView.scrollView.verticalScrollIndicatorInsets = indInset
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if let webView = hostedWebView, webView.superview === self {
            if webView.frame != bounds {
                webView.frame = bounds
            }
        }
    }
}

struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView
    var bottomInset: CGFloat = 0

    func makeUIView(context: Context) -> WebViewHostUIView {
        let container = WebViewHostUIView()
        container.backgroundColor = .clear
        container.clipsToBounds = true
        container.attach(webView, bottomInset: bottomInset)
        return container
    }

    func updateUIView(_ uiView: WebViewHostUIView, context: Context) {
        uiView.attach(webView, bottomInset: bottomInset)
    }

    static func dismantleUIView(_ uiView: WebViewHostUIView, coordinator: ()) {
        if let webView = uiView.hostedWebView, webView.superview === uiView {
            webView.removeFromSuperview()
        }
        uiView.hostedWebView = nil
    }
}
