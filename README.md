<div align="center">

<img src="assets/images/icon.png" alt="FlClash" width="88">

# FlClash (Vietnamese Fork)

A multi-platform proxy client based on ClashMeta (`mihomo`). Simple to use, open source and ad-free.

> **License, Attribution & Acceptable Use:** This repository is an independent **GNU GPL-3.0** modified fork of [chen08209/FlClash](https://github.com/chen08209/FlClash), built on the [MetaCubeX/mihomo](https://github.com/MetaCubeX/mihomo) core and Flutter, and is **not affiliated with or endorsed by** the upstream authors. Provided **AS IS** under [LICENSE](LICENSE), [NOTICE.md](NOTICE.md), and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) solely as a general-purpose open-source network client for lawful user-configured endpoints; it includes no proxy servers, subscriptions, or credentials. See [CHANGELOG.md](CHANGELOG.md) for fork modifications and [SECURITY.md](SECURITY.md) for security or rights-holder inquiries.

**English** · [简体中文](README_zh_CN.md)

[![Release](https://img.shields.io/github/v/release/buiduchuy2010qn-prog/FlClash?style=flat-square&label=release)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/buiduchuy2010qn-prog/FlClash/total?style=flat-square&logo=github)](https://github.com/buiduchuy2010qn-prog/FlClash/releases)
[![License](https://img.shields.io/github/license/buiduchuy2010qn-prog/FlClash?style=flat-square)](LICENSE)

[Upstream](https://github.com/chen08209/FlClash) · [Download](#download) · [Changelog](CHANGELOG.md) · [Build from source](#build-from-source) · [Legal Notice](NOTICE.md)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="FlClash dashboard on a MacBook and a phone" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## Fork Highlights (up to v0.9.65)

- **Multi-language & Vietnamese UI**: Complete localization across 8 languages (`vi`, `en`, `zh`, `ja`, `ko`, `ru`, `fr`, `es`) with tuned Vietnamese typography.
- **Android background & low-memory stability**: Configurable **Core Memory Mode** (`low` 96 MB / `balanced` 160 MB / `maximum`) backed by Go runtime memory budgets (`SetMemoryLimit`/`SetGCPercent`), Android 14+ trim handling, and an always-on Android LMK memory-pressure guard.
- **Faster latency testing & routing resilience**: Configurable Android ping concurrency (`4 / 6 / 10 / 16` nodes), parallel batched **Smart Failover** (4-node wave probing when auto-failover is enabled, preserving sequential 1-by-1 probing when off), multi-stream speedtest sampling, and quick TUN MTU presets (`1400` / `1500` / `9000` / Custom).
- **Smart Hub & Android utilities**: Passive connection health diagnostics, offline VPN profile security audit and hardening, Android Home Screen Widget, 400-day daily traffic statistics, local Wi-Fi Hotspot / Tether Hub client management (via Shizuku / Wireless ADB / Root), per-app VPN routing bypass, screen-capture privacy controls, and quick cellular network interface refresh.
- **Verified in-app OTA updates**: SHA-256 checksum verification (`SHA256SUMS` + `manifest.json`) with platform-separated update metadata ([min_version.json](min_version.json)) and consistent release signing across Android `arm64` and `armv7` builds.

### Tóm tắt tính năng nhánh Việt hóa (đến v0.9.65)

- Hỗ trợ đầy đủ Tiếng Việt cùng 7 ngôn ngữ khác; tối ưu độ ổn định chạy nền trên Android nhờ **Giới hạn RAM lõi mạng** (`96 MB / 160 MB / Tối đa`) và bộ bảo vệ bộ nhớ luôn bật.
- Tùy chỉnh số luồng quét ping trên Android (`4 / 6 / 10 / 16`), chọn nhanh MTU (`1400 / 1500 / 9000`), Smart Failover dò song song theo nhóm khi bật tự đổi node, kèm **Smart Hub** (chẩn đoán mạng, thống kê lưu lượng 400 ngày, widget, phát Wi-Fi cục bộ qua Shizuku/ADB/Root, làm mới kết nối di động nhanh) và cập nhật OTA xác thực SHA-256 cho cả Android 64-bit (`arm64`) lẫn 32-bit (`armv7`).

## Features

- **One app for Android, Windows, macOS and Linux**, with x64 and ARM64 builds on the desktop.
- **mihomo (Clash.Meta) core** with rule routing, proxy groups, latency tests, system proxy and TUN mode.
- **Profiles** from a subscription link or a file, with a built-in editor, override scripts, and custom rules,
  proxies and proxy groups.
- **Live views** of connections, requests, DNS queries and logs.
- **Material You design with Apple-style interaction**: dynamic color, light and dark themes, continuous corners,
  sheets that snap between heights, and layouts that adapt from phones to desktops.
- **Backup and restore** through WebDAV or a local file.
- **Platform touches**: a Quick Settings tile, per-app proxy and Android TV support on Android; a tray menu and
  global hotkeys on the desktop.
- **Open source and ad-free**, licensed under GPL-3.0.

## Download

Get the latest fork builds from [Fork GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest) (in-app OTA verifies downloads against `FlClash-<version>-SHA256SUMS` and `manifest.json`):

| Platform | Packages | Notes |
| --- | --- | --- |
| Android (`v0.9.62+`) | APK for `arm64` (`arm64-v8a`, 64-bit) and `armv7` (`armeabi-v7a`, 32-bit) | Modern phones use `arm64`; older 32-bit Android devices or 32-bit environments use `armv7`. |
| Windows 10 and later (`v0.9.65+`) | Installer (`.exe`) and portable `.zip` (`amd64`) | Built for Windows x64; see [GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases) for desktop assets. |
| macOS / Linux | Build from source or use [Upstream Releases](https://github.com/chen08209/FlClash/releases/latest) | Upstream maintains macOS `.dmg` and Linux `.deb`/`.rpm`/AppImage packages. |

<p>
  <a href="https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
</p>

**Homebrew**

```bash
brew tap chen08209/tap
brew install --cask flclash
```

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

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 (release builds use 3.50.1),
[Go](https://go.dev/dl/) 1.27 and [Rust](https://rustup.rs/) installed through rustup. Each platform builds on its own
host, except Android, which builds anywhere.

```bash
git clone --recursive https://github.com/buiduchuy2010qn-prog/FlClash.git
cd FlClash
flutter pub get
dart run tool/package.dart android --arch arm64,armv7   # or windows, macos, linux
```

Packages land in `dist/`. The Go core and the Rust libraries are compiled as part of the Flutter build.

| Platform | Also needed |
| --- | --- |
| Android | Android SDK with the NDK (`r28c`). Add `--arch arm64` or `--arch arm64,armv7` to select specific ABIs. |
| Windows | GCC (MinGW-w64) for the core and [Inno Setup](https://jrsoftware.org/isinfo.php) 6 for the installer. |
| macOS | Xcode and Node.js. The script installs `appdmg` through npm. |
| Linux | Debian or Ubuntu. The script installs the build packages with apt and downloads `appimagetool`. |

Run `dart run tool/package.dart --help` for the remaining options, such as `--targets` to build only some package formats or `--dry-run` to list the files a run would write.

## Support

For release downloads and fork change notes, check [Fork GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases) and [CHANGELOG.md](CHANGELOG.md). For security disclosures or license/attribution inquiries related to this fork, please follow [SECURITY.md](SECURITY.md).

For upstream discussions and unmodified releases, visit [chen08209/FlClash](https://github.com/chen08209/FlClash) and [Upstream GitHub Issues](https://github.com/chen08209/FlClash/issues).

## License

FlClash and this modified fork are released under the [GNU General Public License v3.0 (GPL-3.0)](LICENSE).

- **Compliance (GPL-3.0 Sections 4, 5 & 6):** All original copyright notices ([chen08209/FlClash](https://github.com/chen08209/FlClash), [MetaCubeX/mihomo](https://github.com/MetaCubeX/mihomo)) are preserved; fork modifications are documented in [NOTICE.md](NOTICE.md) and [CHANGELOG.md](CHANGELOG.md), and third-party component notices are detailed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Full corresponding source code is published alongside every release.
- **No Warranty & Acceptable Use (GPL-3.0 Sections 15 & 16):** Distributed **AS IS**, without warranty of any kind, solely as a general-purpose network client for lawful user-configured endpoints. For security or rights-holder inquiries, see [SECURITY.md](SECURITY.md).
