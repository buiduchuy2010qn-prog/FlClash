<div align="center">

<img src="assets/images/icon.png" alt="FlClash" width="88">

# FlClash (Vietnamese Fork — Concord Rust)

A multi-platform proxy client based on the Concord Rust core. Simple to use, open source and ad-free.

> **License, Attribution & Acceptable Use:** This repository is an independent **GNU GPL-3.0** modified fork of [concord-net/FlClash](https://github.com/concord-net/FlClash) (originally [chen08209/FlClash](https://github.com/chen08209/FlClash)), built on our modified [buiduchuy2010qn-prog/concord](https://github.com/buiduchuy2010qn-prog/concord) Rust core (forked from [concord-net/concord](https://github.com/concord-net/concord)), [chen08209/prism_ui](https://github.com/chen08209/prism_ui), and Flutter, and is **not affiliated with or endorsed by** the upstream authors. Provided **AS IS** under [LICENSE](LICENSE), [NOTICE.md](NOTICE.md), and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) solely as a general-purpose open-source network client for lawful user-configured endpoints; it includes no proxy servers, subscriptions, or credentials. See [CHANGELOG.md](CHANGELOG.md) for fork modifications and [SECURITY.md](SECURITY.md) for security or rights-holder inquiries.

**English** · [简体中文](README_zh_CN.md)

[![Release](https://img.shields.io/github/v/release/buiduchuy2010qn-prog/FlClash?style=flat-square&label=release)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/buiduchuy2010qn-prog/FlClash/total?style=flat-square&logo=github)](https://github.com/buiduchuy2010qn-prog/FlClash/releases)
[![License](https://img.shields.io/github/license/buiduchuy2010qn-prog/FlClash?style=flat-square)](LICENSE)

[Latest Release](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest) · [Download](#download) · [Changelog](CHANGELOG.md) · [Build from source](#build-from-source) · [Legal Notice](NOTICE.md) · [Upstream](https://github.com/concord-net/FlClash)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="FlClash dashboard on a MacBook and a phone" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## Fork Highlights (`v0.9.101` Android Stable · `v0.9.80` Windows Stable)

- **Concord Rust Core (`c3854c5a`)**: Native Rust [concord](https://github.com/buiduchuy2010qn-prog/concord) engine (forked from [concord-net/concord](https://github.com/concord-net/concord)) with dedicated secondary Tether TUN, mobile 4G/5G keep-alive & DNS/DoH/DoQ stability hardening, anti-DPI (Decoy SNI, TLS ClientHello fragmentation, TCP raw split), Smart proxy group auto-selection, and native Tailscale mesh integration.
- **Unified VPN Network Sharing & Hotspot Hub**: Supports 3 Android sharing modes in one place — Transparent Wi-Fi VPN Hotspot (Wireless ADB / Shizuku `testtun`), Root Full-Control Hotspot (`iptables`), and Bank-Safe Proxy LAN (`HTTP`/`SOCKS5` + auth + auto-refreshing QR) — plus **Wait for System Wi-Fi Hotspot** auto-hook, prerequisite checklists, Android 17 Local Network Permission handling, fail-closed leak protection, and live client monitoring.
- **Bank Privacy & Continuous Bank Guard**: One-tap hiding of USB/Wireless Debugging & Developer Options (`debug_only`, `keep_hotspot`, `full`), automatic restore via `AlarmManager`/boot recovery, Quick Settings tile, banking app VPN bypass, and foreground alert guard.
- **Smart Hub, 4G/Zero-Rated Optimizer & 24/7 Smart Failover**: 4G/5G & Speed Boost presets, Carrier Doctor & 4G IP Hunter, 1-tap Cloudflare WARP (`WireGuard` / `AmneziaWG` / `MASQUE`), offline YAML profile security audit, TLS SHA-256 certificate pinning, Zero-Route Standby, per-app/domain/node traffic usage, IP purity inspection, and custom 2K/8K wallpapers.
- **Complete 8-Language & Vietnamese UI**: 100% Vietnamese localization (`vi`, `en`, `zh`, `ja`, `ko`, `ru`, `fr`, `es`), Vietnamese diacritic font preview (`Aa Ăă Đđ Ơơ Ưư — Tiếng Việt`), and localized minimum-version gate messaging.
- **Verified In-App OTA & 16 KB ELF Alignment**: Platform-scoped GitHub Releases discovery with Atom-feed fallback, `min_version.json` gate, `FlClash-<version>-SHA256SUMS` + `manifest.json` integrity verification, persistent V2 release signing key, and 12/12 16 KB ELF page-aligned ARM64 libraries.

### Tóm tắt nhánh Việt hóa (`v0.9.101` Android ổn định · `v0.9.80` Windows ổn định)

- **Nhân Concord Rust tùy biến (`c3854c5a`)**: Tối ưu mạnh cho 4G/5G và gói nền 0đ, chống DPI trực tiếp trong lõi (Decoy SNI không cần Root, Phân mảnh TLS, tách gói TCP), tối ưu hồ sơ lớn vượt mốc 4 MiB, nhóm Smart thông minh và hỗ trợ Tailscale.
- **Trung tâm Phát mạng & Chia sẻ VPN hợp nhất**: Đủ 3 chế độ (Wi-Fi Trong Suốt ADB/Shizuku, Wi-Fi Toàn Quyền Root `iptables`, Proxy LAN an toàn Ngân hàng kèm QR tự cập nhật), hỗ trợ **Chờ phát Wi-Fi hệ thống** tự gắn VPN khi kéo thanh trạng thái, bảng điều kiện rõ ràng, hỗ trợ quyền Mạng nội bộ Android 17 và chống rò IP 4G trực tiếp.
- **Ẩn gỡ lỗi Ngân hàng & Bảo vệ liên tục**: Ẩn Gỡ lỗi USB/Không dây 1 chạm kèm tự khôi phục, cảnh báo khi mở app ngân hàng và danh sách miễn trừ ứng dụng ngân hàng.
- **Trung tâm Thông minh & Tiện ích 4G**: Tối ưu 4G/Tăng tốc, Trợ lý SIM & Săn IP 4G, tạo Cloudflare WARP 1 chạm (WireGuard/AmneziaWG/MASQUE), Tự động đổi node 24/7, Chờ VPN không định tuyến (Zero-Route Standby), Kiểm toán bảo mật hồ sơ, Thống kê lưu lượng & Độ sạch IP.
- **Cập nhật OTA trong ứng dụng an toàn**: Tự động kiểm tra bản mới nhất theo từng hệ điều hành, xác thực chữ ký V2 cố định và đối chiếu `SHA256SUMS` / `manifest.json` trước khi cài đặt, đạt chuẩn căn chỉnh ELF 16 KB cho Android ARM64.

## Features

- **One app for Android, Windows, macOS and Linux**, with prebuilt releases for Android (`arm64` / `armv7`) and Windows (`amd64`).
- **Concord Rust core** with rule routing, Smart/URL-test proxy groups, accurate delay tests, system proxy, TUN mode, anti-DPI, and Tailscale mesh networking.
- **Profiles** from a subscription link or a file, with a built-in editor, override scripts, offline security audit, TLS certificate pinning, and custom rules/proxies/groups.
- **Live views** of requests, daily/weekly/monthly traffic usage, IP purity, DNS queries, MITM inspection and logs.
- **Material You design with Apple-style interaction**: dynamic color, light and dark themes, custom wallpapers, continuous corners, sheets that snap between heights, and layouts that adapt from phones to desktops, built on [prism_ui](https://github.com/chen08209/prism_ui).
- **Backup and restore** through WebDAV or a local file (including Smart Hub schema v3 settings and wallpaper).
- **Platform touches**: Home Screen Widget, Quick Settings tiles (VPN, Hotspot, Bank Privacy), per-app proxy, Android 17 Local Network Permission, and Android TV support on Android; tray menu, Helper service, and global hotkeys on desktop.
- **Open source and ad-free**, licensed under GPL-3.0.

## Download

Get verified fork releases from [Fork GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest) (in-app OTA verifies every package against `FlClash-<version>-SHA256SUMS` and `manifest.json`):

| Platform | Latest Stable | Direct Downloads | Notes |
| --- | --- | --- | --- |
| Android | [`v0.9.101`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.101) | [APK `arm64-v8a`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.101/FlClash-0.9.101-android-arm64.apk) · [APK `armeabi-v7a`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.101/FlClash-0.9.101-android-armv7.apk) · [`SHA256SUMS`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.101/FlClash-0.9.101-SHA256SUMS) | Most phones use `arm64` (16 KB ELF aligned); older 32-bit devices use `armv7`. |
| Windows 10/11 | [`v0.9.80`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.80) | [Setup `x64` (`.exe`)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.80/FlClash-0.9.80-windows-amd64-setup.exe) · [Portable `x64` (`.zip`)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.80/FlClash-0.9.80-windows-amd64-portable.zip) · [`SHA256SUMS`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.80/FlClash-0.9.80-SHA256SUMS) | Windows x64 builds tracked independently via `min_version.json`. |
| macOS / Linux | Source / Upstream | Build from source or use [Upstream Releases](https://github.com/concord-net/FlClash/releases) | Upstream maintains macOS `.dmg` and Linux `.deb`/`.rpm`/AppImage packages. |

<p>
  <a href="https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
</p>

**macOS first launch**

The app is not notarized, so macOS refuses to open it the first time. After dragging it to Applications, run
`xattr -dr com.apple.quarantine /Applications/FlClash*.app`, or choose Open Anyway under System Settings > Privacy &
Security. Later updates install from inside the app.

**Linux tray icon**

The tray icon is a StatusNotifierItem. KDE Plasma, XFCE and most panels show it as is; GNOME needs the
AppIndicator and KStatusNotifierItem Support extension.

**Unattended desktop**

FlClash starts the core only after the disclaimer is accepted. Where nobody can click it, such as a container, set
`FLCLASH_ACCEPT_DISCLAIMER=1` in the app's environment to accept it on first launch.

## Usage

**Import a profile from a link.** Opening a link in this form imports the subscription into FlClash. The `clashmeta://`
and `flclash://` schemes work the same way.

```text
clash://install-config?url=<URL-encoded subscription link>
```

**Automate on Android.** Tasker, MacroDroid and similar apps can start, stop or toggle the proxy by starting an
activity with one of these actions:

```text
com.follow.clash.action.START
com.follow.clash.action.STOP
com.follow.clash.action.TOGGLE
```

From a computer, the same works over adb:

```bash
adb shell am start -a com.follow.clash.action.TOGGLE
```

## Build from source

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 (CI builds use `3.50.3`),
[Rust](https://rustup.rs/) installed through rustup, and [Go](https://go.dev/dl/) `1.27.3` (for the Tailscale `tsnet` bridge). Each platform builds on its own
host, except Android, which builds anywhere.

```bash
git clone --recursive https://github.com/buiduchuy2010qn-prog/FlClash.git
cd FlClash
flutter pub get
dart run tool/package.dart android --arch arm64,armv7   # or windows, macos, linux
```

Packages land in `dist/`. The Concord Rust core and native libraries are compiled as part of the Flutter build.

| Platform | Also needed |
| --- | --- |
| Android | Android SDK with the NDK (`r28c`). Add `--arch arm64` or `--arch arm64,armv7` to select specific ABIs. |
| Windows | MSVC / Rust Windows toolchain, NASM, LLVM (`LIBCLANG_PATH`), and [Inno Setup](https://jrsoftware.org/isinfo.php) 6 for the installer. |
| macOS | Xcode and Node.js. The script installs `appdmg` through npm. |
| Linux | Debian or Ubuntu. The script installs the build packages with apt and downloads `appimagetool`. |

Run `dart run tool/package.dart --help` for the remaining options, such as `--targets` to build only some package formats or `--dry-run` to list the files a run would write.

## Support

For release downloads and fork change notes, check [Fork GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases) and [CHANGELOG.md](CHANGELOG.md). For security disclosures or license/attribution inquiries related to this fork, please follow [SECURITY.md](SECURITY.md).

For upstream discussions and unmodified releases, visit [concord-net/FlClash](https://github.com/concord-net/FlClash) and [Upstream GitHub Issues](https://github.com/concord-net/FlClash/issues).

## License

FlClash and this modified fork are released under the [GNU General Public License v3.0 (GPL-3.0)](LICENSE).

- **Compliance (GPL-3.0 Sections 4, 5 & 6):** All original copyright notices ([concord-net/FlClash](https://github.com/concord-net/FlClash), [chen08209/FlClash](https://github.com/chen08209/FlClash), [concord-net/concord](https://github.com/concord-net/concord), [chen08209/prism_ui](https://github.com/chen08209/prism_ui)) are preserved; fork modifications are documented in [NOTICE.md](NOTICE.md) and [CHANGELOG.md](CHANGELOG.md), and third-party component notices are detailed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Full corresponding source code is published alongside every release.
- **No Warranty & Acceptable Use (GPL-3.0 Sections 15 & 16):** Distributed **AS IS**, without warranty of any kind, solely as a general-purpose network client for lawful user-configured endpoints. For security or rights-holder inquiries, see [SECURITY.md](SECURITY.md).
