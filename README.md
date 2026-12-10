<div align="center">

<img src="assets/images/icon.png" alt="FlClash" width="88">

# FlClash (Vietnamese Fork — Concord Rust)

A multi-platform proxy client based on the Concord Rust core. Simple to use, open source and ad-free.

> **License, Attribution & Acceptable Use:** This repository is an independent **GNU GPL-3.0** modified fork of [concord-net/FlClash](https://github.com/concord-net/FlClash) (originally [chen08209/FlClash](https://github.com/chen08209/FlClash)), built on the [concord-net/concord](https://github.com/concord-net/concord) Rust core, [chen08209/prism_ui](https://github.com/chen08209/prism_ui), and Flutter, and is **not affiliated with or endorsed by** the upstream authors. Provided **AS IS** under [LICENSE](LICENSE), [NOTICE.md](NOTICE.md), and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) solely as a general-purpose open-source network client for lawful user-configured endpoints; it includes no proxy servers, subscriptions, or credentials. See [CHANGELOG.md](CHANGELOG.md) for fork modifications and [SECURITY.md](SECURITY.md) for security or rights-holder inquiries.

**English** · [简体中文](README_zh_CN.md)

[![Release](https://img.shields.io/github/v/release/buiduchuy2010qn-prog/FlClash?include_prereleases&style=flat-square&label=release)](https://github.com/buiduchuy2010qn-prog/FlClash/releases)
[![Downloads](https://img.shields.io/github/downloads/buiduchuy2010qn-prog/FlClash/total?style=flat-square&logo=github)](https://github.com/buiduchuy2010qn-prog/FlClash/releases)
[![License](https://img.shields.io/github/license/buiduchuy2010qn-prog/FlClash?style=flat-square)](LICENSE)

[Upstream](https://github.com/concord-net/FlClash) · [Download](#download) · [Changelog](CHANGELOG.md) · [Build from source](#build-from-source) · [Legal Notice](NOTICE.md)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="FlClash dashboard on a MacBook and a phone" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## Fork Highlights (`v0.9.68-pre.1` — Concord Rust Phase 1 Pre-release)

- **Concord Rust core migration**: Rebased onto upstream `concord-net/FlClash` (`v0.9.6-pre.2`) with the native Rust [concord](https://github.com/concord-net/concord) engine for lower memory overhead, improved connection stability, and native Tailscale mesh integration.
- **Complete 8-language & Vietnamese UI**: 100% Vietnamese localization across all 1,353 UI strings (`vi`, `en`, `zh`, `ja`, `ko`, `ru`, `fr`, `es`), Vietnamese diacritic font preview (`Aa Ăă Đđ Ơơ Ưư — Tiếng Việt`), monospace fallback typography, and localized minimum-version gate messaging.
- **Traffic Usage, IP Purity & Requests timeline**: Local on-device day/week/month traffic breakdowns by app, domain, and node; outbound IP purity scoring with per-source deduction details; and timeline-backed Requests, DNS, and MITM remote-resource views.
- **Pre-release isolation & verified OTA**: Distributed exclusively on the pre-release update channel (`pre`) so stable `v0.9.67` users on `main` are unaffected. In-app OTA updates discover platform-scoped builds from GitHub Releases with Atom-feed fallback and verify packages against `SHA256SUMS` and `manifest.json`.
- **Subscription compatibility**: Automatic response decompression and resilient fallback `User-Agent` handling for profile imports and updates.

### Tóm tắt bản thử nghiệm nhánh Việt hóa (`v0.9.68-pre.1` — Giai đoạn 1 Concord Rust)

- Chuyển đổi sang nhân **Concord Rust** thế hệ mới (kế thừa từ `concord-net/FlClash` `v0.9.6-pre.2`) giúp kết nối ổn định hơn, tiết kiệm bộ nhớ và hỗ trợ kết nối mạng lưới **Tailscale** trực tiếp.
- Hoàn thiện 100% bản địa hóa **Tiếng Việt** trên toàn bộ 8 ngôn ngữ, bổ sung xem trước dấu Tiếng Việt khi chọn phông chữ, phông dự phòng cho mã/nhật ký và Việt hóa màn hình yêu cầu cập nhật.
- Bổ sung thống kê lưu lượng theo ngày/tuần/tháng (tách theo ứng dụng, tên miền và nút — lưu hoàn toàn trên thiết bị), đánh giá **Độ sạch IP** chi tiết theo từng nguồn, và cách ly kênh cập nhật thử nghiệm `pre` có xác thực `SHA256SUMS` cùng nguồn dự phòng Atom Feed.

## Features

- **One app for Android, Windows, macOS and Linux**, with x64 and ARM64 builds on the desktop.
- **Concord core** with rule routing, proxy groups, latency tests, system proxy, TUN mode and Tailscale mesh networking.
- **Profiles** from a subscription link or a file, with a built-in editor, override scripts, and custom rules, proxies and proxy groups.
- **Live views** of requests, traffic usage, DNS queries, MITM inspection and logs.
- **Material You design with Apple-style interaction**: dynamic color, light and dark themes, continuous corners, sheets that snap between heights, and layouts that adapt from phones to desktops, built on [prism_ui](https://github.com/chen08209/prism_ui).
- **Backup and restore** through WebDAV or a local file.
- **Platform touches**: a Quick Settings tile, per-app proxy and Android TV support on Android; a tray menu and global hotkeys on the desktop.
- **Open source and ad-free**, licensed under GPL-3.0.

## Download

Get fork releases and pre-releases from [Fork GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases) (in-app OTA verifies downloads against `FlClash-<version>-SHA256SUMS` and `manifest.json`):

| Platform | Packages | Notes |
| --- | --- | --- |
| Android (`v0.9.68-pre.1`) | APK for `arm64` (`arm64-v8a`, 64-bit) and `armv7` (`armeabi-v7a`, 32-bit) | Modern phones use `arm64`; older 32-bit devices use `armv7`. Opt in via the `Pre-release` update channel in About. |
| Windows 10 and later (`v0.9.68-pre.1`) | Installer (`.exe`) and portable `.zip` (`amd64`) | Built for Windows x64; see [GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases) for desktop assets. |
| macOS / Linux | Build from source or use [Upstream Releases](https://github.com/concord-net/FlClash/releases) | Upstream maintains macOS `.dmg` and Linux `.deb`/`.rpm`/AppImage packages. |

<p>
  <a href="https://github.com/buiduchuy2010qn-prog/FlClash/releases"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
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

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 (CI builds use 3.50.2),
[Rust](https://rustup.rs/) installed through rustup, and [Go](https://go.dev/dl/) 1.27 (for the Tailscale `tsnet` bridge). Each platform builds on its own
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
