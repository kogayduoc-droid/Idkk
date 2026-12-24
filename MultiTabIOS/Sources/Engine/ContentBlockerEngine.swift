import Foundation
import WebKit

/// Bộ chặn quảng cáo & trình theo dõi gốc WebKit (`WKContentRuleList`), hoạt động không tốn CPU JS giống Orion iOS.
@MainActor
final class ContentBlockerEngine: ObservableObject {
    static let shared = ContentBlockerEngine()

    @Published private(set) var compiledRuleList: WKContentRuleList?
    @Published private(set) var isReady = false

    private let ruleIdentifier = "com.multitab.ios.adtracker.rules.v1"

    private init() {
        compileIfNeeded()
    }

    func compileIfNeeded() {
        guard compiledRuleList == nil else { return }
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: ruleIdentifier,
            encodedContentRuleList: Self.rulesJSON
        ) { [weak self] ruleList, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.compiledRuleList = ruleList
                self.isReady = (ruleList != nil)
            }
        }
    }

    func apply(enabled: Bool, to userContentController: WKUserContentController) {
        userContentController.removeAllContentRuleLists()
        if enabled, let compiledRuleList {
            userContentController.add(compiledRuleList)
        }
    }

    /// Danh sách luật chặn quảng cáo & tracker phổ biến (tuân thủ cú pháp JSON Safari Content Blocker)
    private static let rulesJSON: String = {
        let blockedDomains: [String] = [
            "doubleclick\\.net",
            "googlesyndication\\.com",
            "googleadservices\\.com",
            "google-analytics\\.com",
            "googletagmanager\\.com",
            "googletagservices\\.com",
            "pagead2\\.googlesyndication\\.com",
            "adservice\\.google\\.",
            "connect\\.facebook\\.net/signals",
            "an\\.facebook\\.com",
            "adnxs\\.com",
            "taboola\\.com",
            "outbrain\\.com",
            "criteo\\.com",
            "criteo\\.net",
            "amazon-adsystem\\.com",
            "pubmatic\\.com",
            "rubiconproject\\.com",
            "scorecardresearch\\.com",
            "hotjar\\.com",
            "mixpanel\\.com",
            "cdn\\.segment\\.com",
            "adsrvr\\.org",
            "moatads\\.com",
            "quantserve\\.com",
            "mgid\\.com",
            "popads\\.net",
            "propellerads\\.com",
            "exoclick\\.com",
            "adsterra\\.com",
            "clarity\\.ms",
            "ads\\.tiktok\\.com",
            "analytics\\.tiktok\\.com",
            "ads-twitter\\.com",
            "static\\.ads-twitter\\.com",
            "bat\\.bing\\.com",
            "openx\\.net",
            "casalemedia\\.com",
            "sharethrough\\.com",
            "mediavine\\.com",
            "adcolony\\.com",
            "applovin\\.com",
            "chartbeat\\.net",
            "newrelic\\.com",
            "nr-data\\.net",
            "branch\\.io",
            "adjust\\.com",
            "appsflyer\\.com"
        ]

        let networkRules: [[String: Any]] = blockedDomains.map { pattern in
            [
                "trigger": [
                    "url-filter": "^https?://([^/]+\\.)?\(pattern)",
                    "load-type": ["third-party"]
                ],
                "action": [
                    "type": "block"
                ]
            ]
        }

        // Ẩn một số khung quảng cáo phổ biến bằng CSS native của WebKit
        let cosmeticRule: [String: Any] = [
            "trigger": [
                "url-filter": ".*"
            ],
            "action": [
                "type": "css-display-none",
                "selector": "ins.adsbygoogle, [id^='google_ads_iframe'], .ad-banner, .ad-container, .sponsored-ad, [data-ad-slot]"
            ]
        ]

        let allRules = networkRules + [cosmeticRule]
        guard let data = try? JSONSerialization.data(withJSONObject: allRules, options: []),
              let json = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return json
    }()
}
