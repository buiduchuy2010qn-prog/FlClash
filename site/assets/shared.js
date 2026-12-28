globalThis.FlClashSite = (() => {
  'use strict';

  const REPO = 'https://github.com/buiduchuy2010qn-prog/FlClash';
  const V2_CERT_SHA256 = '598f9a010b2ac49856a426b281e737c05735fc8877df665d787340eb905d81ce';
  const FIRST_PAGE = 6;
  const MAX_STAGGER = 16;
  const TYPE_BY_TITLE = {
    'Breaking Changes': 'breaking',
    Features: 'feat',
    'Bug Fixes': 'fix',
    Performance: 'perf',
    Reverts: 'revert',
  };
  const TYPE_KEYS = { breaking: 'typeBreaking', feat: 'typeFeat', fix: 'typeFix', perf: 'typePerf', revert: 'typeRevert' };
  const ICON_EXTERNAL =
    '<svg viewBox="0 0 16 16" width="12" height="12" aria-hidden="true"><path d="M6 3.5h6.5V10M12.25 3.75 4 12" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/></svg>';

  const STRINGS = {
    en: {
      pageTitle: 'FlClash (Vietnamese Fork) – Concord Rust proxy client for Android & Windows',
      pageDescription:
        'FlClash Vietnamese Fork: open-source Concord Rust proxy client with anti-DPI, 3-mode VPN Wi-Fi Hotspot, Bank Privacy Guard, Smart Hub 4G tools, and SHA-256 verified OTA.',
      skip: 'Skip to downloads',
      langGroup: 'Language',
      heroFor: 'for',
      heroLede:
        'Vietnamese Fork powered by the Concord Rust core — with anti-DPI, 3-mode VPN Wi-Fi Hotspot, Bank Privacy Guard, and verified OTA.',
      heroPillCore: 'Concord Rust Core',
      heroPill16k: '16 KB ELF Aligned',
      heroPillOta: 'SHA-256 Verified OTA',
      heroDownloads: (n) => `${n} downloads`,
      fileDownloads: (n) => `${n} downloads`,
      heroRelease: (v, d) => `${v} · ${d}`,
      ctaDownload: (p) => `Download for ${p}`,
      ctaChoose: 'Choose a download',
      ctaIos: 'FlClash does not run on iOS. Pick a build for Android or Windows below.',
      scrollHint: 'Scroll for downloads, highlights and changelog',
      dlTitle: 'Download',
      dlMeta: (v, d) => `Version ${v} · Released ${d}`,
      dlMetaSplit: (p, v, d) => `${p} stable ${v} · Released ${d}`,
      dlLead:
        'Each platform resolves to its latest verified stable release with direct SHA-256 checksums and persistent V2 release signing.',
      dlAll: 'All releases on GitHub',
      dlError: 'Release details could not be loaded. Download from GitHub Releases instead.',
      dlSourceNote: 'Prebuilt packages for this fork target Android & Windows. Build from source or check upstream releases.',
      platformLabel: 'Platform',
      archLabel: 'Architecture',
      recommended: 'Recommended',
      copied: 'Copied',
      copy: 'Copy',
      copySha: (name) => `Copy the SHA-256 of ${name}`,
      copyCert: 'Copy V2 cert SHA-256',
      certLabel: 'Android V2 Signing Cert (SHA-256)',
      certHint: 'Constant across every fork release so in-app OTA upgrades cleanly in place.',
      hintAndroid: 'Not sure which one? Pick arm64-v8a (16 KB ELF aligned).',
      hintWindows: 'Windows x64 stable builds are tracked independently in min_version.json.',
      hintMacos: 'Prebuilt fork binaries focus on Android & Windows; macOS can be built from source.',
      hintLinux: 'Prebuilt fork binaries focus on Android & Windows; Linux can be built from source.',
      noteAndroidArm64: 'Most 64-bit phones & tablets · 16 KB ELF aligned',
      noteAndroidArm32: 'Older 32-bit Android devices',
      noteAndroidX64: 'Emulators & x86_64 devices (build from source)',
      winSetup: 'Installer',
      noteWinSetup: 'Adds Start menu entry, Helper service & uninstaller',
      winPortable: 'Portable',
      noteWinPortable: 'Unzip and run, nothing to install',
      noteMacArm: 'Apple Silicon Macs (build from source / upstream)',
      noteMacIntel: 'Intel Macs (build from source / upstream)',
      noteDeb: '.deb for Debian / Ubuntu (build from source / upstream)',
      noteRpm: '.rpm for Fedora / openSUSE (build from source / upstream)',
      noteAppImage: 'AppImage for Linux (build from source / upstream)',
      tipIntentTitle: 'Android Automation',
      tipIntent: 'Tasker, MacroDroid or ADB can start, stop or toggle VPN with these intents.',
      tipOtaTitle: 'In-App Verified OTA',
      tipOta: 'Updates automatically check min_version.json, verify FlClash-<version>-SHA256SUMS and install over your existing build.',
      tipTrayTitle: 'Linux Tray Icon',
      tipTray:
        'The tray icon is a StatusNotifierItem. KDE Plasma, XFCE and most panels show it directly; GNOME needs AppIndicator Support.',
      featTitle: 'Highlights',
      featSub: 'Built on Concord Rust · 6 core upgrades over stock',
      featLead: 'Engineered for 4G/5G mobile networks, transparent VPN hotspot sharing, banking safety, and zero-friction OTA updates.',
      f1Tag: 'CORE · ANTI-DPI',
      f1Title: 'Concord Rust & Anti-DPI',
      f1Desc: 'Rootless Decoy SNI, TLS ClientHello fragmentation, TCP split, Smart proxy groups, large >4 MiB profiles, and Tailscale mesh.',
      f2Tag: 'ANDROID · SHARING',
      f2Title: '3-Mode VPN Hotspot & Auto-Hook',
      f2Desc: 'Transparent ADB/Shizuku testtun, Root iptables, or Bank-safe Proxy LAN with auto-refreshing QR, Wait-for-Hotspot auto-hook, and Android 17 LAN permission.',
      f3Tag: 'PRIVACY · BANKING',
      f3Title: 'Bank Privacy & 24/7 Guard',
      f3Desc: 'One-tap USB/Wireless Debugging stealth with AlarmManager auto-restore, Quick Settings tile, foreground banking alerts, and 48+ app VPN bypass.',
      f4Tag: 'SMART HUB · 4G/5G',
      f4Title: 'Smart Hub, WARP & Failover',
      f4Desc: '4G & Speed Boost presets, Carrier Doctor, 4G IP Hunter, 1-tap Cloudflare WARP (WG/AmneziaWG/MASQUE), Zero-Route Standby, and 24/7 auto-failover.',
      f5Tag: 'SECURITY · INSIGHTS',
      f5Title: 'Profile Audit & Traffic Usage',
      f5Desc: '12-vector offline YAML security scanner, TLS SHA-256 certificate pinning, per-source IP purity scoring, daily/monthly traffic, and 2K/8K wallpapers.',
      f6Tag: 'RELEASE · INTEGRITY',
      f6Title: 'Verified OTA & 16 KB ELF',
      f6Desc: 'Platform-scoped GitHub Releases + Atom fallback, SHA256SUMS & manifest.json verification, fixed V2 keystore, and 12/12 16 KB aligned ARM64 libs.',
      clTitle: 'Changelog',
      clMeta: (n, d) => `${n} releases since ${d}`,
      clSearch: 'Search changes or versions',
      clLatest: 'Latest',
      clMore: (n) => `Show earlier releases (${n} more)`,
      clResults: (e, v) => `${e} ${e === 1 ? 'change' : 'changes'} in ${v} ${v === 1 ? 'release' : 'releases'}`,
      clNone: (q) => `Nothing matches “${q}”.`,
      clClear: 'Clear',
      clEmpty: 'Internal improvements only.',
      clError: 'The changelog could not be loaded.',
      clErrorLink: 'Read CHANGELOG.md on GitHub',
      clOnGithub: 'GitHub',
      clOnGithubLabel: (v) => `Release ${v} on GitHub`,
      typeBreaking: 'Breaking changes',
      typeFeat: 'Features',
      typeFix: 'Fixes',
      typePerf: 'Performance',
      typeRevert: 'Reverts',
      footLicense: 'Free and open source under GPL-3.0 (fork of concord-net/FlClash).',
      footUpdated: 'Updated automatically from GitHub Releases.',
      footUi: 'Interface built with',
      footReleases: 'Releases',
      footMinVer: 'OTA JSON',
      stars: (n) => `${n} stars on GitHub`,
    },
    vi: {
      pageTitle: 'FlClash (Bản Việt Hóa) – Ứng dụng Proxy nhân Concord Rust cho Android & Windows',
      pageDescription:
        'FlClash bản Việt hóa dùng nhân Concord Rust: chống DPI không cần Root, Phát Wi-Fi VPN 3 chế độ, Chờ phát tự động, Ẩn gỡ lỗi Ngân hàng, Trung tâm 4G và cập nhật OTA xác thực SHA-256.',
      skip: 'Chuyển tới mục tải xuống',
      langGroup: 'Ngôn ngữ',
      heroFor: 'cho',
      heroLede:
        'Bản Việt hóa dùng nhân Concord Rust — tích hợp chống DPI, Phát Wi-Fi VPN 3 chế độ, Ẩn gỡ lỗi Ngân hàng và cập nhật OTA xác thực SHA-256.',
      heroPillCore: 'Nhân Concord Rust',
      heroPill16k: 'Chuẩn 16 KB ELF',
      heroPillOta: 'OTA Xác thực SHA-256',
      heroDownloads: (n) => `${n} lượt tải`,
      fileDownloads: (n) => `${n} lượt tải`,
      heroRelease: (v, d) => `${v} · ${d}`,
      ctaDownload: (p) => `Tải xuống cho ${p}`,
      ctaChoose: 'Chọn bản tải xuống',
      ctaIos: 'FlClash không hỗ trợ iOS. Hãy chọn bản cài đặt cho Android hoặc Windows bên dưới.',
      scrollHint: 'Cuộn xuống để tải về, xem tính năng và nhật ký cập nhật',
      dlTitle: 'Tải xuống',
      dlMeta: (v, d) => `Phiên bản ${v} · Phát hành ${d}`,
      dlMetaSplit: (p, v, d) => `Bản ổn định ${p} ${v} · Phát hành ${d}`,
      dlLead:
        'Mỗi hệ điều hành tự trỏ đúng bản phát hành ổn định mới nhất kèm mã băm SHA-256 và chứng chỉ ký V2 cố định để cập nhật đè OTA.',
      dlAll: 'Tất cả bản phát hành trên GitHub',
      dlError: 'Không tải được danh sách phát hành. Vui lòng tải trực tiếp từ GitHub Releases.',
      dlSourceNote: 'Bản đóng gói sẵn của nhánh này tập trung cho Android & Windows. Hệ máy khác có thể tự biên dịch từ mã nguồn.',
      platformLabel: 'Nền tảng',
      archLabel: 'Kiến trúc',
      recommended: 'Khuyên dùng',
      copied: 'Đã chép',
      copy: 'Sao chép',
      copySha: (name) => `Sao chép SHA-256 của ${name}`,
      copyCert: 'Chép SHA-256 chứng chỉ V2',
      certLabel: 'Chứng chỉ ký V2 Android (SHA-256)',
      certHint: 'Giữ cố định xuyên suốt mọi bản phát hành để cập nhật OTA cài đè trực tiếp không lỗi chữ ký.',
      hintAndroid: 'Không chắc chọn bản nào? Hãy chọn arm64-v8a (chuẩn 16 KB ELF cho Android 15–17).',
      hintWindows: 'Bản ổn định Windows x64 được theo dõi độc lập qua min_version.json.',
      hintMacos: 'Nhánh Việt hóa ưu tiên đóng gói sẵn Android & Windows; macOS có thể biên dịch từ mã nguồn.',
      hintLinux: 'Nhánh Việt hóa ưu tiên đóng gói sẵn Android & Windows; Linux có thể biên dịch từ mã nguồn.',
      noteAndroidArm64: 'Hầu hết điện thoại 64-bit hiện nay · Đạt chuẩn 16 KB ELF',
      noteAndroidArm32: 'Máy Android 32-bit đời cũ',
      noteAndroidX64: 'Giả lập & máy x86_64 (tự biên dịch từ mã nguồn)',
      winSetup: 'Bản cài đặt (.exe)',
      noteWinSetup: 'Tạo lối tắt Start Menu, dịch vụ Helper và trình gỡ cài đặt',
      winPortable: 'Bản di động (.zip)',
      noteWinPortable: 'Giải nén chạy ngay, không cần cài đặt',
      noteMacArm: 'Mac chip Apple Silicon (tự biên dịch / bản gốc)',
      noteMacIntel: 'Mac chip Intel (tự biên dịch / bản gốc)',
      noteDeb: 'Gói .deb cho Debian / Ubuntu (tự biên dịch / bản gốc)',
      noteRpm: 'Gói .rpm cho Fedora / openSUSE (tự biên dịch / bản gốc)',
      noteAppImage: 'AppImage cho Linux (tự biên dịch / bản gốc)',
      tipIntentTitle: 'Tự động hóa trên Android',
      tipIntent: 'Tasker, MacroDroid hoặc ADB có thể bật, tắt hoặc đảo trạng thái VPN bằng các Intent Action sau.',
      tipOtaTitle: 'Cập nhật OTA có kiểm định trong app',
      tipOta: 'Ứng dụng tự đọc min_version.json, kiểm tra mã băm từ FlClash-<version>-SHA256SUMS và cài đè an toàn.',
      tipTrayTitle: 'Biểu tượng khay hệ thống Linux',
      tipTray:
        'Khay hệ thống dùng StatusNotifierItem. KDE Plasma và XFCE hiển thị sẵn; GNOME cần tiện ích AppIndicator Support.',
      featTitle: 'Tính năng',
      featSub: 'Nhân Concord Rust · 6 nâng cấp thực chiến nổi bật',
      featLead: 'Tối ưu chuyên sâu cho mạng di động 4G/5G, phát Wi-Fi bọc VPN, ẩn gỡ lỗi ngân hàng và cập nhật OTA một chạm.',
      f1Tag: 'NHÂN LÕI · CHỐNG DPI',
      f1Title: 'Concord Rust & Chống DPI',
      f1Desc: 'Decoy SNI không cần Root, phân mảnh TLS ClientHello, tách gói TCP, nhóm Smart thông minh, hồ sơ >4 MiB và mạng Tailscale.',
      f2Tag: 'ANDROID · PHÁT MẠNG',
      f2Title: 'Phát Wi-Fi VPN 3 chế độ & Tự gắn',
      f2Desc: 'Wi-Fi Trong Suốt ADB/Shizuku, Root iptables và Proxy LAN an toàn Ngân hàng kèm QR tự cập nhật, Chờ phát Wi-Fi hệ thống và quyền LAN Android 17.',
      f3Tag: 'RIÊNG TƯ · NGÂN HÀNG',
      f3Title: 'Ẩn gỡ lỗi & Bảo vệ Ngân hàng',
      f3Desc: 'Ẩn Gỡ lỗi USB/Không dây 1 chạm kèm tự khôi phục AlarmManager, ô Cài đặt nhanh, cảnh báo khi mở app ngân hàng và miễn trừ 48+ ứng dụng.',
      f4Tag: 'TRUNG TÂM · 4G/5G',
      f4Title: 'Trung tâm 4G, WARP & Đổi node',
      f4Desc: 'Chế độ Tối ưu 4G/Tăng tốc, Trợ lý SIM, Săn IP 4G, tạo WARP 1 chạm (WG/AmneziaWG/MASQUE), Zero-Route Standby và tự đổi node 24/7.',
      f5Tag: 'BẢO MẬT · THỐNG KÊ',
      f5Title: 'Kiểm toán hồ sơ & Lưu lượng',
      f5Desc: 'Quét bảo mật YAML 12 vector ngoại tuyến, ghim chứng chỉ TLS SHA-256, đo Độ sạch IP theo nguồn, thống kê lưu lượng và hình nền 2K/8K.',
      f6Tag: 'PHÁT HÀNH · TOÀN VẸN',
      f6Title: 'OTA xác thực & 16 KB ELF',
      f6Desc: 'Tự dò bản phát hành theo hệ máy kèm dự phòng Atom Feed, đối chiếu SHA256SUMS/manifest.json, khóa ký V2 cố định và 12/12 thư viện 16 KB.',
      clTitle: 'Nhật ký',
      clMeta: (n, d) => `${n} bản phát hành từ ${d}`,
      clSearch: 'Tìm kiếm thay đổi hoặc phiên bản',
      clLatest: 'Mới nhất',
      clMore: (n) => `Xem các bản cũ hơn (còn ${n} bản)`,
      clResults: (e, v) => `${e} thay đổi trong ${v} phiên bản`,
      clNone: (q) => `Không tìm thấy kết quả khớp “${q}”.`,
      clClear: 'Xóa lọc',
      clEmpty: 'Chỉ gồm cải tiến nội bộ.',
      clError: 'Không tải được nhật ký cập nhật.',
      clErrorLink: 'Đọc CHANGELOG.md trên GitHub',
      clOnGithub: 'GitHub',
      clOnGithubLabel: (v) => `Xem bản ${v} trên GitHub`,
      typeBreaking: 'Thay đổi lớn',
      typeFeat: 'Tính năng mới',
      typeFix: 'Sửa lỗi',
      typePerf: 'Hiệu năng',
      typeRevert: 'Hoàn tác',
      footLicense: 'Mã nguồn mở miễn phí theo GPL-3.0 (phân nhánh từ concord-net/FlClash).',
      footUpdated: 'Tự động đồng bộ theo mỗi bản phát hành trên GitHub.',
      footUi: 'Giao diện xây dựng trên',
      footReleases: 'Bản phát hành',
      footMinVer: 'OTA JSON',
      stars: (n) => `${n} sao trên GitHub`,
    },
    zh: {
      pageTitle: 'FlClash（越南语修改分支）– 基于 Concord Rust 内核的 Android 与 Windows 代理客户端',
      pageDescription:
        'FlClash 越南语分支：基于 Concord Rust 内核，内置免 Root 反 DPI、三模式 VPN 热点共享、银行调试隐藏防护、4G 智能中心与 SHA-256 校验 OTA。',
      skip: '跳到下载',
      langGroup: '语言',
      heroFor: '适用于',
      heroLede: '基于 Concord Rust 内核的独立修改分支——支持反 DPI、三模式 VPN 热点共享、银行隐私防护与可校验 OTA。',
      heroPillCore: 'Concord Rust 内核',
      heroPill16k: '16 KB ELF 页对齐',
      heroPillOta: 'SHA-256 校验 OTA',
      heroDownloads: (n) => `${n} 次下载`,
      fileDownloads: (n) => `${n} 次下载`,
      heroRelease: (v, d) => `${v} · ${d}`,
      ctaDownload: (p) => `下载 ${p} 版`,
      ctaChoose: '选择下载版本',
      ctaIos: 'FlClash 不支持 iOS，可在下方选择 Android 或 Windows 版本。',
      scrollHint: '向下滚动查看下载、核心特性与更新日志',
      dlTitle: '下载',
      dlMeta: (v, d) => `版本 ${v} · ${d}发布`,
      dlMetaSplit: (p, v, d) => `${p} 稳定版 ${v} · ${d}发布`,
      dlLead: '每个平台自动定位最新稳定版本，附带 SHA-256 校验值与固定 V2 签名证书，支持应用内直接覆盖升级。',
      dlAll: '在 GitHub 查看全部版本',
      dlError: '未能读取版本信息，请前往 GitHub Releases 下载。',
      dlSourceNote: '本分支预编译安装包聚焦 Android 与 Windows；其他平台可从源码构建或参考上游发布。',
      platformLabel: '平台',
      archLabel: '架构',
      recommended: '推荐',
      copied: '已复制',
      copy: '复制',
      copySha: (name) => `复制 ${name} 的 SHA-256`,
      copyCert: '复制 V2 证书 SHA-256',
      certLabel: 'Android V2 签名证书 (SHA-256)',
      certHint: '全分支版本保持同一签名证书，确保应用内 OTA 稳定覆盖安装。',
      hintAndroid: '不确定选哪个？选 arm64-v8a（已通过 16 KB ELF 对齐）。',
      hintWindows: 'Windows x64 稳定版通过 min_version.json 独立跟踪。',
      hintMacos: '本分支预编译包侧重 Android 与 Windows；macOS 可从源码构建。',
      hintLinux: '本分支预编译包侧重 Android 与 Windows；Linux 可从源码构建。',
      noteAndroidArm64: '主流 64 位手机与平板 · 16 KB ELF 页对齐',
      noteAndroidArm32: '较老的 32 位 Android 设备',
      noteAndroidX64: '模拟器与 x86_64 设备（需从源码构建）',
      winSetup: '安装版 (.exe)',
      noteWinSetup: '添加开始菜单入口、Helper 服务与卸载程序',
      winPortable: '便携版 (.zip)',
      noteWinPortable: '解压即用，无需安装',
      noteMacArm: 'Apple Silicon Mac（从源码构建 / 上游版本）',
      noteMacIntel: 'Intel Mac（从源码构建 / 上游版本）',
      noteDeb: '.deb 安装包（从源码构建 / 上游版本）',
      noteRpm: '.rpm 安装包（从源码构建 / 上游版本）',
      noteAppImage: 'AppImage（从源码构建 / 上游版本）',
      tipIntentTitle: 'Android 自动化',
      tipIntent: '其他应用可通过以下 Intent Action 启动、停止或切换代理。',
      tipOtaTitle: '应用内可校验 OTA',
      tipOta: '更新时自动读取 min_version.json 并对照 FlClash-<version>-SHA256SUMS 校验完整性。',
      tipTrayTitle: 'Linux 托盘图标',
      tipTray: '托盘图标为 StatusNotifierItem，KDE 与 XFCE 直接显示，GNOME 需安装 AppIndicator 扩展。',
      featTitle: '核心特性',
      featSub: '基于 Concord Rust · 6 大分支增强能力',
      featLead: '针对 4G/5G 移动网络、透明 VPN 热点共享、银行应用防护与可校验 OTA 深度打磨。',
      f1Tag: '内核 · 反 DPI',
      f1Title: 'Concord Rust 与反 DPI',
      f1Desc: '免 Root Decoy SNI、TLS ClientHello 分片、TCP 拆分、Smart 智能代理组、>4 MiB 大配置与 Tailscale 组网。',
      f2Tag: 'ANDROID · 热点共享',
      f2Title: '三模式热点与自动挂接',
      f2Desc: '支持 ADB/Shizuku 透明热点、Root iptables 与银行安全 Proxy LAN（二维码自动刷新）、等待系统热点及 Android 17 权限。',
      f3Tag: '隐私 · 银行防护',
      f3Title: '银行调试隐藏与守护',
      f3Desc: '一键隐藏 USB/无线调试并支持定时自动恢复、快捷磁贴、打开银行应用实时提醒及 48+ 银行应用分流绕过。',
      f4Tag: '智能中心 · 4G/5G',
      f4Title: '智能中心、WARP 与容灾',
      f4Desc: '4G 与极速预设、运营商诊断与 4G IP 刷新、一键生成 WARP（WG/AmneziaWG/MASQUE）、无路由待机与 24/7 自动切节点。',
      f5Tag: '安全 · 流量洞察',
      f5Title: '配置安全审计与流量统计',
      f5Desc: '12 维度离线 YAML 风险扫描、TLS SHA-256 证书固定、多源出口 IP 纯净度评分、本机流量统计与 2K/8K 壁纸。',
      f6Tag: '发布 · 完整性校验',
      f6Title: 'SHA-256 OTA 与 16 KB 对齐',
      f6Desc: '按平台自动发现 GitHub Releases（含 Atom 备用源）、校验 SHA256SUMS 与 manifest.json、固定 V2 证书及 12/12 库 16 KB 对齐。',
      clTitle: '更新日志',
      clMeta: (n, d) => `自 ${d}以来共 ${n} 个版本`,
      clSearch: '搜索更新内容或版本',
      clLatest: '最新',
      clMore: (n) => `显示更早的版本（还有 ${n} 个）`,
      clResults: (e, v) => `${v} 个版本中有 ${e} 条匹配`,
      clNone: (q) => `没有与「${q}」相关的更新。`,
      clClear: '清除',
      clEmpty: '仅内部改进。',
      clError: '未能加载更新日志。',
      clErrorLink: '在 GitHub 查看 CHANGELOG.md',
      clOnGithub: 'GitHub',
      clOnGithubLabel: (v) => `在 GitHub 查看 ${v} 发布页`,
      typeBreaking: '不兼容变更',
      typeFeat: '新功能',
      typeFix: '问题修复',
      typePerf: '性能',
      typeRevert: '回退',
      footLicense: '以 GPL-3.0 协议免费开源（基于 concord-net/FlClash 分支）。',
      footUpdated: '本页随每次 GitHub 发布自动更新。',
      footUi: '界面基于',
      footReleases: '发布页',
      footMinVer: 'OTA JSON',
      stars: (n) => `GitHub 上有 ${n} 个星标`,
    },
  };

  function parseChangelog(markdown) {
    const versions = [];
    let version = null;
    let group = null;
    let entry = null;
    for (const raw of markdown.split(/\r?\n/)) {
      const line = raw.trimEnd();
      let match = line.match(/^## (v?\d[^\s(]*)(?: \((\d{4}-\d{2}-\d{2})\))?$/);
      if (match) {
        version = { tag: match[1], version: match[1].replace(/^v/, ''), date: match[2] || '', groups: [], empty: false };
        versions.push(version);
        group = null;
        entry = null;
        continue;
      }
      if (!version) continue;
      match = line.match(/^\*\*(.+)\*\*$/);
      if (match) {
        group = { type: TYPE_BY_TITLE[match[1]] || 'other', title: match[1], entries: [] };
        version.groups.push(group);
        entry = null;
        continue;
      }
      match = line.match(/^[-*] (.+)$/);
      if (match) {
        if (!group) {
          group = { type: null, title: '', entries: [] };
          version.groups.push(group);
        }
        entry = parseEntry(match[1]);
        group.entries.push(entry);
        continue;
      }
      if (entry && /^\s+\S/.test(raw)) {
        entry.text += ` ${raw.trim()}`;
        continue;
      }
      if (line === 'Internal improvements only.') version.empty = true;
    }
    return versions;
  }

  function parseEntry(source) {
    let text = source;
    let scope = null;
    let id = null;
    const scoped = text.match(/^\*\*([^*]+)\*\* (.+)$/);
    if (scoped) {
      scope = scoped[1];
      text = scoped[2];
    }
    const hashed = text.match(/^(.*) \(([0-9a-f]{7,40})\)$/);
    if (hashed) {
      text = hashed[1];
      id = hashed[2];
    }
    return { scope, text, id };
  }

  function translate(lang, key, ...args) {
    const dict = STRINGS[lang] || STRINGS.en;
    const value = dict[key] ?? STRINGS.en[key] ?? key;
    return typeof value === 'function' ? value(...args) : value;
  }

  function localeOf(lang) {
    if (lang === 'zh') return 'zh-CN';
    if (lang === 'vi') return 'vi-VN';
    return 'en';
  }

  function formatDate(iso, lang) {
    if (!iso) return '';
    return new Intl.DateTimeFormat(localeOf(lang), {
      year: 'numeric',
      month: lang === 'en' ? 'short' : 'long',
      day: 'numeric',
      timeZone: 'UTC',
    }).format(new Date(`${iso}T00:00:00Z`));
  }

  function changelogMeta(versions, lang) {
    const oldest = versions.filter((version) => version.date).pop();
    return oldest ? translate(lang, 'clMeta', versions.length, formatDate(oldest.date, lang)) : '';
  }

  function escapeHtml(text) {
    return String(text).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
  }

  function highlight(text, query) {
    if (!query) return escapeHtml(text);
    const lower = text.toLowerCase();
    let html = '';
    let from = 0;
    for (let at = lower.indexOf(query); at !== -1; at = lower.indexOf(query, from)) {
      html += `${escapeHtml(text.slice(from, at))}<mark>${escapeHtml(text.slice(at, at + query.length))}</mark>`;
      from = at + query.length;
    }
    return html + escapeHtml(text.slice(from));
  }

  function releaseHtml(version, groups, { lang, query, isLatest, ago }) {
    const t = (key, ...args) => translate(lang, key, ...args);
    const tag = escapeHtml(version.tag);
    let row = 0;
    const order = () => ` style="--i:${Math.min(row++, MAX_STAGGER)}"`;
    const sections = groups.map((group) => {
      const title = group.type ? (TYPE_KEYS[group.type] ? t(TYPE_KEYS[group.type]) : group.title) : '';
      const heading = title
        ? `<h3 class="group-title"${order()}><span class="mark" aria-hidden="true"></span>${escapeHtml(title)}</h3>`
        : '';
      const entries = group.entries.map((entry) => {
        const scope = entry.scope ? `<span class="scope">${highlight(entry.scope, query)}</span>` : '';
        const hash = entry.id ? `<a class="hash" href="${REPO}/commit/${entry.id}">${entry.id.slice(0, 7)}</a>` : '';
        return `<li class="entry"${order()}><span class="entry-text">${scope}${highlight(entry.text, query)}</span>${hash}</li>`;
      });
      return (
        `<section class="${group.type ? 'group' : 'group plain'}" data-type="${escapeHtml(group.type || 'plain')}">` +
        `${heading}<ul class="entries">${entries.join('')}</ul></section>`
      );
    });
    const empty = version.empty && !groups.length ? `<p class="empty">${escapeHtml(t('clEmpty'))}</p>` : '';
    const title = ago ? ` title="${escapeHtml(ago(version.date))}"` : '';
    const date = version.date
      ? `<span class="when"><time datetime="${version.date}"${title}>${formatDate(version.date, lang)}</time></span>`
      : '';
    return (
      `<article class="release" id="${tag}"><header class="release-head"><div class="ver-row">` +
      `<a class="ver" href="#${tag}">${highlight(version.version, query)}</a>` +
      (isLatest ? `<span class="latest">${escapeHtml(t('clLatest'))}</span>` : '') +
      `</div>${date}<span class="when"><a href="${REPO}/releases/tag/${tag}" ` +
      `aria-label="${escapeHtml(t('clOnGithubLabel', version.tag))}">${escapeHtml(t('clOnGithub'))} ${ICON_EXTERNAL}</a>` +
      `</span></header><div class="release-body">${empty}${sections.join('')}</div></article>`
    );
  }

  function timelineHtml(items, { lang, query = '', latestTag, ago, year = null }) {
    let html = '';
    for (const { version, groups } of items) {
      const releaseYear = version.date.slice(0, 4);
      if (releaseYear && releaseYear !== year) {
        html += `<div class="year">${releaseYear}</div>`;
        year = releaseYear;
      }
      html += releaseHtml(version, groups, { lang, query, isLatest: version.tag === latestTag, ago });
    }
    return { html, year };
  }

  return {
    REPO,
    V2_CERT_SHA256,
    FIRST_PAGE,
    STRINGS,
    parseChangelog,
    translate,
    localeOf,
    formatDate,
    changelogMeta,
    escapeHtml,
    timelineHtml,
  };
})();
