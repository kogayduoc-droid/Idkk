<p align="center">
  <img src="MultiTabIOS/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png" width="120" height="120" alt="MultiTab iOS Logo" />
</p>

<h1 align="center">MultiTab iOS</h1>

<p align="center">
  Trình duyệt chạy đa tab cho iOS / iPadOS (iOS 16+) với giao diện <strong>Liquid Glass tối giản</strong> và trải nghiệm chuẩn <strong>Orion Browser</strong>.
</p>

<p align="center">
  <a href="https://github.com/kogayduoc-droid/Idkk/releases/latest">
    <img src="https://img.shields.io/badge/T%E1%BA%A3i_IPA-v1.1.0-257EF5?style=for-the-badge&logo=apple&logoColor=white" alt="Tải IPA" />
  </a>
  <img src="https://img.shields.io/badge/iOS-16.0+-17181C?style=for-the-badge" alt="iOS 16+" />
  <img src="https://img.shields.io/badge/SwiftUI-WebKit-F05138?style=for-the-badge&logo=swift&logoColor=white" alt="SwiftUI" />
</p>

---

## Giới thiệu

**MultiTab** giúp bạn mở và giữ nhiều tab web chạy song song trên iPhone/iPad mà không bị tải lại khi chuyển tab, hỗ trợ đăng nhập nhiều tài khoản cùng lúc và xem nhiều trang trên một màn hình.

## Tính năng nổi bật

- **Đa tab & Đa tài khoản**: Tách Cookie riêng cho từng tab (`WKWebsiteDataStore`), hỗ trợ tab Ẩn danh và mở hàng loạt 2–12 tab cùng lúc.
- **Xem nhiều tab song song**: Chia đôi màn hình (có nút **Đổi tab** từng khung), **Tab nổi (PiP)** kéo thả tự do, lưới 2×2 và 2×3.
- **Giao diện Liquid Glass tối giản**: Nền pastel mesh tự thích ứng Sáng/Tối, nút `+` & thanh tìm kiếm mở rộng ở đỉnh, thanh công cụ nổi 5 nút ở đáy và lưới **Các tab** có ảnh chụp trực tiếp.
- **Tiện ích chuẩn Orion**: Chặn quảng cáo & tracker gốc WebKit, Chế độ Đọc, Dark Mode cho trang web, Tìm trong trang, xuất PDF toàn trang, phát âm thanh nền, Auto-Refresh, đổi User-Agent và giữ sáng màn hình.

## Cài đặt (.ipa)

1. Tải `MultiTab-v1.1.0.ipa` tại **[Releases](https://github.com/kogayduoc-droid/Idkk/releases/latest)**.
2. Cài lên thiết bị qua **TrollStore**, **AltStore**, **SideStore**, **Sideloadly** hoặc **ESign**.

## Build bằng Xcode

```bash
brew install xcodegen
xcodegen generate
open MultiTabIOS.xcodeproj
```
