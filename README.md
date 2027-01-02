<div align="center">

<img src="assets/images/icon.png" alt="FlClash" width="92">

# FlClash (Vietnamese Fork — Concord Rust)

**A multi-platform proxy client powered by the Concord Rust core — with rootless anti-DPI, 3-mode VPN Wi-Fi Hotspot, Bank Privacy Guard, Smart Hub 4G tools, and SHA-256 verified OTA.**

**English** · [Tiếng Việt](README_vi.md) · [简体中文](README_zh_CN.md)

[![Download Site](https://img.shields.io/badge/Download_Site-GitHub_Pages-f04d13?style=flat-square&logo=githubpages&logoColor=white)](https://buiduchuy2010qn-prog.github.io/FlClash/)
[![Android Latest](https://img.shields.io/github/v/release/buiduchuy2010qn-prog/FlClash?style=flat-square&label=Android&color=168039&logo=android&logoColor=white)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest)
[![Windows Latest](https://img.shields.io/github/v/release/buiduchuy2010qn-prog/FlClash?style=flat-square&label=Windows&color=2d7d9a&logo=windows&logoColor=white)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest)
[![CI](https://img.shields.io/github/actions/workflow/status/buiduchuy2010qn-prog/FlClash/ci.yaml?branch=main&style=flat-square&label=CI&logo=githubactions&logoColor=white)](https://github.com/buiduchuy2010qn-prog/FlClash/actions/workflows/ci.yaml)
[![Downloads](https://img.shields.io/github/downloads/buiduchuy2010qn-prog/FlClash/total?style=flat-square&logo=github)](https://github.com/buiduchuy2010qn-prog/FlClash/releases)
[![16KB ELF](https://img.shields.io/badge/ARM64_ELF-16_KB_Aligned-00a741?style=flat-square)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest)
[![License](https://img.shields.io/github/license/buiduchuy2010qn-prog/FlClash?style=flat-square)](LICENSE)

[Web Portal](https://buiduchuy2010qn-prog.github.io/FlClash/) · [Direct Download](#download) · [3-Mode Hotspot Matrix](#unified-vpn-hotspot--network-sharing) · [Guides & OEM Setup](#quick-guides--oem-setup) · [Changelog](CHANGELOG.md) · [Legal Notice](NOTICE.md) · [Upstream](https://github.com/concord-net/FlClash)

</div>

> **License, Attribution & Acceptable Use:** This repository is an independent **GNU GPL-3.0** modified fork of [concord-net/FlClash](https://github.com/concord-net/FlClash) (originally [chen08209/FlClash](https://github.com/chen08209/FlClash)), built on our modified [buiduchuy2010qn-prog/concord](https://github.com/buiduchuy2010qn-prog/concord) Rust core (forked from [concord-net/concord](https://github.com/concord-net/concord)), [chen08209/prism_ui](https://github.com/chen08209/prism_ui), and Flutter, and is **not affiliated with or endorsed by** the upstream authors. Provided **AS IS** under [LICENSE](LICENSE), [NOTICE.md](NOTICE.md), and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) solely as a general-purpose open-source network client for lawful user-configured endpoints; it includes no proxy servers, subscriptions, or credentials. See [CHANGELOG.md](CHANGELOG.md) for fork modifications and [SECURITY.md](SECURITY.md) for security or rights-holder inquiries.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="FlClash dashboard on a MacBook and a phone" src="snapshots/preview.png" width="92%">
  </picture>
</p>

---

## Download

Use the interactive [Download Portal](https://buiduchuy2010qn-prog.github.io/FlClash/) or grab verified releases directly from [Fork GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest). In-app OTA verifies every package against `FlClash-<version>-SHA256SUMS`, `manifest.json`, and [min_version.json](min_version.json).

| Platform | Latest Stable | Package | Size | `SHA-256` |
| --- | --- | --- | ---: | --- |
| **Android (64-bit)** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-android-arm64.apk`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-android-arm64.apk) *(Recommended · 16 KB ELF)* | 48.4 MB | `41e55372c013962d843f169e059463be8c5f4c92b62a6847a5d8cf9859857ed4` |
| **Android (32-bit)** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-android-armv7.apk`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-android-armv7.apk) *(Legacy 32-bit)* | 46.3 MB | `e86447bce84c4dd3c6dbb45ba17bc6368193ae59e1025a5c31bbbb532e12befb` |
| **Windows x64 (Setup)** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-windows-amd64-setup.exe`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-windows-amd64-setup.exe) | 36.7 MB | `7a31b594aec5dd1de482b6da1d893ed0db00ac5b3a20c111aadeef78b2ef54ba` |
| **Windows x64 (Portable)** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-windows-amd64-portable.zip`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-windows-amd64-portable.zip) | 55.9 MB | `5343d49df744ec3878ca439c77dbb487f3ef3819d1af6d825e77bb5c67baaac6` |
| **macOS / Linux** | Source / Upstream | Build from source below or use [Upstream Releases](https://github.com/concord-net/FlClash/releases) | — | — |

- **Persistent Android V2 Signing Cert (SHA-256):** `598f9a010b2ac49856a426b281e737c05735fc8877df665d787340eb905d81ce`
- **Verification manifests:** [`FlClash-0.9.108-SHA256SUMS`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-SHA256SUMS) · [`manifest.json`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/manifest.json) · [`min_version.json`](https://raw.githubusercontent.com/buiduchuy2010qn-prog/FlClash/main/min_version.json)

---

## Fork Highlights

- **Concord Rust Core (`c3854c5a`) & Rootless Anti-DPI**: Modified Rust [concord](https://github.com/buiduchuy2010qn-prog/concord) engine with dedicated secondary Tether TUN, 4G/5G keep-alive & DNS/DoH/DoQ hardening, rootless **Decoy SNI** (auto TTL hop probing + network recovery), **TLS ClientHello fragmentation**, raw TCP split for HTTP/WS port 80, native processing for `>4 MiB` profiles, Smart proxy groups, and Tailscale mesh networking.
- **Unified 3-Mode VPN Hotspot & Auto-Hook**: Single-hub sharing control across Wireless ADB/Shizuku (`testtun`), Root (`iptables`), and Bank-Safe Proxy LAN (`HTTP`/`SOCKS5` + auth + auto-refreshing QR), with **Wait for System Wi-Fi Hotspot** auto-hook, prerequisite checklists (`X/Y`), Android 17 Local Network Permission support, fail-closed leak protection, and live client quota/blocking.
- **Bank Privacy & Continuous Bank Guard**: One-tap stealth modes (`debug_only`, `keep_hotspot`, `full`), `AlarmManager` & boot auto-restore, Quick Settings tile, foreground banking app alert guard, and 48+ banking/government app VPN bypass.
- **Smart Hub, 4G Tools & 24/7 Failover**: 4G & Speed Boost presets, Carrier Doctor, multi-round 4G IP Hunter, 1-tap Cloudflare WARP generator (`WireGuard` / `AmneziaWG` / `MASQUE`), Zero-Route Standby on trusted Wi-Fi, 24/7 background smart failover, offline 12-vector YAML security audit, per-profile TLS SHA-256 certificate pinning, IP purity scoring, traffic analytics, and 2K/8K custom wallpapers.
- **Complete 8-Language & Vietnamese Localization**: 100% Vietnamese UI (`vi`, `en`, `zh`, `ja`, `ko`, `ru`, `fr`, `es`) with Vietnamese diacritic font previews and localized version-gate messaging — see full Vietnamese guide in [README_vi.md](README_vi.md).
- **Verified In-App OTA & 16 KB ELF Alignment**: Platform-scoped GitHub Releases discovery with Atom-feed fallback, `SHA256SUMS` + `manifest.json` verification, persistent V2 release signing key, and 12/12 16 KB ELF page-aligned ARM64 libraries.

---

## Unified VPN Hotspot & Network Sharing

| Capability | Transparent Wi-Fi (`ADB / Shizuku`) | Root Full-Control (`iptables`) | Proxy LAN (Bank-Safe) |
| --- | --- | --- | --- |
| **Requirement** | Android 11+ · One-time Wireless ADB pair or Shizuku | Rooted device (`Magisk` / `KernelSU`) | No Root, no ADB/Shizuku needed |
| **Client Setup** | Connect to Wi-Fi — zero client proxy config | Connect to Wi-Fi — zero client proxy config | Enter `IP:Port` or scan live auto-refreshing QR |
| **Wait for System Hotspot** | Supported (toggle OS Hotspot to auto-attach VPN) | Supported (auto-reapplies rules on hotspot/network change) | N/A (exposes LAN proxy directly) |
| **Banking App Safety** | Integrates with Bank Privacy auto-pause & restore | Works even with debugging hidden | Always safe (debugging stays off) |
| **Leak Protection** | Fail-closed upstream lock + VPN-drop kill-switch | Forced DNS 53 + cellular/IPv6 leak blocks | Proxied apps route through LAN gateway |
| **Controls & Android 17** | Live client limits, SoftAP band (2.4/5/6 GHz), Wi-Fi 6 | Root helper client tracking (no Magisk log spam) | Android 17 Local Network Permission + auth credentials |

---

## Quick Guides & OEM Setup

<details>
<summary><strong>1. Android OEM & Wireless ADB Tips (Samsung, Xiaomi, OPPO/Vivo, Android 15–17)</strong></summary>

- **Android 15–17 Wireless ADB Pairing**: If mDNS auto-discovery is blocked, tap **"Enter port & code"** right on the pairing notification and input `PORT CODE` (e.g. `34547 684442`).
- **Xiaomi / HyperOS**: Enable **"USB debugging (Security settings)"** in Developer Options.
- **OPPO / Realme / Vivo**: Enable **"Disable permission monitoring"** at the bottom of Developer Options.
- **Samsung One UI**: Keep USB Debugging enabled so Android preserves TCP 5555 for offline 4G hotspot sessions.
- **Android 17 Proxy LAN**: If Local Network Permission is denied, tap the inline **App Settings** shortcut; returning to FlClash refreshes LAN gateway IPs and QR immediately.

</details>

<details>
<summary><strong>2. Profile Import, Automation & Desktop Notes</strong></summary>

Import a profile via URL scheme (`clash://`, `clashmeta://`, `flclash://`):

```text
clash://install-config?url=<URL-encoded subscription link>
```

Automate Android VPN via Tasker, MacroDroid, or ADB:

```text
com.follow.clash.action.START
com.follow.clash.action.STOP
com.follow.clash.action.TOGGLE
```

```bash
adb shell am start -a com.follow.clash.action.TOGGLE
```

- **macOS first launch**: Run `xattr -dr com.apple.quarantine /Applications/FlClash*.app` or choose **Open Anyway** in Privacy & Security.
- **Linux tray icon**: StatusNotifierItem; GNOME requires the AppIndicator Support extension.
- **Unattended desktop**: Set `FLCLASH_ACCEPT_DISCLAIMER=1` to accept the first-launch disclaimer automatically.

</details>

<details>
<summary><strong>3. Build from Source</strong></summary>

Toolchain versions (matching GitHub Actions CI): [Flutter](https://docs.flutter.dev/get-started/install) **`3.50.3`**, [Rust](https://rustup.rs/) via rustup, [Go](https://go.dev/dl/) **`1.27.3`** (for Tailscale `tsnet`), and Android NDK **`r28c`**.

```bash
git clone --recursive https://github.com/buiduchuy2010qn-prog/FlClash.git
cd FlClash
flutter pub get
dart run tool/package.dart android --arch arm64,armv7   # or windows, macos, linux
```

| Platform | Additional Requirements |
| --- | --- |
| **Android** | Android SDK with NDK `r28c` (`--arch arm64` or `--arch arm64,armv7`) |
| **Windows** | MSVC / Rust Windows toolchain, NASM, LLVM (`LIBCLANG_PATH`), [Inno Setup 6](https://jrsoftware.org/isinfo.php) |
| **macOS** | Xcode and Node.js (`appdmg`) |
| **Linux** | Debian or Ubuntu (`apt` build deps + `appimagetool`) |

</details>

---

## Architecture & Component Sources

| Component | Repository | Pinned Commit | License |
| --- | --- | --- | --- |
| **FlClash App (Fork)** | [`buiduchuy2010qn-prog/FlClash`](https://github.com/buiduchuy2010qn-prog/FlClash) | `main` | GNU GPL-3.0 |
| **Concord Rust Core (Fork)** | [`buiduchuy2010qn-prog/concord`](https://github.com/buiduchuy2010qn-prog/concord) *(forked from `concord-net/concord`)* | `c3854c5a` | GNU GPL-3.0 |
| **Prism UI Library** | [`chen08209/prism_ui`](https://github.com/chen08209/prism_ui) | `753da5f8` | GNU GPL-3.0 |

## Support & License

- **Downloads & Release Notes:** [Download Portal](https://buiduchuy2010qn-prog.github.io/FlClash/) · [Fork GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases) · [CHANGELOG.md](CHANGELOG.md)
- **Security / Attribution Inquiries:** see [SECURITY.md](SECURITY.md)
- **Upstream Project:** [concord-net/FlClash](https://github.com/concord-net/FlClash) · [Upstream Issues](https://github.com/concord-net/FlClash/issues)
- **License:** [GNU General Public License v3.0 (GPL-3.0)](LICENSE) — all original copyright notices ([concord-net/FlClash](https://github.com/concord-net/FlClash), [chen08209/FlClash](https://github.com/chen08209/FlClash), [concord-net/concord](https://github.com/concord-net/concord), [chen08209/prism_ui](https://github.com/chen08209/prism_ui)) are preserved verbatim in [NOTICE.md](NOTICE.md) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
