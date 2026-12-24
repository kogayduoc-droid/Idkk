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

### Giao diện & Trải nghiệm chuẩn Orion Browser iOS
- **Thanh địa chỉ nổi đặt dưới (hoặc chuyển lên trên)** thao tác 1 tay mượt mà, hỗ trợ **vuốt trái/phải đổi tab**, **vuốt lên mở trình chuyển tab** kèm phản hồi rung (Haptics).
- **Chế độ Tràn viền (Focus Mode)**: ẩn toàn bộ thanh công cụ để tận dụng tối đa màn hình.
- **Trang bắt đầu (Start Page)** tối giản với lưới Dấu trang, ô tìm kiếm nhanh, tác vụ Đa Tab và lịch sử truy cập gần đây.
- **Chặn quảng cáo & Tracker gốc WebKit (`WKContentRuleList`)**: chặn quảng cáo/tracking ở tầng native không tốn CPU JavaScript, bật/tắt theo từng tab.
- **Trình quản lý Tab kiểu Orion**: chuyển đổi giữa **Lưới ảnh chụp trực tiếp (Thumbnail)** và **Danh sách gọn**, lọc theo nhóm phiên (*Tất cả / Tách riêng / Chung / Ẩn danh*), ghim tab và mở lại tab vừa đóng.
- **Chế độ Đọc (Reader Mode)**: lọc nội dung sạch, tuỳ chỉnh cỡ chữ, kiểu chữ Serif/Sans và màu giấy Sáng / Giấy vàng / Tối.
- **Chế độ Tối cho trang web (Web Dark Mode)** theo từng tab hoặc toàn cục.
- **Tìm trong trang (Find on Page)**, **Chụp toàn trang ra PDF**, **Phát âm thanh nền (Background Audio)**, **Kiểm soát mở app ngoài (Deep Link Control)**, **Đổi User-Agent (iPhone / Mac Safari / Chrome / Custom)**, **Thu phóng trang (50%–150%)**, **Tắt tiếng tab**, và **Console chạy JavaScript**.

## Tải bản `.ipa` & Cài lên iPhone / iPad

Mỗi lần đẩy code lên nhánh `main` hoặc gắn tag `v*`, GitHub Actions tự động biên dịch bằng Xcode trên `macos-15` và xuất ra file `MultiTab-v1.0.0.ipa` (arm64, unsigned).

1. Tải file `.ipa` tại mục **Releases** (hoặc **Actions → Build iOS IPA → Artifacts**).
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
