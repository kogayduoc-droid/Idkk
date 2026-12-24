import SwiftUI
import UIKit
import WebKit

/// Container UIView giữ `WKWebView` cố định bằng AutoLayout và hỗ trợ chuyển mượt giữa Single Mode & Grid Mode mà không tải lại trang.
final class WebViewHostUIView: UIView {
    weak var hostedWebView: WKWebView?

    func attach(_ webView: WKWebView) {
        if webView.superview === self {
            return
        }
        webView.removeFromSuperview()
        webView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(webView)
        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(equalTo: leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: trailingAnchor),
            webView.topAnchor.constraint(equalTo: topAnchor),
            webView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        hostedWebView = webView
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
        // Chỉ tách nếu webView vẫn đang nằm trong container này (tránh ngắt khi đã chuyển sang mode khác)
        if let webView = uiView.hostedWebView, webView.superview === uiView {
            webView.removeFromSuperview()
        }
    }
}
