<p align="center">
  <img src="MultiTabIOS/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" width="120" height="120" alt="MultiTab iOS Logo" />
</p>

<h1 align="center">MultiTab iOS</h1>

<p align="center">
  Trình duyệt chạy đa tab cho iOS / iPadOS (iOS 16+) với giao diện <strong>GlassWeb Liquid Glass iOS 26</strong> và trọn bộ tiện ích chuẩn <strong>Orion Browser</strong>.
</p>

<p align="center">
  <a href="https://github.com/kogayduoc-droid/Idkk/releases/latest">
    <img src="https://img.shields.io/badge/T%E1%BA%A3i_IPA-v2.3.1-7C3AED?style=for-the-badge&logo=apple&logoColor=white" alt="Tải IPA" />
  </a>
  <img src="https://img.shields.io/badge/iOS-16.0+-0F172A?style=for-the-badge" alt="iOS 16+" />
  <img src="https://img.shields.io/badge/SwiftUI-WebKit-F97316?style=for-the-badge&logo=swift&logoColor=white" alt="SwiftUI" />
</p>

---

## Giới thiệu

**MultiTab** giúp bạn mở và giữ nhiều tab web chạy song song trên iPhone/iPad mà không bị tải lại khi chuyển tab, hỗ trợ đăng nhập nhiều tài khoản cùng lúc và làm việc đa cửa sổ ngay trên một màn hình.

## Tính năng nổi bật

- **Liquid Glass Neon (Tím sâu & Cam ấm)**: Kính mờ phản chiếu bóng gương, 5 hình nền kính lỏng + chọn **Ảnh tĩnh / GIF / Video lặp** làm hình nền từ Thư viện, thanh tab ngang kính lỏng bo góc và ẩn/hiện thanh điều hướng linh hoạt.
- **Đa cửa sổ thực thụ**: Chia đôi màn hình kéo giãn mượt không giật, Cửa sổ nổi **Pop-up** có thanh tìm kiếm độc lập và thu gọn thành **bong bóng chat nổi kiểu Messenger** tự hút mép màn hình, cùng lưới 2×2, 2×3.
- **Đa tab & Đa tài khoản**: Tách Cookie riêng từng tab (`WKWebsiteDataStore`), Trình chuyển tab kính mờ phân tách **Tab / Ẩn danh**, mở hàng loạt 2–12 tab cùng lúc.
- **Tiện ích chuẩn Orion & Tự kiểm tra cập nhật**: Chặn quảng cáo & trình theo dõi gốc WebKit, Chế độ Đọc, Dark Mode thông minh cho trang web (tự nhận diện trang đã có nền tối), Tìm trong trang, xuất PDF toàn trang, phát âm thanh nền, Auto-Refresh, đổi User-Agent và **kiểm tra cập nhật trực tiếp từ GitHub**.

## Cài đặt (.ipa)

1. Tải `MultiTab-v2.3.1.ipa` tại **[Releases](https://github.com/kogayduoc-droid/Idkk/releases/latest)**.
2. Cài lên thiết bị qua **TrollStore**, **AltStore**, **SideStore**, **Sideloadly** hoặc **ESign**.

## Build bằng Xcode

```bash
brew install xcodegen
xcodegen generate
open MultiTabIOS.xcodeproj
```
