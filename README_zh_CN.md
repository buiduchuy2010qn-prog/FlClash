<div align="center">

<img src="assets/images/icon.png" alt="FlClash" width="88">

# FlClash (Vietnamese Fork — Concord Rust)

基于 Concord Rust 内核的多平台代理客户端，简单易用，开源无广告。

> **开源协议、版权归属与合规声明：** 本仓库为基于 [concord-net/FlClash](https://github.com/concord-net/FlClash)（原 [chen08209/FlClash](https://github.com/chen08209/FlClash)）的独立 **GNU GPL-3.0** 修改分支，采用 [concord-net/concord](https://github.com/concord-net/concord) Rust 内核、[chen08209/prism_ui](https://github.com/chen08209/prism_ui) 与 Flutter 构建，**与上游原作者无从属或背书关系**。本软件按 **"AS IS"（现状）** 依据 [LICENSE](LICENSE)、[NOTICE.md](NOTICE.md) 与 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) 发布，仅作为通用开源网络客户端供用户连接合法授权的自配节点；仓库不包含任何代理服务器、订阅或账号凭据。分支修改记录见 [CHANGELOG.md](CHANGELOG.md)，安全与版权联系见 [SECURITY.md](SECURITY.md)。

[English](README.md) · **简体中文**

[![Release](https://img.shields.io/github/v/release/buiduchuy2010qn-prog/FlClash?include_prereleases&style=flat-square&label=release)](https://github.com/buiduchuy2010qn-prog/FlClash/releases)
[![Downloads](https://img.shields.io/github/downloads/buiduchuy2010qn-prog/FlClash/total?style=flat-square&logo=github)](https://github.com/buiduchuy2010qn-prog/FlClash/releases)
[![License](https://img.shields.io/github/license/buiduchuy2010qn-prog/FlClash?style=flat-square)](LICENSE)

[上游原仓库](https://github.com/concord-net/FlClash) · [下载](#下载) · [更新日志](CHANGELOG.md) · [从源码构建](#从源码构建) · [合规声明](NOTICE.md)

</div>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="snapshots/preview-dark.png">
    <img alt="FlClash 在 MacBook 与手机上的仪表盘" src="snapshots/preview.png" width="92%">
  </picture>
</p>

## 分支特性（`v0.9.68-pre.1` — Concord Rust 第一阶段测试版）

- **Concord Rust 内核迁移**：基于上游 `concord-net/FlClash`（`v0.9.6-pre.2`）与 Rust [concord](https://github.com/concord-net/concord) 内核构建，优化内存占用与连接稳定性，并原生集成 Tailscale 组网功能。
- **完整 8 语言与越南语界面**：完整覆盖全部 1,353 条界面文案的越南语本地化（`vi`、`en`、`zh`、`ja`、`ko`、`ru`、`fr`、`es`），字体选择页提供越南语变音符号预览（`Aa Ăă Đđ Ơơ Ưư — Tiếng Việt`），优化等宽回退字体，并本地化最低版本门控提示。
- **流量统计、IP 纯净度与请求时间线**：支持按日/周/月查看应用、域名与节点维度的本机流量统计；提供出口 IP 纯净度评分及各检测来源明细；完善请求时间线、DNS 查询与 MITM 远程文件状态视图。
- **测试通道隔离与可校验 OTA 更新**：本测试版仅在 `pre` 测试通道发布，不影响 `main` 分支的 `v0.9.67` 稳定版用户；应用内 OTA 支持按平台筛选 GitHub Releases、Atom Feed 备用源以及 `SHA256SUMS` / `manifest.json` 完整性校验。
- **订阅导入兼容性**：改进订阅下载的响应自动解压与备用 User-Agent 兼容处理。

## 功能

- **一个应用覆盖 Android、Windows、macOS 和 Linux**，桌面端同时提供 x64 与 ARM64 版本。
- **Concord 内核**：规则分流、代理组、延迟测试、系统代理、TUN 模式与 Tailscale 组网。
- **配置管理**：通过订阅链接或文件导入配置，内置编辑器，支持覆写脚本以及自定义规则、代理和代理组。
- **实时查看**请求、流量统计、DNS 查询、MITM 审查和日志。
- **Material You 设计，融合 Apple 式交互**：支持动态取色、浅色与深色主题，连续曲率圆角，弹出面板可在几档高度间吸附，布局随屏幕从手机到桌面自适应；界面组件来自 [prism_ui](https://github.com/chen08209/prism_ui)。
- **备份与恢复**：通过 WebDAV 或本地文件。
- **平台细节**：Android 上有快捷设置磁贴、分应用代理和 Android TV 支持；桌面端有托盘菜单和全局快捷键。
- **开源无广告**，以 GPL-3.0 协议发布。

## 下载

从 [本分支 GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases) 获取稳定版或测试版安装包（应用内 OTA 会通过 `FlClash-<version>-SHA256SUMS` 与 `manifest.json` 校验完整性）：

| 平台 | 安装包 | 说明 |
| --- | --- | --- |
| Android（`v0.9.68-pre.1`） | `arm64`（arm64-v8a，64 位）与 `armv7`（armeabi-v7a，32 位）APK | 主流机型选择 `arm64`；老旧 32 位设备选择 `armv7`。测试版需在“关于”页面切换到测试更新通道。 |
| Windows 10 及以上（`v0.9.68-pre.1`） | 安装版（`.exe`）或便携版（`.zip`），`amd64` 架构 | 桌面端发布包见 [GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases)。 |
| macOS / Linux | 请从源码构建，或参考 [上游原仓库 Releases](https://github.com/concord-net/FlClash/releases) | 上游维护 macOS `.dmg` 与 Linux `.deb`/`.rpm`/AppImage 构建。 |

<p>
  <a href="https://github.com/buiduchuy2010qn-prog/FlClash/releases"><img alt="Get it on GitHub" src="snapshots/get-it-on-github.svg" height="56"></a>
</p>

**macOS 首次打开**

应用未经 Apple 公证，macOS 第一次会拒绝打开。拖进“应用程序”后运行
`xattr -dr com.apple.quarantine /Applications/FlClash*.app`，或在“系统设置 > 隐私与安全性”里点“仍要打开”。之后的更新在应用内直接安装。

**Linux 托盘图标**

托盘图标是 StatusNotifierItem。KDE Plasma、XFCE 和多数面板直接显示；GNOME 需要安装 AppIndicator and KStatusNotifierItem Support 扩展。

**无人值守的桌面环境**

FlClash 要在免责声明被接受后才会启动核心。在容器等无人点击的环境里，可在应用的环境变量中设置
`FLCLASH_ACCEPT_DISCLAIMER=1`，首次启动时即视为接受。

## 使用

**通过链接导入配置。** 打开下面格式的链接，即可把订阅导入 FlClash。`clashmeta://` 和 `flclash://` 开头的链接同样可用。

```text
clash://install-config?url=<经过 URL 编码的订阅链接>
```

**Android 自动化。** Tasker、MacroDroid 等应用可以用下面的 Action 启动 Activity，从而启动、停止或切换代理：

```text
com.follow.clash.action.START
com.follow.clash.action.STOP
com.follow.clash.action.TOGGLE
```

在电脑上也可以通过 adb 触发：

```bash
adb shell am start -a com.follow.clash.action.TOGGLE
```

## 从源码构建

需要 [Flutter](https://docs.flutter.dev/get-started/install) 3.50（CI 构建使用 3.50.2）、通过 rustup 安装的 [Rust](https://rustup.rs/)，以及 [Go](https://go.dev/dl/) 1.27（用于 Tailscale `tsnet` 桥接）。桌面端需要在对应系统上构建，Android 在任意系统上都能构建。

```bash
git clone --recursive https://github.com/buiduchuy2010qn-prog/FlClash.git
cd FlClash
flutter pub get
dart run tool/package.dart android --arch arm64,armv7   # 或 windows、macos、linux
```

安装包输出到 `dist/`。Concord Rust 内核和本地库会在 Flutter 构建过程中一并编译。

| 平台 | 额外依赖 |
| --- | --- |
| Android | 带 NDK（`r28c`）的 Android SDK。加上 `--arch arm64` 或 `--arch arm64,armv7` 指定架构。 |
| Windows | MSVC / Rust Windows 工具链、NASM、LLVM（`LIBCLANG_PATH`），以及打包安装程序用的 [Inno Setup](https://jrsoftware.org/isinfo.php) 6。 |
| macOS | Xcode 与 Node.js。脚本会通过 npm 安装 `appdmg`。 |
| Linux | Debian 或 Ubuntu。脚本会用 apt 安装构建所需的软件包，并下载 `appimagetool`。 |

其余选项可以运行 `dart run tool/package.dart --help` 查看，例如用 `--targets` 只构建部分安装包格式，用 `--dry-run` 列出这次会生成的文件。

## 支持

分支发布与变更详情请参阅 [GitHub Releases](https://github.com/buiduchuy2010qn-prog/FlClash/releases) 与 [CHANGELOG.md](CHANGELOG.md)。若涉及本分支的安全问题、许可证或版权事宜，请通过 [SECURITY.md](SECURITY.md) 指引联系维护者。

上游原版项目的讨论与原版发行请访问 [concord-net/FlClash](https://github.com/concord-net/FlClash) 及 [上游 GitHub Issues](https://github.com/concord-net/FlClash/issues)。

## 许可证

FlClash 及本修改分支均以 [GNU General Public License v3.0 (GPL-3.0)](LICENSE) 协议开源发布。

- **协议合规（GPL-3.0 第 4、5、6 条）：** 完整保留原作者（[concord-net/FlClash](https://github.com/concord-net/FlClash)、[chen08209/FlClash](https://github.com/chen08209/FlClash)、[concord-net/concord](https://github.com/concord-net/concord)、[chen08209/prism_ui](https://github.com/chen08209/prism_ui)）版权声明；分支修改说明见 [NOTICE.md](NOTICE.md) 与 [CHANGELOG.md](CHANGELOG.md)，第三方组件许可清单见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)，全部对应源码随每次发布同步公开。
- **免责声明与合法用途（GPL-3.0 第 15、16 条）：** 本软件按 **"AS IS"（现状）** 提供、不附带任何担保，仅作为通用开源网络客户端供合法自配节点使用。安全或版权事务请联系见 [SECURITY.md](SECURITY.md)。
