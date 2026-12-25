import SwiftUI
import UIKit
import WebKit

/// Container UIView giữ `WKWebView` cố định và ép layout lại tức thì khi chuyển giữa Single / Split / Pop-up
/// để tránh lỗi màn hình đen khi reparenting WebView.
final class WebViewHostUIView: UIView {
    weak var hostedWebView: WKWebView?

    func attach(_ webView: WKWebView) {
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
        webView.setNeedsLayout()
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

    func makeUIView(context: Context) -> WebViewHostUIView {
        let container = WebViewHostUIView()
        container.backgroundColor = .systemBackground
        container.clipsToBounds = true
        container.attach(webView)
        return container
    }

    func updateUIView(_ uiView: WebViewHostUIView, context: Context) {
        uiView.attach(webView)
    }

    static func dismantleUIView(_ uiView: WebViewHostUIView, coordinator: ()) {
        if let webView = uiView.hostedWebView, webView.superview === uiView {
            webView.removeFromSuperview()
        }
        uiView.hostedWebView = nil
    }
}
