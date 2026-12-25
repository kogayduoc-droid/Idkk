import Combine
import Foundation
import UIKit
import WebKit

/// Bản ghi một tệp tải xuống từ trình duyệt (lưu trực tiếp trong `Documents/Downloads`, hiện luôn trong app Tệp/Files).
struct DownloadRecord: Identifiable, Equatable {
    enum State: Equatable {
        case downloading
        case completed
        case failed(String)
    }

    let id: UUID
    var filename: String
    var sourceURL: URL?
    var localURL: URL?
    var totalBytes: Int64
    var receivedBytes: Int64
    var progress: Double
    var state: State
    var createdAt: Date

    var formattedSize: String {
        let bytes = state == .completed ? max(totalBytes, receivedBytes) : receivedBytes
        if bytes <= 0 {
            return state == .downloading ? "Đang tải..." : "Không rõ dung lượng"
        }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        if state == .downloading && totalBytes > 0 {
            return "\(formatter.string(fromByteCount: receivedBytes)) / \(formatter.string(fromByteCount: totalBytes))"
        }
        return formatter.string(fromByteCount: bytes)
    }
}

/// Bộ quản lý tải tệp chuẩn iOS WebKit (`WKDownloadDelegate`) + tải trực tiếp qua `URLSession`.
/// Lưu vào `Documents/Downloads` để người dùng mở trực tiếp trong app Tệp (Files) hoặc chia sẻ qua Share Sheet.
@MainActor
final class DownloadManager: NSObject, ObservableObject {
    static let shared = DownloadManager()

    @Published var items: [DownloadRecord] = []
    @Published var latestToast: String?
    @Published var latestCompletedFileURL: URL?

    private var activeDownloads: [ObjectIdentifier: UUID] = [:]
    private var progressObservations: [UUID: NSKeyValueObservation] = [:]
    private var downloadObjects: [UUID: WKDownload] = [:]

    var activeDownloadCount: Int {
        items.filter { $0.state == .downloading }.count
    }

    var downloadsDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = docs.appendingPathComponent("Downloads", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private override init() {
        super.init()
        reloadExistingFilesFromDisk()
    }

    func reloadExistingFilesFromDisk() {
        let fm = FileManager.default
        let dir = downloadsDirectory
        guard let urls = try? fm.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.fileSizeKey, .creationDateKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return }

        var diskRecords: [DownloadRecord] = []
        for fileURL in urls {
            let values = try? fileURL.resourceValues(forKeys: [.fileSizeKey, .creationDateKey, .contentModificationDateKey])
            let size = Int64(values?.fileSize ?? 0)
            let date = values?.contentModificationDate ?? values?.creationDate ?? Date()
            if let existing = items.first(where: { $0.localURL?.lastPathComponent == fileURL.lastPathComponent }) {
                diskRecords.append(existing)
            } else {
                diskRecords.append(
                    DownloadRecord(
                        id: UUID(),
                        filename: fileURL.lastPathComponent,
                        sourceURL: nil,
                        localURL: fileURL,
                        totalBytes: size,
                        receivedBytes: size,
                        progress: 1.0,
                        state: .completed,
                        createdAt: date
                    )
                )
            }
        }

        let inProgress = items.filter { $0.state == .downloading }
        let merged = inProgress + diskRecords.sorted { $0.createdAt > $1.createdAt }
        items = merged
    }

    func attach(download: WKDownload) {
        let recordID = UUID()
        let initialName = download.originalRequest?.url?.lastPathComponent ?? "Đang tải tệp..."
        let cleanName = initialName.isEmpty || initialName == "/" ? "Tệp tải xuống" : initialName

        let record = DownloadRecord(
            id: recordID,
            filename: cleanName,
            sourceURL: download.originalRequest?.url,
            localURL: nil,
            totalBytes: 0,
            receivedBytes: 0,
            progress: 0,
            state: .downloading,
            createdAt: Date()
        )
        items.insert(record, at: 0)
        activeDownloads[ObjectIdentifier(download)] = recordID
        downloadObjects[recordID] = download
        download.delegate = self

        let obs = download.progress.observe(\.fractionCompleted, options: [.new]) { [weak self] progress, _ in
            let frac = progress.fractionCompleted
            let done = progress.completedUnitCount
            let total = progress.totalUnitCount
            Task { @MainActor [weak self] in
                guard let self, let idx = self.items.firstIndex(where: { $0.id == recordID }) else { return }
                self.items[idx].progress = min(max(frac, 0), 1)
                self.items[idx].receivedBytes = max(done, 0)
                if total > 0 {
                    self.items[idx].totalBytes = total
                }
            }
        }
        progressObservations[recordID] = obs
        latestToast = "Đang tải: \(cleanName)"
    }

    /// Tải trực tiếp một URL (dùng cho nút Tải .ipa hoặc liên kết tải trực tiếp).
    func startDirectDownload(from url: URL, suggestedName: String? = nil) {
        let recordID = UUID()
        let name = sanitizedFilename(suggestedName ?? (url.lastPathComponent.isEmpty ? "file" : url.lastPathComponent))
        let record = DownloadRecord(
            id: recordID,
            filename: name,
            sourceURL: url,
            localURL: nil,
            totalBytes: 0,
            receivedBytes: 0,
            progress: 0.05,
            state: .downloading,
            createdAt: Date()
        )
        items.insert(record, at: 0)
        latestToast = "Đang tải: \(name)"

        Task {
            do {
                let (tempURL, response) = try await URLSession.shared.download(from: url)
                let finalSuggested = suggestedName ?? response.suggestedFilename ?? name
                let destination = uniqueDestinationURL(for: finalSuggested)
                try FileManager.default.moveItem(at: tempURL, to: destination)
                let size = (try? destination.resourceValues(forKeys: [.fileSizeKey]).fileSize).map(Int64.init) ?? 0
                if let idx = items.firstIndex(where: { $0.id == recordID }) {
                    items[idx].filename = destination.lastPathComponent
                    items[idx].localURL = destination
                    items[idx].totalBytes = size
                    items[idx].receivedBytes = size
                    items[idx].progress = 1.0
                    items[idx].state = .completed
                }
                latestCompletedFileURL = destination
                latestToast = "Đã tải xong: \(destination.lastPathComponent)"
            } catch {
                if let idx = items.firstIndex(where: { $0.id == recordID }) {
                    items[idx].state = .failed(error.localizedDescription)
                }
                latestToast = "Lỗi tải tệp: \(error.localizedDescription)"
            }
        }
    }

    func cancelDownload(_ id: UUID) {
        if let dl = downloadObjects[id] {
            dl.cancel { _ in }
            activeDownloads.removeValue(forKey: ObjectIdentifier(dl))
            downloadObjects.removeValue(forKey: id)
        }
        progressObservations[id]?.invalidate()
        progressObservations.removeValue(forKey: id)
        items.removeAll { $0.id == id }
    }

    func deleteItem(_ id: UUID) {
        if let record = items.first(where: { $0.id == id }) {
            if record.state == .downloading {
                cancelDownload(id)
                return
            }
            if let url = record.localURL {
                try? FileManager.default.removeItem(at: url)
            }
        }
        items.removeAll { $0.id == id }
    }

    func clearAllDownloads() {
        for (_, dl) in downloadObjects {
            dl.cancel { _ in }
        }
        downloadObjects.removeAll()
        activeDownloads.removeAll()
        progressObservations.values.forEach { $0.invalidate() }
        progressObservations.removeAll()

        let fm = FileManager.default
        if let urls = try? fm.contentsOfDirectory(at: downloadsDirectory, includingPropertiesForKeys: nil) {
            for u in urls {
                try? fm.removeItem(at: u)
            }
        }
        items.removeAll()
    }

    private func sanitizedFilename(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = trimmed.isEmpty ? "download_\(Int(Date().timeIntervalSince1970))" : trimmed
        let invalid = CharacterSet(charactersIn: "/:\\?%*|\"<>")
        let cleaned = base.components(separatedBy: invalid).joined(separator: "_")
        return cleaned.isEmpty ? "download" : cleaned
    }

    private func uniqueDestinationURL(for suggestedFilename: String) -> URL {
        let safeName = sanitizedFilename(suggestedFilename)
        let dir = downloadsDirectory
        var candidate = dir.appendingPathComponent(safeName)
        let fm = FileManager.default
        guard fm.fileExists(atPath: candidate.path) else {
            return candidate
        }
        let ext = candidate.pathExtension
        let stem = candidate.deletingPathExtension().lastPathComponent
        var counter = 1
        while fm.fileExists(atPath: candidate.path) {
            let nextName = ext.isEmpty ? "\(stem) (\(counter))" : "\(stem) (\(counter)).\(ext)"
            candidate = dir.appendingPathComponent(nextName)
            counter += 1
        }
        return candidate
    }
}

// MARK: - WKDownloadDelegate

extension DownloadManager: WKDownloadDelegate {
    nonisolated func download(
        _ download: WKDownload,
        decideDestinationUsing response: URLResponse,
        suggestedFilename: String,
        completionHandler: @escaping (URL?) -> Void
    ) {
        Task { @MainActor in
            let destination = self.uniqueDestinationURL(for: suggestedFilename)
            let key = ObjectIdentifier(download)
            if let recordID = self.activeDownloads[key],
               let idx = self.items.firstIndex(where: { $0.id == recordID }) {
                self.items[idx].filename = destination.lastPathComponent
                self.items[idx].localURL = destination
                if response.expectedContentLength > 0 {
                    self.items[idx].totalBytes = response.expectedContentLength
                }
                self.latestToast = "Đang tải: \(destination.lastPathComponent)"
            }
            completionHandler(destination)
        }
    }

    nonisolated func downloadDidFinish(_ download: WKDownload) {
        Task { @MainActor in
            let key = ObjectIdentifier(download)
            guard let recordID = self.activeDownloads.removeValue(forKey: key) else { return }
            self.downloadObjects.removeValue(forKey: recordID)
            self.progressObservations[recordID]?.invalidate()
            self.progressObservations.removeValue(forKey: recordID)

            if let idx = self.items.firstIndex(where: { $0.id == recordID }) {
                if let url = self.items[idx].localURL,
                   let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize).map(Int64.init) {
                    self.items[idx].totalBytes = size
                    self.items[idx].receivedBytes = size
                }
                self.items[idx].progress = 1.0
                self.items[idx].state = .completed
                let name = self.items[idx].filename
                self.latestCompletedFileURL = self.items[idx].localURL
                self.latestToast = "Đã tải xong: \(name)"
            }
        }
    }

    nonisolated func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        Task { @MainActor in
            let key = ObjectIdentifier(download)
            guard let recordID = self.activeDownloads.removeValue(forKey: key) else { return }
            self.downloadObjects.removeValue(forKey: recordID)
            self.progressObservations[recordID]?.invalidate()
            self.progressObservations.removeValue(forKey: recordID)

            if let idx = self.items.firstIndex(where: { $0.id == recordID }) {
                self.items[idx].state = .failed(error.localizedDescription)
            }
            self.latestToast = "Tải tệp thất bại: \(error.localizedDescription)"
        }
    }
}
