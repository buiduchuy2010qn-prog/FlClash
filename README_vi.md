<div align="center">

<img src="assets/images/icon.png" alt="FlClash" width="92">

# FlClash — Bản Việt Hóa (Concord Rust)

**Ứng dụng khách Proxy đa nền tảng dùng nhân Concord Rust · Tối ưu 4G/5G, chống DPI, Phát Wi-Fi VPN 3 chế độ, Ẩn gỡ lỗi Ngân hàng & OTA xác thực SHA-256.**

[English](README.md) · **Tiếng Việt** · [简体中文](README_zh_CN.md)

[![Trang tải chính thức](https://img.shields.io/badge/Trang_tải_web-GitHub_Pages-f04d13?style=flat-square&logo=githubpages&logoColor=white)](https://buiduchuy2010qn-prog.github.io/FlClash/vi/)
[![Android mới nhất](https://img.shields.io/github/v/release/buiduchuy2010qn-prog/FlClash?style=flat-square&label=Android&color=168039&logo=android&logoColor=white)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest)
[![Windows mới nhất](https://img.shields.io/github/v/release/buiduchuy2010qn-prog/FlClash?style=flat-square&label=Windows&color=2d7d9a&logo=windows&logoColor=white)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest)
[![CI](https://img.shields.io/github/actions/workflow/status/buiduchuy2010qn-prog/FlClash/ci.yaml?branch=main&style=flat-square&label=CI&logo=githubactions&logoColor=white)](https://github.com/buiduchuy2010qn-prog/FlClash/actions/workflows/ci.yaml)
[![Lượt tải](https://img.shields.io/github/downloads/buiduchuy2010qn-prog/FlClash/total?style=flat-square&label=L%C6%B0%E1%BB%A3t%20t%E1%BA%A3i&logo=github)](https://github.com/buiduchuy2010qn-prog/FlClash/releases)
[![16KB ELF](https://img.shields.io/badge/ARM64_ELF-16_KB_Aligned-00a741?style=flat-square)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest)
[![Giấy phép](https://img.shields.io/github/license/buiduchuy2010qn-prog/FlClash?style=flat-square)](LICENSE)

[Trang tải Web](https://buiduchuy2010qn-prog.github.io/FlClash/vi/) · [Tải xuống trực tiếp](#tải-xuống-nhanh) · [So sánh 3 chế độ Phát Wi-Fi](#phát-wi-fi-vpn--chia-sẻ-mạng-3-chế-độ) · [Hướng dẫn thiết lập](#hướng-dẫn-nhanh--xử-lý-theo-hãng-máy) · [Nhật ký cập nhật](CHANGELOG.md) · [Bản quyền & Pháp lý](NOTICE.md)

</div>

> **Giấy phép, Ghi công & Mục đích sử dụng hợp pháp (GNU GPL-3.0):** Đây là bản phân nhánh mã nguồn mở độc lập từ [concord-net/FlClash](https://github.com/concord-net/FlClash) (khởi nguồn [chen08209/FlClash](https://github.com/chen08209/FlClash)), sử dụng nhân Rust [buiduchuy2010qn-prog/concord](https://github.com/buiduchuy2010qn-prog/concord) (phân nhánh từ [concord-net/concord](https://github.com/concord-net/concord)), [chen08209/prism_ui](https://github.com/chen08209/prism_ui) và Flutter; **không liên kết hay đại diện** cho tác giả gốc. Phần mềm cung cấp nguyên trạng (**"AS IS"**) theo [LICENSE](LICENSE), [NOTICE.md](NOTICE.md) và [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) chỉ như công cụ khách mạng đa mục đích hợp pháp, không kèm máy chủ, gói dịch vụ hay thông tin đăng nhập.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="Giao diện FlClash trên máy tính và điện thoại" src="snapshots/preview.png" width="92%">
  </picture>
</p>

---

## Tải xuống nhanh

Tất cả bản phát hành đều ký bằng khóa phát hành V2 cố định và được ứng dụng đối chiếu tự động qua `FlClash-<version>-SHA256SUMS` + `manifest.json` + [min_version.json](min_version.json).

| Nền tảng | Phiên bản | Tệp cài đặt | Dung lượng | Mã băm `SHA-256` |
| --- | --- | --- | ---: | --- |
| **Android (64-bit)** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-android-arm64.apk`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-android-arm64.apk) *(Khuyên dùng · 16 KB ELF)* | 48.4 MB | `41e55372c013962d843f169e059463be8c5f4c92b62a6847a5d8cf9859857ed4` |
| **Android (32-bit)** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-android-armv7.apk`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-android-armv7.apk) *(Máy đời cũ)* | 46.3 MB | `e86447bce84c4dd3c6dbb45ba17bc6368193ae59e1025a5c31bbbb532e12befb` |
| **Windows x64 (Cài đặt)** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-windows-amd64-setup.exe`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-windows-amd64-setup.exe) | 36.7 MB | `7a31b594aec5dd1de482b6da1d893ed0db00ac5b3a20c111aadeef78b2ef54ba` |
| **Windows x64 (Di động)** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-windows-amd64-portable.zip`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-windows-amd64-portable.zip) | 55.9 MB | `5343d49df744ec3878ca439c77dbb487f3ef3819d1af6d825e77bb5c67baaac6` |
| **macOS / Linux** | Mã nguồn | Tự biên dịch bên dưới hoặc dùng [Bản phát hành gốc](https://github.com/concord-net/FlClash/releases) | — | — |

- **Chứng chỉ ký số Android V2 cố định (SHA-256):** `598f9a010b2ac49856a426b281e737c05735fc8877df665d787340eb905d81ce`
- **Tệp xác thực bản mới nhất:** [`FlClash-0.9.108-SHA256SUMS`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-SHA256SUMS) · [`manifest.json`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/manifest.json) · [`min_version.json`](https://raw.githubusercontent.com/buiduchuy2010qn-prog/FlClash/main/min_version.json)

---

## Điểm nổi bật của nhánh Việt hóa

### 1. Nhân Concord Rust tùy biến (`c3854c5a`) & Chống DPI trực tiếp
- **Chống DPI không cần Root**: Hỗ trợ **Decoy SNI** (tự đo số hop TTL, tự phục hồi khi đổi Wi-Fi/4G, 4 kiểu gói mồi `hello`/`swap`/`get`/`post`), **Phân mảnh TLS ClientHello** và **tách gói TCP thô** cho HTTP/WebSocket cổng 80.
- **Tối ưu 4G/5G & hồ sơ lớn**: Xử lý trực tiếp trong Rust cho hồ sơ lớn hơn 4 MiB; giữ kết nối 4G bền bỉ 24/7 (`TCP_USER_TIMEOUT` 35s, keep-alive, chặn QUIC có chọn lọc theo gói Long Header Initial giữ nguyên WireGuard/Hysteria2/VoIP).
- **Nhóm chọn nút Smart & Tailscale**: Đua kết nối song song ưu tiên khác IP, tự thích nghi đuôi trễ, đo ping chuẩn HTTP `204`, tích hợp mạng lưới **Tailscale** trực tiếp.

### 2. Phát Wi-Fi VPN & Chia sẻ mạng 3 chế độ

Trung tâm Phát mạng hợp nhất hiển thị đầy đủ cả 3 chế độ kèm bảng **Điều kiện để bật (X/Y)**, khóa nút khi thiếu điều kiện và hướng dẫn cấp quyền tại chỗ:

| Tiêu chí | Wi-Fi Trong Suốt (`ADB / Shizuku`) | Wi-Fi Toàn Quyền (`Root iptables`) | Proxy LAN (An toàn Ngân hàng) |
| --- | --- | --- | --- |
| **Yêu cầu hệ thống** | Android 11+ · Ghép đôi ADB không dây 1 lần hoặc Shizuku | Máy đã Root (`Magisk` / `KernelSU`) | Không cần Root, không cần ADB/Shizuku |
| **Cài đặt trên máy nhận** | Kết nối Wi-Fi là dùng ngay (100% trong suốt) | Kết nối Wi-Fi là dùng ngay (100% trong suốt) | Nhập `IP:Port` hoặc quét mã QR tự cập nhật |
| **Chờ phát Wi-Fi hệ thống** | Có (kéo thanh trạng thái bật Hotspot là tự bọc VPN) | Có (tự gắn lại luật khi bật điểm phát / đổi mạng) | Không cần (chỉ bật cổng Proxy LAN) |
| **Tương thích App Ngân hàng** | Tích hợp Ẩn gỡ lỗi Ngân hàng tự tạm dừng & khôi phục | Hoạt động bình thường ngay cả khi ẩn gỡ lỗi | An toàn tuyệt đối (không bật gỡ lỗi hệ thống) |
| **Chống rò 4G trực tiếp** | Khóa tuyến `fail-closed` + Kill-switch tự tắt Hotspot | Ép DNS 53 + chặn rò 4G & IPv6 qua `iptables` | Chỉ định tuyến ứng dụng đã cấu hình Proxy |
| **Android 17 & Quản lý khách** | Đếm & chặn khách, giới hạn thời gian/dung lượng, đổi băng tần 2.4/5/6 GHz | Đếm & chặn khách qua Root helper không spam Magisk | Hỗ trợ quyền Mạng nội bộ Android 17, xác thực tài khoản & mật khẩu |

### 3. Ẩn gỡ lỗi Ngân hàng & Bảo vệ liên tục (Bank Guard)
- **3 chế độ ẩn linh hoạt**: Chỉ ẩn Gỡ lỗi USB/Không dây, Giữ Gỡ lỗi USB cho Hotspot, hoặc Ẩn toàn bộ Tùy chọn nhà phát triển.
- **Tự động khôi phục & Cảnh báo**: Hẹn giờ tự bật lại qua `AlarmManager` (sống sót sau khi khởi động lại máy), ô **Cài đặt nhanh**, cảnh báo nổi khi mở app ngân hàng và danh sách miễn trừ VPN cho hơn 48 ứng dụng ngân hàng/dịch vụ công.

### 4. Trung tâm Thông minh, Tiện ích 4G & Bảo mật
- **Tạo Cloudflare WARP 1 chạm**: Chọn 3 giao thức **WireGuard**, **AmneziaWG** (chống chặn UDP DPI) hoặc **MASQUE** (HTTP/3 + dự phòng HTTP/2 cổng 443) với khóa sinh trực tiếp trên máy.
- **Tiện ích SIM 4G & Tự động hóa**: Chế độ **Tối ưu 4G / Tăng tốc**, **Trợ lý SIM**, **Săn IP 4G** tự động đa vòng, **Tự động đổi node 24/7**, **Zero-Route Standby** (tạm nghỉ không chiếm tuyến khi về Wi-Fi tin cậy), **Widget màn hình chính**.
- **Bảo mật & Quan sát trực quan**: Kiểm toán bảo mật YAML 12 vector ngoại tuyến, **Ghim chứng chỉ TLS SHA-256** theo từng hồ sơ, **Độ sạch IP** chi tiết theo từng nguồn, thống kê lưu lượng theo ứng dụng/tên miền/nút, hình nền tùy chỉnh 2K/8K và sao lưu Smart Hub schema v3.

---

## Hướng dẫn nhanh & Xử lý theo hãng máy

<details>
<summary><strong>1. Thiết lập Phát Wi-Fi VPN theo từng hãng máy (Samsung, Xiaomi, OPPO/Vivo, Android 15–17)</strong></summary>

- **Ghép đôi ADB không dây trên Android 15–17**: Nếu hệ thống chặn tự dò cổng mDNS, bấm **"Nhập cổng & mã"** ngay trên thông báo ghép đôi và gõ `CỔNG MÃ` (ví dụ `34547 684442`).
- **Xiaomi / HyperOS**: Bật thêm **"Gỡ lỗi USB (Cài đặt bảo mật)"** trong Tùy chọn nhà phát triển.
- **OPPO / Realme / Vivo**: Kéo xuống cuối Tùy chọn nhà phát triển và bật **"Tắt giám sát quyền"**.
- **Samsung One UI**: Giữ Gỡ lỗi USB bật để duy trì cổng TCP 5555 khi phát Wi-Fi 4G ngoại tuyến; chế độ 2 pha của FlClash tự chống mất upstream sau khi khóa màn hình.
- **Android 17 (Proxy LAN)**: Nếu bảng Chia sẻ hiện thiếu quyền Mạng nội bộ, bấm nút mở thẳng **Cài đặt ứng dụng** để cấp quyền; quay lại app sẽ tự làm mới IP và mã QR ngay lập tức.

</details>

<details>
<summary><strong>2. Tự động hóa Android (Link đăng ký, Tasker, MacroDroid, ADB)</strong></summary>

Nhập cấu hình trực tiếp từ liên kết (hỗ trợ `clash://`, `clashmeta://`, `flclash://`):

```text
clash://install-config?url=<URL-encoded-subscription-link>
```

Điều khiển bật/tắt VPN từ Tasker, MacroDroid hoặc ADB:

```text
com.follow.clash.action.START
com.follow.clash.action.STOP
com.follow.clash.action.TOGGLE
```

```bash
adb shell am start -a com.follow.clash.action.TOGGLE
```

</details>

<details>
<summary><strong>3. Tự biên dịch từ mã nguồn</strong></summary>

Yêu cầu môi trường (khớp CI): **Flutter `3.50.3`**, **Rust** (qua `rustup`), **Go `1.27.3`** (cầu Tailscale `tsnet`), và **Android NDK `r28c`** (khi build Android).

```bash
git clone --recursive https://github.com/buiduchuy2010qn-prog/FlClash.git
cd FlClash
flutter pub get
dart run tool/package.dart android --arch arm64,armv7   # hoặc windows, macos, linux
```

| Nền tảng | Thành phần bổ sung |
| --- | --- |
| **Android** | Android SDK + NDK `r28c` (`--arch arm64` hoặc `--arch arm64,armv7`) |
| **Windows** | MSVC / Rust Windows toolchain, NASM, LLVM (`LIBCLANG_PATH`), Inno Setup 6 |
| **macOS** | Xcode, Node.js (`appdmg`) |
| **Linux** | Debian/Ubuntu (`apt` + `appimagetool`) |

</details>

---

## Kiến trúc & Mã nguồn thành phần

| Thành phần | Kho lưu trữ | Commit ghim | Giấy phép |
| --- | --- | --- | --- |
| **Ứng dụng FlClash (Nhánh Việt hóa)** | [`buiduchuy2010qn-prog/FlClash`](https://github.com/buiduchuy2010qn-prog/FlClash) | `main` | GNU GPL-3.0 |
| **Nhân Concord Rust (Tùy biến)** | [`buiduchuy2010qn-prog/concord`](https://github.com/buiduchuy2010qn-prog/concord) *(từ `concord-net/concord`)* | `c3854c5a` | GNU GPL-3.0 |
| **Thư viện giao diện `prism_ui`** | [`chen08209/prism_ui`](https://github.com/chen08209/prism_ui) | `753da5f8` | GNU GPL-3.0 |

## Hỗ trợ & Giấy phép

- **Tải bản mới & nhật ký thay đổi:** [GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases) · [Trang tải Web](https://buiduchuy2010qn-prog.github.io/FlClash/vi/) · [CHANGELOG.md](CHANGELOG.md)
- **Báo lỗi bảo mật / bản quyền riêng tư:** xem [SECURITY.md](SECURITY.md)
- **Dự án gốc:** [concord-net/FlClash](https://github.com/concord-net/FlClash) · [chen08209/FlClash](https://github.com/chen08209/FlClash)
- **Giấy phép:** [GNU General Public License v3.0 (GPL-3.0)](LICENSE) — giữ nguyên toàn bộ thông báo bản quyền tác giả gốc tại [NOTICE.md](NOTICE.md) và [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
