import Foundation

/// Kiểm tra bản cập nhật mới nhất trực tiếp từ GitHub Releases (`kogayduoc-droid/Idkk`).
@MainActor
final class GitHubUpdateChecker: ObservableObject {
    static let shared = GitHubUpdateChecker()

    struct ReleaseInfo: Equatable {
        let tagName: String
        let title: String
        let notes: String
        let releasePageURL: URL
        let ipaDownloadURL: URL?
    }

    enum CheckState: Equatable {
        case idle
        case checking
        case upToDate(latestTag: String)
        case updateAvailable(ReleaseInfo)
        case failed(String)
    }

    @Published var state: CheckState = .idle

    let repoSlug = "kogayduoc-droid/Idkk"

    var currentVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "2.3.0"
    }

    func checkForUpdates() async {
        state = .checking
        guard let apiURL = URL(string: "https://api.github.com/repos/\(repoSlug)/releases/latest") else {
            state = .failed("URL kiểm tra không hợp lệ.")
            return
        }

        var request = URLRequest(url: apiURL)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("MultiTab-iOS/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                state = .failed("GitHub trả về mã lỗi \(http.statusCode).")
                return
            }

            let decoded = try JSONDecoder().decode(GitHubReleaseResponse.self, from: data)
            let latestTag = decoded.tag_name
            let cleanLatest = latestTag.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
            let cleanCurrent = currentVersion.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))

            if Self.isVersion(cleanLatest, newerThan: cleanCurrent) {
                let ipaAsset = decoded.assets.first { $0.name.lowercased().hasSuffix(".ipa") }
                let info = ReleaseInfo(
                    tagName: latestTag,
                    title: decoded.name.isEmpty ? "MultiTab \(latestTag)" : decoded.name,
                    notes: decoded.body,
                    releasePageURL: URL(string: decoded.html_url) ?? URL(string: "https://github.com/\(repoSlug)/releases")!,
                    ipaDownloadURL: ipaAsset.flatMap { URL(string: $0.browser_download_url) }
                )
                state = .updateAvailable(info)
            } else {
                state = .upToDate(latestTag: latestTag)
            }
        } catch {
            state = .failed("Không thể kết nối GitHub: \(error.localizedDescription)")
        }
    }

    private static func isVersion(_ lhs: String, newerThan rhs: String) -> Bool {
        let a = lhs.split(separator: ".").map { Int($0) ?? 0 }
        let b = rhs.split(separator: ".").map { Int($0) ?? 0 }
        let maxCount = max(a.count, b.count)
        for i in 0..<maxCount {
            let av = i < a.count ? a[i] : 0
            let bv = i < b.count ? b[i] : 0
            if av != bv { return av > bv }
        }
        return false
    }

    private struct GitHubReleaseResponse: Decodable {
        let tag_name: String
        let name: String
        let body: String
        let html_url: String
        let assets: [Asset]

        struct Asset: Decodable {
            let name: String
            let browser_download_url: String
        }
    }
}
