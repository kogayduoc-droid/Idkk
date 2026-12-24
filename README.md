# MultiTab iOS

Trình duyệt chạy đa tab cho iOS / iPadOS (iOS 16+) viết hoàn toàn bằng **Swift & SwiftUI + WebKit**, lấy cảm hứng giao diện & trải nghiệm từ **Orion Browser** kết hợp các tính năng chạy nhiều tab / đa tài khoản song song.

## Tính năng chính

### Chạy Đa Tab & Đa Tài Khoản
- **Giữ toàn bộ tab sống trong bộ nhớ**: chuyển tab tức thì không tải lại trang.
- **Xem nhiều tab song song trên cùng màn hình**: 1 Tab toàn màn hình, Chia đôi (2 tab), Lưới 2×2 (4 tab), Lưới 2×3 (6 tab) kèm phân trang và giữ tiến trình nền.
- **Tách Cookie riêng cho từng tab**: dùng `WKWebsiteDataStore(forIdentifier:)` (lưu bền vững trên iOS 17+, fallback `nonPersistent` trên iOS 16) để đăng nhập nhiều tài khoản khác nhau trên cùng một trang web.
- **Mở hàng loạt (2–12 tab)**: tạo nhanh nhiều tab cùng 1 URL với phiên tách Cookie, User-Agent, Auto-Refresh và tự chuyển sang chế độ xem lưới.
- **Tự động tải lại (Auto-Refresh)** theo chu kỳ riêng cho từng tab (`10s`, `30s`, `1m`, `3m`, `5m`, `10m`) kèm bộ đếm ngược trực tiếp.
- **Giữ sáng màn hình**: ngăn iPhone tự khoá khi treo nhiều tab.

### Giao diện Liquid Glass Tối Giản & Trải nghiệm chuẩn Orion Browser iOS
- **Phong cách Liquid Glass Pastel** (nền pastel mesh 4 góc thích ứng Sáng/Tối, nút tròn `+` & thanh tìm kiếm mở rộng mượt ở đỉnh, khung trang web bo góc `28pt`, thanh công cụ nổi 5 nút `Lùi / Tiến / Tải lại / Các tab / Thêm` ở đáy).
- **Tab nổi (Floating PiP Live WebView)**: mở một tab thứ 2 nổi ngay trên màn hình (kéo thả tự do), kèm nút **Đổi tab** và **Mở lớn** để theo dõi 2 trang cùng lúc.
- **Chia đôi màn hình (Split View)**: 2 khung kính mờ xếp dọc với thanh tiêu đề pastel và nút **Đổi tab** độc lập trên từng khung.
- **Lưới "Các tab" trực tiếp**: thẻ kính mờ pastel hiển thị ảnh chụp sống của WebView, lọc theo nhóm (*Tất cả / Tách riêng / Chung / Ẩn danh*), chuyển đổi Lưới / Danh sách và mở lại tab vừa đóng.
- **Vuốt ngang thanh công cụ dưới** để chuyển tab tức thì, **vuốt lên** để mở lưới tab (kèm phản hồi rung Haptics).
- **Chế độ Tràn viền (Focus Mode)**: ẩn toàn bộ thanh công cụ để tận dụng tối đa màn hình.
- **Chặn quảng cáo & Tracker gốc WebKit (`WKContentRuleList`)**, **Chế độ Đọc (Reader Mode)**, **Dark Mode cho trang web**, **Tìm trong trang**, **Chụp toàn trang ra PDF**, **Phát âm thanh nền (Background Audio)**, **Kiểm soát mở app ngoài (Deep Link Control)**, **Đổi User-Agent**, **Thu phóng (50%–150%)**, **Tắt tiếng tab**, và **Console chạy JavaScript**.

## Tải bản `.ipa` & Cài lên iPhone / iPad

Mỗi lần đẩy code lên nhánh `main` hoặc gắn tag `v*`, GitHub Actions tự động biên dịch bằng Xcode trên `macos-15` và xuất ra file `.ipa` (arm64, unsigned).

1. Tải file `.ipa` trực tiếp tại mục **[Releases](https://github.com/kogayduoc-droid/Idkk/releases)** (hoặc **Actions → Build iOS IPA → Artifacts**).
2. Cài lên iPhone/iPad bằng một trong các công cụ:
   - **TrollStore** (cài trực tiếp vĩnh viễn, không cần ký lại).
   - **AltStore / SideStore / Sideloadly / ESign / Feather** (ký bằng Apple ID cá nhân hoặc chứng chỉ).

## Tự build trên máy Mac (Xcode)

```bash
brew install xcodegen
xcodegen generate
open MultiTabIOS.xcodeproj
```

Chọn target **MultiTab**, chọn iPhone hoặc iOS Simulator rồi nhấn **Run (`⌘R`)**.
