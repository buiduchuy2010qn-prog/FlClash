<div align="center">

<img src="assets/images/icon.png" alt="FlClash" width="92">

# FlClash（越南语分支 — Concord Rust）

**基于 Concord Rust 内核的多平台代理客户端——内置免 Root 反 DPI、三模式 VPN 热点共享、银行隐私防护、4G 智能中心与 SHA-256 校验 OTA。**

[English](README.md) · [Tiếng Việt](README_vi.md) · **简体中文**

[![下载门户](https://img.shields.io/badge/下载页面-GitHub_Pages-f04d13?style=flat-square&logo=githubpages&logoColor=white)](https://buiduchuy2010qn-prog.github.io/FlClash/zh/)
[![Android 最新版](https://img.shields.io/github/v/release/buiduchuy2010qn-prog/FlClash?style=flat-square&label=Android&color=168039&logo=android&logoColor=white)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest)
[![Windows 最新版](https://img.shields.io/github/v/release/buiduchuy2010qn-prog/FlClash?style=flat-square&label=Windows&color=2d7d9a&logo=windows&logoColor=white)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest)
[![CI](https://img.shields.io/github/actions/workflow/status/buiduchuy2010qn-prog/FlClash/ci.yaml?branch=main&style=flat-square&label=CI&logo=githubactions&logoColor=white)](https://github.com/buiduchuy2010qn-prog/FlClash/actions/workflows/ci.yaml)
[![总下载量](https://img.shields.io/github/downloads/buiduchuy2010qn-prog/FlClash/total?style=flat-square&logo=github)](https://github.com/buiduchuy2010qn-prog/FlClash/releases)
[![16KB ELF](https://img.shields.io/badge/ARM64_ELF-16_KB_Aligned-00a741?style=flat-square)](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest)
[![开源协议](https://img.shields.io/github/license/buiduchuy2010qn-prog/FlClash?style=flat-square)](LICENSE)

[下载门户](https://buiduchuy2010qn-prog.github.io/FlClash/zh/) · [直接下载](#下载) · [三模式热点对比](#一体化-vpn-热点共享中心) · [使用与构建](#使用与构建指南) · [更新日志](CHANGELOG.md) · [合规声明](NOTICE.md) · [上游原仓库](https://github.com/concord-net/FlClash)

</div>

> **开源协议、版权归属与合规声明：** 本仓库为基于 [concord-net/FlClash](https://github.com/concord-net/FlClash)（原 [chen08209/FlClash](https://github.com/chen08209/FlClash)）的独立 **GNU GPL-3.0** 修改分支，采用修改版 [buiduchuy2010qn-prog/concord](https://github.com/buiduchuy2010qn-prog/concord) Rust 内核（分叉自 [concord-net/concord](https://github.com/concord-net/concord)）、[chen08209/prism_ui](https://github.com/chen08209/prism_ui) 与 Flutter 构建，**与上游原作者无从属或背书关系**。本软件按 **"AS IS"（现状）** 依据 [LICENSE](LICENSE)、[NOTICE.md](NOTICE.md) 与 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) 发布，仅作为通用开源网络客户端供用户连接合法授权的自配节点；仓库不包含任何代理服务器、订阅或账号凭据。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="FlClash 在 MacBook 与手机上的仪表盘" src="snapshots/preview.png" width="92%">
  </picture>
</p>

---

## 下载

前往交互式 [下载门户](https://buiduchuy2010qn-prog.github.io/FlClash/zh/) 或从 [本分支 GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases/latest) 直接下载。应用内 OTA 会自动通过 `FlClash-<version>-SHA256SUMS`、`manifest.json` 与 [min_version.json](min_version.json) 验证完整性。

| 平台 | 最新稳定版 | 安装包 | 大小 | `SHA-256` |
| --- | --- | --- | ---: | --- |
| **Android（64 位）** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-android-arm64.apk`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-android-arm64.apk) *（推荐 · 16 KB ELF）* | 48.4 MB | `41e55372c013962d843f169e059463be8c5f4c92b62a6847a5d8cf9859857ed4` |
| **Android（32 位）** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-android-armv7.apk`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-android-armv7.apk) *（老旧设备）* | 46.3 MB | `e86447bce84c4dd3c6dbb45ba17bc6368193ae59e1025a5c31bbbb532e12befb` |
| **Windows x64（安装版）** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-windows-amd64-setup.exe`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-windows-amd64-setup.exe) | 36.7 MB | `7a31b594aec5dd1de482b6da1d893ed0db00ac5b3a20c111aadeef78b2ef54ba` |
| **Windows x64（便携版）** | [`v0.9.108`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/tag/v0.9.108) | [`FlClash-0.9.108-windows-amd64-portable.zip`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-windows-amd64-portable.zip) | 55.9 MB | `5343d49df744ec3878ca439c77dbb487f3ef3819d1af6d825e77bb5c67baaac6` |
| **macOS / Linux** | 源码 / 上游 | 从源码构建，或参考 [上游原仓库 Releases](https://github.com/concord-net/FlClash/releases) | — | — |

- **固定 Android V2 签名证书 (SHA-256)：** `598f9a010b2ac49856a426b281e737c05735fc8877df665d787340eb905d81ce`
- **校验清单：** [`FlClash-0.9.108-SHA256SUMS`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/FlClash-0.9.108-SHA256SUMS) · [`manifest.json`](https://github.com/buiduchuy2010qn-prog/FlClash/releases/download/v0.9.108/manifest.json) · [`min_version.json`](https://raw.githubusercontent.com/buiduchuy2010qn-prog/FlClash/main/min_version.json)

---

## 核心特性

- **Concord Rust 内核（`c3854c5a`）与免 Root 反 DPI**：独立热点 Tether TUN、4G/5G 保活与 DNS/DoH/DoQ 稳定性加固、免 Root Decoy SNI、TLS ClientHello 分片、HTTP/WS 80 端口 TCP 拆分、`>4 MiB` 大配置原生处理、Smart 智能代理组及 Tailscale 组网。
- **一体化三模式 VPN 热点与自动挂接**：支持无线 ADB/Shizuku（`testtun`）、Root（`iptables`）与银行安全 Proxy LAN（HTTP/SOCKS5 鉴权 + 自动刷新二维码）；支持**等待系统热点**自动挂接 VPN、前置条件清单（`X/Y`）及 Android 17 本地网络权限。
- **银行隐私隐藏与持续防护**：一键隐藏 USB/无线调试与开发者选项，支持 `AlarmManager` 与重启自动恢复、快捷磁贴、打开银行应用实时提醒及 48+ 银行应用分流绕过。
- **智能中心、4G 工具与 24/7 自动容灾**：4G/极速预设、运营商诊断、多轮 4G IP 刷新、一键生成 Cloudflare WARP（WireGuard / AmneziaWG / MASQUE）、可信 Wi-Fi 无路由待机、离线 12 维度 YAML 安全审计、TLS SHA-256 证书固定、出口 IP 纯净度评分、本机流量统计与 2K/8K 自定义壁纸。
- **完整 8 语言与可校验 OTA**：100% 越南语本地化（`vi`、`en`、`zh`、`ja`、`ko`、`ru`、`fr`、`es`），按平台发现 GitHub Releases（含 Atom 备用源），固定 V2 证书及 12/12 ARM64 原生库 16 KB ELF 页对齐。

---

## 一体化 VPN 热点共享中心

| 特性 | 透明 Wi-Fi（`ADB / Shizuku`） | Root 全控（`iptables`） | Proxy LAN（银行安全） |
| --- | --- | --- | --- |
| **系统要求** | Android 11+ · 无线 ADB 配对一次或 Shizuku | 已 Root 设备（`Magisk` / `KernelSU`） | 无需 Root，无需 ADB/Shizuku |
| **连接端配置** | 连上 Wi-Fi 即走 VPN，零配置 | 连上 Wi-Fi 即走 VPN，零配置 | 填写 `IP:Port` 或扫描自动刷新二维码 |
| **等待系统热点** | 支持（开关系统热点自动挂接/断开 VPN） | 支持（热点或网络变更自动重挂规则） | 无需（直接开启 LAN 代理端口） |
| **银行应用兼容** | 联动银行隐私自动暂停与恢复 | 隐藏调试状态下依旧正常工作 | 完全安全（始终不开启调试开关） |
| **防直连泄漏** | `fail-closed` 上游锁定 + 断 VPN 自动停热点 | 强制 DNS 53 + 阻断 4G/IPv6 泄漏 | 按配置代理的应用经 LAN 网关转发 |

---

## 使用与构建指南

<details>
<summary><strong>1. 导入链接、Android 自动化与桌面端说明</strong></summary>

支持 `clash://`、`clashmeta://`、`flclash://` 导入订阅：

```text
clash://install-config?url=<经过 URL 编码的订阅链接>
```

Android Intent Action 自动化（Tasker / MacroDroid / ADB）：

```text
com.follow.clash.action.START
com.follow.clash.action.STOP
com.follow.clash.action.TOGGLE
```

```bash
adb shell am start -a com.follow.clash.action.TOGGLE
```

- **macOS 首次打开**：运行 `xattr -dr com.apple.quarantine /Applications/FlClash*.app`。
- **Linux 托盘图标**：GNOME 需安装 AppIndicator Support 扩展。
- **无人值守桌面**：设置环境变量 `FLCLASH_ACCEPT_DISCLAIMER=1`。

</details>

<details>
<summary><strong>2. 从源码构建（Flutter 3.50.3 · Rust · Go 1.27.3 · NDK r28c）</strong></summary>

```bash
git clone --recursive https://github.com/buiduchuy2010qn-prog/FlClash.git
cd FlClash
flutter pub get
dart run tool/package.dart android --arch arm64,armv7   # 或 windows、macos、linux
```

</details>

---

## 架构组件与许可证

| 组件 | 仓库地址 | 固定提交 | 许可证 |
| --- | --- | --- | --- |
| **FlClash 客户端（分支）** | [`buiduchuy2010qn-prog/FlClash`](https://github.com/buiduchuy2010qn-prog/FlClash) | `main` | GNU GPL-3.0 |
| **Concord Rust 内核（分支）** | [`buiduchuy2010qn-prog/concord`](https://github.com/buiduchuy2010qn-prog/concord) *（基于 `concord-net/concord`）* | `c3854c5a` | GNU GPL-3.0 |
| **Prism UI 界面库** | [`chen08209/prism_ui`](https://github.com/chen08209/prism_ui) | `753da5f8` | GNU GPL-3.0 |

- **发布与变更：** [下载门户](https://buiduchuy2010qn-prog.github.io/FlClash/zh/) · [GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases) · [CHANGELOG.md](CHANGELOG.md)
- **安全与版权联系：** 见 [SECURITY.md](SECURITY.md)
- **协议合规：** 依据 [GNU GPL-3.0](LICENSE) 发布，完整保留原作者版权声明（见 [NOTICE.md](NOTICE.md) 与 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)）。
