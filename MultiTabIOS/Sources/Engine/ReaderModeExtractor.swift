import Foundation
import WebKit

/// Nội dung bài viết đã được làm sạch cho Chế độ Đọc (Reader Mode - kiểu Orion iOS).
struct ReaderArticle: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let siteName: String
    let byline: String
    let paragraphs: [String]
    let urlString: String

    var wordCount: Int {
        paragraphs.reduce(0) { $0 + $1.split(whereSeparator: \.isWhitespace).count }
    }

    var estimatedMinutes: Int {
        max(1, Int(ceil(Double(wordCount) / 220.0)))
    }
}

enum ReaderModeExtractor {
    private static let extractionJS = """
    (function() {
        var title = (document.querySelector('h1') && document.querySelector('h1').innerText.trim()) || document.title || '';
        var siteMeta = document.querySelector('meta[property="og:site_name"]');
        var siteName = (siteMeta && siteMeta.content) || location.hostname.replace(/^www\\./, '');
        var authorMeta = document.querySelector('meta[name="author"], [rel="author"], .author, .byline');
        var byline = authorMeta ? (authorMeta.content || authorMeta.innerText || '').trim() : '';

        var root = document.querySelector('article') || document.querySelector('main') || document.querySelector('[role="main"]') || document.body;
        var clone = root.cloneNode(true);
        var junk = clone.querySelectorAll('script, style, nav, header, footer, aside, form, iframe, noscript, svg, button, [aria-hidden="true"], .ads, .advertisement, .comments, #comments');
        junk.forEach(function(n) { n.remove(); });

        var blocks = [];
        var seen = new Set();
        clone.querySelectorAll('h2, h3, p, blockquote, li').forEach(function(el) {
            var text = (el.innerText || '').replace(/\\s+/g, ' ').trim();
            if (text.length >= 25 && !seen.has(text)) {
                seen.add(text);
                blocks.push(text);
            }
        });

        if (blocks.length === 0) {
            var raw = (clone.innerText || '').split(/\\n+/).map(function(s) { return s.trim(); }).filter(function(s) { return s.length >= 25; });
            blocks = raw.slice(0, 120);
        }

        return JSON.stringify({
            title: title,
            siteName: siteName,
            byline: byline.slice(0, 120),
            paragraphs: blocks.slice(0, 200),
            urlString: location.href
        });
    })();
    """

    @MainActor
    static func extract(from webView: WKWebView) async -> ReaderArticle? {
        do {
            let result = try await webView.evaluateJavaScript(extractionJS)
            guard let jsonString = result as? String,
                  let data = jsonString.data(using: .utf8),
                  let dict = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return nil
            }
            let title = (dict["title"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let siteName = (dict["siteName"] as? String) ?? ""
            let byline = (dict["byline"] as? String) ?? ""
            let paragraphs = (dict["paragraphs"] as? [String]) ?? []
            let urlString = (dict["urlString"] as? String) ?? webView.url?.absoluteString ?? ""
            guard !paragraphs.isEmpty else { return nil }
            return ReaderArticle(
                title: title.isEmpty ? siteName : title,
                siteName: siteName,
                byline: byline,
                paragraphs: paragraphs,
                urlString: urlString
            )
        } catch {
            return nil
        }
    }
}
