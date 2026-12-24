import SwiftUI

/// Thư viện tổng hợp kiểu Orion: Dấu trang, Lịch sử duyệt web, và Tab vừa đóng.
struct LibrarySheet: View {
    @ObservedObject var tabManager: TabManager
    @Environment(\.dismiss) private var dismiss

    enum SectionTab: String, CaseIterable, Identifiable {
        case bookmarks = "Dấu trang"
        case history = "Lịch sử"
        case closed = "Vừa đóng"
        var id: String { rawValue }
    }

    @State private var selectedSection: SectionTab = .bookmarks
    @State private var searchText = ""
    @State private var showAddBookmark = false
    @State private var newTitle = ""
    @State private var newURL = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Thư viện", selection: $selectedSection) {
                    ForEach(SectionTab.allCases) { sec in
                        Text(sec.rawValue).tag(sec)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                switch selectedSection {
                case .bookmarks:
                    bookmarksList
                case .history:
                    historyList
                case .closed:
                    recentlyClosedList
                }
            }
            .searchable(text: $searchText, prompt: "Tìm trong \(selectedSection.rawValue.lowercased())...")
            .navigationTitle("Thư viện")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if selectedSection == .bookmarks {
                        Button {
                            showAddBookmark = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    } else if selectedSection == .history && !tabManager.history.isEmpty {
                        Button("Xoá lịch sử", role: .destructive) {
                            tabManager.clearHistory()
                        }
                        .foregroundColor(.red)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .alert("Thêm dấu trang", isPresented: $showAddBookmark) {
                TextField("Tên trang", text: $newTitle)
                TextField("URL", text: $newURL)
                Button("Huỷ", role: .cancel) {
                    newTitle = ""
                    newURL = ""
                }
                Button("Lưu") {
                    if !newURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        tabManager.addBookmark(title: newTitle, urlString: newURL)
                    }
                    newTitle = ""
                    newURL = ""
                }
            }
        }
    }

    private var bookmarksList: some View {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let items = q.isEmpty ? tabManager.bookmarks : tabManager.bookmarks.filter {
            $0.title.lowercased().contains(q) || $0.urlString.lowercased().contains(q)
        }
        return List {
            if items.isEmpty {
                Text("Chưa có dấu trang nào.")
                    .foregroundColor(.secondary)
            } else {
                ForEach(items) { item in
                    Button {
                        openURLInActiveTab(item.urlString)
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(item.tintColor.gradient)
                                    .frame(width: 34, height: 34)
                                Text(item.monogram)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundColor(.white)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(.primary)
                                Text(item.host)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            tabManager.deleteBookmark(item.id)
                        } label: {
                            Label("Xoá", systemImage: "trash")
                        }
                    }
                    .contextMenu {
                        Button {
                            tabManager.createTab(urlString: item.urlString, isolationMode: .isolated, select: true)
                            dismiss()
                        } label: {
                            Label("Mở ở tab tách Cookie mới", systemImage: "person.crop.rectangle.stack")
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private var historyList: some View {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let items = q.isEmpty ? tabManager.history : tabManager.history.filter {
            $0.title.lowercased().contains(q) || $0.urlString.lowercased().contains(q)
        }
        return List {
            if items.isEmpty {
                Text("Chưa có lịch sử duyệt web.")
                    .foregroundColor(.secondary)
            } else {
                ForEach(items) { entry in
                    Button {
                        openURLInActiveTab(entry.urlString)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(entry.title.isEmpty ? entry.host : entry.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            HStack {
                                Text(entry.host)
                                    .lineLimit(1)
                                Spacer()
                                Text(entry.visitedAt, style: .time)
                            }
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private var recentlyClosedList: some View {
        List {
            if tabManager.recentlyClosedTabs.isEmpty {
                Text("Không có tab nào vừa đóng.")
                    .foregroundColor(.secondary)
            } else {
                ForEach(tabManager.recentlyClosedTabs) { record in
                    Button {
                        tabManager.createTab(
                            urlString: record.config.urlString,
                            isolationMode: record.config.isolationMode,
                            userAgentPreset: record.config.userAgentPreset,
                            label: record.config.label,
                            select: true
                        )
                        tabManager.recentlyClosedTabs.removeAll { $0.id == record.id }
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: record.config.isolationMode.systemImage)
                                .foregroundColor(record.config.isolationMode == .isolated ? .purple : .blue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.config.title.isEmpty ? record.config.urlString : record.config.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundColor(.primary)
                                    .lineLimit(1)
                                Text(record.config.urlString)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func openURLInActiveTab(_ urlString: String) {
        if let active = tabManager.activeTab {
            active.load(input: urlString)
        } else {
            tabManager.createTab(urlString: urlString, select: true)
        }
        dismiss()
    }
}
