import SwiftUI

/// Thanh tìm kiếm từ khoá trực tiếp trên trang web (Find on Page - kiểu Orion).
struct FindOnPageBar: View {
    @ObservedObject var tab: WebViewInstance
    @Binding var isPresented: Bool

    @State private var query: String = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.caption)
                    .foregroundColor(.secondary)

                TextField("Tìm trong trang...", text: $query)
                    .font(.subheadline)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .submitLabel(.search)
                    .focused($isFocused)
                    .onChange(of: query) { newValue in
                        tab.findOnPage(query: newValue)
                    }
                    .onSubmit {
                        tab.findNext()
                    }

                if !query.isEmpty {
                    Text(tab.findMatchCount > 0 ? "\(tab.findCurrentIndex)/\(tab.findMatchCount)" : "0/0")
                        .font(.caption.monospacedDigit())
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            Button {
                tab.findPrevious()
            } label: {
                Image(systemName: "chevron.up")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 30, height: 30)
            }
            .disabled(tab.findMatchCount == 0)

            Button {
                tab.findNext()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 30, height: 30)
            }
            .disabled(tab.findMatchCount == 0)

            Button("Xong") {
                tab.clearFindOnPage()
                isPresented = false
            }
            .font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .overlay(Divider(), alignment: .top)
        .onAppear {
            isFocused = true
        }
        .onDisappear {
            tab.clearFindOnPage()
        }
    }
}
