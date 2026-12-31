// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get rule => '规则';

  @override
  String get rules => '规则';

  @override
  String get global => '全局';

  @override
  String get direct => '直连';

  @override
  String get dashboard => '仪表盘';

  @override
  String get proxies => '代理';

  @override
  String get profile => '配置';

  @override
  String get profiles => '配置';

  @override
  String get tools => '工具';

  @override
  String get logs => '日志';

  @override
  String get resources => '资源';

  @override
  String get usageDay => '日';

  @override
  String get usageWeek => '周';

  @override
  String get usageMonth => '月';

  @override
  String get usageToday => '今天';

  @override
  String get usageYesterday => '昨天';

  @override
  String get usageThisWeek => '本周';

  @override
  String get usageLastWeek => '上周';

  @override
  String get usageThisMonth => '本月';

  @override
  String get usageLastMonth => '上月';

  @override
  String get usagePrevious => '上一段';

  @override
  String get usageNext => '下一段';

  @override
  String get usageProxy => '代理';

  @override
  String get usageApps => '应用';

  @override
  String get usageDomains => '域名';

  @override
  String get usageNodes => '节点';

  @override
  String usageAllDay(Object period) {
    return '$period全天';
  }

  @override
  String usageProxyShare(Object percent) {
    return '代理占 $percent%';
  }

  @override
  String usageLargestShown(Object count) {
    return '仅显示用量最大的 $count 项';
  }

  @override
  String get usageAllApps => '全部应用';

  @override
  String get usageAllDomains => '全部域名';

  @override
  String get usageAllNodes => '全部节点';

  @override
  String get usageAppDetail => '应用详情';

  @override
  String get usageDomainDetail => '域名详情';

  @override
  String get usageNodeDetail => '节点详情';

  @override
  String get usageHosts => '主机名';

  @override
  String usageShare(Object percent) {
    return '占 $percent%';
  }

  @override
  String get usageOff => '流量统计已关闭';

  @override
  String get usageOffNotice => '之后的流量不会记录';

  @override
  String get usageOffDesc => '开启后记录应用、域名和节点的用量，数据只保存在本机';

  @override
  String get usageNotRecording => '不记录新流量';

  @override
  String get usageNoTraffic => '暂无流量';

  @override
  String get usageTodayNarrow => '今';

  @override
  String get trafficUsage => '流量统计';

  @override
  String get networkSpeed => '网络速度';

  @override
  String get outboundMode => '出站模式';

  @override
  String get noProfileDirect => '未使用配置，全部直连';

  @override
  String get serviceStatus => '服务状态';

  @override
  String get serviceRestricted => '访问受限';

  @override
  String get serviceAvailable => '可用';

  @override
  String get serviceUnavailable => '不可用';

  @override
  String get serviceFailed => '检测失败';

  @override
  String get serviceDisallowedIsp => '不允许的 ISP';

  @override
  String get serviceBlocked => '已被封禁';

  @override
  String get serviceUnsupportedRegion => '地区不支持';

  @override
  String get serviceOriginalsOnly => '仅限自制内容';

  @override
  String get serviceComingSoon => '即将上线';

  @override
  String get servicePending => '待检测';

  @override
  String get serviceManage => '管理服务';

  @override
  String get serviceCheckAll => '全部检测';

  @override
  String get upload => '上传';

  @override
  String get download => '下载';

  @override
  String get usedTraffic => '已用流量';

  @override
  String get totalTraffic => '总流量';

  @override
  String get expireTime => '到期时间';

  @override
  String get nullProfileDesc => '添加一个配置文件后即可开始使用';

  @override
  String get settings => '设置';

  @override
  String get language => '语言';

  @override
  String get defaultText => '默认';

  @override
  String get more => '更多';

  @override
  String get other => '其他';

  @override
  String get about => '关于';

  @override
  String get en => '英语';

  @override
  String get es => '西班牙语';

  @override
  String get fr => '法语';

  @override
  String get ja => '日语';

  @override
  String get ko => '韩语';

  @override
  String get ru => '俄语';

  @override
  String get vi => 'Tiếng Việt';

  @override
  String get zhCN => '中文简体';

  @override
  String get theme => '主题';

  @override
  String get extend => '扩展';

  @override
  String get runtimeConfig => '运行时配置';

  @override
  String get allowLan => '局域网代理';

  @override
  String get tun => '虚拟网卡';

  @override
  String get tailscale => 'Tailscale';

  @override
  String get tunDesc => '虚拟网卡仅在管理员模式生效。';

  @override
  String get minimizeOnExit => '退出时最小化';

  @override
  String get autoLaunch => '自启动';

  @override
  String get silentLaunch => '静默启动';

  @override
  String get autoRun => '自动运行';

  @override
  String get autoRunDesc => '自动运行会在打开应用时启动代理。';

  @override
  String get logcat => '日志捕获';

  @override
  String get logcatDesc => '关闭日志捕获会隐藏日志入口。';

  @override
  String get autoCheckUpdate => '自动检查更新';

  @override
  String get updateChannel => '更新渠道';

  @override
  String get updateChannelStable => '正式版';

  @override
  String get updateChannelPre => '预览版';

  @override
  String get checkCertificate => '校验 TLS 证书';

  @override
  String get checkCertificateDesc => '关闭证书校验后，订阅和备份可能遭中间人攻击。';

  @override
  String get accessControl => '访问控制';

  @override
  String get edit => '编辑';

  @override
  String get confirm => '确定';

  @override
  String get update => '更新';

  @override
  String get add => '添加';

  @override
  String get save => '保存';

  @override
  String get delete => '删除';

  @override
  String get seconds => '秒';

  @override
  String get qrcode => '二维码';

  @override
  String get qrcodeDesc => '扫描二维码获取配置文件';

  @override
  String get url => 'URL';

  @override
  String get link => '链接';

  @override
  String get file => '文件';

  @override
  String get name => '名称';

  @override
  String get profileNameNullValidationDesc => '请输入配置名称';

  @override
  String get rename => '重命名';

  @override
  String get profileUrlNullValidationDesc => '请输入配置URL';

  @override
  String get profileUrlInvalidValidationDesc => '请输入有效配置URL';

  @override
  String get autoUpdate => '自动更新';

  @override
  String get autoUpdateInterval => '自动更新间隔';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc => '请输入自动更新间隔时间';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc => '请输入有效间隔时间格式';

  @override
  String get themeMode => '主题模式';

  @override
  String get themeColor => '主题色彩';

  @override
  String get preview => '预览';

  @override
  String get auto => '自动';

  @override
  String get light => '浅色';

  @override
  String get dark => '深色';

  @override
  String get importFromLink => '从链接导入';

  @override
  String get sendFromPhone => '从手机发送';

  @override
  String get sendFromPhoneTip => '用手机相机扫描二维码，在打开的页面里粘贴链接。两台设备需要连在同一个网络。';

  @override
  String get sendFromPhoneNoNetwork => '这台设备没有连接局域网';

  @override
  String get sendFromPhonePermissionDenied =>
      '从手机接收链接需要「附近的设备」权限，FlClash 才能访问局域网。请在应用设置中开启。';

  @override
  String get sendFromPhonePageTitle => '把链接发送到 FlClash';

  @override
  String get sendFromPhonePageHint => '订阅链接或代理分享链接';

  @override
  String get send => '发送';

  @override
  String get sendFromPhonePageSent => '已发送，请在另一台设备上确认导入。';

  @override
  String get sendFromPhoneConfirmTitle => '导入手机发来的链接？';

  @override
  String get shareQrcodeTip => '在另一台设备上用 FlClash 扫码即可导入此配置。';

  @override
  String get qrcodeTooLongTip => '链接过长，无法生成二维码，请改用“复制链接”。';

  @override
  String get submit => '提交';

  @override
  String createProfileFromUrlTip(Object url) {
    return '是否要通过 $url 创建配置？';
  }

  @override
  String get create => '创建';

  @override
  String get pleaseUploadValidQrcode => '请上传有效的二维码';

  @override
  String get blacklistMode => '黑名单模式';

  @override
  String get whitelistMode => '白名单模式';

  @override
  String get selectAll => '全选';

  @override
  String get cancelSelectAll => '取消全选';

  @override
  String get appAccessControl => '应用访问控制';

  @override
  String get accessControlAllowDesc => '只允许选中应用进入VPN';

  @override
  String get accessControlNotAllowDesc => '选中应用将会被排除在VPN之外';

  @override
  String get accessControlDisabledDesc => '应用访问控制已关闭';

  @override
  String accessControlSelectedCount(num count) {
    return '已选 $count';
  }

  @override
  String get port => '端口';

  @override
  String get logLevel => '日志等级';

  @override
  String get show => '显示';

  @override
  String get exit => '退出';

  @override
  String get systemProxy => '系统代理';

  @override
  String get safeMode => '安全模式';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName（安全模式）';
  }

  @override
  String get project => '项目';

  @override
  String get core => '内核';

  @override
  String get ui => 'UI';

  @override
  String get tabAnimation => '选项卡动画';

  @override
  String get desc => '基于 Concord 内核的多平台代理客户端，简单易用，开源无广告。';

  @override
  String get startVpn => '正在启动VPN…';

  @override
  String get stopVpn => '正在停止VPN…';

  @override
  String get compatible => '兼容模式';

  @override
  String get notSelectedTip => '当前代理组无法选中';

  @override
  String get changeProxyFailedTip => '切换代理失败，已恢复上一次的选择';

  @override
  String get databaseWriteFailedTip => '保存更改失败，已回滚';

  @override
  String get tip => '提示';

  @override
  String get account => '账号';

  @override
  String get backup => '备份';

  @override
  String get backupSuccess => '备份成功';

  @override
  String get noInfo => '暂无信息';

  @override
  String get pleaseBindWebDAV => '请绑定WebDAV';

  @override
  String get bind => '绑定';

  @override
  String get connectivity => '连通性：';

  @override
  String get webDAVConfiguration => 'WebDAV配置';

  @override
  String get address => '地址';

  @override
  String get addressTip => '请输入有效的WebDAV地址';

  @override
  String get password => '密码';

  @override
  String get authentication => '认证';

  @override
  String get authenticationSystemProxyDesc => '认证启用时，系统代理不生效。';

  @override
  String get checkUpdate => '检查更新';

  @override
  String get discoverNewVersion => '发现新版本';

  @override
  String get checkUpdateError => '当前应用已经是最新版了';

  @override
  String get goDownload => '前往下载';

  @override
  String get unknown => '未知';

  @override
  String get country => '区域';

  @override
  String get search => '搜索';

  @override
  String get allowBypass => '允许应用绕过VPN';

  @override
  String get externalController => '外部控制器';

  @override
  String get externalControllerDesc => '外部控制器监听 9090 端口。';

  @override
  String get externalControllerSecret => '外部控制器密钥';

  @override
  String get externalControllerCors => '允许跨域访问';

  @override
  String get externalControllerCorsDesc => '允许网页面板从其他网址连接。';

  @override
  String get ipv6Desc => '开启 IPv6 后才会接收 IPv6 流量。';

  @override
  String get app => '应用';

  @override
  String get general => '常规';

  @override
  String get startupAndBackground => '启动与后台';

  @override
  String get logsAndDiagnostics => '日志与诊断';

  @override
  String get userAgent => '用户代理';

  @override
  String get unifiedDelay => '统一延迟';

  @override
  String get tcpConcurrent => 'TCP并发';

  @override
  String get requests => '请求';

  @override
  String get recentRequests => '最近请求';

  @override
  String get alwaysFindProcess => '始终查找进程';

  @override
  String get init => '初始化';

  @override
  String get infiniteTime => '长期有效';

  @override
  String get connections => '连接';

  @override
  String get liveConnections => '实时连接';

  @override
  String get speed => '速度';

  @override
  String get closeActiveConnections => '关闭全部活动连接';

  @override
  String closeActiveConnectionsTip(int count) {
    return '关闭全部 $count 条活动连接？正在使用它们的应用会自行重连，进行中的下载或通话可能中断。';
  }

  @override
  String get connectionsAll => '全部';

  @override
  String get connectionsActive => '活动';

  @override
  String get connectionsFailed => '失败';

  @override
  String get connectionsDecrypted => '已解密';

  @override
  String get connectionRuleGlobal => '全局模式';

  @override
  String get connectionRuleNone => '未经规则';

  @override
  String get failureRefused => '连接被拒绝';

  @override
  String get failureUnreachable => '不可达';

  @override
  String get failureDns => 'DNS 解析失败';

  @override
  String get dnsNoSuchDomain => '域名不存在';

  @override
  String get dnsServerFailure => '上游出错';

  @override
  String get dnsRefused => '上游拒绝了查询';

  @override
  String get dnsTimedOut => '查询超时';

  @override
  String get dnsBlockedByRule => '被规则拦截';

  @override
  String get failureHandshake => '握手失败';

  @override
  String get failureOther => '其他错误';

  @override
  String get connectionClosed => '已关闭';

  @override
  String get timeline => '时间线';

  @override
  String get connectionInfo => '信息';

  @override
  String get decryption => '解密';

  @override
  String connectionRuleIndex(Object number) {
    return '第 $number 条';
  }

  @override
  String get handshake => '握手';

  @override
  String get now => '现在';

  @override
  String get mitmCertificateRefused => '客户端拒绝了证书';

  @override
  String get connectionEndLocal => '本地关闭';

  @override
  String get connectionEndRemote => '对端关闭';

  @override
  String get connectionEndFinished => '已结束';

  @override
  String get connectionEndReset => '被重置';

  @override
  String get connectionEndCore => '被核心关闭';

  @override
  String get fakeIpMapping => 'fake-ip 映射';

  @override
  String get dnsFromHosts => '来自 hosts';

  @override
  String get condition => '条件';

  @override
  String get addCondition => '添加条件';

  @override
  String get conditionField => '字段';

  @override
  String get conditionContains => '包含';

  @override
  String get conditionEquals => '等于';

  @override
  String get conditionTip =>
      '同一字段的条件满足其一即可，不同字段的都要满足。搜索框里也能这样写：host:github.com -app:slack';

  @override
  String get conditionNotContains => '不包含';

  @override
  String get conditionNotEquals => '不等于';

  @override
  String get editCondition => '编辑条件';

  @override
  String conditionValuesIn(String field) {
    return '当前连接里的$field';
  }

  @override
  String conditionShows(String count) {
    return '将筛出 $count 条连接';
  }

  @override
  String get conditionRows => '同一行满足其一，各行都要满足';

  @override
  String get clearAll => '清除全部';

  @override
  String get conditionOr => '或';

  @override
  String get selectConnection => '选择一条连接';

  @override
  String get selectConnectionHint => '这里会显示它的时间线、HTTP 请求和连接信息';

  @override
  String get selectDnsQuery => '选择一次查询';

  @override
  String get selectDnsQueryHint => '这里会显示它的应答、上游，以及相关的连接';

  @override
  String get relatedConnections => '相关的连接';

  @override
  String get upstream => '上游';

  @override
  String get dnsQueryFields => '查询';

  @override
  String dnsQueryAskedBy(String initiator) {
    return '$initiator发起';
  }

  @override
  String get dnsConditionTip => '同一字段的条件满足其一即可，不同字段的都要满足。';

  @override
  String dnsConditionValuesIn(String field) {
    return '当前查询里的$field';
  }

  @override
  String dnsConditionShows(String count) {
    return '将筛出 $count 次查询';
  }

  @override
  String get connectionPath => '链路';

  @override
  String get processPath => '进程路径';

  @override
  String get proxyNode => '节点';

  @override
  String get closingTime => '关闭时间';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => '只看此应用';

  @override
  String get onlyThisDomain => '只看此域名';

  @override
  String get hideThisHost => '隐藏此主机';

  @override
  String get copySummary => '复制摘要';

  @override
  String get copyDomain => '复制域名';

  @override
  String get copyAnswers => '复制应答';

  @override
  String get viewHttp => '查看 HTTP';

  @override
  String get inbound => '入站';

  @override
  String get intranetIP => '内网 IP';

  @override
  String get view => '查看';

  @override
  String get cut => '剪切';

  @override
  String get copy => '复制';

  @override
  String get clipboardWriteFailed => '无法复制到剪贴板，所选内容可能过大';

  @override
  String get paste => '粘贴';

  @override
  String get testUrl => '测速链接';

  @override
  String get delayTestTimeout => '延迟测试超时';

  @override
  String get sync => '同步';

  @override
  String get exclude => '从最近任务中隐藏';

  @override
  String get compact => '紧凑';

  @override
  String get tab => '标签页';

  @override
  String get list => '列表';

  @override
  String get delay => '延迟';

  @override
  String get style => '风格';

  @override
  String get size => '尺寸';

  @override
  String get sort => '排序';

  @override
  String get columns => '列数';

  @override
  String get proxyGroup => '策略组';

  @override
  String get go => '前往';

  @override
  String get externalLink => '外部链接';

  @override
  String get otherContributors => '其他贡献者';

  @override
  String get appIconDesign => '应用图标设计';

  @override
  String get autoCloseConnections => '自动关闭连接';

  @override
  String get onlyStatisticsProxy => '仅统计代理流量';

  @override
  String get showNotificationStopAction => '通知栏显示停止按钮';

  @override
  String get pureBlackMode => '纯黑模式';

  @override
  String get sidebar => '侧边栏';

  @override
  String get backgroundBlur => '背景模糊';

  @override
  String get liquidGlass => '液态玻璃';

  @override
  String get keepAliveIntervalDesc => 'TCP保持活动间隔';

  @override
  String get entries => '个条目';

  @override
  String get local => '本地';

  @override
  String get remote => '远程';

  @override
  String get mode => '模式';

  @override
  String get time => '时间';

  @override
  String get source => '来源';

  @override
  String get action => '操作';

  @override
  String get intelligentSelected => '智能选择';

  @override
  String get clipboardImport => '剪贴板导入';

  @override
  String get clipboardNoPackageNames => '剪贴板中没有有效的包名';

  @override
  String get clipboardExport => '导出剪贴板';

  @override
  String get layout => '布局';

  @override
  String get tight => '紧凑';

  @override
  String get standard => '标准';

  @override
  String get ultra => '极致';

  @override
  String get loose => '宽松';

  @override
  String get profilesSort => '配置排序';

  @override
  String get start => '启动';

  @override
  String get runTime => '运行时长';

  @override
  String get stop => '暂停';

  @override
  String get key => '键';

  @override
  String get value => '值';

  @override
  String get options => '选项';

  @override
  String get enabled => '已开启';

  @override
  String get disabled => '已关闭';

  @override
  String get loopback => 'UWP 回环解锁';

  @override
  String get providers => '外部资源';

  @override
  String get proxyProviders => '代理集';

  @override
  String get ruleProviders => '规则集';

  @override
  String get providerUrlTip => '仅支持远程资源';

  @override
  String get ruleSetEmptyTip => '规则集中没有可用的条目';

  @override
  String get ruleSetMixedTip => '规则集同时包含域名和 IP 段，无法判断类型';

  @override
  String get ruleSetInvalidTip => '无法读取该 mrs 文件';

  @override
  String get subscriptionInfo => '订阅信息';

  @override
  String get server => '服务器';

  @override
  String get ntpInterval => '同步间隔（分钟）';

  @override
  String get dialerProxy => '拨号代理';

  @override
  String get writeToSystem => '写入系统';

  @override
  String get writeToSystemDesc => '写入系统在 Android 上不生效。';

  @override
  String get sniffer => '域名嗅探';

  @override
  String get overrideDestination => '覆盖目标地址';

  @override
  String get forceDnsMapping => '强制DNS映射';

  @override
  String get parsePureIp => '解析纯IP';

  @override
  String get forceDomain => '强制嗅探域名';

  @override
  String get forceDomainDesc => '强制嗅探域名中的域名同样会被嗅探，其余已有域名的连接不嗅探。';

  @override
  String get skipDomain => '跳过域名';

  @override
  String get skipSrcAddress => '跳过来源地址';

  @override
  String get skipDstAddress => '跳过目标地址';

  @override
  String get sniffProtocols => '协议';

  @override
  String get ports => '端口';

  @override
  String get overrideEntries => '覆写项';

  @override
  String get addOverrideEntry => '添加覆写项';

  @override
  String get dnsOverrideDesc => '添加的项覆写 URL 和文件配置的 DNS。';

  @override
  String get settingEntries => '设置项';

  @override
  String get addSettingEntry => '添加设置项';

  @override
  String get profileSettingsDesc => '仅作用于当前配置，未添加的项使用默认值。';

  @override
  String get healthCheck => '健康检查';

  @override
  String get discardChanges => '是否放弃更改？';

  @override
  String get quickEdit => '快速编辑';

  @override
  String get status => '状态';

  @override
  String get statusDesc => '关闭 DNS 后将使用系统 DNS。';

  @override
  String get respectRules => '遵守规则';

  @override
  String get respectRulesDesc => '遵守规则需配置 Proxy Server Nameserver。';

  @override
  String get dnsMode => 'DNS模式';

  @override
  String get fakeipRange => 'Fake-IP范围';

  @override
  String get fakeipFilter => 'Fake-IP过滤';

  @override
  String get useHosts => '使用Hosts';

  @override
  String get useSystemHosts => '使用系统Hosts';

  @override
  String get fallbackFilter => 'Fallback过滤';

  @override
  String get domain => '域名';

  @override
  String get listenRoutingMark => '监听路由标记';

  @override
  String get listenRoutingMarkDesc => '监听路由标记仅在 Linux 生效。';

  @override
  String get ipv6Timeout => 'IPv6超时（毫秒）';

  @override
  String get cacheAlgorithm => '缓存算法';

  @override
  String get cacheMaxSize => '缓存大小';

  @override
  String get fakeipRange6 => 'Fake-IP范围（IPv6）';

  @override
  String get fakeipFilterMode => 'Fake-IP过滤模式';

  @override
  String get fakeipTtl => 'Fake-IP TTL';

  @override
  String get reset => '重置';

  @override
  String get actionView => '显示/隐藏';

  @override
  String get actionStart => '启动/停止';

  @override
  String get actionMode => '切换模式';

  @override
  String get actionProxy => '系统代理';

  @override
  String get actionTun => '虚拟网卡';

  @override
  String get actionRuleMode => '规则模式';

  @override
  String get actionGlobalMode => '全局模式';

  @override
  String get actionDirectMode => '直连模式';

  @override
  String get actionDelayTest => '测试全部延迟';

  @override
  String get actionUpdateProfiles => '更新全部配置';

  @override
  String get disclaimer => '免责声明';

  @override
  String get disclaimerDesc =>
      '在使用 FlClash（以下简称“本软件”）前，请仔细阅读并充分理解本声明。点击“同意”表示你已阅读并理解以下内容；如不想继续，可点击“退出”。';

  @override
  String get disclaimerSoftwareTitle => '软件性质';

  @override
  String get disclaimerSoftwareContent =>
      '本软件是基于 Concord 内核的开源网络代理客户端，仅提供配置管理、规则分流与流量转发等本地工具功能。';

  @override
  String get disclaimerNoServiceStatement =>
      '本软件自身不提供任何代理服务器、节点、订阅、机场或网络接入服务，也不与任何此类服务的提供者存在合作、代理或担保关系。';

  @override
  String get disclaimerUsageTitle => '使用说明';

  @override
  String get disclaimerUsageContent =>
      '任何人基于本软件开展的商业活动，包括付费分发、捆绑销售或作为商业服务的组成部分，均与本软件的开发者无关，开发者不为其提供背书、支持或担保。\n\n你须自行遵守所在国家或地区的法律法规，因违法使用本软件产生的后果由你自行承担。';

  @override
  String get disclaimerResponsibilityTitle => '用户责任';

  @override
  String get disclaimerResponsibilityContent =>
      '你应自行确认使用本软件在你所在国家或地区是合法的，并对使用本软件的全部行为及其后果独立承担法律责任。\n\n你导入的订阅、节点与配置由你自行选择和判断，其来源是否合法、内容是否安全、服务是否稳定，均由你与相关提供者自行负责。';

  @override
  String get disclaimerThirdPartyTitle => '第三方内容';

  @override
  String get disclaimerThirdPartyContent =>
      '订阅链接、配置文件、规则集、脚本、外部资源及外部链接均由第三方提供，开发者无法也不会对其合法性、准确性、安全性和可用性进行审查或担保。\n\n因使用第三方内容导致的数据泄露、财产损失、账号封禁或其他任何损失，由你与第三方自行解决，开发者不承担任何责任。';

  @override
  String get disclaimerWarrantyTitle => '无担保声明';

  @override
  String get disclaimerWarrantyContent =>
      '本软件按“现状”和“可用”的原则提供，不附带任何明示或默示的担保，包括但不限于适销性、特定用途适用性、不侵权以及持续可用、无错误、无安全漏洞的担保。\n\n开发者不保证本软件能满足你的需求，也不保证本软件的运行不会中断或不会出现错误。';

  @override
  String get disclaimerLiabilityTitle => '责任限制';

  @override
  String get disclaimerLiabilityContent =>
      '在适用法律允许的最大范围内，开发者及所有贡献者均不对因使用或无法使用本软件而产生的任何直接、间接、偶然、特殊、惩罚性或后果性损害承担责任，包括但不限于数据丢失、设备损坏、网络异常、业务中断、利润损失或因此引起的任何法律纠纷，即使已被告知发生此类损害的可能性。';

  @override
  String get disclaimerPrivacyTitle => '数据收集与隐私';

  @override
  String get disclaimerPrivacyContent =>
      '本软件不会收集或上传你的订阅地址、节点信息、配置内容、访问的网站、连接记录、流量内容和日志，这些数据仅保存在你的设备本地，开发者无法获取。\n\n本软件只会在你使用相应功能时访问外部网络，例如更新订阅时访问你提供的订阅地址、检查更新时访问 GitHub。\n\n本软件在所有平台上均未集成任何数据统计或崩溃上报服务。';

  @override
  String get disclaimerLicenseTitle => '开源协议';

  @override
  String get disclaimerLicenseContent =>
      '本软件以 GPL-3.0 协议开源，你可以依该协议运行、研究、修改和分发本软件；分发本软件或其修改版本时，须同样以 GPL-3.0 协议提供源代码并保留原有的版权声明。\n\n本软件包含的第三方组件（包括 Concord 内核）分别遵循其各自的开源协议。基于本软件修改或分发的版本所产生的任何问题，与原作者无关。';

  @override
  String get disclaimerChangesTitle => '声明变更';

  @override
  String get disclaimerChangesContent => '本声明可能随版本更新而修订，以每个版本附带的内容为准。';

  @override
  String get disclaimerAcceptTitle => '与开源协议的关系';

  @override
  String get disclaimerAcceptContent =>
      '本声明是对软件性质、风险与责任的说明，不是 GPL-3.0 之外的附加条款，也不限制该协议授予你的运行、复制、修改和分发等任何权利；两者不一致时，以 GPL-3.0 为准。';

  @override
  String get disclaimerRestateTitle => '复述声明';

  @override
  String get disclaimerRestateTip => '为确认你已知悉，请在下方输入框中完整复述以下声明：';

  @override
  String get disclaimerRestateHint => '在此输入上述声明';

  @override
  String get disclaimerRestateMismatch => '与声明内容不一致';

  @override
  String get disclaimerAcknowledgeTitle => '确认声明';

  @override
  String get disclaimerAcknowledgeTip => '为确认你已知悉，请阅读以下声明并勾选下方选项：';

  @override
  String get disclaimerAcknowledgeLabel => '我已阅读并理解此声明';

  @override
  String get agree => '同意';

  @override
  String get hotkeyManagement => '快捷键管理';

  @override
  String get hotkeyDesc => '全局快捷键在窗口隐藏时依然生效，点击操作即可录制组合键。';

  @override
  String get hotkeyNotSet => '未设置';

  @override
  String get pressKeyboard => '请按下组合键';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return '至少包含 $modifiers 中的一个';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return '已被“$action”使用，保存后将移到这里';
  }

  @override
  String get hotkeyUnavailable => '未能注册，可能已被其他应用占用';

  @override
  String get remove => '移除';

  @override
  String get noNetwork => '无网络';

  @override
  String get exportLogs => '导出日志';

  @override
  String get exportSuccess => '导出成功';

  @override
  String get iconStyle => '图标样式';

  @override
  String get iconStyleFilled => '色块';

  @override
  String get iconStylePlain => '纯图标';

  @override
  String get iconStyleHidden => '隐藏';

  @override
  String get filter => '筛选';

  @override
  String get hideTimeoutProxies => '隐藏超时代理';

  @override
  String get network => '网络';

  @override
  String get bypassDomain => '排除域名';

  @override
  String get pacMode => 'PAC 模式';

  @override
  String get pacScript => 'PAC 脚本';

  @override
  String get bypassDomainDesc => '排除域名仅在系统代理启用时生效。';

  @override
  String get bypassLocalWindowsOnly => '仅 Windows：不带点的内网主机名';

  @override
  String get resetTip => '确定要重置吗？';

  @override
  String get icon => '图标';

  @override
  String get noData => '暂无数据';

  @override
  String get fontFamily => '字体';

  @override
  String get installedFonts => '已安装字体';

  @override
  String get toggle => '切换';

  @override
  String get system => '系统';

  @override
  String get routeAddress => '路由地址';

  @override
  String get interfaceNameMode => '出站网卡';

  @override
  String get interfaceNameModeClear => '清空';

  @override
  String get interfaceNameModeFollow => '跟随配置';

  @override
  String get interfaceNameModeCustom => '自定义';

  @override
  String get interfaceName => '网卡名称';

  @override
  String get copyEnvVar => '复制环境变量';

  @override
  String get memoryInfo => '内存信息';

  @override
  String get total => '总计';

  @override
  String get releaseMemory => '释放内存';

  @override
  String get memoryCoreHeapInuse => '堆内存使用中';

  @override
  String get memoryCoreHeapIdle => '堆内存空闲';

  @override
  String get memoryCoreStack => '协程栈';

  @override
  String get memoryCoreRuntime => '运行时开销';

  @override
  String get memoryCoreNotRunning => '内核未运行';

  @override
  String get memoryAppResident => '常驻内存';

  @override
  String get memoryAppShared => '应用及共享';

  @override
  String get memoryEstimateDesc => '基于进程常驻内存估算，可能与系统显示的数值不同。';

  @override
  String get memoryEstimateSharedDesc =>
      '内核与应用运行在同一进程，内核部分按运行时统计估算，其余计入应用及共享内存。';

  @override
  String get memoryReleased => '内存已释放';

  @override
  String memoryReleasedSize(Object size) {
    return '已释放 $size';
  }

  @override
  String get releaseMemoryFailed => '释放内存失败';

  @override
  String get dialog => '对话框';

  @override
  String get cancel => '取消';

  @override
  String get fileIsUpdate => '文件有修改，是否保存修改';

  @override
  String get profileHasUpdate => '配置文件已经修改，是否关闭自动更新？';

  @override
  String get hasCacheChange => '是否缓存修改';

  @override
  String get copySuccess => '复制成功';

  @override
  String get copyLink => '复制链接';

  @override
  String get exportFile => '导出文件';

  @override
  String get cacheCorrupt => '缓存已损坏，是否清空？';

  @override
  String get detectionTip => '依赖第三方api，仅供参考';

  @override
  String get listen => '监听';

  @override
  String get undo => '撤销';

  @override
  String get redo => '重做';

  @override
  String get lineWrap => '自动换行';

  @override
  String get none => '无';

  @override
  String get advancedConfig => '进阶配置';

  @override
  String get addRule => '添加规则';

  @override
  String get content => '内容';

  @override
  String get ruleTarget => '规则目标';

  @override
  String get exitDefault => '默认';

  @override
  String get customExit => '自定义出口';

  @override
  String get inputExitName => '输入出口名称';

  @override
  String get scriptFailed => '脚本运行失败';

  @override
  String get noResolve => '不解析IP';

  @override
  String get saveChanges => '是否保存更改？';

  @override
  String get applyNow => '立即应用';

  @override
  String get applied => '已应用';

  @override
  String get cannotSave => '无法保存';

  @override
  String get navigationBarStyle => '底栏';

  @override
  String get floating => '悬浮';

  @override
  String get docked => '固定';

  @override
  String get slide => '滑动';

  @override
  String get fade => '淡入';

  @override
  String get pureBlack => '纯黑';

  @override
  String get customColor => '自定义颜色';

  @override
  String get colorStyle => '配色风格';

  @override
  String get grid => '网格';

  @override
  String get spectrum => '光谱';

  @override
  String get sliders => '滑块';

  @override
  String get hue => '色相';

  @override
  String get saturation => '饱和度';

  @override
  String get brightness => '亮度';

  @override
  String get hex => '十六进制';

  @override
  String get monochromeScheme => '单色';

  @override
  String get vividStyle => '鲜明';

  @override
  String get tintedStyle => '氛围';

  @override
  String get softStyle => '柔和';

  @override
  String get developerMode => '开发者模式';

  @override
  String get developerModeEnableTip => '开发者模式已启用。';

  @override
  String get messageTest => '消息测试';

  @override
  String get messageTestTip => '这是一条消息。';

  @override
  String get crashTest => '崩溃测试';

  @override
  String get crashDetected => '检测到崩溃';

  @override
  String crashDetectedTip(Object name) {
    return '应用连续两次未能完成启动。为打断崩溃循环，已取消选中配置 $name，并跳过本次自动配置，你可以随时重新选中它。';
  }

  @override
  String get launchInterrupted => '启动未完成';

  @override
  String get launchInterruptedTip => '应用上次在启动过程中意外退出。已跳过本次自动配置，你可以手动启动重试。';

  @override
  String get clearData => '清除数据';

  @override
  String get textScale => '文本缩放';

  @override
  String get textScalePreview => '应用内的文字将以这个大小显示';

  @override
  String get followSystem => '跟随系统';

  @override
  String get internet => '互联网';

  @override
  String get systemApp => '系统应用';

  @override
  String get noNetworkApp => '无网络应用';

  @override
  String get restoreStrategy => '恢复策略';

  @override
  String get restoreStrategyOverride => '覆盖';

  @override
  String get restoreStrategyCompatible => '兼容';

  @override
  String get logsTest => '日志测试';

  @override
  String emptyTip(Object label) {
    return '$label不能为空';
  }

  @override
  String urlTip(Object label) {
    return '$label必须为URL';
  }

  @override
  String get invalidLinkTip => '不是有效的订阅链接或代理分享链接';

  @override
  String numberTip(Object label) {
    return '$label必须为数字';
  }

  @override
  String numberRangeTip(Object label, Object min, Object max) {
    return '$label必须在 $min 到 $max 之间';
  }

  @override
  String get interval => '间隔';

  @override
  String existsTip(Object label) {
    return '$label当前已存在';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '$label最多$max个字符';
  }

  @override
  String get singleImport => '单条导入';

  @override
  String get batchImport => '批量导入';

  @override
  String get batchUrlInputTip => '每行一个URL';

  @override
  String get batchLinkInputTip => '每行一个链接';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return '将添加 $count 项，跳过 $skipped 项已存在';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return '第 $line 行：$message';
  }

  @override
  String singleValueTip(Object label) {
    return '$label只能是一项';
  }

  @override
  String deleteTip(Object label) {
    return '确定删除当前$label吗？';
  }

  @override
  String deleteMultipTip(Object label) {
    return '确定删除选中的$label吗？';
  }

  @override
  String nullTip(Object label) {
    return '暂无$label';
  }

  @override
  String get script => '脚本';

  @override
  String get color => '颜色';

  @override
  String get unnamed => '未命名';

  @override
  String get pleaseEnterScriptName => '请输入脚本名称';

  @override
  String get mixedPort => '混合端口';

  @override
  String get socksPort => 'Socks端口';

  @override
  String get redirPort => 'Redir端口';

  @override
  String get tproxyPort => 'Tproxy端口';

  @override
  String portTip(Object label) {
    return '$label 必须在 1024 到 49151 之间';
  }

  @override
  String get portConflictTip => '请输入不同的端口';

  @override
  String get import => '导入';

  @override
  String get importFile => '通过文件导入';

  @override
  String get importUrl => '通过URL导入';

  @override
  String get startFromScratch => '从零开始';

  @override
  String details(Object label) {
    return '$label详情';
  }

  @override
  String get creationTime => '创建时间';

  @override
  String get process => '进程';

  @override
  String get host => '主机';

  @override
  String get destination => '目标地址';

  @override
  String get destinationGeoIP => '目标地理定位';

  @override
  String get destinationIPASN => '目标IP ASN';

  @override
  String get specialProxy => '特殊代理';

  @override
  String get specialRules => '特殊规则';

  @override
  String get remoteDestination => '远程目标';

  @override
  String get networkType => '网络类型';

  @override
  String get proxyChains => '代理链';

  @override
  String get log => '日志';

  @override
  String get connection => '连接';

  @override
  String get request => '请求';

  @override
  String get connected => '已连接';

  @override
  String get disconnected => '已断开';

  @override
  String get connecting => '连接中…';

  @override
  String get dnsHijacking => 'DNS劫持';

  @override
  String get coreStatus => '核心状态';

  @override
  String get appendSystemDns => '追加系统DNS';

  @override
  String get editRule => '编辑规则';

  @override
  String get addedRules => '附加规则';

  @override
  String get addedRulesAfterScript => '在脚本之后插入，排在配置规则前面';

  @override
  String get controlGlobalAddedRules => '控制全局附加规则';

  @override
  String get quickActions => '快捷操作';

  @override
  String get rulePresetBlockQuic => '屏蔽 QUIC';

  @override
  String get rulePresetBlockStun => '屏蔽 STUN';

  @override
  String get rulePresetBlockDot => '屏蔽 DNS over TLS';

  @override
  String get rulePresetBlockLoopback => '防止代理回环';

  @override
  String get rulePresetSystemServicesDirect => 'Apple 与 Microsoft 直连';

  @override
  String get rulePresetBittorrentDirect => 'BT 下载直连';

  @override
  String get rulePresetLanDirect => '局域网直连';

  @override
  String get extendScript => '扩展脚本';

  @override
  String get goToConfigureScript => '前往配置脚本';

  @override
  String get goToConfigureAddedRules => '前往配置附加规则';

  @override
  String get editGlobalRules => '编辑全局规则';

  @override
  String get confirmForceCrashCore => '确定要强制崩溃核心？';

  @override
  String get confirmClearAllData => '确定要清除所有数据？';

  @override
  String get loading => '加载中…';

  @override
  String yearsAgo(num count) {
    return '$count 年前';
  }

  @override
  String monthsAgo(num count) {
    return '$count 个月前';
  }

  @override
  String daysAgo(num count) {
    return '$count 天前';
  }

  @override
  String hoursAgo(num count) {
    return '$count 小时前';
  }

  @override
  String minutesAgo(num count) {
    return '$count 分钟前';
  }

  @override
  String get justNow => '刚刚';

  @override
  String yearsAgoShort(num count) {
    return '$count 年前';
  }

  @override
  String monthsAgoShort(num count) {
    return '$count 个月前';
  }

  @override
  String daysAgoShort(num count) {
    return '$count 天前';
  }

  @override
  String hoursAgoShort(num count) {
    return '$count 小时前';
  }

  @override
  String minutesAgoShort(num count) {
    return '$count 分钟前';
  }

  @override
  String get noLongerRemind => '不再提示';

  @override
  String get turnOn => '开启';

  @override
  String get turnOff => '关闭';

  @override
  String get vpnConfigChangeDetected => 'VPN 相关配置已改动，点击重启';

  @override
  String get restart => '重启';

  @override
  String get speedStatistics => '网速统计';

  @override
  String get resetPageChangesTip => '当前页面存在更改，确定重置吗？';

  @override
  String get customProfile => '自定义';

  @override
  String get customResources => '自定义';

  @override
  String get unknownNetworkError => '未知网络错误';

  @override
  String get backupFromNewerVersion => '该备份来自更高版本的应用，请先更新应用再恢复';

  @override
  String get networkTimeoutError => '请求超时，请检查网络或代理后重试';

  @override
  String get networkHostLookupError => '无法解析服务器地址，请确认链接正确且 DNS 可用';

  @override
  String get monochromeIcon => '单色图标';

  @override
  String get networkConnectionError => '无法连接到服务器，请检查网络连接或代理设置';

  @override
  String get networkTlsError => '安全连接失败，服务器证书可能无效，或连接被拦截';

  @override
  String get networkCancelledError => '请求已取消';

  @override
  String networkAccessDeniedError(Object code) {
    return '服务器拒绝访问（HTTP $code），链接可能已过期或凭据有误';
  }

  @override
  String networkNotFoundError(Object code) {
    return '该地址下没有内容（HTTP $code），请确认链接是否正确';
  }

  @override
  String get networkRateLimitedError => '请求过于频繁（HTTP 429），请稍后再试';

  @override
  String networkServerError(Object code) {
    return '服务器出现问题（HTTP $code），请稍后再试';
  }

  @override
  String networkBadResponseError(Object code) {
    return '服务器拒绝了请求（HTTP $code）';
  }

  @override
  String networkRequestFailed(Object detail) {
    return '网络请求失败：$detail';
  }

  @override
  String get invalidBackupFile => '无效备份文件';

  @override
  String backupTooManyFiles(Object count) {
    return '备份文件数量超过上限（最多 $count 个）';
  }

  @override
  String backupTooLarge(Object size) {
    return '备份解压后大小超过 $size MB 上限';
  }

  @override
  String get pruneCache => '修剪缓存';

  @override
  String get backupAndRestore => '备份与恢复';

  @override
  String get restore => '恢复';

  @override
  String get restoreSuccess => '恢复成功';

  @override
  String get restoreOnlyConfig => '仅恢复配置文件';

  @override
  String get restoreAllData => '恢复所有数据';

  @override
  String get addProfile => '添加配置';

  @override
  String get delayTest => '延迟测试';

  @override
  String get proxyGroupEmpty => '策略组为空';

  @override
  String get confirmExitWindow => '确定要退出当前窗口吗？';

  @override
  String get optional => '可选';

  @override
  String get maxFailedTimes => '最大失败次数';

  @override
  String get testInterval => '测试间隔';

  @override
  String get excludeFilter => '排除筛选';

  @override
  String get expectedStatus => '预期状态';

  @override
  String get strategy => '策略';

  @override
  String get tolerance => '容差';

  @override
  String get inputProxyGroupName => '输入策略组名称';

  @override
  String get helperCorruptTip => 'Helper 服务不可用，无法启用 TUN 模式，请重新安装 FlClash。';

  @override
  String get helperInsecureDirTip =>
      'Helper 的副本目录（Program Files 下的 FlClashHelperService）可被其他账号修改，无法注册 Helper 服务。请检查该目录的权限后重试。';

  @override
  String get tunAuthorizationFailed => '虚拟网卡授权失败，本次运行不使用虚拟网卡。';

  @override
  String get sudoPasswordTitle => '输入 sudo 密码';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows 拒绝运行 FlClashCore.exe（错误 $code）。智能应用控制、AppLocker 等应用控制策略会拦截未签名程序，请在该策略中放行 FlClash 或关闭策略后重试。';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Windows 智能应用控制拦截了未签名的 FlClashCore.exe。请打开 Windows 安全中心 → 应用和浏览器控制 → 智能应用控制设置，选择「关闭」后重新启动 FlClash。智能应用控制关闭后无法再开启，除非重装 Windows。';

  @override
  String get hideFromList => '从列表中隐藏';

  @override
  String get testWhenUsed => '使用时测试';

  @override
  String get disableUDP => '禁用UDP';

  @override
  String get confirmDeleteProxyGroup => '确定要删除当前策略组吗？';

  @override
  String get ruleEmpty => '规则为空';

  @override
  String get inputRuleContent => '输入规则内容';

  @override
  String get ruleSet => '规则集';

  @override
  String get selectRuleSet => '请选择规则集';

  @override
  String get splitStrategy => '分流策略';

  @override
  String get selectSplitStrategy => '请选择分流策略';

  @override
  String get noResolveHostname => '不解析主机名';

  @override
  String get matchSourceIp => '匹配来源IP';

  @override
  String get basicInfo => '基础信息';

  @override
  String get additionalParameters => '附加参数';

  @override
  String get proxyType => '代理类型';

  @override
  String get basicStrategy => '基础策略';

  @override
  String get editProxy => '编辑代理';

  @override
  String get addNodes => '添加节点';

  @override
  String get addProxyGroup => '添加策略组';

  @override
  String get editProxyGroup => '编辑策略组';

  @override
  String get iconUrl => '图标链接';

  @override
  String get iconRecords => '图标记录';

  @override
  String get custom => '自定义';

  @override
  String get ruleActionDomainDesc => '匹配完整域名';

  @override
  String get ruleActionDomainSuffixDesc => '匹配域名后缀';

  @override
  String get ruleActionDomainKeywordDesc => '匹配域名关键字';

  @override
  String get ruleActionDomainRegexDesc => '使用域名正则表达式匹配';

  @override
  String get ruleActionDomainWildcardDesc => '通配符匹配，仅支持*和?通配符';

  @override
  String get ruleActionGeositeDesc => '匹配 Geosite 内的域名';

  @override
  String get ruleActionIpCidrDesc => '匹配 IP 地址范围';

  @override
  String get ruleActionIpCidr6Desc => '匹配 IP 地址范围，IP-CIDR6 只是一个别名';

  @override
  String get ruleActionIpSuffixDesc => '匹配 IP 后缀范围';

  @override
  String get ruleActionIpAsnDesc => '匹配 IP 所属 ASN';

  @override
  String get ruleActionGeoipDesc => '匹配 IP 所属国家代码';

  @override
  String get ruleActionSrcGeoipDesc => '匹配来源 IP 所属国家代码';

  @override
  String get ruleActionSrcIpAsnDesc => '匹配来源 IP 所属 ASN';

  @override
  String get ruleActionSrcIpCidrDesc => '匹配来源 IP 地址范围';

  @override
  String get ruleActionSrcIpSuffixDesc => '匹配来源 IP 后缀范围';

  @override
  String get ruleActionDstPortDesc => '匹配请求目标端口范围';

  @override
  String get ruleActionSrcPortDesc => '匹配请求来源端口范围';

  @override
  String get ruleActionInPortDesc => '匹配入站端口';

  @override
  String get ruleActionInTypeDesc => '匹配入站类型';

  @override
  String get ruleActionInUserDesc => '匹配入站用户名，支持使用 / 分隔多个用户名';

  @override
  String get ruleActionInNameDesc => '匹配入站名称';

  @override
  String get ruleActionRematchNameDesc => '匹配重匹配名称，多个名称用/分隔';

  @override
  String get ruleActionProcessPathDesc => '使用完整进程路径匹配';

  @override
  String get ruleActionProcessPathRegexDesc => '使用进程路径正则表达式匹配';

  @override
  String get ruleActionProcessPathWildcardDesc => '使用进程路径通配符匹配，仅支持*和?通配符';

  @override
  String get ruleActionProcessNameDesc => '使用进程匹配，在Android平台可以匹配包名';

  @override
  String get ruleActionProcessNameRegexDesc => '使用进程名称正则表达式匹配，在Android平台可以匹配包名';

  @override
  String get ruleActionProcessNameWildcardDesc => '使用进程名称通配符匹配，仅支持*和?通配符';

  @override
  String get ruleActionUidDesc => '匹配 Linux USER ID';

  @override
  String get ruleActionNetworkDesc => '匹配TCP或者UDP';

  @override
  String get ruleActionDscpDesc => '匹配DSCP标记（仅限 tproxy udp 入站）';

  @override
  String get ruleActionRuleSetDesc => '引用规则集合，需配置rule-providers';

  @override
  String get ruleActionAndDesc => '逻辑规则 AND';

  @override
  String get ruleActionOrDesc => '逻辑规则 OR';

  @override
  String get ruleActionNotDesc => '逻辑规则 NOT';

  @override
  String get ruleActionSubRuleDesc => '匹配至子规则，需要注意括号的使用';

  @override
  String get ruleActionMatchDesc => '匹配所有请求，无需条件';

  @override
  String get contentNotEmpty => '内容不能为空';

  @override
  String get splitStrategyNotEmpty => '分流策略不能为空';

  @override
  String get timeout => '超时';

  @override
  String get delayFailed => '失败';

  @override
  String invalidSubRule(Object subRule) {
    return '$subRule 是一个无效的SUB_RULE';
  }

  @override
  String invalidPolicy(Object target) {
    return '$target 是一个无效的策略';
  }

  @override
  String invalidProxyProvider(Object providerName) {
    return '$providerName 是一个无效的代理集';
  }

  @override
  String invalidRuleSet(Object ruleSet) {
    return '$ruleSet 不是有效的规则集';
  }

  @override
  String get invalidNetworkContent => '仅支持 tcp 或 udp';

  @override
  String get invalidRangeContent => '请输入数字或范围，如 80 或 8000-9000，多个用 / 分隔';

  @override
  String get invalidDscpContent => 'DSCP 标记不能超过 63';

  @override
  String get invalidCidrContent => '请输入 CIDR 格式的 IP 段，如 192.168.0.0/16';

  @override
  String get invalidPortRangeContent => '请输入端口或范围，如 443 或 8000-9000';

  @override
  String get invalidHostContent => '请输入域名或 IP 地址';

  @override
  String get invalidListenContent => '请输入地址和端口，如 0.0.0.0:1053';

  @override
  String invalidProxy(Object proxyName) {
    return '$proxyName 是一个无效的代理';
  }

  @override
  String get locationPermissionRequired => '需要位置权限';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. 打开 系统设置 > 隐私与安全性\n2. 选择 定位服务\n3. 在右侧列表中找到并勾选 $appName\n\n完成设置后，返回应用即可正常使用。感谢您的配合。';
  }

  @override
  String get prerequisites => '前置条件';

  @override
  String get ignoreBatteryOptimization => '忽略电池优化';

  @override
  String get locationPermission => '位置权限';

  @override
  String get locationPermissionDesc =>
      '根据系统要求，获取Wi-Fi名称需要您授予位置权限。Android 上请选择“始终允许”，否则应用在后台时无法获取 Wi-Fi 名称。';

  @override
  String get excludeSsids => '排除SSIDs';

  @override
  String get excludeSsidsDesc => '连接到被排除 SSID 的 Wi-Fi 时，将会自动切换应用运行状态。';

  @override
  String get ssidsEmpty => 'SSIDs为空';

  @override
  String get onDemand => '按需运行';

  @override
  String get locationPermissionDeniedMessage =>
      '位置权限已被拒绝，无法获取当前 Wi-Fi 名称。请前往系统设置手动开启位置权限。';

  @override
  String get addSsid => '添加SSID';

  @override
  String get editSsid => '编辑SSID';

  @override
  String get authorized => '已授权';

  @override
  String get tapToAuthorize => '点击授权';

  @override
  String get suspended => '挂起中…';

  @override
  String get resourceUpdateInterval => '自动更新间隔';

  @override
  String get resourceUpdateIntervalTip => '自动更新间隔必须大于0';

  @override
  String get hours => '小时';

  @override
  String get minutes => '分钟';

  @override
  String get geoResources => 'Geo';

  @override
  String geoSkipped(Object name) {
    return '$name 已是最新版本';
  }

  @override
  String geoUpdated(Object name) {
    return '$name 已更新';
  }

  @override
  String secondsCount(num count) {
    return '$count 秒';
  }

  @override
  String proxiesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label 个代理',
    );
    return '$_temp0';
  }

  @override
  String rulesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label 条规则',
    );
    return '$_temp0';
  }

  @override
  String proxyGroupsCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label 个策略组',
    );
    return '$_temp0';
  }

  @override
  String get changelogBreaking => '重大变更';

  @override
  String get changelogFeatures => '新功能';

  @override
  String get changelogFixes => '问题修复';

  @override
  String get changelogPerformance => '性能优化';

  @override
  String get changelogReverts => '已回滚';

  @override
  String get close => '关闭';

  @override
  String get back => '返回';

  @override
  String get minimize => '最小化';

  @override
  String get maximize => '最大化';

  @override
  String get unmaximize => '向下还原';

  @override
  String get pinWindow => '窗口置顶';

  @override
  String get unpinWindow => '取消置顶';

  @override
  String get exitFullScreen => '退出全屏';

  @override
  String get torch => '手电筒';

  @override
  String get pickFromAlbum => '从相册选择';

  @override
  String get scrollToSelected => '滚动到已选';

  @override
  String viewAllInApp(Object count) {
    return '在应用中查看全部（共 $count 个）';
  }

  @override
  String get showMore => '展开';

  @override
  String get showLess => '收起';

  @override
  String get previousMatch => '上一个匹配';

  @override
  String get nextMatch => '下一个匹配';

  @override
  String get clearSearch => '清除搜索';

  @override
  String get noSearchResults => '没有匹配的结果';

  @override
  String get noActiveConnections => '暂无活动连接';

  @override
  String get noFailedConnections => '暂无失败的连接';

  @override
  String get noFailedDnsQueries => '暂无失败的DNS查询';

  @override
  String get noCachedDnsQueries => '暂无命中缓存的DNS查询';

  @override
  String get noFailedHttpRequests => '暂无失败的 HTTP 请求';

  @override
  String get noRewrittenHttpRequests => '暂无改写过的 HTTP 请求';

  @override
  String get showPassword => '显示密码';

  @override
  String get hidePassword => '隐藏密码';

  @override
  String get authorize => '授权';

  @override
  String get installedAppsPermissionRequired => '需要读取应用列表权限';

  @override
  String get installedAppsPermissionDesc =>
      '当前系统在授权前不会提供已安装的应用列表，授权后即可配置分应用代理。';

  @override
  String get installedAppsPermissionDeniedMessage =>
      '读取应用列表权限已被拒绝，无法获取已安装的应用。请前往系统设置手动开启。';

  @override
  String get outboundIp => '出站 IP';

  @override
  String get ipAddress => 'IP 地址';

  @override
  String get ipQualityGood => '优';

  @override
  String get ipQualityNormal => '普通';

  @override
  String get ipQualityRisky => '风险';

  @override
  String get ipType => '类型';

  @override
  String get ipTypeResidential => '住宅';

  @override
  String get ipTypeMobile => '移动网络';

  @override
  String get ipTypeBusiness => '商业';

  @override
  String get ipTypeHosting => '机房';

  @override
  String get ipFlagProxy => '代理';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => '滥用记录';

  @override
  String get ipOrganization => '组织';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySources => '来源';

  @override
  String get ipQualityFailed => '类型查询失败';

  @override
  String get ipQualityRetry => '重新查询';

  @override
  String get ipSourceNoType => '无法判定类型';

  @override
  String get ipSourceRateLimited => '限流';

  @override
  String get ipSourceIpMismatch => '出站 IP 不一致';

  @override
  String get ipScore => '纯净度';

  @override
  String get ipScoreBreakdown => '评分明细';

  @override
  String get ipScoreClear => '无记录';

  @override
  String ipScoreHits(Object hits, Object total) {
    return '$hits/$total 个来源命中';
  }

  @override
  String get ipScoreUnavailable => '暂无评分';

  @override
  String get ipScoreNoDeductions => '无扣分';

  @override
  String get hideIp => '隐藏 IP';

  @override
  String get editorUnavailable => '编辑器不可用';

  @override
  String get replace => '替换';

  @override
  String get replaceAll => '全部替换';

  @override
  String get cameraPermissionRequired => '需要相机权限';

  @override
  String get cameraPermissionDesc => '请在系统设置中允许访问相机以扫描二维码，或从相册选择二维码图片。';

  @override
  String get cameraUnavailable => '相机不可用';

  @override
  String get retry => '重试';

  @override
  String get invalidProfileQrcode => '该二维码不包含配置文件链接';

  @override
  String get dnsQueries => 'DNS查询';

  @override
  String get recordType => '记录类型';

  @override
  String get answers => '应答';

  @override
  String get responseCode => '响应码';

  @override
  String get error => '错误';

  @override
  String get initiator => '发起方';

  @override
  String get cache => '缓存';

  @override
  String get yes => '是';

  @override
  String get no => '否';

  @override
  String get nonTextProviderFile => '该外部资源不是文本文件';

  @override
  String get addCustomProxy => '添加代理';

  @override
  String get definitionNotMap => '配置必须是包含 name 和 type 的 YAML 映射';

  @override
  String get ruleTextInvalid => '规则必须以受支持的类型开头，例如 DOMAIN,example.com,DIRECT';

  @override
  String get ruleListInvalid =>
      '规则必须是 YAML 列表，每项一条规则，例如 - DOMAIN,example.com,DIRECT';

  @override
  String get shareLinksInvalid => '无法从链接中读取代理';

  @override
  String shareLinkUnreadable(Object link) {
    return '无法从 $link 中读取代理';
  }

  @override
  String proxiesProfileLabel(Object name, Object count) {
    return '$name 等 $count 个代理';
  }

  @override
  String get singleShareLinkOnly => '这里只能填写一条链接，多条请在列表的快速编辑中填写';

  @override
  String get username => '用户名';

  @override
  String get emptyFallback => '空组兜底';

  @override
  String get defaultSelected => '默认选中';

  @override
  String get hashByInUser => '按入站用户哈希';

  @override
  String get appProxiesEmpty => '暂无本地代理';

  @override
  String get nodes => '节点';

  @override
  String get localProxies => '本地代理';

  @override
  String get customIssueEmptyName => '名称为空';

  @override
  String customIssueReservedName(Object name) {
    return '$name 是内置策略名，不能在此使用';
  }

  @override
  String customIssueDuplicateName(Object name) {
    return '名称 $name 已被其他代理或策略组使用';
  }

  @override
  String customIssueCoreRejected(Object message) {
    return '内核无法解析该代理：$message';
  }

  @override
  String customIssueMissingProxies(Object names) {
    return '以下代理或策略不存在：$names';
  }

  @override
  String customIssueMissingProviders(Object names) {
    return '以下代理集不存在：$names';
  }

  @override
  String get customIssueNoProxySource => '未选择任何代理或代理集，内核会拒绝该策略组';

  @override
  String customIssueGroupLoop(Object path) {
    return '策略组之间存在循环引用：$path';
  }

  @override
  String customIssueInvalidEmptyFallback(Object name) {
    return '空组兜底只能是代理，$name 不存在或是策略组';
  }

  @override
  String customIssueInvalidFilter(Object name, Object message) {
    return '$name不是有效的正则：$message';
  }

  @override
  String customIssueMissingDialer(Object name) {
    return '拨号代理 $name 不存在';
  }

  @override
  String customIssueDialerLoop(Object proxy, Object target) {
    return '$proxy 经 $target 拨号，而 $target 又会回到 $proxy，形成环路';
  }

  @override
  String dialerProxyLoopStopped(Object name) {
    return '经 $name 拨号会绕回使用它的代理，连接已中止';
  }

  @override
  String scriptNotification(Object script, Object text) {
    return '脚本 $script\n$text';
  }

  @override
  String customIssuesSummary(Object count) {
    return '$count 项存在问题，应用配置可能失败';
  }

  @override
  String providerInUse(Object label, Object profiles) {
    return '$label 仍被 $profiles 使用，删除后这些配置会异常。确定删除吗？';
  }

  @override
  String proxyGroupInUse(Object label) {
    return '$label 仍被当前配置的规则、策略组、拨号代理、DNS 或 NTP 引用，删除后这些引用会失效。确定删除吗？';
  }

  @override
  String proxiesRemovedTip(Object removed) {
    return '以下代理将被删除：$removed。改了名字的行按新代理处理，自定义配置中对被删除代理的引用会标为缺失。确定应用吗？';
  }

  @override
  String proxiesReplacedTip(Object removed, Object added) {
    return '以下代理将被删除：$removed。以下代理将新增：$added。改了名字的行按新代理处理，自定义配置中对被删除代理的引用会标为缺失。确定应用吗？';
  }

  @override
  String get fontSize => '大小';

  @override
  String get large => '大';

  @override
  String get extraLarge => '超大';

  @override
  String get switchProfile => '切换配置';

  @override
  String get lastUpdated => '上次更新';

  @override
  String get filters => '筛选';

  @override
  String get label => '标签';

  @override
  String get regex => '正则';

  @override
  String get matchCase => '区分大小写';

  @override
  String get iconSets => '图标集';

  @override
  String get invalidIconSet => '不是有效的图标集';

  @override
  String get recommendedIcons => '推荐';

  @override
  String get localImage => '本地图片';

  @override
  String get iconSetsEmptyTip => '暂无图标集，可在「自定义配置资源 → 图标集」中添加';

  @override
  String get outbound => '出站';

  @override
  String get strictRoute => '严格路由';

  @override
  String get congestionController => 'TCP 拥塞控制';

  @override
  String get routeExcludeAddress => '排除路由地址';

  @override
  String get keepAliveIdle => 'TCP 保持活动空闲时间';

  @override
  String get disableKeepAlive => '禁用 TCP 保持活动';

  @override
  String get routingMark => '路由标记';

  @override
  String get strictRouteDesc => '关闭 IPv6 时，严格路由会阻断本机的 IPv6 连接。';

  @override
  String get initFailed => '启动失败';

  @override
  String get initFailedTip =>
      'FlClash 启动时出错，无法继续运行。可以复制错误详情用于反馈；如果问题反复出现，清除数据后通常可以重新启动。';

  @override
  String get errorDetails => '错误详情';

  @override
  String get stackTrace => '堆栈信息';

  @override
  String get clearDataAndExitTip => '将删除所有配置、设置和本地数据，随后关闭应用。重新打开即可从头开始。';

  @override
  String clearDataFailed(Object detail) {
    return '清除数据失败：$detail';
  }

  @override
  String get bypassPrivateRoute => '绕过私有路由地址';

  @override
  String get disableIcmpForwarding => '禁用ICMP转发';

  @override
  String get disableIcmpForwardingDesc => '禁用 ICMP 转发后，ping 不再显示真实延迟。';

  @override
  String get excludeInterface => '排除网卡';

  @override
  String get includeInterface => '包含网卡';

  @override
  String get includeInterfaceDesc => '设置后排除网卡不再生效。';

  @override
  String get includeUid => '包含用户 ID';

  @override
  String get excludeUid => '排除用户 ID';

  @override
  String get excludeSrcPort => '排除源端口';

  @override
  String get excludeDstPort => '排除目标端口';

  @override
  String get udpTimeout => 'UDP 超时';

  @override
  String get udpTimeoutDesc => 'UDP 超时以秒为单位。';

  @override
  String get dnsHijackDesc => '未添加时劫持所有发往 53 端口的 DNS 请求（any:53）。';

  @override
  String get tunOverrideDesc => '添加的项覆写所有配置的设置，自定义配置自己的项优先。';

  @override
  String get generalOverrideDesc => '添加的项覆写所有配置的对应设置。';

  @override
  String get profileTunSettingsDesc => '仅作用于当前配置，优先于网络设置中的覆写项。';

  @override
  String settingsCount(num count) {
    return '$count 项设置';
  }

  @override
  String sectionsInEffect(Object count) {
    return '$count 项生效';
  }

  @override
  String itemsCount(num count) {
    return '$count 项';
  }

  @override
  String get additionalPrefix => '名称前缀';

  @override
  String get additionalSuffix => '名称后缀';

  @override
  String get skipCertVerify => '跳过证书验证';

  @override
  String get ipVersion => 'IP 版本';

  @override
  String get addFilters => '添加筛选';

  @override
  String failedItem(Object label, Object message) {
    return '$label：$message';
  }

  @override
  String failedCount(Object count) {
    return '$count 项失败，点击查看';
  }

  @override
  String get importConfigInvalid => '此文件不是可导入的配置';

  @override
  String get importConfigReplaceTip => '导入会替换此配置现有的策略组、规则和设置';

  @override
  String get networkName => '网络名称';

  @override
  String get networkSecret => '网络密码';

  @override
  String get peers => '初始节点';

  @override
  String get virtualIpv4 => '虚拟 IPv4';

  @override
  String get hostname => '主机名';

  @override
  String get exitNodes => '出口节点';

  @override
  String get cipher => '加密方式';

  @override
  String get protocol => '协议';

  @override
  String get protocolParam => '协议参数';

  @override
  String get obfs => '混淆';

  @override
  String get obfsParam => '混淆参数';

  @override
  String get obfsPassword => '混淆密码';

  @override
  String get obfsMode => '混淆模式';

  @override
  String get obfsHost => '混淆主机';

  @override
  String get plugin => '插件';

  @override
  String get pluginMode => '插件模式';

  @override
  String get pluginHost => '插件主机';

  @override
  String get pluginPath => '插件路径';

  @override
  String get pluginUsername => '插件用户名';

  @override
  String get pluginPassword => '插件密码';

  @override
  String get pluginCipher => '插件加密方式';

  @override
  String get privateKey => '私钥';

  @override
  String get publicKey => '公钥';

  @override
  String get privateKeyPassphrase => '私钥密码';

  @override
  String get preSharedKey => '预共享密钥';

  @override
  String get secretKey => '密钥';

  @override
  String get transport => '传输协议';

  @override
  String get uploadBandwidth => '上行带宽';

  @override
  String get downloadBandwidth => '下行带宽';

  @override
  String get protocolVersion => '协议版本';

  @override
  String get portHopping => '端口跳跃';

  @override
  String get hopInterval => '跳跃间隔';

  @override
  String get congestionControl => '拥塞控制';

  @override
  String get udpRelayMode => 'UDP 中继模式';

  @override
  String get allowedIps => '允许的 IP';

  @override
  String get remoteDnsResolve => '远程 DNS 解析';

  @override
  String get clientFingerprint => '客户端指纹';

  @override
  String get requestHeaders => '请求头';

  @override
  String transportHeaders(Object transport) {
    return '$transport 请求头';
  }

  @override
  String get required => '必填';

  @override
  String get ageSecretKey => 'age 私钥';

  @override
  String get ageEncryptedProfile => '配置已加密';

  @override
  String get ageSecretKeyRequiredTip => '该配置已用 age 加密，需要 age 私钥才能解密';

  @override
  String get currentOutboundDesc => '含启动键，不可移除';

  @override
  String get running => '运行中';

  @override
  String get root => 'Root';

  @override
  String get notRunning => '未运行';

  @override
  String trafficPeak(Object value) {
    return '峰值 $value';
  }

  @override
  String trafficTotal(Object value) {
    return '累计 $value';
  }

  @override
  String get ipTypeUnknown => '类型未知';

  @override
  String get tapIconToRetry => '点击图标重试';

  @override
  String get networkTakeover => '网络接管';

  @override
  String portValue(Object port) {
    return '端口 $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    return '$count 项异常';
  }

  @override
  String get serviceAllAvailable => '全部可用';

  @override
  String get serviceShownOnDashboard => '显示在仪表盘';

  @override
  String groupTimeoutCount(Object count) {
    return '$count 超时';
  }

  @override
  String get groupCountUnit => '个';

  @override
  String groupCount(num count) {
    return '$count 个';
  }

  @override
  String get proxyGroupsAfterStart => '启动后在这里显示策略组';

  @override
  String get usedShort => '已用';

  @override
  String profileUpdatedAt(Object time) {
    return '更新于 $time';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    return '$date 到期，剩余 $days 天';
  }

  @override
  String profileDaysLeft(num days) {
    return '剩余 $days 天';
  }

  @override
  String get target => '目标';

  @override
  String get outboundExit => '出口';

  @override
  String get duration => '时长';

  @override
  String get traffic => '流量';

  @override
  String get initiatorShort => '发起';

  @override
  String get result => '结果';

  @override
  String get elapsed => '耗时';

  @override
  String get connectionStats => '连接统计';

  @override
  String get connectionStatsDesc => '实时连接、最近请求、DNS查询';

  @override
  String get memoryInfoDesc => '应用与内核占用的内存';

  @override
  String get done => '完成';

  @override
  String get dashboardAddableSection => '可添加';

  @override
  String get statusCardSettings => '状态卡设置';

  @override
  String get statusExitAddress => '出口 IP 检测';

  @override
  String get statusExitAddressDesc => '关闭后显示运行时长、配置和出站模式';

  @override
  String get statusStyleClassic => '经典';

  @override
  String get statusStyleBloom => '盛开';

  @override
  String dashboardReplaceCard(Object name) {
    return '替换「$name」';
  }

  @override
  String customImportDroppedSubRules(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '自定义配置不支持子规则，已丢弃 $label 条 SUB-RULE 规则',
    );
    return '$_temp0';
  }

  @override
  String get autoInclude => '自动包含';

  @override
  String get allReferencedProxies => '全部被引用的代理';

  @override
  String get allReferencedProxyProviders => '全部被引用的代理集';

  @override
  String get clearDnsCache => '清除DNS缓存';

  @override
  String get dnsCacheCleared => 'DNS缓存已清除';

  @override
  String get clearDnsCacheFailed => '清除DNS缓存失败';

  @override
  String get select => '选中';

  @override
  String get preferred => '首选';

  @override
  String get addToLocalProxies => '添加到本地代理';

  @override
  String addedToLocalProxies(Object name) {
    return '已将 $name 添加到本地代理';
  }

  @override
  String alreadyInLocalProxies(Object name) {
    return '本地代理中已有 $name';
  }

  @override
  String get mitm => 'MITM';

  @override
  String get httpsDecryption => 'HTTPS 解密';

  @override
  String get httpCapture => '抓包';

  @override
  String get httpCaptureNoHosts => '在“主机名”中添加主机后才会记录。';

  @override
  String get httpCaptureLimit => '最多记录条数';

  @override
  String get httpCaptureMemoryOnly => '仅保存在内存中';

  @override
  String get httpRequests => 'HTTP 请求';

  @override
  String httpRequestCount(int count) {
    return '$count 个 HTTP 请求';
  }

  @override
  String latestHttpRequest(String request) {
    return '最近一次 $request';
  }

  @override
  String get httpRequestsMissing => '抓包开启前发出或已被清除的请求不在列表中。';

  @override
  String get noHttpRequests => '还没有请求';

  @override
  String get noHttpRequestsHint => '这条连接已经解密，上面的 HTTP 请求会出现在这里';

  @override
  String get httpRequestCleared => '这条请求的记录已清除';

  @override
  String get httpCaptureOff => '抓包未开启';

  @override
  String get inProgress => '进行中';

  @override
  String get method => '方法';

  @override
  String get originalUrl => '原 URL';

  @override
  String get httpTiming => '耗时';

  @override
  String get httpWaiting => '等待响应';

  @override
  String get httpReceiving => '接收';

  @override
  String get requestBody => '请求体';

  @override
  String get response => '响应';

  @override
  String get responseBody => '响应体';

  @override
  String get responseHeaders => '响应头';

  @override
  String get matchedRules => '命中的规则';

  @override
  String get overview => '概览';

  @override
  String get viewAll => '查看全部';

  @override
  String get copyAsBase64 => '复制为 Base64';

  @override
  String get copyAsCurl => '复制为 cURL';

  @override
  String get closeConnection => '关闭连接';

  @override
  String get copyHost => '复制主机';

  @override
  String get copyDestination => '复制目标地址';

  @override
  String get copyRequest => '复制请求';

  @override
  String get copyResponse => '复制响应';

  @override
  String get copyResponseBody => '复制响应体';

  @override
  String get httpBodyProtobufGuess => '按 Protobuf 解析，没有 .proto：只有字段编号，类型是推测的。';

  @override
  String get exportHar => '导出 HAR';

  @override
  String get mitmAddRejectRule => '添加拒绝规则';

  @override
  String get mitmAddMapLocalRule => '添加本地映射规则';

  @override
  String get httpExportPrivateTitle => '包含隐私信息';

  @override
  String get httpExportPrivate => '请求里可能有 Cookie、令牌、密码和表单内容，分享前请确认内容和对象。';

  @override
  String get mitmRuleCopiedForStash => '这个模块是 Stash 覆写，规则已复制，请手动添加。';

  @override
  String get binaryData => '二进制数据';

  @override
  String get httpBodyNotKept => '内存紧张时未记录这段内容。';

  @override
  String get httpBodyTruncated => '只记录了这段内容的开头部分。';

  @override
  String httpBodyUndecoded(Object encoding) {
    return '无法解码 $encoding，显示的是传输时的原始数据。';
  }

  @override
  String get mitmEnableTip =>
      '开启后，FlClash 能读取发往被解密主机的全部内容，包括 Cookie 和密码。请只为需要改写的主机开启。';

  @override
  String get generateCertificate => '生成证书';

  @override
  String get regenerateCertificate => '重新生成证书';

  @override
  String get regenerateCertificateTip =>
      '新证书会替换当前证书，FlClash 会尽量把当前证书从本机信任的根证书中移除。信任当前证书的其他设备都需要安装新证书。';

  @override
  String get exportCertificate => '导出证书';

  @override
  String get installCertificate => '安装到系统';

  @override
  String get installCertificateSuccess => '证书已安装';

  @override
  String validUntil(Object date) {
    return '有效期至 $date';
  }

  @override
  String get mitmCertificateExportTip => '导出后在要解密的设备上信任此证书。';

  @override
  String get mitmTrustReady => '已信任';

  @override
  String get mitmTrustUntrusted => '未完全信任';

  @override
  String get mitmTrustNotInstalled => '未安装';

  @override
  String get mitmTrustChecking => '正在检查…';

  @override
  String get mitmCertificateAndroidReadyTip => '只有信任用户证书的应用（多为浏览器）会被解密。';

  @override
  String get mitmAndroidRootDesc => '未 root 时只解密信任用户证书的应用。';

  @override
  String get mitmCertificateLinuxTip => 'Flatpak 版浏览器需要手动导入导出的证书。';

  @override
  String mitmCertutilMissing(Object command) {
    return 'Chrome 和 Firefox 使用自己的证书库，需要 certutil：$command';
  }

  @override
  String mitmMissingStores(Object stores) {
    return '尚未加入：$stores';
  }

  @override
  String get httpRequestsReadFailed => '无法读取请求';

  @override
  String get requestBodyReadFailed => '无法读取请求体';

  @override
  String get responseBodyReadFailed => '无法读取响应体';

  @override
  String mitmGrpcOverLimit(Object size) {
    return '解压后超过 $size MB，显示压缩数据';
  }

  @override
  String mitmUntrustedStores(Object stores) {
    return '已安装但未信任：$stores';
  }

  @override
  String get mitmSystemStoreFailed => '无法把证书加入系统信任的根证书';

  @override
  String get mitmRootUntilReboot =>
      '未找到可保留证书的 Magisk、KernelSU 或 APatch，重启手机后需要重新安装。';

  @override
  String get mitmRootPendingReboot => '证书将在重启手机后生效。';

  @override
  String get mitmInstallSystemCaTip =>
      '检测到 root，证书将以 Magisk、KernelSU 或 APatch 模块“FlClash MITM CA”加入系统信任的根证书。之后本机所有应用都会信任它，持有其私钥的人可以解密本机的 HTTPS 流量。如需撤销，可重新生成证书，或在 root 管理器中移除该模块并重启。若拒绝 root 授权，将改为安装用户证书。';

  @override
  String get mitmInstallUserCaTip =>
      '未检测到 root，证书只能安装为用户证书。只有信任用户证书的应用（多为浏览器）会被解密，其他应用访问列出的主机会失败，请不要列出它们的主机。Android 11 起需在系统设置中手动完成安装。';

  @override
  String mitmCertificateSavedTip(Object fileName) {
    return '已将 $fileName 保存到“下载”。请在系统设置的“安全 › 加密与凭据 › 安装证书 › CA 证书”中安装。';
  }

  @override
  String get openSettings => '打开设置';

  @override
  String mitmRemoveOldCertificateTip(Object name) {
    return '请在系统设置的“安全 › 加密与凭据 › 信任的凭据 › 用户”中移除旧证书 $name，再安装新证书。';
  }

  @override
  String mitmOldCertificateLeftTip(Object name) {
    return '无法移除旧证书 $name，请自行从信任的根证书中移除。';
  }

  @override
  String mitmOldSystemCertificateLeftTip(Object name) {
    return '旧证书 $name 仍在系统信任的证书中。请在 root 管理器中允许 FlClash 使用 root 后重新生成，或在其中移除“FlClash MITM CA”模块并重启。';
  }

  @override
  String get removeCertificate => '移除证书';

  @override
  String get removeCertificateSuccess => '已移除证书';

  @override
  String get mitmSystemStoreRemoveFailed => '无法把证书从系统信任的根证书中移除';

  @override
  String get mitmRemoveInSettings => '在系统设置中移除';

  @override
  String mitmRemoveUserCertificateTip(Object name) {
    return 'Android 不允许应用移除用户证书。请在“安全 › 加密与凭据 › 信任的凭据 › 用户”中移除 $name。';
  }

  @override
  String get mitmCannotRemove => '无法移除';

  @override
  String get mitmRemoveSystemCertificateTip =>
      '证书由 root 模块“FlClash MITM CA”加入系统。请在 root 管理器中允许 FlClash 使用 root 后再试，或在其中移除该模块并重启手机。';

  @override
  String get mitmDecryptHost => '解密此主机';

  @override
  String mitmDecryptHostTip(Object host) {
    return '要把 $host 加入主机名列表吗？之后 FlClash 能读取发往它的内容，包括 Cookie 和密码。';
  }

  @override
  String get mitmClientRefusedCertificate => '客户端拒绝了证书。请安装证书；如果应用固定了证书，请排除此主机。';

  @override
  String get mitmExcludeHost => '排除解密';

  @override
  String mitmExcludeHostTip(Object host) {
    return '要把 -$host 加到主机名列表顶部吗？之后不再解密该主机。';
  }

  @override
  String get urlRewrite => 'URL 重写';

  @override
  String get headerRewrite => 'Header 重写';

  @override
  String get bodyRewrite => 'Body 重写';

  @override
  String get mapLocal => '本地映射';

  @override
  String get requestBodyMock => '请求体替换';

  @override
  String get clientSourceAddress => '客户端地址';

  @override
  String get skipVerifyHostname => '不校验证书的主机';

  @override
  String get mitmModules => '模块';

  @override
  String get mitmModule => '模块';

  @override
  String get mitmModuleInvalid =>
      '这不是 Surge 模块、Loon 插件、Quantumult X 片段或 Stash 覆写';

  @override
  String get arguments => '参数';

  @override
  String get mitmRoutingRules => '分流规则';

  @override
  String get mitmIgnoredLines => '忽略的行';

  @override
  String get mitmModuleRulesDesc => '先于配置自身的规则匹配。';

  @override
  String get mitmRequestRulesDesc =>
      'URL-REGEX 和 USER-AGENT 规则改作 URL 重写，HTTPS 只对主机名中的主机生效。';

  @override
  String mitmActionModule(Object module) {
    return '来自 $module';
  }

  @override
  String mitmModuleSystemTip(Object system) {
    return '为 $system 编写，部分行可能不适用于本设备。';
  }

  @override
  String mitmModuleRequirementTip(Object requirement) {
    return '模块要求 $requirement，本设备不满足，可能无法按预期工作。';
  }

  @override
  String mitmExitModules(Object modules) {
    return '来自模块：$modules';
  }

  @override
  String get mitmModuleRiskTitle => '启用此模块？';

  @override
  String get mitmNetworkRisk => '启用时会覆盖下列网络设置。';

  @override
  String mitmSkipVerifyRisk(Object hosts) {
    return '开启后，将不再校验下列主机的服务器证书，冒充这些服务器的连接不会被发现：$hosts';
  }

  @override
  String mitmClientSourceRisk(Object addresses) {
    return '它只为这些客户端解密：$addresses。开启 TUN 时，本机应用经 TUN 地址连入 FlClash，可能因此不再解密。';
  }

  @override
  String get mitmClientSourceTunTip => '开启 TUN 时，需包含 TUN 地址才能解密本机应用。';

  @override
  String get mitmNetworkChanges => '网络设置';

  @override
  String mitmChangeReplace(Object values) {
    return '替换为 $values';
  }

  @override
  String mitmChangeInsert(Object values) {
    return '在前面添加 $values';
  }

  @override
  String mitmChangeAppend(Object values) {
    return '添加 $values';
  }

  @override
  String get mitmChangeOverridesYours => '会盖过你的设置';

  @override
  String mitmChangeReplacedBy(Object module) {
    return '已被模块 $module 覆盖';
  }

  @override
  String mitmSkipSection(Object section) {
    return '不支持 [$section] 段';
  }

  @override
  String get mitmSkipSetting => '不支持此设置';

  @override
  String get mitmSkipScriptType => '不支持此类脚本';

  @override
  String get mitmSkipRule => '不支持此规则类型';

  @override
  String get mitmSkipFinalRule => '模块的规则排在最前面，兜底规则会盖住后面的所有规则';

  @override
  String get mitmSkipDeviceRule => '这类规则依赖 FlClash 读不到的设备或网络信息';

  @override
  String get mitmSkipRequirement => '这一行的使用条件在本设备上不满足';

  @override
  String get mitmSkipManagedCa => 'CA 证书由 FlClash 管理，模块不能更改';

  @override
  String get mitmSkipProxies => '模块不能修改节点和策略组';

  @override
  String get mitmSkipAppOnly => '这是原 App 独有的功能，FlClash 没有对应项';

  @override
  String get mitmSkipReflect => 'FlClash 不能把数据包原路弹回';

  @override
  String get mitmSkipSkipVerifyAll => '不会对全部主机关闭证书校验';

  @override
  String get mitmSkipRelativeData => '此行引用的文件不是附件，请改用 URL 或添加为附件';

  @override
  String get mitmSkipUnreadable => '无法识别此行';

  @override
  String get mitmSkipNoSection => '此行不在任何段内';

  @override
  String get mitmSkipRequirementUnreadable => '无法识别此行的生效条件';

  @override
  String get mitmSkipPolicy => '此规则的策略没有指向任何目标';

  @override
  String get mitmSkipNestedRuleSet => '规则集里不能再引用规则集';

  @override
  String get mitmSkipCondition => '无法判断此条件';

  @override
  String get mitmSkipRuntimeValue => '此行需要只有当前请求才有的值';

  @override
  String get mitmResources => '远程文件';

  @override
  String get mitmResourceOk => '已下载';

  @override
  String get mitmResourceFetching => '正在下载';

  @override
  String get mitmResourceMissing => '尚未下载';

  @override
  String get mitmFetchDns => '下载失败：无法解析主机名';

  @override
  String get mitmFetchTls => '下载失败：无法建立安全连接';

  @override
  String get mitmFetchTimeout => '下载失败：服务器响应超时';

  @override
  String get mitmFetchConnection => '下载失败：连接中断';

  @override
  String get mitmFetchOther => '下载失败';

  @override
  String get mitmResourcesFetch => '重新下载';

  @override
  String mitmFetchHttp(int status) {
    return '下载失败：服务器返回 $status';
  }

  @override
  String get mitmAddLocalFile => '添加本地文件';

  @override
  String get mitmNewModule => '新建模块';

  @override
  String get mitmAttachments => '附件';

  @override
  String get mitmAttachmentsDesc => '行内按文件名引用附件，如 script-path=a.js。';

  @override
  String mitmFileTooLarge(Object size) {
    return '文件大于 $size MB';
  }

  @override
  String get mitmSkipDisabled => '已被参数关闭';

  @override
  String get mitmSkipEvent => '不支持此事件';

  @override
  String get mitmRunScript => '立即运行';

  @override
  String get mitmScriptCron => '定时';

  @override
  String get mitmScriptEvent => '事件';

  @override
  String get mitmScriptGeneric => '通用';

  @override
  String get mitmScriptDns => 'DNS';

  @override
  String get mitmExcluded => '排除';

  @override
  String get mitmScriptNoOutput => '脚本已运行完毕，没有输出';

  @override
  String get mitmScriptRiskTitle => '运行此模块的脚本？';

  @override
  String get mitmModulesTurnedOff => '模块已关闭';

  @override
  String mitmModuleTurnedOffDesc(Object name) {
    return '$name 的更新带来了你未同意过的脚本或网络改动';
  }

  @override
  String mitmModulesTurnedOffDesc(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个模块的更新带来了你未同意过的脚本或网络改动',
    );
    return '$_temp0';
  }

  @override
  String get mitmScriptRisk =>
      '它的脚本能读取并修改所匹配主机的流量，包括 Cookie 和令牌，还能自行发送请求。只在信任其来源时开启。开启后，它之后的更新会直接生效。';

  @override
  String get mitmModuleUnreadableRisk => '无法读取模块文件，不清楚它会改动什么。只在信任其来源时开启。';

  @override
  String get mitmModuleHostsUnread => '无法读取此模块的主机名';

  @override
  String get skipServerCertVerify => '跳过服务器证书验证';

  @override
  String get blockQuic => '阻止 QUIC';

  @override
  String get http2 => 'HTTP/2';

  @override
  String get decryptUntrusted => '本机未信任时也解密';

  @override
  String invalidOfCount(Object invalid, Object total) {
    return '$total 条中 $invalid 条无效';
  }

  @override
  String get downloadingUpdate => '正在下载更新';

  @override
  String get updateFailed => '更新失败';

  @override
  String get updateDownloadTest => '更新下载测试';

  @override
  String get liveStatusTest => '实时状态卡片测试';

  @override
  String get updateDownloadStarted => '已开始下载更新，可在首页查看进度';

  @override
  String get updateReady => '更新已就绪';

  @override
  String get updateReadyTip => '更新已下载，点击安装';

  @override
  String get stopUpdateDownloadTip => '要停止下载更新吗？';

  @override
  String get forceRestartCoreAsk => '强制重启核心？';

  @override
  String get forceRestartCoreAskDesc => '进行中的连接会断开';

  @override
  String get stopUpdateDownloadDesc => '已下载的部分会被删除';

  @override
  String get stopDownload => '停止';

  @override
  String get updateInstallFailed => '无法安装更新，可以前往发布页手动下载。';

  @override
  String get updateNotVerified => '下载的更新未通过校验。';

  @override
  String get updateRestartTip => 'FlClash 将关闭以安装更新，完成后自动重新打开。';

  @override
  String get updateDownloadFailed => '无法下载更新。';

  @override
  String get updateFileMissing => '未找到更新文件，请在发布页手动下载。';

  @override
  String get defaultNameserverDesc => '用于解析其他 DNS 服务器的域名，只能填写 IP 地址。';

  @override
  String get nameserverDesc =>
      '默认使用的 DNS 服务器，如 223.5.5.5、tls://1.1.1.1、https://dns.google/dns-query。';

  @override
  String get fallbackDesc => 'Nameserver 的结果被 Fallback 过滤判定为污染时，改用这些服务器的结果。';

  @override
  String get proxyServerNameserverDesc => '仅用于解析代理服务器的域名。';

  @override
  String get proxyServerNameserverPolicyDesc =>
      '匹配的代理服务器域名改用此处指定的 DNS 服务器，优先于 Proxy Server Nameserver。';

  @override
  String get directNameserverDesc => '用于解析直连连接的域名。';

  @override
  String get nameserverPolicyDesc =>
      '匹配的域名改用此处指定的 DNS 服务器，优先于 Nameserver 和 Fallback。';

  @override
  String get fakeipFilterDesc =>
      '这些域名不使用 Fake-IP，返回真实 IP；过滤模式为 whitelist 时则只有它们使用 Fake-IP。';

  @override
  String get fallbackFilterGeositeDesc => '属于这些 GeoSite 分类的域名直接使用 Fallback 解析。';

  @override
  String get fallbackFilterIpcidrDesc =>
      'Nameserver 返回这些网段内的 IP 时，改用 Fallback 的结果。';

  @override
  String get fallbackFilterDomainDesc => '这些域名直接使用 Fallback 解析。';

  @override
  String get liveStatus => '实时状态';

  @override
  String get coreStopped => '核心已停止';

  @override
  String get coreStoppedDesc => '应用与核心的连接已断开';

  @override
  String coreStoppedWithReason(Object reason) {
    return '应用与核心的连接已断开：$reason';
  }

  @override
  String get coreUnavailableTip => '核心未运行，请在核心启动后重试';

  @override
  String mixedPortReset(Object value, Object port) {
    return '混合端口不能是 $value，已恢复为 $port';
  }

  @override
  String get restartCore => '重启核心';

  @override
  String get installUpdate => '安装更新';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '第 $index 项，共 $count 项';
  }

  @override
  String get coreStarting => '正在启动核心';

  @override
  String get coreStartingDesc => '正在连接核心';

  @override
  String get coreRunning => '核心运行中';

  @override
  String get coreRunningDesc => '应用已连接到核心';

  @override
  String get forceRestartCore => '强制重启';

  @override
  String get configWarnings => '配置警告';

  @override
  String configWarningsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '加载配置时有 $count 条警告',
    );
    return '$_temp0';
  }

  @override
  String get httpPort => 'HTTP端口';

  @override
  String get dnsServer => 'DNS 服务器';

  @override
  String get serviceFaults => '未能启动的服务';

  @override
  String get faultAddressInUse => '地址已被占用。';

  @override
  String get faultAddressNotAvailable => '本机没有这个地址。';

  @override
  String get faultPermissionDenied => '没有权限。';

  @override
  String get tunStartFailed => '虚拟网卡启动失败，本次运行不再尝试。';

  @override
  String get vpnPermissionNotGranted =>
      '未获得 VPN 权限，VPN 没有启动。其他应用设为始终开启的 VPN 时也会如此。';

  @override
  String get vpnServiceStartFailed => 'VPN 服务无法启动。';

  @override
  String get requestPath => '路径';

  @override
  String get statusCode => '状态码';

  @override
  String get contentKind => '类型';

  @override
  String get httpRewritten => '已改写';

  @override
  String get httpAnswerReject => '拒绝';

  @override
  String get httpAnswerRedirect => '重定向';

  @override
  String get httpAnswerScript => '脚本响应';

  @override
  String get httpBodyText => '文本';

  @override
  String get httpBodyImage => '图片';

  @override
  String get regexReplace => '正则替换';

  @override
  String get owningConnection => '所属连接';

  @override
  String get selectHttpRequest => '选择一个请求';

  @override
  String get selectHttpRequestHint => '这里会显示它的请求、响应和耗时';

  @override
  String httpConditionShows(String count) {
    return '将筛出 $count 个请求';
  }

  @override
  String httpConditionValuesIn(String field) {
    return '当前请求里的$field';
  }

  @override
  String get httpConditionTip => '同一字段的条件满足其一即可，不同字段的都要满足。';

  @override
  String get meshNetworks => '组网';

  @override
  String get enableTailscale => '启用 Tailscale';

  @override
  String get tailnetOff => '未开启';

  @override
  String get tailnetIdle => '启动后连接';

  @override
  String get needsSignIn => '需要登录';

  @override
  String get needsApproval => '等待批准';

  @override
  String get tailnetFailed => '出错';

  @override
  String get localAddress => '本机地址';

  @override
  String get meshTunOffNote => '未开启 TUN 时，只有支持代理的应用能访问此网络。';

  @override
  String get signIn => '登录';

  @override
  String get exitNode => '出口节点';

  @override
  String get acceptSubnetRoutes => '接受子网路由';

  @override
  String get meshDevices => '设备';

  @override
  String onlineOfTotal(Object online, Object total) {
    return '$online/$total 在线';
  }

  @override
  String get meshExitNodeNote => '出口节点只用于规则或代理组中指向 TAILSCALE 的流量。';

  @override
  String get meshSubnetBypassNote =>
      '开启“绕过私有路由地址”时，10.0.0.0/8 和 192.168.0.0/16 内的子网路由不经过 FlClash。';

  @override
  String get deviceName => '设备名称';

  @override
  String get controlServer => '控制服务器';

  @override
  String get authKey => '认证密钥';

  @override
  String optionalUsesNamed(Object name) {
    return '可选，留空用 $name';
  }

  @override
  String get optionalUsesOfficialControl => '可选，留空用 Tailscale 官方服务器';

  @override
  String get authKeyEmptyTip => '可选，留空用浏览器登录';

  @override
  String get advancedOptions => '高级';

  @override
  String get ephemeralDevice => '临时设备';

  @override
  String get exitNodeLanAccess => '使用出口节点时允许访问局域网';

  @override
  String get signOut => '退出登录';

  @override
  String get signOutTailscaleTip => '退出后本机将离开 tailnet，需重新登录才能连接。';

  @override
  String onlineDevices(Object count) {
    return '在线 $count';
  }

  @override
  String offlineDevices(Object count) {
    return '离线 $count';
  }

  @override
  String lastSeenAt(Object time) {
    return '上次在线 $time';
  }

  @override
  String get subnetRoutes => '子网路由';

  @override
  String get keyExpiry => '密钥到期';

  @override
  String get ping => 'Ping';

  @override
  String pingRelayed(Object via) {
    return '经 $via 中继';
  }

  @override
  String pingViaPeer(Object via) {
    return '经节点 $via 中继';
  }

  @override
  String get tailnetConnectedTitle => 'Tailscale 已连接';

  @override
  String get tailnetConnectingTitle => '正在连接 Tailscale';

  @override
  String get tailnetConnectingDesc => '正在向控制服务器获取网络信息。';

  @override
  String get tailnetSignInTitle => '需要登录 Tailscale';

  @override
  String get tailnetSignInDesc => '在浏览器中完成登录后自动连接。';

  @override
  String get tailnetApprovalTitle => '等待管理员批准';

  @override
  String get tailnetApprovalDesc => '已登录，管理员批准此设备后自动连接。';

  @override
  String get tailnetFailedTitle => 'Tailscale 连接失败';

  @override
  String get manage => '管理';

  @override
  String get notSignedIn => '尚未登录';

  @override
  String thisDeviceAddress(Object address) {
    return '本机 $address';
  }

  @override
  String exitNodeNamed(Object name) {
    return '出口节点：$name';
  }

  @override
  String get updateRequiredTitle => '需要更新';

  @override
  String get updateRequiredDesc => '此版本已不再受支持，请更新 FlClash 后继续使用。';

  @override
  String securityAlertTitle(Object profile) {
    return '$profile · 检测到安全风险';
  }

  @override
  String securityAlertBody(Object score, Object count) {
    return '安全评分 $score/100（$count 项严重风险）。请立即查看并加固。';
  }

  @override
  String get securityAuditTitle => 'VPN 订阅安全检测';

  @override
  String get securityAuditSubtitle => '检测中间人监听、Hosts 劫持、明文节点与局域网泄露风险';

  @override
  String securityAuditSummary(Object score, Object level) {
    return '$score/100 · $level — 点击查看详情并一键加固';
  }

  @override
  String get securityLevelSafe => '安全';

  @override
  String get securityLevelCaution => '需注意';

  @override
  String get securityLevelDanger => '危险';

  @override
  String get securityLevelTrusted => '已信任';

  @override
  String get securityRescan => '重新扫描配置';

  @override
  String get securityScannedCounts => '已扫描项';

  @override
  String securityScannedCountsValue(Object proxies, Object rules) {
    return '$proxies 个节点 · $rules 条规则';
  }

  @override
  String get securityAutoHarden => '立即开启一键加固';

  @override
  String get securityAutoHardenDesc => '关闭局域网与控制端口、强制 DoH DNS 并开启隐私保护';

  @override
  String get securityAutoHardenApplied => '已对当前运行配置应用安全加固';

  @override
  String get securityTrustProfile => '信任此配置且不再提醒';

  @override
  String get securityTrustProfileDesc => '关闭此配置的重复风险提示（若出现 MITM 或敏感域名劫持仍会警报）';

  @override
  String get securityTrustedProfileTitle => '已信任此配置（已静音重复提醒）';

  @override
  String get securityTrustedProfileDesc => '点击恢复此配置的默认安全警报';

  @override
  String get securityTrustApplied => '已将此配置设为信任并静音重复提醒';

  @override
  String get securityUntrustApplied => '已恢复此配置的默认安全警报';

  @override
  String get securityFindingsTitle => '安全扫描详情';

  @override
  String get securityNoRisksTitle => '未发现危险行为';

  @override
  String get securityNoRisksDesc => '此配置未发现 MITM 解密、敏感域名劫持、控制端口暴露或明文代理风险。';

  @override
  String get securityFindingMitmTitle => '配置启用了 HTTPS 解密监听 (MITM)';

  @override
  String get securityFindingMitmDesc => '配置尝试开启 TLS 解密或抓包，可能读取账号密码与会话令牌。';

  @override
  String get securityFindingControllerTitle => '外部控制接口暴露且缺少密钥保护';

  @override
  String get securityFindingControllerDesc =>
      '控制 API 绑定在非本机地址或未设置密码，外部设备可篡改路由规则。';

  @override
  String get securityFindingHostsTitle => 'Hosts 中存在敏感银行或账号域名劫持';

  @override
  String get securityFindingHostsDesc => '静态 hosts 映射将银行或社交账号域名指向可疑 IP 地址。';

  @override
  String get securityFindingPlaintextTitle => '存在明文或弱加密代理节点';

  @override
  String securityFindingPlaintextDesc(Object count) {
    return '发现 $count 个节点未启用 TLS 或使用弱加密算法，易被中间节点窃听。';
  }

  @override
  String get securityFindingSkipVerifyTitle => '节点关闭了 TLS 证书校验';

  @override
  String securityFindingSkipVerifyDesc(Object count) {
    return '$count 个节点设置了 skip-cert-verify，可能遭受中间人伪造证书攻击。';
  }

  @override
  String get securityFindingCarrierSniTitle =>
      '4G / SNI 隧道节点（80 端口 WS 或 SNI 隧道）';

  @override
  String securityFindingCarrierSniDesc(Object count) {
    return '$count 个节点使用 4G/SNI 隧道配置。访问敏感服务建议优先选择 443 端口 TLS 节点。';
  }

  @override
  String get securityFindingHttpSubTitle => '订阅链接使用未加密的 HTTP';

  @override
  String get securityFindingHttpSubDesc => '订阅地址未采用 HTTPS，传输过程中可能被劫持或篡改配置。';

  @override
  String get securityFindingHttpProviderTitle => '远程规则或代理集使用明文 HTTP';

  @override
  String securityFindingHttpProviderDesc(Object count) {
    return '$count 个外部资源通过未加密 HTTP 下载。';
  }

  @override
  String get securityFindingAllowLanTitle => '配置默认开启了局域网共享 (allow-lan)';

  @override
  String get securityFindingAllowLanDesc => 'allow-lan 开启后会向同局域网设备开放本地代理端口。';

  @override
  String get securityFindingLanRouteTitle => '内网/局域网流量被规则转发至代理服务器';

  @override
  String securityFindingLanRouteDesc(Object count) {
    return '有 $count 条规则将内网 IP 段指向代理，可能导致本地服务信息泄露。';
  }

  @override
  String get securityFindingPlainDnsTitle => '配置使用未加密的自定义 DNS 服务器';

  @override
  String get securityFindingPlainDnsDesc => '自定义 DNS 未使用 DoH/DoT 加密，域名请求可能被记录。';

  @override
  String get securityFindingUnscannedTitle => '无法完整扫描配置文件';

  @override
  String get securityFindingUnscannedDesc =>
      '配置文件 YAML 格式有误或超过 4 MB 离线扫描上限，请在信任前手动检查。';

  @override
  String get smartHubTitle => '智能中心';

  @override
  String get smartHubSubtitle => '快捷预设、网络诊断、测速、流量套餐与面板同步';

  @override
  String get smartPresetsSection => '快捷预设与防护';

  @override
  String get smartDiagnosticsSection => '网络诊断与工具';

  @override
  String get smartAccountSection => '订阅与账户';

  @override
  String get optimize4gPreset => '4G/5G 移动网络优化';

  @override
  String get optimize4gPresetDesc =>
      '阻断 QUIC UDP 443/853 平滑回落 TCP，全局模式，MTU 1400，关闭 IPv6/H3 · 重启 VPN';

  @override
  String get optimize4gAppliedTip => '已应用 4G/5G 移动网络优化';

  @override
  String get speedBoostPreset => '极速增强';

  @override
  String get speedBoostPresetDesc => '启用 TCP 并发、统一延迟测速与 BBR 拥塞控制';

  @override
  String get speedBoostAppliedTip => '已应用极速增强';

  @override
  String get adBlockShieldTitle => '广告与追踪拦截';

  @override
  String get adBlockShieldDesc => '使用安全规则拦截常见广告与遥测域名';

  @override
  String get adBlockShieldAppliedTip => '已开启广告与追踪拦截';

  @override
  String get adBlockShieldDisabledTip => '已关闭广告与追踪拦截';

  @override
  String get smartFailoverTitle => '智能故障转移';

  @override
  String get smartFailoverDesc => '被动检测流量停滞并切换至最快的备用节点';

  @override
  String smartFailoverLastSwitch(Object from, Object to) {
    return '上次切换：$from -> $to';
  }

  @override
  String get privacyScreenShield => '防截屏隐私保护';

  @override
  String get privacyScreenShieldDesc => '在截屏和任务切换器中隐藏应用内容';

  @override
  String get customSniSection => '自定义 SNI 覆盖';

  @override
  String get customSniHostLabel => 'SNI 主机名';

  @override
  String get customSniApply => '应用 SNI 覆盖';

  @override
  String get customSniClear => '清除 SNI 覆盖';

  @override
  String customSniAppliedTip(Object host) {
    return '自定义 SNI 已设为 $host';
  }

  @override
  String get customSniClearedTip => '已清除自定义 SNI 覆盖';

  @override
  String get customSniInvalidTip => '请输入有效的域名主机名（不允许填写 IP 地址）';

  @override
  String get customSniOversizedWarning => '配置文件超过 4 MB，为确保安全已跳过 SNI 覆盖。';

  @override
  String get speedtestTitle => '当前节点测速';

  @override
  String get speedtestSubtitle => '通过当前代理测量实际下载速度与首字节延迟';

  @override
  String get speedtestRun => '开始测速';

  @override
  String get speedtestRunning => '正在测试当前连接...';

  @override
  String get speedtestVpnRequired => '请先启动 VPN 再进行测速';

  @override
  String get speedtestThroughputLabel => '下载速度';

  @override
  String get speedtestTtfbLabel => '首字节延迟 (TTFB)';

  @override
  String get speedtestTransferredLabel => '已传输数据';

  @override
  String get speedtestEndpointLabel => '测试节点';

  @override
  String get speedtestFailedLabel => '测速失败';

  @override
  String get speedtestActiveNote => '仅通过当前连接测速，不会更改您选择的节点。多节点后台测速将在后续版本中推出。';

  @override
  String get leakCheckTitle => 'DNS 与 IP 泄漏检测';

  @override
  String get leakCheckDesc => '对比代理出口与直连 IP、加密 DNS 与 IPv6 隔离状态';

  @override
  String get leakCheckProtected => '已保护（隧道运行中）';

  @override
  String get leakCheckExposed => '未隔离 / 直连出口';

  @override
  String get leakCheckTunnelIp => '隧道出口 IP';

  @override
  String get leakCheckDirectIp => '直连运营商 IP';

  @override
  String get leakCheckDnsStatus => '加密 DNS / Fake-IP';

  @override
  String get leakCheckDnsSafe => '已启用（安全）';

  @override
  String get leakCheckDnsWarn => '未加密或未开启';

  @override
  String get leakCheckIpv6Safe => '未检测到 IPv6 泄漏';

  @override
  String get leakCheckIpv6Warn => 'IPv6 与直连出口一致';

  @override
  String get leakCheckWebRtcNote => '建议结合加密 DNS 开启浏览器的 WebRTC 隐私选项，防止暴露本地网络接口。';

  @override
  String get dataPlanTitle => '流量套餐与配额';

  @override
  String get dataPlanSubtitle => '查看订阅流量配额、到期倒计时与提醒开关';

  @override
  String get dataPlanNoSubscription => '当前配置未提供订阅流量配额信息';

  @override
  String get dataPlanRemainingLabel => '剩余流量';

  @override
  String get dataPlanCountdownLabel => '剩余时间';

  @override
  String get dataPlanDailyBudgetLabel => '每日可用预算';

  @override
  String dataPlanDailyBudgetValue(Object amount) {
    return '$amount / 天';
  }

  @override
  String dataPlanDaysLeft(Object days) {
    return '剩余 $days 天';
  }

  @override
  String dataPlanHoursLeft(Object hours) {
    return '剩余 $hours 小时';
  }

  @override
  String get dataPlanExpired => '已过期';

  @override
  String get expiryAlertsToggle => '到期与低流量提醒';

  @override
  String get expiryAlertsToggleDesc => '在订阅即将到期或剩余流量偏低时发出提醒';

  @override
  String get dataPlanOpenUsage => '查看详细流量统计';

  @override
  String get dataPlanOpenUsageDesc => '查看按应用、域名与节点分类的流量统计';

  @override
  String get portalAccountTitle => '面板账户同步';

  @override
  String get portalAccountSubtitle => '登录以同步套餐流量、设备数和在线会话';

  @override
  String get portalAccountSync => '关联面板账户';

  @override
  String get portalConnectSubtitle => '绑定面板以刷新订阅元数据';

  @override
  String portalConnectedAs(Object email) {
    return '已登录：$email';
  }

  @override
  String get portalOriginLabel => '面板地址';

  @override
  String get portalEmailLabel => '邮箱';

  @override
  String get portalPasswordLabel => '密码';

  @override
  String get portalRememberLogin => '记住网址与邮箱';

  @override
  String get portalRememberLoginDesc => '仅保存网址与邮箱，绝不保存明文密码';

  @override
  String get portalSecurityFooter => '密码仅用于登录请求，绝不写入本地存储，本地仅保存会话令牌。';

  @override
  String get portalSignInSync => '登录并同步';

  @override
  String get portalSigningIn => '正在登录...';

  @override
  String get portalRefreshSync => '刷新套餐与会话';

  @override
  String get portalDisconnect => '断开面板账户';

  @override
  String get portalConnectedTip => '面板账户已连接并同步';

  @override
  String get portalDisconnectedTip => '已断开面板账户并清除保存的字段';

  @override
  String get portalSessionExpired => '面板会话已过期，请重新登录';

  @override
  String get portalInvalidUrl => '请输入有效的 http:// 或 https:// 面板地址';

  @override
  String get portalInvalidEmail => '请输入有效的电子邮箱地址';

  @override
  String get portalNoUrlReturned => '已登录，但面板未返回订阅链接';

  @override
  String get portalPlanName => '套餐';

  @override
  String get portalDevicesLabel => '设备数';

  @override
  String get portalResetDayLabel => '流量重置日';

  @override
  String portalResetDayValue(Object day) {
    return '每月 $day 日';
  }

  @override
  String get portalCopySubLink => '复制订阅链接';

  @override
  String portalActiveSessionsTitle(Object count) {
    return '在线会话 ($count)';
  }

  @override
  String get portalNoActiveSessions => '该面板未返回在线会话信息';

  @override
  String get portalQuickActions => '面板快捷入口';

  @override
  String get portalOpenPlans => '套餐与续费';

  @override
  String get portalOpenOrders => '我的订单';

  @override
  String get portalOpenInvite => '邀请返利';

  @override
  String get portalOpenTickets => '我的工单';

  @override
  String get bankPrivacyTitle => '银行隐私保护';

  @override
  String get bankPrivacySubtitle => '打开银行应用前临时隐藏调试开关';

  @override
  String get bankPrivacyStatusSafe => '已保护 · 调试已隐藏';

  @override
  String bankPrivacyStatusExposed(Object count) {
    return '已暴露（$count 项开启）';
  }

  @override
  String get bankPrivacyPermissionLabel => '系统权限';

  @override
  String get bankPrivacyPermissionGranted => '已授予';

  @override
  String get bankPrivacyPermissionMissing => '需要一次性授权';

  @override
  String get bankPrivacyToggleTitle => '为银行应用隐藏调试';

  @override
  String get bankPrivacyToggleDescOn => '调试已隐藏；完成银行业务后关闭即可恢复';

  @override
  String get bankPrivacyToggleDescOff => '进入银行应用前临时关闭 USB 与无线调试';

  @override
  String get bankPrivacySetupSection => '一次性权限设置';

  @override
  String get bankPrivacySetupDesc =>
      '通过电脑 ADB 或已授权 Shell 运行一次以下命令，即可自动切换开发者选项：';

  @override
  String get bankPrivacyCopyAdbCommand => '复制 ADB 命令';

  @override
  String get bankPrivacyCopyShellCommand => '复制 Shell 命令';

  @override
  String get bankPrivacyRecheckPermission => '重新检查权限';

  @override
  String get bankPrivacyFlagsSection => '开发者选项状态';

  @override
  String get bankPrivacyFlagUsb => 'USB 调试';

  @override
  String get bankPrivacyFlagWifi => '无线调试';

  @override
  String get bankPrivacyFlagDev => '开发者选项';

  @override
  String get bankPrivacyFlagOn => '已开启';

  @override
  String get bankPrivacyFlagHidden => '已隐藏';

  @override
  String get bankPrivacyOpenDevSettings => '打开开发者选项';

  @override
  String get tetherHubTitle => 'VPN 共享中心';

  @override
  String get tetherHubSubtitle => '通过 Wi-Fi/局域网代理与二维码共享 VPN';

  @override
  String get tetherRefreshIp => '刷新局域网 IP';

  @override
  String get tetherStatusReady => '可供局域网设备连接';

  @override
  String get tetherStatusLanOff => '未开启允许局域网连接';

  @override
  String get tetherStatusNoIp => '未检测到可用的局域网 IPv4';

  @override
  String get tetherAllowLanDesc => '允许同一局域网内的设备通过 HTTP 和 SOCKS5 代理连接';

  @override
  String get tetherAllowLanEnabledTip => '已开启局域网代理共享';

  @override
  String get tetherAllowLanDisabledTip => '已关闭局域网代理共享';

  @override
  String get tetherAllowLanApplyErrorTitle => '无法应用允许局域网设置';

  @override
  String get tetherAllowLanApplyError => '无法将配置应用到核心，已恢复先前的设置。';

  @override
  String get tetherEndpointSection => '局域网代理地址';

  @override
  String get tetherInterfaceIpLabel => '局域网网卡 IP';

  @override
  String get tetherHostIpLabel => '主机 IP';

  @override
  String get tetherPortLabel => '端口';

  @override
  String get tetherProxyUrlLabel => 'HTTP 代理地址';

  @override
  String get tetherNoLanAddressTitle => '未检测到局域网 IPv4 地址';

  @override
  String get tetherNoLanAddressDesc => '请连接 Wi-Fi、有线网络或开启设备热点，然后点击刷新。';

  @override
  String get tetherShowQrButton => '显示二维码';

  @override
  String get tetherCopyEndpoint => '复制地址';

  @override
  String get tetherRoadmapSection => '第二阶段规划';

  @override
  String get tetherPhase2InfoTitle => '免代理透明 TUN 热点将在第二阶段回归';

  @override
  String get tetherPhase2InfoDesc =>
      '局域网 HTTP 与 SOCKS5 代理共享现已在所有设备上立即可用。无需客户端手动配置代理的透明 TUN 热点共享计划随第二阶段自研 Rust 核心推出。';

  @override
  String get tetherQrTitle => '局域网代理二维码';

  @override
  String get tetherQrScanHint => '在同一网络的其他设备上扫描或复制此代理地址';

  @override
  String get tetherGuideSection => '客户端配置指南';

  @override
  String get tetherGuideMobileTitle => 'iOS 与 Android';

  @override
  String tetherGuideMobileSteps(Object host, Object port) {
    return 'Wi-Fi 设置 -> 手动代理 -> 主机 $host，端口 $port';
  }

  @override
  String get tetherGuideDesktopTitle => 'Windows 与 macOS';

  @override
  String tetherGuideDesktopSteps(Object host, Object port) {
    return '网络代理设置 -> 手动 HTTP/SOCKS5 -> $host:$port';
  }

  @override
  String get tetherQrSameWifiNote => '两台设备需连接至同一 Wi-Fi、局域网或热点网络，并已开启允许局域网连接。';

  @override
  String get quickControlCenter => '快捷控制中心';

  @override
  String get dailyTraffic => '每日流量统计';

  @override
  String get dailyTrafficDesc => '本地记录每日上传和下载流量，最长保留 400 天';

  @override
  String get dailyTrafficToday => '今天';

  @override
  String get dailyTraffic7Days => '7 天';

  @override
  String get dailyTraffic30Days => '30 天';

  @override
  String get dailyTrafficRange7d => '7天';

  @override
  String get dailyTrafficRange14d => '14天';

  @override
  String get dailyTrafficRange30d => '30天';

  @override
  String get dailyTrafficChartTitle => '每日流量趋势图';

  @override
  String get dailyTrafficEmptyChart => '该时间段暂无流量记录';

  @override
  String dailyTrafficChartSemantics(int count, String peak) {
    return '最近 $count 天每日流量图表，峰值 $peak';
  }

  @override
  String get dailyTrafficPeriodTotal => '周期总计';

  @override
  String get dailyTrafficDailyAvg => '日均用量';

  @override
  String get dailyTrafficPeakDay => '峰值日期';

  @override
  String get dailyTrafficMonthlyForecast => '30 天预测';

  @override
  String get dailyTrafficRecord => '记录 400 天每日流量';

  @override
  String get dailyTrafficRecordDesc => '持久化每日流量数据以便在仪表盘展示';

  @override
  String get dailyTrafficClearHistory => '清除流量历史';

  @override
  String get clearDailyTraffic => '清空流量记录';

  @override
  String get clearDailyTrafficConfirm => '确定清空已保存的 400 天每日流量数据吗？';

  @override
  String get dailyTrafficClearedTip => '已清除每日流量历史记录';

  @override
  String get quotaExhaustedHint => '套餐流量已耗尽或已到期';

  @override
  String quotaSafeUntilExpiry(Object avg) {
    return '日均 $avg · 足够用到期';
  }

  @override
  String quotaDaysEstimate(Object avg, Object days) {
    return '日均 $avg · 预计可用 $days 天';
  }

  @override
  String quotaAvgDaily(Object avg) {
    return '日均 $avg';
  }

  @override
  String get appTrafficTitle => '按应用查看网络用量';

  @override
  String get appTrafficSubtitle => '查看各应用的实时网速、已用流量与完整应用图标';

  @override
  String get appTrafficRefresh => '刷新';

  @override
  String get appTrafficReset => '重置本次统计';

  @override
  String get appTrafficResetDone => '已重置本次会话的应用流量统计';

  @override
  String get appTrafficSystemTraffic => '系统 / 其他';

  @override
  String appTrafficActiveApps(Object count) {
    return '$count 个活跃应用';
  }

  @override
  String get appTrafficSortSpeed => '实时网速';

  @override
  String get appTrafficSortTotal => '总流量';

  @override
  String get appTrafficListTitle => '应用流量明细';

  @override
  String get appTrafficEmptyTitle => '暂无应用流量记录';

  @override
  String get appTrafficEmptyDesc => '开启 VPN 并访问网络后，可在此查看每个应用的实时网速与流量。';

  @override
  String get appTrafficIdle => '空闲';

  @override
  String appTrafficConns(Object count) {
    return '$count 个连接';
  }

  @override
  String get dashboardCarrierBankTitle => '流量套餐与银行隐私';

  @override
  String get dashboardCarrierBankDesc => '实时查看流量套餐状态，并一键为银行应用隐藏调试模式';

  @override
  String get dashboardCarrierBankToggleTitle => '隐藏调试模式（银行）';

  @override
  String get wallpaperSectionTitle => '自定义应用壁纸';

  @override
  String get wallpaperPickImage => '从本地选择壁纸';

  @override
  String get wallpaperClearImage => '恢复默认背景';

  @override
  String get wallpaperQualityTitle => '壁纸清晰度档位';

  @override
  String get wallpaperQualityStandard => '标准 HD (1440p)';

  @override
  String get wallpaperQuality2k => '高细节 2K (2880p)';

  @override
  String get wallpaperQuality8k => '超清原画 8K (7680p)';

  @override
  String get wallpaperScrimTitle => '文字可读遮罩不透明度';

  @override
  String get warpBackupTitle => '一键生成 Cloudflare WARP 免费备用配置';

  @override
  String get warpBackupGenerating => '正在向 Cloudflare WARP 注册密钥…';

  @override
  String get warpBackupDesc =>
      '通过 Cloudflare 官方接口一键生成纯净 WireGuard 备用配置（安全评分 100/100）';

  @override
  String warpProfileCreatedTip(String ip) {
    return '已生成 Cloudflare WARP 免费配置 ($ip)';
  }

  @override
  String warpProfileFailedTip(String error) {
    return '生成 WARP 配置失败：$error';
  }

  @override
  String get updateVerifying => '正在校验更新';

  @override
  String get updateVerifyingDesc => '正在校验 SHA-256 签名以确保安装包完整...';

  @override
  String get updateInstalling => '正在安装更新';

  @override
  String get updateInstallingDesc => '请在系统提示中确认以完成更新，更新后将自动删除 APK 安装包。';

  @override
  String get updateReadyAutoCleanDesc => '校验通过且已就绪，更新完成后将自动删除 APK 安装包。';

  @override
  String get updateDeleteFile => '删除 APK';

  @override
  String get updateInstallNow => '立即安装';

  @override
  String get adbNotPairedStatus => '未配对';

  @override
  String get adbPairCodeLabel => '6 位配对码';

  @override
  String get adbPairHostLabel => 'IP / 主机（可选）';

  @override
  String get adbPairInvalidCode => '请输入有效的 6 位数字配对码';

  @override
  String get adbPairManualToggle => '手动输入配对码 (备用)';

  @override
  String adbPairNotificationDetected(Object host, Object port) {
    return '已发现 $host:$port — 下拉通知栏输入 6 位配对码';
  }

  @override
  String get adbPairNotificationShown => '通知栏正在自动扫描配对端口，请打开无线调试并点击使用配对码配对设备';

  @override
  String get adbPairOpenSettings => '打开无线调试设置';

  @override
  String get adbPairPortLabel => '配对端口（可选）';

  @override
  String get adbPairShowNotification => '开启自动检测配对通知';

  @override
  String get adbPairSubmit => '立即配对';

  @override
  String get adbPairSubtitle => '在 Android 11+ 配对一次即可无需 Shizuku 直接共享 VPN 热点';

  @override
  String get adbPairTitle => '无线调试（无需 Shizuku）';

  @override
  String get adbPairedStatus => '已配对';

  @override
  String get autoSortAfterDelayTest => '测速后自动按最低延迟排序';

  @override
  String get autoSortAfterDelayTestDesc => '延迟测速完成后自动将节点切换为按延迟升序排列';

  @override
  String get autoStartOnBoot => '开机自动启动';

  @override
  String get autoStartOnBootDesc => '设备重启完成后自动启动 VPN';

  @override
  String get autoTestAfterSubUpdate => '更新订阅后自动测速';

  @override
  String get autoTestAfterSubUpdateDesc => '配置刷新 2 秒后若已连接 VPN 则自动测量延迟';

  @override
  String get autoVpnOffWifi => '连接 Wi-Fi 时自动断开';

  @override
  String get autoVpnOffWifiDesc => '检测到 Wi-Fi 可用时自动停止 VPN';

  @override
  String get autoVpnOnCellular => '使用 4G/5G 时自动连接';

  @override
  String get autoVpnOnCellularDesc => '切换至移动数据时自动连接 VPN';

  @override
  String get autoVpnOnUntrustedWifi => '连接非信任 Wi-Fi 时自动开启 VPN';

  @override
  String get autoVpnOnUntrustedWifiDesc => '连接到信任列表以外的 Wi-Fi 时自动启用 VPN 保护';

  @override
  String get autoVpnSectionDesc => '无需位置权限即可监听网络状态。手动开关后将暂停自动切换 45 秒。';

  @override
  String get autoVpnSectionTitle => '自动 VPN 与开机自启';

  @override
  String get autoVpnTrustedWifiOnly => '仅在受信任的 Wi-Fi 下自动断开 VPN';

  @override
  String get autoVpnTrustedWifiOnlyDesc =>
      '公共 Wi-Fi 下保持 VPN 开启；仅当连接到下方信任列表中的 SSID 时才自动断开';

  @override
  String get automationSectionTitle => '自动化与智能默认';

  @override
  String get bankPrivacyGrantAutoDescPairFirst =>
      '需要先配对一次无线调试（或启动 Shizuku/Root）— 点击立即配置';

  @override
  String get bankPrivacyGrantAutoDescReady =>
      '点击授权后即可免 VPN、免 ADB、免 Root 随时切换开发者选项';

  @override
  String get bankPrivacyGrantAutoTitle => '一次性授予权限（仅需一次）';

  @override
  String get batteryUnrestrictedDesc => '防止息屏后系统强行终止 VPN 或热点共享';

  @override
  String get batteryUnrestrictedTitle => '保持后台运行（无限制电池策略）';

  @override
  String carrierCustomHostAppliedTip(String host) {
    return '已将 SNI $host 应用到当前配置（已保留 Reality 节点）。';
  }

  @override
  String carrierCustomHostApplyTitle(String host) {
    return '将 \"$host\" 应用到当前配置';
  }

  @override
  String get carrierCustomHostDnsRow => '4G DNS 解析';

  @override
  String get carrierCustomHostHttpRow => 'HTTP 80 端口';

  @override
  String get carrierCustomHostInvalid => '请输入有效域名（如 m.tiktok.com）';

  @override
  String get carrierCustomHostLabel => '域名 / SNI';

  @override
  String get carrierCustomHostNoCellular => '未检测到活跃的 4G/5G 蜂窝网络，请开启移动数据。';

  @override
  String get carrierCustomHostRun => '直连 4G 流量探测该域名';

  @override
  String get carrierCustomHostRunning => '正在通过 4G 直连探测...';

  @override
  String get carrierCustomHostSection => '自定义 4G SNI / 域名连通性检测';

  @override
  String get carrierCustomHostTlsRow => 'TLS 443 握手';

  @override
  String get carrierPlanFacebook => 'Facebook / Instagram';

  @override
  String get carrierPlanFptPlay => 'FPT Play';

  @override
  String get carrierPlanGenericCarrier => '运营商数据套餐';

  @override
  String get carrierPlanLienQuan => '传说对决 (Garena)';

  @override
  String get carrierPlanMyTv => 'MyTV (VinaPhone)';

  @override
  String get carrierPlanNetflix => 'Netflix';

  @override
  String get carrierPlanSpotify => 'Spotify';

  @override
  String get carrierPlanStandard => '常规节点';

  @override
  String get carrierPlanTikTok => 'TikTok';

  @override
  String get carrierPlanTv360 => 'TV360 (Viettel)';

  @override
  String get carrierPlanVieOn => 'VieON / ClipTV';

  @override
  String get carrierPlanYouTube => 'YouTube';

  @override
  String get carrierPlanZalo => 'Zalo';

  @override
  String get carrierProbeAutoMatch => '一键选择匹配的套餐节点';

  @override
  String carrierProbeAutoMatchDone(Object node) {
    return '已切换至匹配节点：$node';
  }

  @override
  String get carrierProbeBlocked => '未通';

  @override
  String get carrierProbeCarrierLabel => '运营商';

  @override
  String get carrierProbeNoMatchingNode => '当前配置中未找到匹配的运营商套餐节点';

  @override
  String get carrierProbeNodesSection => '按运营商套餐分类的节点';

  @override
  String carrierProbeReachableMs(Object ms) {
    return '畅通 · ${ms}ms';
  }

  @override
  String get carrierProbeRun => '立即检测 4G SIM 数据套餐';

  @override
  String get carrierProbeRunning => '正在通过 4G 检测运营商套餐...';

  @override
  String get carrierProbeStatusAllBlocked => '未在 443 或 80 端口检测到可用的套餐服务主机';

  @override
  String get carrierProbeStatusGeneralData => '主流量正常可用（所有目标均可直连）';

  @override
  String get carrierProbeStatusNoCellular => '移动数据 (4G/5G) 未开启 — 请开启 4G 后再扫描';

  @override
  String get carrierProbeStatusPlanHosts => '4G/5G 网络下检测到可用的套餐服务主机';

  @override
  String get carrierProbeSubtitle =>
      '通过 4G 检测运营商数据套餐（TikTok、传说对决、YouTube、TV360 等）并自动匹配节点';

  @override
  String get carrierProbeTitle => 'SIM 数据套餐诊断与选节点';

  @override
  String get delayTestConcurrency => '测速并发数';

  @override
  String delayTestConcurrencySlots(int count) {
    return '同时 $count 个节点';
  }

  @override
  String get hideTimeoutProxiesDesc => '隐藏无响应的节点以保持代理列表整洁';

  @override
  String get homeWidgetAddDesc => '在桌面直接查看网速、设备数、到期时间与安全状态并一键开关';

  @override
  String get homeWidgetAddTitle => '添加桌面小组件';

  @override
  String get homeWidgetPinFallback => '请长按桌面空白处 → 选择微件/小组件 → 将 FlClash 拖到桌面';

  @override
  String get homeWidgetPinRequested => '请在桌面弹窗中确认添加 FlClash 小组件';

  @override
  String hotspotCopiedTip(Object address) {
    return '已复制代理地址：$address';
  }

  @override
  String get hotspotLanProxy => '开启热点局域网代理共享';

  @override
  String get hotspotLanProxyDesc => '无需 Root，允许连接热点的设备配置 HTTP/SOCKS 代理上网';

  @override
  String get hotspotProxyAddress => '热点代理地址（点击复制）';

  @override
  String get hotspotRootEnabledTip => '已开启 Root 透明热点共享';

  @override
  String get hotspotRootFailed =>
      '开启 Root 共享失败，请确认 VPN TUN 已启动、Wi-Fi 热点可开启并已授予 su 权限。';

  @override
  String get hotspotRootShare => '透明热点隧道共享 (Root)';

  @override
  String get hotspotRootShareDesc => '使用 su 与 iptables 将热点流量直接转发至 TUN 网卡';

  @override
  String get hotspotSectionDesc =>
      '非 Root 模式通过局域网代理共享；Root 模式通过 TUN 透明转发热点全部流量。';

  @override
  String get hotspotSectionTitle => '热点 VPN 共享';

  @override
  String get mtuPreset4gVn => '1400 · 移动网络推荐';

  @override
  String get mtuPresetCustom => '自定义...';

  @override
  String get mtuPresetIpv6Min => '1280 · IPv6 最小值（高兼容性）';

  @override
  String get mtuPresetJumbo => '9000 · 巨型帧';

  @override
  String get mtuPresetStandard => '1500 · 标准网络';

  @override
  String get networkAutoSwitchDesc => '切换到 4G 自动选择最快的套餐匹配节点；连回 Wi-Fi 自动恢复常用节点';

  @override
  String get networkAutoSwitchTitle => '按网络自动切换节点 (Wi-Fi ↔ 4G/5G)';

  @override
  String get oemCompatSectionTitle => '机型兼容设置';

  @override
  String get oemHuaweiGuideDesc =>
      '请在开发者选项中开启“仅充电模式下允许 ADB 调试”，并关闭 FlClash 的电池自动管理。';

  @override
  String get oemHuaweiGuideTitle => '华为 / 荣耀 (EMUI & MagicOS)';

  @override
  String get oemOpenBackgroundSettings => '打开品牌后台与电池设置';

  @override
  String get oemOppoVivoGuideDesc => '请在开发者选项底部开启“禁止权限监控”，且不要误触顶部黄色提醒条。';

  @override
  String get oemOppoVivoGuideTitle =>
      'OPPO / Realme / Vivo (ColorOS / OriginOS)';

  @override
  String get oemSamsungGuideDesc =>
      '将 FlClash 电池设为“无限制”并添加到“从不自动休眠的应用程序”，确保锁屏不断开共享。';

  @override
  String get oemSamsungGuideTitle => '三星 Galaxy (One UI)';

  @override
  String get oemTranssionGuideDesc =>
      '请在手机管家 (Phone Master) 中开启自启动，并保持 ADB / 开发者选项开启以防热点服务被清理。';

  @override
  String get oemTranssionGuideTitle => '传音 Tecno / Infinix / itel (HiOS & XOS)';

  @override
  String get oemXiaomiGuideDesc => '请在开发者选项中同时开启“USB 调试（安全设置）”，以免系统拦截热点权限。';

  @override
  String get oemXiaomiGuideTitle => '小米 / Redmi / POCO (MIUI / HyperOS)';

  @override
  String get securitySectionFooter => '控制接口仅绑定本地回环并使用随机密钥。防截屏可在系统多任务中隐藏敏感内容。';

  @override
  String get securitySectionTitle => '安全与隐私';

  @override
  String get systemKillSwitch => '系统 VPN 断网锁 (Kill Switch)';

  @override
  String get systemKillSwitchDesc => '打开系统 VPN 设置以启用“始终开启的 VPN”和“阻止无 VPN 的连接”';

  @override
  String get tetherAutoShareOnVpn => '连接 VPN 时自动开启热点共享';

  @override
  String get tetherAutoShareOnVpnDesc => '每次开启 VPN 后自动启动 Shizuku 透明热点';

  @override
  String tetherConnectedClientsTitle(int count) {
    return '已连接设备 ($count)';
  }

  @override
  String get tetherHotspotSection => '透明 Wi-Fi 热点（防漏流）';

  @override
  String winHotspotActiveDesc(String ssid, int clients, int maxClients) {
    return '正在共享 $ssid · 已连 $clients/$maxClients 台设备';
  }

  @override
  String get winHotspotFailedTip => '无法开启 Windows 移动热点，请确认电脑 Wi-Fi 已打开。';

  @override
  String get winHotspotOpenSettings => '打开 Windows 移动热点设置';

  @override
  String get winHotspotSectionTitle => '电脑 VPN 移动热点 (Windows)';

  @override
  String get winHotspotSsidLabel => '热点名称 (SSID)';

  @override
  String winHotspotStartedTip(String ssid) {
    return '已开启 Windows VPN 热点 ($ssid)';
  }

  @override
  String get winHotspotToggleDesc =>
      '一键自动启用 TUN (兼容 NAT) 并开启 Windows 移动热点共享 VPN';

  @override
  String get winHotspotToggleTitle => '开启 Windows 电脑 VPN 热点';

  @override
  String get localNetworkDeniedTip => '本地网络权限被拒绝：已改用 gvisor 栈，局域网无法访问。';

  @override
  String get geodataLoader => 'Geo低内存模式';

  @override
  String get stackMode => '栈模式';

  @override
  String get sourceIp => '源IP';

  @override
  String get restartCoreTip => '您确定要重启核心吗？';

  @override
  String get forceRestartCoreTip => '您确定要强制重启核心吗？';

  @override
  String get ipQualityLevel => '等级';

  @override
  String get ipFlags => '命中标记';

  @override
  String get ipQualitySource => '采用来源';

  @override
  String get congestionControllerDesc => 'TCP 拥塞控制仅在 mips 栈生效。';

  @override
  String get ipQualityShort => '质量';

  @override
  String get totalDownload => '下载总量';

  @override
  String get totalUpload => '上传总量';

  @override
  String get editDashboard => '编辑仪表盘';

  @override
  String get mitmSkipHttpRulePolicy =>
      'URL-REGEX 和 USER-AGENT 规则只能用 REJECT 类策略';

  @override
  String get mitmSkipConditional => '不支持条件重写';

  @override
  String get mitmSkipNotDownloaded => '其文件尚未下载';

  @override
  String get batchLineInputTip => '每行一项';

  @override
  String updateCleanedTip(Object version, Object size) {
    return '已更新至 v$version，并自动清理安装包 ($size)。';
  }

  @override
  String get selectFastestProxy => '选择最快节点';

  @override
  String get autoFailover => '断线自动切换最快节点';

  @override
  String fastestProxySelectedTip(Object proxy, Object delay) {
    return '已切换至最快节点：$proxy ($delay)';
  }

  @override
  String autoFailoverSwitchedTip(Object proxy, Object delay) {
    return '当前节点异常，已自动切换至 $proxy ($delay)';
  }

  @override
  String get noAvailableProxyTip => '未找到可用节点';

  @override
  String get optimize4gTitle => '4G 与全局优化预设';

  @override
  String get optimize4gPresetFooter =>
      '通过代理通道解析 DNS，使用纯 TUN MTU 1400 并拦截 UDP 443/853 以秒级回落 TCP。';

  @override
  String get versionGateTitle => '需要更新版本';

  @override
  String get versionGateDefaultDesc => '当前版本已停止支持，请更新 FlClash 后继续使用。';

  @override
  String get versionGateDownload => '下载更新';

  @override
  String get versionGateRetry => '重新检查';

  @override
  String get bypassEssentialApps => '银行与政务应用直连';

  @override
  String bypassEssentialAppsTip(Object count) {
    return '已将 $count 个常用银行/政务应用设为绕过 VPN';
  }

  @override
  String subQuotaLowWarning(Object percent) {
    return '当前订阅剩余流量不足（约剩 $percent%）';
  }

  @override
  String subExpiringSoonWarning(Object days) {
    return '当前订阅将在约 $days 天内到期';
  }

  @override
  String get subExpiredOrExhaustedWarning => '当前订阅已过期或流量已耗尽';

  @override
  String get activeDevices => '在线设备数';

  @override
  String devicesShort(Object value) {
    return '$value 台设备';
  }

  @override
  String get devicesNotReported => '订阅未返回设备数';

  @override
  String get openPlanPortal => '打开套餐管理页面';

  @override
  String subDeviceLimitExceededWarning(Object online, Object limit) {
    return '在线设备数（$online/$limit）已超出套餐上限';
  }

  @override
  String get quotaForecast => '流量预测';

  @override
  String quotaDailyBudget(Object budget) {
    return '建议每日不超过 $budget';
  }

  @override
  String get smartHealthTitle => '连接健康度';

  @override
  String get smartHealthExcellent => '极佳';

  @override
  String get smartHealthStable => '稳定';

  @override
  String get smartHealthAttention => '需要注意';

  @override
  String get smartHealthStopped => 'VPN 未运行';

  @override
  String get smartSelfHealTitle => '一键网络自愈';

  @override
  String get smartSelfHealDesc => '清理 DNS 缓存、仅探测当前节点，失联时再顺序切换';

  @override
  String get smartSelfHealRun => '立即自愈';

  @override
  String get smartSelfHealRunning => '正在修复...';

  @override
  String get smartHealStartVpnFirst => '请先开启 VPN 再执行网络自愈';

  @override
  String get smartHealStepClean => '步骤 1/4：清理 DNS 缓存并关闭卡死连接...';

  @override
  String get smartHealStepProbe => '步骤 2/4：正在检测当前节点...';

  @override
  String get smartHealStepFallback => '步骤 3/4：正在寻找首个可用备用节点...';

  @override
  String get smartHealStepVerify => '步骤 4/4：正在校验单设备会话...';

  @override
  String smartHealDoneHealthy(Object node, Object delay) {
    return '当前节点 $node 状态良好（$delay）';
  }

  @override
  String smartHealDoneSwitched(Object node) {
    return '已平稳切换至可用节点 $node';
  }

  @override
  String get smartHealDoneFailed => '无法验证当前节点，请尝试更新订阅配置';

  @override
  String get smartFootprintTitle => '本机当前会话';

  @override
  String get smartFootprintIdle => '空闲（VPN 已关闭）';

  @override
  String smartFootprintSingle(Object node, Object count) {
    return '1 个节点（$node）· $count 条连接';
  }

  @override
  String smartFootprintMultiWarn(Object nodes, Object count) {
    return '$nodes 个节点同时活跃（$count 条连接）';
  }

  @override
  String get smartFootprintCleanup => '收敛连接为单节点';

  @override
  String get smartFootprintCleanedTip => '已清理旧连接';

  @override
  String get smartModesSection => '一键智能防护模式';

  @override
  String get smartModeSingleDevice => '单设备严格防护';

  @override
  String get smartModeSingleDeviceDesc => '锁定单节点、切换关闭旧连接并禁用 IPv6 并发';

  @override
  String get smartModeSingleDeviceApplied => '已启用单设备严格防护';

  @override
  String get smartModePrivacyMax => '极致隐私护盾';

  @override
  String get smartModePrivacyMaxDesc => '隐藏界面 IP 并禁止系统多任务截屏预览';

  @override
  String get smartModePrivacyMaxApplied => '已开启极致隐私护盾';

  @override
  String get smartTopConsumers => '当前高流量消耗';

  @override
  String get smartTopConsumersEmpty => '暂无活跃流量记录';

  @override
  String get planName => '套餐名称';

  @override
  String subExpiringHoursWarning(Object hours) {
    return '套餐将在约 $hours 小时后到期，请及时续费以免断网。';
  }

  @override
  String subAlertNotificationTitle(Object profile) {
    return '$profile · 套餐提醒';
  }

  @override
  String get smartMultiWebTitle => '多网站连通与延迟检测';

  @override
  String get smartMultiWebRunning => '正在检测多个网站...';

  @override
  String get smartMultiWebDesc =>
      '同时测试 Google、YouTube、TikTok、ChatGPT、GitHub 与 Discord';

  @override
  String smartMultiWebSummary(Object ok, Object total, Object avgMs) {
    return '$ok/$total 个网站畅通 · 平均 ${avgMs}ms';
  }

  @override
  String get portalQuotaUsed => '已用流量';

  @override
  String get portalQuotaRemaining => '剩余流量';

  @override
  String get portalQuotaResetDay => '每月重置';

  @override
  String get portalSubLinkCopied => '已复制订阅链接到剪贴板';

  @override
  String get shizukuStatusTitle => '特权引擎 (ADB / Shizuku)';

  @override
  String get shizukuStateNotInstalled => '未安装 Shizuku';

  @override
  String get shizukuStateNotRunning => '已安装 Shizuku，但服务未运行';

  @override
  String get shizukuStateNoPermission => '需要授予 FlClash Shizuku 权限';

  @override
  String get shizukuStateReady => '就绪';

  @override
  String get shizukuStateActive => '正在通过热点共享 VPN';

  @override
  String get shizukuRequestPermission => '授予 Shizuku 权限';

  @override
  String get shizukuOpenApp => '打开 Shizuku 应用';

  @override
  String get tetherHotspotToggle => '开启 VPN Wi-Fi 热点';

  @override
  String get tetherHotspotToggleDesc => '未开启 VPN 时自动启动 VPN，转发热点流量并在断连时自动停止';

  @override
  String get tetherVpnRequired => '请先启动 VPN，然后再开启 Shizuku Wi-Fi 热点';

  @override
  String get tetherIncludeUsb => '包含 USB 与以太网共享';

  @override
  String get tetherIncludeUsbDesc => '同时通过 VPN 隧道共享 USB 或 USB-C 以太网设备';

  @override
  String get tetherBackendLabel => '当前模式';

  @override
  String get tetherBackendAdb => '内置 ADB（无需 Shizuku）';

  @override
  String get tetherBackendShizuku => 'Shizuku';

  @override
  String get tetherBackendNone => '请配对 ADB 或启动 Shizuku';

  @override
  String get adbTcpModeTitle => '保留 TCP 5555 端口（无 Wi-Fi 共享 4G）';

  @override
  String get adbTcpModeDesc => '开机后首次启动时保留本地端口，关闭 Wi-Fi 用 4G 也能随时启停热点';

  @override
  String adbTcpActiveBadge(Object port) {
    return 'TCP $port 就绪（关闭 Wi-Fi 共享 4G 可用）';
  }

  @override
  String get tetherFallbackSection => '备用局域网代理与 Root';

  @override
  String get hideTimeoutProxiesLabel => '隐藏超时节点';

  @override
  String get shizukuOptionalNote => '未安装 Shizuku — 使用无线 ADB 时无需安装';

  @override
  String get smartSharingTrafficSection => '网络共享与流量';

  @override
  String get tetherBackendRoot => '自动 Root (su)';

  @override
  String get quotaDailyBudgetLabel => '每日预算';

  @override
  String get adbDaemonReadyBadge => '后台守护就绪（关闭 Wi-Fi 共享 4G 持久可用）';

  @override
  String get tetherLegacyAndroidTitle => '检测到 Android 8–10 设备';

  @override
  String get tetherLegacyAndroidDesc =>
      '无线调试共享热点需要 Android 11+，请使用下方的 Root 模式或局域网代理共享。';

  @override
  String get oemOpenDeveloperOptions => '打开开发者选项';

  @override
  String get carrierProbeStatusZeroRated => '免流 SIM — 检测到可用定向包！';

  @override
  String get carrierProbeEmptyNodes => '当前配置暂无可分类节点';

  @override
  String get carrierPlanGenericZero => '通用免流 / Bug-Host';

  @override
  String networkAutoSwitched4gTip(String node, String delay) {
    return '已切至 4G 免流节点：$node ($delay)';
  }

  @override
  String networkAutoSwitchedWifiTip(String node, String delay) {
    return '已回到 Wi-Fi，恢复节点：$node ($delay)';
  }

  @override
  String get tetherConnectedClientsEmpty => '当前暂无设备连接到热点';

  @override
  String get carrierDoctorSectionTitle => 'SIM 卡与免流深度诊断 (7 项)';

  @override
  String get carrierDoctorSimTitle => '1. 4G/5G 信号与移动数据';

  @override
  String carrierDoctorSimOk(String carrier) {
    return '$carrier 移动网络正常在线';
  }

  @override
  String get carrierDoctorSimFail => '未检测到 4G/5G 移动网络，请开启移动数据。';

  @override
  String get carrierDoctorDataTitle => '2. 通用流量与免流通道';

  @override
  String get carrierDoctorDataGeneral => 'SIM 卡仍有通用高速流量，普通与免流节点均可使用';

  @override
  String carrierDoctorDataZeroRated(int count) {
    return '通用流量耗尽但检测到 $count 个免流通道畅通，请选择匹配 SNI 节点';
  }

  @override
  String get carrierDoctorDataBlocked => '所有探测目标均被拦截，请检查定向包或开关飞行模式换 IP';

  @override
  String get carrierDoctorDnsTitle => '3. 运营商 4G DNS 解析';

  @override
  String carrierDoctorDnsOk(int count) {
    return '4G DNS 解析正常 ($count 个服务器)';
  }

  @override
  String get carrierDoctorDnsFail =>
      '运营商 4G DNS 异常，FlClash 将自动通过 Fake-IP/DoH 绕过';

  @override
  String get carrierDoctorPortsTitle => '4. TLS 443 / HTTP 80 与劫持跳转';

  @override
  String get carrierDoctorPortsCaptive => '检测到运营商欠费/充值劫持页，请核对免流包状态';

  @override
  String carrierDoctorPortsTlsOk(int count) {
    return 'TLS 443 握手正常 ($count 个免流目标可用)';
  }

  @override
  String carrierDoctorPortsHttpOnly(int count) {
    return '仅 HTTP 80 畅通 ($count 个目标)，建议优先选择 80 端口 WS 节点';
  }

  @override
  String get carrierDoctorPortsBlocked => '4G 下 TLS 443 与 HTTP 80 均无响应';

  @override
  String get carrierDoctorSmoothTitle => '5. 免流流畅模式与 MTU';

  @override
  String carrierDoctorSmoothOn(int mtu) {
    return '已开启（拦截 QUIC 强制 TCP/TLS · MTU $mtu）';
  }

  @override
  String get carrierDoctorSmoothOff => '未开启 — 点击一键开启免流流畅模式';

  @override
  String get carrierDoctorApnTitle => '6. APN 代理与 IPv4 转换 (clatd)';

  @override
  String carrierDoctorApnProxyWarn(String proxy) {
    return '检测到旧版 APN HTTP 代理 ($proxy) — 点击重置为默认 APN';
  }

  @override
  String get carrierDoctorApnClatWarn =>
      'SIM 卡仅分配 IPv6 且缺少 IPv4 clatd 转换 — 点击重置默认 APN';

  @override
  String get carrierDoctorApnOk => 'APN 正常（支持 IPv4 且无旧代理）';

  @override
  String get carrierDoctorClockTitle => '7. 设备时间校准 (VMess / Trojan / TLS)';

  @override
  String carrierDoctorClockSkewWarn(int seconds) {
    return '设备时钟偏差 $seconds 秒 (> 90秒)，将导致 VMess/Trojan/TLS 拒连！点击校准日期和时间';
  }

  @override
  String carrierDoctorClockOk(int seconds) {
    return '时间准确（偏差 $seconds 秒 · 符合 90 秒限制）';
  }

  @override
  String get carrierDoctorClockUnknown => '暂未在 4G 响应中读取到服务器时间';

  @override
  String get tetherStrictKillSwitch => 'VPN 断开时自动关闭热点';

  @override
  String get tetherStrictKillSwitchDesc =>
      '关闭此项可在 VPN 断开时保留热点并阻断原始 4G 流量，VPN 恢复后自动重连';

  @override
  String get tetherClientControlTitle => '设备流量与限额';

  @override
  String get tetherClientNicknameLabel => '设备备注名';

  @override
  String get tetherClientNicknameHint => '例如：朋友的手机';

  @override
  String get tetherClientUsageToday => '今日已用流量';

  @override
  String get tetherClientOnlineTime => '今日在线时长';

  @override
  String get tetherClientTimeLimit => '每日时长限制（分钟）';

  @override
  String get tetherClientTimeLimitHint => '0 = 不限制';

  @override
  String get tetherClientDataLimit => '每日流量限制（MB）';

  @override
  String get tetherClientDataLimitHint => '0 = 不限制';

  @override
  String get tetherClientUnlimited => '不限制';

  @override
  String tetherClientMinutesShort(int minutes) {
    return '$minutes分钟';
  }

  @override
  String get tetherClientBlockToggle => '拉黑此设备';

  @override
  String get tetherClientBlockDesc => '断开并将该 MAC 地址拉入热点黑名单';

  @override
  String get tetherClientUnblockAndReset => '解除拉黑并重置今日用量';

  @override
  String get tetherClientBlockedBadge => '已拉黑';

  @override
  String get tetherClientReasonTime => '已达今日时长上限';

  @override
  String get tetherClientReasonData => '已达今日流量上限';

  @override
  String get tetherClientReasonManual => '已手动拉黑';

  @override
  String get tetherClientSaveLimits => '保存设备限额';

  @override
  String get tetherClientSavedTip => '已更新热点设备限额';

  @override
  String get tetherClientLimitNotice =>
      '限额断开与拉黑支持 Android 11+ 或 Root。单设备流量优先读取热点接口统计，否则按共享隧道总流量计算。';

  @override
  String tetherClientBlockedSection(int count) {
    return '已拦截设备 ($count)';
  }

  @override
  String get tetherClientHistorySection => '每日连接历史';

  @override
  String get tetherClientHistoryTitle => '热点设备连接历史';

  @override
  String get tetherClientHistoryEmpty => '暂无设备连接记录';

  @override
  String tetherClientHistoryViewAll(int days) {
    return '查看按日连接历史（$days 天）';
  }

  @override
  String get tetherClientHistoryClear => '清空历史';

  @override
  String get tetherClientHistoryCleared => '已清空热点连接历史';

  @override
  String get tetherClientTodayLabel => '今天';

  @override
  String get tetherClientYesterdayLabel => '昨天';

  @override
  String tetherClientDaySummary(String label, int devices, String data) {
    return '$label · $devices 台 · $data';
  }

  @override
  String tetherClientSessionsCount(int count) {
    return '$count 次连接';
  }

  @override
  String get speedtestNoNodes => '当前分组中没有可测速的节点';

  @override
  String speedtestBestBanner(String node, String mbps) {
    return '最快节点: $node ($mbps Mbps)';
  }

  @override
  String get speedtestSwitchAction => '切换';

  @override
  String speedtestSwitchedTip(String node, String mbps) {
    return '已切换至 $node ($mbps Mbps)';
  }

  @override
  String get speedtestQuarantinedTag => '已隔离';

  @override
  String get speedtestCurrentBadge => '当前';

  @override
  String get hotspotQrTitle => '热点二维码与 Wi-Fi 设置';

  @override
  String get hotspotQrDesc => '扫描二维码秒连 VPN 热点，或直接修改热点名称和密码';

  @override
  String get hotspotQrScanHint => '使用其他手机相机扫码即可连接 VPN 热点';

  @override
  String get hotspotCopyPassword => '复制密码';

  @override
  String get hotspotPasswordCopied => '已复制热点密码';

  @override
  String get hotspotSsidLabel => '热点名称 (SSID)';

  @override
  String get hotspotPasswordLabel => '热点密码（至少 8 位，留空为开放）';

  @override
  String get hotspotHiddenSsidToggle => '隐藏热点名称 (Hidden SSID)';

  @override
  String get hotspotSaveWifiConfig => '保存 Wi-Fi 设置';

  @override
  String get hotspotWifiSavedTip => '已更新热点 Wi-Fi 配置';

  @override
  String get hotspotSsidEmptyError => '热点名称不能为空';

  @override
  String get hotspotPasswordMinLenError => '密码需留空或为 8–63 位字符';

  @override
  String get hotspotSoftApUnsupported => '当前系统或权限状态暂不支持读取或修改热点配置';

  @override
  String get hotspotAutoTitle => '热点自动化与访客默认限额';

  @override
  String get hotspotAutoDesc => '新设备提醒与一键拉黑、访客限额、80% 预警、低电量保护及定时关闭';

  @override
  String get hotspotAutoNotifyNewClient => '新设备接入即时提醒';

  @override
  String get hotspotAutoNotifyNewClientDesc => '发现新设备连入热点时发送通知并附带“立即拉黑”按钮';

  @override
  String get hotspotAutoWarn80 => '达到 80% 时长或流量时预警';

  @override
  String get hotspotAutoWarn80Desc => '在设备因限额自动断网前提前发出通知';

  @override
  String get hotspotAutoGuestTimeLabel => '访客默认时长限制';

  @override
  String get hotspotAutoGuestDataLabel => '访客默认流量限制';

  @override
  String get hotspotAutoBatteryGuardLabel => '低电量保护（低于此电量自动停止）';

  @override
  String get hotspotAutoSleepTimerLabel => '定时自动关闭热点';

  @override
  String get hotspotAutoIdleStopLabel => '无设备连接自动停止（空闲）';

  @override
  String get hotspotAutoOff => '关闭';

  @override
  String hotspotAutoBatteryOption(int percent) {
    return '$percent%';
  }

  @override
  String hotspotAutoMbOption(int mb) {
    return '$mb MB';
  }

  @override
  String hotspotAutoMinOption(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String hotspotAutoSleepActiveUntil(String time) {
    return '将在 $time 自动停止';
  }

  @override
  String get hotspotAutoSavedTip => '已保存热点自动化设置';

  @override
  String get adbDiagTitle => '一键 ADB 与 Shizuku 诊断';

  @override
  String get adbDiagDesc => '检查无线调试配对、TCP 5555 守护进程、协议版本与 Shizuku 状态';

  @override
  String get adbDiagRun => '重新检测';

  @override
  String get adbDiagSdkRow => 'Android SDK 版本';

  @override
  String get adbDiagWifiRow => '已连接互联网 Wi-Fi';

  @override
  String get adbDiagPairedRow => '已配对无线调试';

  @override
  String get adbDiagDaemonRow => '后台共享守护进程';

  @override
  String get adbDiagContractRow => 'Helper 协议版本';

  @override
  String get adbDiagTcpRow => 'TCP 5555 端口就绪';

  @override
  String get adbDiagWirelessPortRow => 'mDNS 调试连接端口';

  @override
  String get adbDiagShizukuRow => 'Shizuku 服务与权限';

  @override
  String get adbDiagRootRow => 'Root (su) 权限';

  @override
  String get adbDiagRecReadyOffline =>
      '就绪 — 守护进程/TCP 5555 已保活，关闭 Wi-Fi 共享 4G 可正常使用。';

  @override
  String get adbDiagRecReadyWifi => '已在 Wi-Fi 下配对就绪 — 可直接开启 VPN 热点。';

  @override
  String get adbDiagRecReadyShizuku => '已授予 Shizuku 权限并就绪。';

  @override
  String get adbDiagRecReadyRoot => '已检测到可用的 Root 权限。';

  @override
  String get adbDiagRecNeedAndroid11 => '无线调试需要 Android 11+，请改用 Root 或局域网代理模式。';

  @override
  String get adbDiagRecNeedPair => '请开启自动发现通知并在无线调试设置中完成一次配对。';

  @override
  String get adbDiagRecNeedWifiOrTcp =>
      '重启手机后请在连接 Wi-Fi 时开启无线调试片刻以激活 TCP 5555，之后即可无 Wi-Fi 共享 4G。';

  @override
  String get adbDiagRecNeedToggle => '请在连接 Wi-Fi 时开关一次无线调试开关，以便识别端口。';

  @override
  String get tetherHistoryChart7dTitle => '近 7 天热点流量趋势';

  @override
  String get tetherHistoryTopDevicesTitle => '高频用量设备（近 7 天）';

  @override
  String get tetherHistoryExportJson => '导出 JSON';

  @override
  String get tetherHistoryImportJson => '导入 JSON';

  @override
  String get tetherHistoryExportCopied => '已复制热点规则与历史 JSON';

  @override
  String get tetherHistoryImportHint => '请粘贴导出的热点 JSON';

  @override
  String get tetherHistoryImportSuccess => '已成功导入热点规则与历史';

  @override
  String get tetherHistoryImportFailed => '无效或不支持的热点 JSON';

  @override
  String get addCurrentWifiSsid => '添加当前 Wi-Fi';

  @override
  String addedCurrentWifiSsidTip(String ssid) {
    return '已添加受信任 Wi-Fi：$ssid';
  }

  @override
  String get currentWifiSsidUnavailable =>
      '无法读取当前 Wi-Fi 名称（请先连接 Wi-Fi 并授予位置权限）';

  @override
  String get adbUsbDebugOfflineWarnTitle => '保持 USB 调试开启以在关闭 Wi-Fi 时使用 4G 共享';

  @override
  String get adbUsbDebugOfflineWarnDesc =>
      '在 Android 11+ 上，若关闭 USB 调试，断开 Wi-Fi 时系统会自动停止 ADB 并关闭 TCP 5555 端口。点此打开开发者选项并保持 USB 调试开启（无需连接数据线）。';

  @override
  String get adbDiagUsbDebugRow => 'USB 调试（断 Wi-Fi 时保活 TCP 5555）';

  @override
  String get adbDiagRecReadyNeedUsbDebug =>
      '当前可正常共享，但 USB 调试已关闭 — 关闭 Wi-Fi 后 Android 11+ 会停止 TCP 5555。请保持开启 USB 调试以支持无 Wi-Fi 共享 4G。';

  @override
  String get adbDiagRecNeedUsbDebugOffline =>
      '当前 Wi-Fi 与 USB 调试均已关闭，系统已停止 ADB/TCP 5555。请在开发者选项中开启 USB 调试，然后连接一次 Wi-Fi 并开启无线调试以激活 TCP 5555。';

  @override
  String get tetherHotspotStarting => '正在开启 VPN 热点...';

  @override
  String get tetherHotspotStopping => '正在关闭 VPN 热点...';

  @override
  String get tetherSystemHotspotOnWarnTitle => '系统热点已开启（尚未经过 VPN 保护）';

  @override
  String get tetherSystemHotspotOnWarnDesc => '点击立即将当前热点接入 VPN 通道并实时统计已连接设备。';

  @override
  String get tetherUpstreamRouteLabel => '防 IP 泄漏保护';

  @override
  String tetherUpstreamVpnLocked(String iface) {
    return '已锁定 VPN ($iface)';
  }

  @override
  String get tetherUpstreamHealing => '正在重连 VPN 通道...';

  @override
  String get tetherUpstreamVerifying => '正在校验 VPN 路由...';

  @override
  String get bankPrivacyHeroSafeTitle => '可安全打开银行应用';

  @override
  String get bankPrivacyHeroSafeDesc =>
      '开发者选项、USB 调试与无线调试已全部隐藏，银行与政务应用不会触发安全拦截。';

  @override
  String bankPrivacyHeroExposedTitle(int count) {
    return '仍有 $count 项调试状态开启';
  }

  @override
  String get bankPrivacyHeroExposedDesc => '开启开发者选项或调试模式时，部分银行、支付与政务应用可能会拒绝运行。';

  @override
  String get bankPrivacyChipDev => '开发者选项';

  @override
  String get bankPrivacyChipUsb => 'USB 调试';

  @override
  String get bankPrivacyChipWifi => '无线调试';

  @override
  String get bankPrivacyChipHidden => '已隐藏';

  @override
  String get bankPrivacyChipOn => '已开启';

  @override
  String get bankPrivacyControlSection => '隐藏模式与权限';

  @override
  String get bankPrivacyMasterToggleTitle => '为银行应用隐藏调试模式';

  @override
  String get bankPrivacyMasterToggleDescOff => '开启后按下方选定模式隐藏（自动保存当前配置以便恢复）';

  @override
  String get bankPrivacyMasterToggleDescOn => '调试状态已全面隐藏 — 随时关闭即可恢复原有开发者设置';

  @override
  String get bankPrivacyCopyAdbTitle => '复制电脑 ADB 授权命令';

  @override
  String get bankPrivacyCopyAdbCopied => '已复制 ADB 授权命令到剪贴板';

  @override
  String get bankPrivacyHotspotWarnTitle => 'VPN 热点正在运行中';

  @override
  String get bankPrivacyHotspotWarnDesc =>
      'Android 11+ 关闭 USB 调试会停止系统 ADB 后台，可能会暂停 VPN 热点，关闭隐藏模式即可恢复。';

  @override
  String get bankPrivacyFlagDevTitle => '开发者选项';

  @override
  String get bankPrivacyFlagUsbTitle => 'USB 调试';

  @override
  String get bankPrivacyFlagWifiTitle => '无线调试';

  @override
  String get bankPrivacyBankToolsSection => '银行应用分流与快捷磁贴';

  @override
  String get bankPrivacyBypassBankTitle => '一键让银行/支付应用绕过 VPN';

  @override
  String get bankPrivacyBypassBankDesc => '让银行和政务应用直连本地网络，避免海外 VPN IP 导致登录受限';

  @override
  String get bankPrivacyManageAccessTitle => '自定义应用分流名单';

  @override
  String get bankPrivacyTileTipTitle => '下拉控制中心快捷磁贴';

  @override
  String get bankPrivacyTileTipDesc => '下拉系统快捷设置 -> 编辑 -> 添加“隐藏开发者”磁贴，随时随地一键切换';

  @override
  String get bankPrivacyHotspotShortcutTitle => '使用银行前隐藏开发者模式';

  @override
  String get bankPrivacyHotspotShortcutDescSafe => '调试开关已全面隐藏 — 可安全打开银行应用';

  @override
  String bankPrivacyHotspotShortcutDescExposed(int count) {
    return '有 $count 项调试已开启 — 点击在打开银行前一键隐藏';
  }

  @override
  String get carrierProbeSupportedSimsLabel => '支持 SIM 运营商';

  @override
  String get carrierProbeSupportedSimsValue =>
      'Viettel · Vina · Mobi · Local · Wintel · Saymee · iTel · VNM · VNSKY';

  @override
  String get carrierPlanHttp80Open => 'HTTP 80 已开放 (KLVTLT / WebSocket)';

  @override
  String get carrierDoctorDataHttp80Only =>
      '主流量已耗尽，但 HTTP 80 (KLVTLT) 端口连通 — 请选择 WebSocket 80 / KLVTLT 节点';

  @override
  String get carrierDoctorPortsHttp80Klvtlt =>
      '仅 HTTP 80 (KLVTLT) 端口连通且 TLS 443 受阻 — 建议优先使用 WebSocket 80 端口节点';

  @override
  String get bankPrivacyHeroHotspotSafeTitle => '已隐藏开发者 · 保留 USB 调试';

  @override
  String get bankPrivacyHeroHotspotSafeDesc =>
      '已隐藏开发者选项与无线调试，同时保留 USB 调试以防 Wi-Fi VPN 热点中断（支持纯 4G/5G）。';

  @override
  String get bankPrivacyMasterToggleDescKeepHotspot =>
      '开发者选项已隐藏 · USB 调试保持开启以分享热点（严格银行仍可能拦截）';

  @override
  String get bankPrivacyModeKeepHotspotTitle => '保留 USB 调试 · VPN 热点模式';

  @override
  String get bankPrivacyModeKeepHotspotDesc =>
      '保持 USB 调试开启以便在 4G/5G 下共享热点，仅隐藏开发者选项与无线 ADB。注意：严格银行仍会检测 USB 调试。';

  @override
  String get bankPrivacyModeFullTitle => '全部隐藏 · 最严格银行检测';

  @override
  String get bankPrivacyModeFullDesc =>
      '同时关闭开发者选项、USB 调试与无线 ADB。恢复前会暂停 ADB Wi-Fi 热点。';

  @override
  String get bankPrivacyOfflineFullWarnTitle => '当前处于无 Wi-Fi 的 4G/5G 网络';

  @override
  String get bankPrivacyOfflineFullWarnDesc =>
      '关闭 USB 调试会在 Android 11+ 上停止 TCP 5555。若需再开热点请连 Wi-Fi 后恢复，或改用局域网代理。';

  @override
  String bankPrivacyBypassBankActiveDesc(int count) {
    return '已将 $count 个银行与钱包应用设为直连（已生效）';
  }

  @override
  String bankPrivacyBypassBankRemovedTip(int count) {
    return '已取消 $count 个银行应用的 VPN 绕过';
  }

  @override
  String get bankPrivacyBypassBankZeroDongNote =>
      '免流/零余额卡请保持关闭，并使用本地 VPN 节点联网。';

  @override
  String get bankPrivacyHeroDebugOnlyTitle => '已隐藏 2 项调试 · 银行就绪';

  @override
  String get bankPrivacyMasterToggleDescDebugOnly =>
      'USB 与无线调试已关闭（开发者选项保持开启）— 随时关闭开关即可恢复';

  @override
  String get bankPrivacyModeDebugOnlyTitle => '仅隐藏 2 项调试 · 保留开发者（默认）';

  @override
  String get bankPrivacyModeDebugOnlyDesc =>
      '关闭 USB 与无线调试以通过银行检测，同时保留开发者选项。恢复前将暂停 ADB 热点。';

  @override
  String get bankPrivacyHotspotCompatLabel => 'VPN 热点';

  @override
  String get bankPrivacyHotspotCompatReady => '可用（USB 调试开启）';

  @override
  String get bankPrivacyHotspotCompatPaused => '已暂停（USB 调试关闭）';

  @override
  String get bankPrivacyFlagUsbDescOn => '当前开启（用于开启 VPN 热点 · 打开银行前请关闭）';

  @override
  String get bankPrivacyFlagWifiDescOn => '当前开启（关闭即可向银行隐藏）';

  @override
  String get bankPrivacyFlagDevDescOn => '当前开启（关闭两项调试后多数银行均可放行）';

  @override
  String get bankPrivacyFlagHiddenDesc => '已关闭 · 已向银行应用隐藏';

  @override
  String bankPrivacyFlagToggledOffTip(String flag) {
    return '已关闭并隐藏：$flag';
  }

  @override
  String bankPrivacyFlagToggledOnTip(String flag) {
    return '已开启：$flag';
  }

  @override
  String get bankPrivacyQuickLaunchSection => '一键安全启动银行应用';

  @override
  String get bankPrivacyQuickLaunchEmpty => '暂未检测到已安装的银行与钱包应用';

  @override
  String get bankPrivacyQuickLaunchHint => '点击自动隐藏调试并直接打开应用';

  @override
  String bankPrivacyQuickLaunchMore(int count) {
    return '展开其余 $count 个银行应用';
  }

  @override
  String get bankPrivacyQuickLaunchLess => '收起银行应用列表';

  @override
  String bankPrivacyLaunchedTip(String app) {
    return '已隐藏调试 · 正在打开 $app';
  }

  @override
  String get bankPrivacyAutoRestoreTitle => '自动恢复调试计时器';

  @override
  String get bankPrivacyAutoRestoreOff => '关闭';

  @override
  String bankPrivacyAutoRestoreMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get bankPrivacyAutoRestoreDesc => '倒计时结束后自动重新开启调试，避免忘记恢复影响热点分享';

  @override
  String bankPrivacyAutoRestoreActiveDesc(int minutes) {
    return '约 $minutes 分钟后自动恢复（也可在通知栏点击一键恢复）';
  }

  @override
  String bankPrivacyAutoRestoreSetTip(String value) {
    return '自动恢复计时：$value';
  }

  @override
  String get tetherBankProxySection => '银行友好热点分享 (局域网代理 · 免 ADB)';

  @override
  String get tetherBankProxyToggleTitle => '通过 HTTP 代理分享 VPN (Allow LAN)';

  @override
  String get tetherBankProxyToggleDesc => '无需保持 USB 调试开启即可共享网络 — 与严格银行风控兼容';

  @override
  String get tetherBankProxyOpenSystemHotspot => '打开系统个人热点设置';

  @override
  String get tetherBankProxyHideDebugNow => '立即隐藏 2 项调试 (保持代理分享)';

  @override
  String get tetherBankProxyGuideTitle => '两步连接设置';

  @override
  String tetherBankProxyGuideDesc(String address) {
    return '开启系统热点 -> 在另一台设备的 Wi-Fi 代理中选择手动并填入：$address';
  }

  @override
  String get carrierCustomHostCaptiveWarn => 'HTTP 80 检测到运营商充值/门户重定向';

  @override
  String get dashboardCarrierBankTapProbe => '点击检测 SIM 套餐与测试 SNI 域名';

  @override
  String get bankPrivacyAuditSection => '银行应用启动前安全自检';

  @override
  String get bankPrivacyAuditFlagsTitle => 'USB 与无线调试';

  @override
  String get bankPrivacyAuditFlagsOk => '已隐藏 · 可安全打开银行应用';

  @override
  String bankPrivacyAuditFlagsWarn(int count) {
    return '已开启 $count 项调试 · 点击隐藏';
  }

  @override
  String get bankPrivacyAuditBypassTitle => '银行应用 VPN 绕过';

  @override
  String get bankPrivacyAuditBypassNone => '暂未检测到支持的银行应用';

  @override
  String bankPrivacyAuditBypassOk(int bypassed) {
    return '$bypassed 个银行应用已设为直连';
  }

  @override
  String bankPrivacyAuditBypassWarn(int bypassed, int total) {
    return '已绕过 $bypassed/$total 个 · 点击补全';
  }

  @override
  String get bankPrivacyAuditA11yTitle => '无障碍服务';

  @override
  String get bankPrivacyAuditA11yOk => '0 个第三方服务已启用 · 安全';

  @override
  String bankPrivacyAuditA11yWarn(int count, String names) {
    return '已启用 $count 个 ($names) · 严格银行可能提示风险';
  }

  @override
  String get bankPrivacyPinShortcutTooltip => '固定安全快捷方式到桌面';

  @override
  String get bankPrivacyManageCustomAppsTitle => '管理自定义安全应用';

  @override
  String get bankPrivacyManageCustomAppsDesc => '将其他应用加入一键隐藏调试启动列表';

  @override
  String get bankPrivacyManageCustomAppsSearchHint => '应用名称或包名';

  @override
  String get bankPrivacyManageCustomAppsEmpty => '未找到匹配的应用。';

  @override
  String get tetherBankProxyPacTitle => '自动代理配置 (PAC 地址)';

  @override
  String tetherBankProxyPacCopied(String url) {
    return '已复制 PAC 地址: $url';
  }

  @override
  String get tetherBankProxyPacQrTitle => 'PAC 配置二维码与说明';

  @override
  String get tetherBankProxyPacQrSubtitle => '客户端自动直连局域网与银行应用';

  @override
  String get tetherBankProxyPacQrDesc =>
      '在 iPhone/iPad (Wi-Fi → 配置代理 → 自动) 或电脑中填入此 PAC 地址，局域网与银行流量将自动直连。';

  @override
  String carrierCustomHostActiveTitle(String host) {
    return '当前 SNI 覆盖: $host';
  }

  @override
  String get carrierCustomHostActiveDesc => '点击恢复配置原有的 SNI / Host';

  @override
  String get carrierCustomHostApplyDesc =>
      '无损覆盖 TLS SNI / WS Host（保留 Reality 节点不变）';

  @override
  String get carrierCustomHostRevertedTip => '已恢复配置原有的 SNI / Host。';

  @override
  String get bankPrivacyGuardSection => '常驻银行防护与实时提醒';

  @override
  String get bankPrivacyGuardTitle => '状态栏常驻守护通知';

  @override
  String get bankPrivacyGuardDesc => '始终显示 USB 调试状态（点击即可隐藏/恢复），并在打开银行应用时自动弹出提醒';

  @override
  String get bankPrivacyGuardUsageTitle => '检测银行应用启动';

  @override
  String get bankPrivacyGuardUsageReady => '已启用 · 调试开启状态下进入银行/钱包应用时立即弹出快捷关闭提醒';

  @override
  String get bankPrivacyGuardUsageNeed => '点击授予使用情况访问权限（支持 ADB 自动授权或打开设置）';

  @override
  String get bankPrivacyGuardUsageNeedGuard => '已授予应用使用访问权限 — 点击开启状态栏持续守护提醒';

  @override
  String get bankPrivacyGuardNotifPermTitle => '需要通知权限';

  @override
  String get bankPrivacyGuardNotifPermDesc => '点击打开应用详情并允许 FlClash 发送通知';

  @override
  String get bankPrivacyGuardNeedSecureDesc => '请同时授予下方一次性安全设置权限，以便点击通知直接关闭调试';

  @override
  String get coreMemoryMode => '核心内存上限';

  @override
  String get coreMemoryModeDesc => '设置 Go 运行时软内存上限，减少 Android 后台杀进程';

  @override
  String get coreMemoryModeLow => '低内存 (96 MB)';

  @override
  String get coreMemoryModeBalanced => '均衡 (160 MB)';

  @override
  String get coreMemoryModeMaximum => '性能 (无限制)';

  @override
  String get resetCellularIpTitle => '快速重置 4G/5G IP';

  @override
  String get resetCellularIpDesc =>
      '通过 Shizuku / ADB / Root 开关飞行模式约 3 秒刷新 4G/5G 运营商 IP（开热点时改为切换移动数据）';

  @override
  String get resetCellularIpRunning => '正在重置 4G/5G IP...';

  @override
  String get resetCellularIpDone => '已重新连接移动数据并刷新网络套接字。';

  @override
  String get resetCellularIpNeedPrivilege => '请先在热点共享中心启用 Shizuku 或无线调试配对。';

  @override
  String get resetCellularIpFailed => '无法在此设备上自动切换移动数据。';

  @override
  String get resetCellularIpConfirmDesc =>
      '将短暂开关飞行模式约 3 秒以获取新的 4G/5G 运营商 IP 并刷新活动连接；开启热点或通过 Wi-Fi 使用无线调试时将自动改为切换移动数据。注意：开启 VPN 时，VPN 出口 IP 仅在切换代理节点时变化。';

  @override
  String get resetCellularIpModeAirplane => '飞行模式';

  @override
  String get resetCellularIpModeData => '移动数据';

  @override
  String resetCellularIpChanged(String mode, String before, String after) {
    return '4G/5G IP 已更换 ($mode): $before -> $after';
  }

  @override
  String resetCellularIpUnchanged(String mode, String ip) {
    return '已切换 $mode，但运营商仍分配原 IP ($ip)，请几秒后重试。';
  }

  @override
  String resetCellularIpReconnected(String mode, String ip) {
    return '4G/5G 已重连 ($mode): $ip';
  }

  @override
  String resetCellularIpReconnecting(String mode) {
    return '已切换 $mode，正在等待 4G/5G 重新接入，请检查信号后再试。';
  }

  @override
  String resetCellularIpWifiActive(String mode) {
    return '当前正在使用 Wi-Fi，已切换 $mode；请先关闭 Wi-Fi 以查看并刷新 4G/5G IP。';
  }

  @override
  String get resetCellularIpDataOff => '移动数据已关闭，请先开启 4G/5G 再重置 IP。';

  @override
  String get resetCellularIpAirplaneOn => '当前处于飞行模式，请先关闭后再重置 4G/5G IP。';

  @override
  String get dashboardMoveUp => '上移';

  @override
  String get dashboardMoveDown => '下移';

  @override
  String vpnAddress(Object family) {
    return '$family 地址（CIDR）';
  }

  @override
  String invalidVpnAddress(Object family) {
    return '请输入有效的 $family 地址和前缀。';
  }

  @override
  String get vpnAddressHint => '自定义地址需避开 fake-ip 范围。';

  @override
  String get vpnAddressSpace4 => '地址和 DNS（+1）须为可用主机地址';

  @override
  String get vpnAddressSpace6 => 'DNS（+1）超出网段';

  @override
  String get updateInstallPermissionRequired => '需要授权';

  @override
  String get updateInstallPermissionDesc =>
      'FlClash 还没有安装应用的权限，系统会拦下这次更新。请在系统设置中为 FlClash 打开“安装未知应用”，然后回来安装更新。';

  @override
  String systemProxyFailed(Object reason) {
    return '系统代理设置失败：$reason';
  }

  @override
  String get decoyEvasionSection => '抗 DPI（诱饵 SNI 与 TLS 分片）';

  @override
  String get decoyEvasionFooter =>
      'Android 使用免 Root 的 decoy222，Windows 使用免管理员的 TransmitFile。自带 spoof 参数的节点会保留原有诱饵设置。';

  @override
  String get autoDecoySniTitle => '自动诱饵 SNI (decoy222)';

  @override
  String get autoDecoySniDesc =>
      '当节点服务器域名与 TLS SNI 不同时，自动发送短 TTL 诱饵 TLS ClientHello';

  @override
  String get autoDecoySniEnabledTip => '已开启自动诱饵 SNI';

  @override
  String get autoDecoySniDisabledTip => '已关闭自动诱饵 SNI';

  @override
  String get tlsFragmentTitle => 'TLS ClientHello 分片';

  @override
  String get tlsFragmentDesc => '对未使用诱饵的 TCP TLS 节点拆分 TLS ClientHello 记录';

  @override
  String get tlsFragmentEnabledTip => '已开启 TLS ClientHello 分片';

  @override
  String get tlsFragmentDisabledTip => '已关闭 TLS ClientHello 分片';

  @override
  String get customDecoySniLabel => '手动诱饵 SNI';

  @override
  String get decoyTtlLabel => '诱饵 TTL';

  @override
  String get decoyTtlHint => '自动 (0) 或 1-255';

  @override
  String get decoyTtlInvalidTip => '请输入 0（自动）到 255 之间的 TTL';

  @override
  String get decoyManualApply => '应用抗 DPI';

  @override
  String get decoyManualReset => '重置';

  @override
  String get decoyManualAppliedTip => '已应用手动诱饵 SNI 与 TTL';

  @override
  String get decoyManualClearedTip => '已清除手动诱饵 SNI 与 TTL';

  @override
  String get decoyTtlNeedsSniTip => '已保存诱饵 TTL。请开启自动诱饵 SNI 或填写手动诱饵 SNI 以生效。';

  @override
  String get decoyMethodLabel => '诱饵方式 (Decoy)';

  @override
  String get decoyMethodHello => 'decoy222 (精简 Hello)';

  @override
  String get decoyMethodSwap => 'Swap (完整 ClientHello)';

  @override
  String get decoyMethodGet => 'HTTP GET';

  @override
  String get decoyMethodPost => 'HTTP POST';

  @override
  String get allowBypassDesc =>
      '启用 IPv6 时允许系统应用直连原网络（VoWiFi、认证门户），并非银行应用分流 · 重启 VPN';

  @override
  String get subAutoLaunch => '登录后自动启动以立即就绪 · 即时';

  @override
  String get subSilentLaunch => '静默启动到系统托盘不弹窗口 · 即时';

  @override
  String get subAutoRun => '打开应用时自动连接 VPN · 即时';

  @override
  String get subMinimizeOnExit => '关闭窗口后继续后台保持 VPN · 即时';

  @override
  String get subExcludeRecents => '从最近任务列表隐藏应用保护隐私 · 即时';

  @override
  String get subNotificationStop => '在通知栏直接显示停止 VPN 按钮 · 即时';

  @override
  String get subAllowLan => '向局域网设备开放 HTTP/SOCKS5 代理 · 即时';

  @override
  String get subExternalController => '开放本地 REST API 供外部面板调用 · 即时';

  @override
  String get subExternalControllerCors => '允许网页仪表盘跨域调用本地 API · 即时';

  @override
  String get subAuthentication => '为本地代理端口启用账号密码验证 · 即时';

  @override
  String get subTrafficUsage => '在 SQLite 中深度记录应用/域名/节点流量 · 即时';

  @override
  String get subFindProcess => '识别流量所属应用用于分流与统计 · 即时';

  @override
  String get subAutoCloseConnections => '切换节点时立即断开旧连接避免卡顿 · 即时';

  @override
  String get subOnlyStatisticsProxy => '轻量每日统计仅计入代理流量 · 即时';

  @override
  String get subCheckCertificate => '严格校验 TLS 证书防止劫持 · 即时';

  @override
  String get subAppendSystemDns => '追加系统 DNS 作为备用（可能泄露查询） · 约 2 秒';

  @override
  String get subOpenLogs => '记录核心诊断日志便于排查问题 · 即时';

  @override
  String get subUnifiedDelay => '去除 TLS 握手耗时测量更真实的延迟 · 即时';

  @override
  String get subTcpConcurrent => '并发连接解析出的全部 IP 以提速 · 即时';

  @override
  String get subVpnEnable => '通过 Android VPN 隧道接管流量 · 重启 VPN';

  @override
  String get subTunEnable => '创建虚拟网卡接管全部应用和游戏 · 即时';

  @override
  String get subVpnSystemProxy => '在 VPN 中同时声明系统 HTTP 代理 · 重启 VPN';

  @override
  String get subDesktopSystemProxy => '为浏览器和常用软件设置系统代理 · 即时';

  @override
  String get subVpnIpv6 => '在 VPN 内开启 IPv6（免流 4G 建议关闭） · 重启 VPN';

  @override
  String get subDnsHijacking => '劫持 53 端口 DNS 防止泄露 · 重启 VPN';

  @override
  String get subBypassPrivateRoute => '保持局域网设备（路由器、打印机）直连 · 约 2 秒';

  @override
  String get subPacMode => '使用 PAC 脚本控制浏览器分流 · 即时';

  @override
  String get subDisableKeepAlive => '关闭 TCP 保活心跳（省电但可能更易断连） · 即时';

  @override
  String get hubTitle => '中心';

  @override
  String get hubUtilitiesSection => '常用场景工具';

  @override
  String get hubShareAndPrivilegesSection => 'Sharing & System Privileges';

  @override
  String get hubEssentialsSection => '常用设置';

  @override
  String get hubAdvancedSection => '核心与高级';

  @override
  String get expertModeTitle => '专家模式';

  @override
  String get expertModeDesc => '显示 TUN、DNS、Hosts、MITM、规则、请求与日志';

  @override
  String get expertBadgeLabel => '专家';

  @override
  String get networkOptimizeTitle => '网络优化与抗 DPI';

  @override
  String get networkOptimizeSubtitle => '网络模式、Decoy SNI、4G 助手与去广告';

  @override
  String get networkModeSection => '网络模式（三选一）';

  @override
  String get networkModeStandardTitle => '标准';

  @override
  String get networkModeStandardDesc => '保留配置文件默认路由、MTU、IPv6 与 DNS · 约 2 秒';

  @override
  String get networkModeStandardTip => '已切换为标准模式';

  @override
  String get networkMode4gTitle => '4G 与免流 SIM';

  @override
  String get networkModeSpeedTitle => 'Wi-Fi 与 PC 加速';

  @override
  String dpiStrategyReadout(int decoy, int fragment, int plain) {
    return '$decoy 个伪装 · $fragment 个分片 · $plain 个直连/HTTP';
  }

  @override
  String get dpiAdvancedSection => '高级 DPI 选项';

  @override
  String get dpiDecoySniHint => '面向运营商的伪装 SNI（不同于发往服务器的真实 SNI）';

  @override
  String get realSniOverrideHint => '发往 VPN 服务器的真实 SNI（用于免流套餐）';

  @override
  String get carrierAssistantTitle => '4G 免流助手';

  @override
  String get carrierAssistantDesc => '7 项 SIM 体检、免流 Host 测试与真实 SNI 覆盖';

  @override
  String get adbSetupTitle => '系统权限';

  @override
  String get adbSetupDesc => '一次配对即可免 Root 使用 Wi-Fi 共享与银行保护';

  @override
  String get privilegeOverviewSection => 'Active privilege level';

  @override
  String get privilegeModeRoot => 'Root (su) · Full access';

  @override
  String get privilegeModeAdb => 'Built-in ADB · Android 11+';

  @override
  String get privilegeModeShizuku => 'Shizuku · Android 11+';

  @override
  String get privilegeModeBasic => 'Standard (No privilege)';

  @override
  String get privilegeModeRootDesc =>
      'Works even with USB Debugging & Developer Options OFF (supports Android 10+)';

  @override
  String get privilegeModeAdbDesc =>
      'Unlocks transparent Hotspot VPN, 4G IP reset & Bank auto-grant without Root';

  @override
  String get privilegeModeShizukuDesc =>
      'Unlocks transparent Hotspot VPN, 4G IP reset & Bank auto-grant via Shizuku';

  @override
  String get privilegeModeBasicDesc =>
      'VPN core, 4G 0đ optimization & Proxy LAN (IP:7890) work out of the box';

  @override
  String get privilegeCheckRootTitle => 'Check / Request Root (su)';

  @override
  String get privilegeCheckRootGranted => 'Root access confirmed (su uid=0)';

  @override
  String get privilegeCheckRootDenied =>
      'Root (su) not available on this device';

  @override
  String get privilegeUnlocksSection => 'Unlocked capabilities';

  @override
  String get privilegeCapHotspotTitle => 'Transparent Hotspot VPN';

  @override
  String get privilegeCapHotspotRoot =>
      'Ready via Root (testtun + iptables, Android 10+)';

  @override
  String get privilegeCapHotspotAdb =>
      'Ready via ADB / Shizuku (testtun, Android 11+)';

  @override
  String get privilegeCapHotspotLocked =>
      'Needs Root or ADB/Shizuku (Proxy LAN still works)';

  @override
  String get privilegeCapIpResetTitle => 'Auto 4G/5G IP Reset';

  @override
  String get privilegeCapIpResetRoot =>
      'Ready via Root (real Airplane Mode, no USB Debug needed)';

  @override
  String get privilegeCapIpResetAdb =>
      'Ready via ADB / Shizuku (Mobile Data / Airplane cycle)';

  @override
  String get privilegeCapIpResetLocked => 'Needs Root, ADB or Shizuku';

  @override
  String get privilegeCapBankTitle => 'Auto Bank Privacy Stealth';

  @override
  String get privilegeCapBankReady => 'Ready (WRITE_SECURE_SETTINGS granted)';

  @override
  String get privilegeCapBankAutoGrant =>
      'Can auto-grant in 1 tap via Root / ADB / Shizuku';

  @override
  String get privilegeCapBankLocked =>
      'Needs 1-time ADB, Shizuku or Root grant';

  @override
  String get privilegeCapClientsTitle => 'Hotspot MAC Block & Quotas';

  @override
  String get privilegeCapClientsRoot =>
      'Ready via Root (iptables MAC block + SoftAP)';

  @override
  String get privilegeCapClientsAdb =>
      'Ready via ADB / Shizuku (SoftAP block & time/MB quotas)';

  @override
  String get privilegeCapClientsLocked => 'Needs Root or ADB/Shizuku';

  @override
  String get privilegeAdbCollapsedTitle =>
      'Wireless ADB Setup (Optional with Root)';

  @override
  String get privilegeAdbCollapsedDesc =>
      'Root is already active — expand only if you also want ADB fallback';

  @override
  String get tetherModeLabel => 'Share mode';

  @override
  String get tetherModeAutoTesttun => 'Auto (Root testtun)';

  @override
  String get tetherModeAdbShizuku => 'ADB / Shizuku (testtun)';

  @override
  String get tetherModeRootIptables => 'Root (iptables)';

  @override
  String get tetherModeProxyLan => 'Proxy LAN (IP:7890)';

  @override
  String get tetherModeAutoTesttunDesc =>
      'Full transparent Hotspot via Root with client counter, MAC block & quotas';

  @override
  String get tetherModeAdbShizukuDesc =>
      'Transparent Hotspot without Root (Android 11+)';

  @override
  String get tetherModeRootIptablesDesc =>
      'Lightweight iptables NAT sharing — works on Android 10+ without USB Debugging';

  @override
  String get tetherModeProxyLanDesc =>
      'No privilege needed — connect devices via HTTP/SOCKS5 proxy';

  @override
  String get hotspotBandLabel => 'AP band';

  @override
  String get hotspotBand2Ghz => '2.4 GHz (Wide compatibility)';

  @override
  String get hotspotBand5Ghz => '5 GHz (High speed)';

  @override
  String get hotspotBandDual => '2.4 & 5 GHz (Dual-band)';

  @override
  String get hotspotBand6Ghz => '6 GHz (Wi-Fi 6E)';

  @override
  String get hotspotSecurityLabel => 'Security';

  @override
  String get hotspotSecurityWpa2 => 'WPA2-Personal';

  @override
  String get hotspotSecurityWpa2Wpa3 => 'WPA2 / WPA3-Personal';

  @override
  String get hotspotSecurityWpa3 => 'WPA3-Personal';

  @override
  String get hotspotWifi6Title => 'Wi-Fi 6 (802.11ax)';

  @override
  String get hotspotWifi6Desc =>
      'Faster throughput and lower latency for Wi-Fi 6 devices';

  @override
  String get privilegeAutoGrantAllTitle =>
      'Auto-grant special permissions (1-tap)';

  @override
  String get privilegeAutoGrantAllDesc =>
      'Grants WRITE_SECURE_SETTINGS & Usage Access via Root / ADB / Shizuku';

  @override
  String get privilegeAutoGrantDone =>
      'Special permissions are already granted';

  @override
  String get privilegeCapSoftApTitle => 'Hotspot SSID, 2.4/5GHz Band & Wi-Fi 6';

  @override
  String get privilegeCapSoftApReady =>
      'Ready (Root · ADB · Shizuku · Android 11+)';

  @override
  String get privilegeCapSoftApLocked =>
      'Requires Root, ADB or Shizuku on Android 11+';

  @override
  String get privilegeCapMitmCaTitle => 'Install MITM System CA Certificate';

  @override
  String get privilegeCapMitmCaRoot => 'Ready (Root only · Expert mode)';

  @override
  String get privilegeCapMitmCaLocked =>
      'Root (su) only — ADB / Shizuku cannot install System CA';

  @override
  String get privilegeAndroidPermsSection => 'Android system permissions';

  @override
  String get privilegePermGranted => 'Granted';

  @override
  String get privilegePermMissing => 'Missing';

  @override
  String get privilegePermBatteryTitle => 'Unrestricted battery';

  @override
  String get privilegePermBatteryDesc =>
      'Keeps VPN, auto-failover, Hotspot & Bank guard alive in background';

  @override
  String get privilegePermNotifTitle => 'Notifications';

  @override
  String get privilegePermNotifDesc =>
      'Fastest node button, Bank alerts, 6-digit ADB pair & unknown guest alerts';

  @override
  String get privilegePermUsageTitle => 'Usage access (Bank alerts)';

  @override
  String get privilegePermUsageDesc =>
      'Detects when you open a banking app to warn or auto-hide Debugging';

  @override
  String get privilegePermLocationTitle => 'Location (Wi-Fi SSID)';

  @override
  String get privilegePermLocationDesc =>
      'Only needed for Auto-VPN by Wi-Fi network name (SSID)';

  @override
  String get privilegePermOtaTitle => 'Install unknown apps (OTA)';

  @override
  String get privilegePermOtaDesc =>
      'Lets FlClash install in-app OTA APK updates directly';

  @override
  String get privilegePermOemBgTitle => 'OEM background protection';

  @override
  String get privilegePermOemBgDesc =>
      'Prevent manufacturer battery killer from stopping VPN or Hotspot';

  @override
  String get tetherLanAndPermissions => '局域网代理与权限';

  @override
  String get bankAdvancedFlagsSection => '隐藏级别与系统标志';

  @override
  String get bankQuickTileHint => '提示：将银行保护磁贴添加到快捷设置，转账前一键切换。';

  @override
  String get networkDoctorTitle => '网络医生';

  @override
  String get networkDoctorDesc => '健康分、一键修复、测速、泄漏与安全检测';

  @override
  String get serviceUnlockCheckTitle => '检测网页与流媒体解锁';

  @override
  String get serviceUnlockCheckDesc => '测试 Google、YouTube、ChatGPT 等连通性';

  @override
  String get privacySafetyTitle => '隐私与安全';

  @override
  String get privacySafetyDesc => '隐藏 IP、防截屏、单设备保护与防泄漏开关';

  @override
  String get singleDeviceGuardLockedTip => '单设备保护开启时已锁定，防止自动切换 IP。';

  @override
  String get singleDeviceGuardDisabledTip => '已关闭单设备保护并恢复先前设置。';

  @override
  String get trafficLiveTab => '实时';

  @override
  String get trafficHistoryTab => '历史';

  @override
  String get trafficRecordingTitle => '流量记录级别';

  @override
  String get trafficTierLightTitle => '级别 1 · 轻量每日汇总';

  @override
  String get trafficTierLightDesc => '极低功耗，用于每日徽标与 30 天用量预测';

  @override
  String get trafficTierDeepTitle => '级别 2 · SQLite 深度统计';

  @override
  String get trafficTierDeepDesc => '按应用/域名/节点记录代理与直连总流量';

  @override
  String get trafficSourceLiveHint => '当前会话实时统计，退出后清零';

  @override
  String get trafficSourceHistoryHint => '来源：SQLite（代理 + 直连）与 30 天预测';

  @override
  String get proxySettingsTitle => '代理设置';

  @override
  String get autoFailoverLockedLabel => '自动切换已锁定';

  @override
  String get autoFailoverOnLabel => '自动切换已开启';

  @override
  String get accessQuickExcludeBanks => '一键排除越南银行应用';

  @override
  String get quickControlTitle => '快捷控制';

  @override
  String get quickControlDpiTitle => '网络与 DPI';

  @override
  String get quickControlHotspotTitle => '热点共享';

  @override
  String get quickControlHotspotLanTitle => '热点与 LAN';

  @override
  String get quickControlBankTitle => '银行保护';

  @override
  String get quickControlDoctorTitle => '网络诊断';

  @override
  String get modeExplainRule => '智能分流：本地与局域网直连，其余走 VPN';

  @override
  String get modeExplainGlobal => '全部流量经由所选节点（适合免流 SIM）';

  @override
  String get modeExplainDirect => '所有连接直连原网络，不经过 VPN 节点';

  @override
  String get onboardingTitle => '3 步快速开始';

  @override
  String get onboardingStep1Title => '1. 添加配置、Portal 或 WARP Free';

  @override
  String get onboardingStep2Title => '2. 选择 4G 免流或标准模式';

  @override
  String get onboardingStep3Title => '3. 点击上方连接按钮';

  @override
  String get trayAutoDecoySni => '自动 Decoy SNI';

  @override
  String get trayAllowLan => '局域网代理';

  @override
  String get profileSubDetails => '套餐、倒计时与每日预算';

  @override
  String get decoyMethodHex => 'hex（自定义原始十六进制载荷）';

  @override
  String get dpiHexPayloadLabel => '十六进制诱饵载荷';

  @override
  String get dpiHexInvalidTip => '十六进制载荷必须为偶数长度且大于 5 字节。';

  @override
  String get dpiDropModeLabel => '诱饵丢包方式';

  @override
  String get dpiDropModeAuto => '自动（按跳数 TTL / 回退）';

  @override
  String get dpiDropModeIpOpt => 'IP 选项（IPv4 头部）';

  @override
  String get dpiDropModeMd5 => 'TCP MD5 签名';

  @override
  String get dpiPresetRowLabel => 'DPI 分片快捷预设';

  @override
  String get dpiPresetFastMerge => '极速 0ms（合并）';

  @override
  String get dpiPresetBalanced => '均衡（50-100B）';

  @override
  String get dpiPresetAggressive => '强力（10-20B + 原始 TCP）';

  @override
  String get dpiRawTcpSplitTitle => '原始 TCP 分片（非 TLS HTTP/WS）';

  @override
  String get dpiRawTcpSplitDesc => '对明文 80 端口 HTTP/WS 及 Snell 节点拆分首个 TCP 写入';

  @override
  String get dpiFragmentLengthLabel => '分片长度（字节）';

  @override
  String get dpiFragmentIntervalLabel => '分片间隔（毫秒）';

  @override
  String get smartGroupUpgradeTitle => '自动升级为 Smart 分组（并行竞速）';

  @override
  String get smartGroupUpgradeDesc =>
      '将 url-test 与 fallback 升级为 Smart，支持跨 IP 错峰并行竞速';

  @override
  String get smartGroupUpgradeLockedDesc => '单设备保护开启时自动停用，以保持单节点会话隔离';

  @override
  String get smartGroupUpgradeEnabledTip => '已开启 Smart 分组自动升级与错峰并行竞速。';

  @override
  String get smartGroupUpgradeDisabledTip => '已关闭 Smart 分组自动升级。';

  @override
  String get warpModeSheetTitle => '选择 Cloudflare WARP 模式';

  @override
  String get warpModeSheetSubtitle => '传输协议与抗封锁模式';

  @override
  String get warpModeWireguardTitle => '标准 WireGuard';

  @override
  String get warpModeWireguardDesc => '速度最快、兼容性最佳的 UDP 隧道';

  @override
  String get warpModeAmneziaTitle => 'AmneziaWG（抗 UDP DPI）';

  @override
  String get warpModeAmneziaDesc => '握手前注入随机垃圾包，绕过运营商 UDP 特征封锁';

  @override
  String get warpModeMasqueTitle => 'MASQUE（HTTP/3 + H2 443）';

  @override
  String get warpModeMasqueDesc => '伪装为 HTTPS 443 并提供 HTTP/2 TCP 回退，适应严格防火墙';

  @override
  String get ipHunterSectionTitle => '4G/免流 IP 自动猎手';

  @override
  String get ipHunterSectionFooter => '最多自动轮换 10 轮蜂窝 IP（3s–300s 退避），直至命中目标前缀。';

  @override
  String get ipHunterCurrentIpLabel => '当前 4G IP';

  @override
  String get ipHunterPrefixesLabel => '目标 IP 前缀';

  @override
  String get ipHunterRootRadioTitle => 'Root 重启基带（不断热点/Wi-Fi）';

  @override
  String get ipHunterRootRadioDesc =>
      '仅重启 com.android.phone（UID 1001），不中断 Wi-Fi、蓝牙或热点';

  @override
  String get ipHunterAirplaneModeTitle => '使用飞行模式回退';

  @override
  String get ipHunterAirplaneModeDesc => '关闭仅切换移动数据；开启则通过 ADB/Shizuku 开关飞行模式';

  @override
  String get ipHunterStartButton => '开始搜寻 IP';

  @override
  String get ipHunterStopButton => '立即停止';

  @override
  String get ipHunterIdleStatus => '空闲';

  @override
  String ipHunterRunningStatus(int round, int maxRounds) {
    return '正在搜寻第 $round/$maxRounds 轮...';
  }

  @override
  String ipHunterWaitingStatus(int round, int maxRounds, int seconds) {
    return '第 $round/$maxRounds 轮 · $seconds 秒后重试';
  }

  @override
  String ipHunterMatchedStatus(String prefix) {
    return '已命中前缀 $prefix';
  }

  @override
  String get ipHunterNeedPrivilegeShort => '需要 ADB / Shizuku / Root';

  @override
  String get ipHunterEmptyPrefixesTip =>
      '请至少输入一个目标 IP 前缀（如 10.;100.64.;171.224.）。';

  @override
  String ipHunterMatchedTip(String ip, String prefix) {
    return '已获取目标 4G IP：$ip（匹配前缀 $prefix）。';
  }

  @override
  String get ipHunterNeedPrivilegeTip =>
      '请启用无线 ADB、Shizuku 或 Root 权限以自动切换 4G IP。';

  @override
  String ipHunterExhaustedTip(int maxRounds) {
    return '已尝试 $maxRounds 轮仍未命中目标前缀。';
  }

  @override
  String get oomGuardRootTitle => 'Root 防 LMK 杀后台';

  @override
  String get oomGuardRootDesc =>
      '亮屏时将 oom_score_adj 保持为 -1000 以防系统杀掉 VPN 核心（仅偏移时写入，不刷 Magisk 日志）';

  @override
  String get autoVpnStandbyOnWifi => 'Wi-Fi 下零路由待机 (Always-On)';

  @override
  String get autoVpnStandbyOnWifiDesc =>
      '回到可信 Wi-Fi 时保持无默认路由的待机 VPN 会话而非彻底关闭服务，切回流量时即时恢复';

  @override
  String get proxyGroupHighTimeoutTip => '此分组超时节点较多 — 点击重新测速';

  @override
  String get certPinSha256 => 'TLS 证书固定 (SHA-256)';

  @override
  String get certPinInvalidDesc =>
      '请输入有效的 64 位十六进制 SHA-256 指纹（支持冒号分隔或 sha256: 前缀）。';

  @override
  String vpnAddressOverlapsFakeIp(String pool) {
    return '与 Fake-IP 地址池 ($pool) 重叠。';
  }

  @override
  String get tetherModeSelectorTitle => '选择共享模式';

  @override
  String get tetherModeWifiTransparentTitle => '透明 Wi-Fi 共享 (ADB / Shizuku)';

  @override
  String get tetherModeWifiTransparentDesc => '其他设备连接热点即自动走 VPN，无需任何代理设置';

  @override
  String get tetherModeWifiRootTitle => '全权限 Wi-Fi 共享 (Root)';

  @override
  String get tetherModeWifiRootDesc => '通过 Root (su) 进行系统级热点 VPN 共享';

  @override
  String get tetherModeProxyTitle => '局域网代理共享 (无需 Root/ADB)';

  @override
  String get tetherModeProxyDesc => '通过普通 Wi-Fi 或热点共享 HTTP/SOCKS5 代理';

  @override
  String get tetherBadgeReady => '已就绪';

  @override
  String get tetherBadgeAlwaysReady => '随时可用';

  @override
  String get tetherBadgeActive => '共享中';

  @override
  String get tetherBadgeNeedAdb => '需要 ADB / Shizuku';

  @override
  String get tetherBadgeNeedRoot => '需要 Root (su) 权限';

  @override
  String get tetherBadgeNeedAndroid11 => '需要 Android 11+';

  @override
  String get tetherGuideAdbTitle => 'ADB / Shizuku 授权指南';

  @override
  String get tetherGuideAdbLockedTitle => '无线 ADB 或 Shizuku 尚未就绪';

  @override
  String get tetherGuideAdbSteps =>
      '1. 在开发者选项中开启无线调试。\n2. 点击开启 6 位配对码通知并输入配对码（或在下方手动输入）。\n3. 开启保持 TCP 5555 端口（保持 USB 调试开启），关闭 Wi-Fi 也能共享 4G。';

  @override
  String tetherGuideAdbReadyBadge(String backend) {
    return '已连接 ($backend)';
  }

  @override
  String get tetherGuideAdbManage => '打开完整权限与诊断';

  @override
  String get tetherGuideLegacyTitle => '此模式需要 Android 11 及以上';

  @override
  String get tetherGuideLegacyDesc =>
      'Android 10 及以下不支持原生无线 ADB，请在下方切换至 Root 热点或局域网代理。';

  @override
  String get tetherGuideSwitchToRoot => '切换至 Root 热点';

  @override
  String get tetherGuideSwitchToProxy => '切换至局域网代理';

  @override
  String get tetherGuideRootTitle => 'Root (su) 权限与路由模式';

  @override
  String get tetherGuideRootLockedTitle => '尚未授予 FlClash Root (su) 权限';

  @override
  String get tetherGuideRootSteps =>
      '1. 确认设备已安装 Magisk、KernelSU 或 APatch。\n2. 点击下方立即申请 Root 权限并选择允许。\n3. KernelSU / APatch 用户请在管理器中为 FlClash 开启超级用户权限后重新检测。';

  @override
  String get tetherGuideRootRequestBtn => '立即检测并申请 Root 权限';

  @override
  String get tetherGuideRootReadyTitle => '已授予 Root (su) 权限';

  @override
  String get tetherGuideRootEngineTitle => 'Root 路由引擎';

  @override
  String get tetherGuideRootEngineAuto => '透明共享 (TestTun · 设备统计与拉黑)';

  @override
  String get tetherGuideRootEngineIptables => '直接 iptables NAT (深度兼容各类 ROM)';

  @override
  String get tetherProxyGuideTitle => '客户端连接教程';

  @override
  String get tetherProxyGuideShow => '查看 iPhone、Android、电脑逐步配置方法';

  @override
  String get tetherProxyGuidePrepSteps =>
      '步骤 1：打开本机 Wi-Fi 热点（或连入同一 Wi-Fi）。\n步骤 2：开启下方局域网代理开关获取 IP 和端口。\n步骤 3：选择下方设备类型查看设置步骤：';

  @override
  String get tetherProxyPlatformIos => 'iPhone / iPad';

  @override
  String get tetherProxyPlatformAndroid => 'Android';

  @override
  String get tetherProxyPlatformDesktop => 'Windows / macOS';

  @override
  String get tetherProxyPlatformApps => '应用 / HTTP 与 SOCKS5';

  @override
  String tetherProxyStepsIos(String host, int port) {
    return '设置 → 无线局域网 → 点击热点旁的 (i) → 配置代理 → 手动 → 服务器：$host，端口：$port → 存储。';
  }

  @override
  String tetherProxyStepsAndroid(String host, int port) {
    return '设置 → WLAN → 长按当前网络 → 修改网络 → 高级选项 → 代理：手动 → 主机名：$host，端口：$port → 保存。';
  }

  @override
  String tetherProxyStepsDesktop(String host, int port, String httpUrl) {
    return '打开 Windows / macOS 系统代理设置 → 开启手动代理 → 地址：$host，端口：$port（或 $httpUrl）。';
  }

  @override
  String tetherProxyStepsApps(int port, String httpUrl, String socksUrl) {
    return '同一端口 $port 同时支持 HTTP 和 SOCKS5：\n• HTTP: $httpUrl\n• SOCKS5: $socksUrl';
  }

  @override
  String get tetherProxyConfigTitle => '局域网代理高级配置';

  @override
  String get tetherProxyHttpUrl => 'HTTP 代理地址';

  @override
  String get tetherProxySocksUrl => 'SOCKS5 代理地址';

  @override
  String get tetherProxyAuthHint => '开启密码认证可防止同一 Wi-Fi 下陌生人蹭网';

  @override
  String get tetherConfigSectionTitle => '热点共享配置';

  @override
  String get tetherSoftApConfigTitle => 'Wi-Fi 名称、密码、2.4/5GHz 与二维码';

  @override
  String get tetherSoftApConfigDesc =>
      '修改 SSID、密码、2.4GHz / 5GHz / Wi-Fi 6 频段并分享二维码';

  @override
  String get tetherLockedToggleAdb => '需要配对无线 ADB 或 Shizuku 才能开启 — 点击查看指引';

  @override
  String get tetherLockedToggleRoot => '需要 Root (su) 权限才能开启 — 点击立即授权';

  @override
  String get tetherLockedToggleLegacy => '需要 Android 11+ — 点击切换至 Root 或局域网代理';

  @override
  String get tetherLockedFeatureNeedPriv => '需要 ADB/Shizuku 或 Root 权限 — 点击授权';

  @override
  String get tetherLockedFeatureNeedAndroid11 =>
      '需要 Android 11+ 及 ADB/Shizuku 或 Root';

  @override
  String get tetherRootToggleTitle => '开启 Root Wi-Fi 共享';

  @override
  String get tetherProxyToggleTitle => '开启局域网代理共享';

  @override
  String tetherToolsSubtitleProxyOn(int port) {
    return '局域网代理已开启 · 端口 $port';
  }

  @override
  String get tetherToolsSubtitleRootOn => 'Root 热点共享运行中 · 点击管理';

  @override
  String get tetherToolsSubtitleOverview => 'Wi-Fi ADB/Shizuku · Root · 局域网代理';

  @override
  String get tetherToolsSubtitleWifiOn => 'Wi-Fi 热点共享运行中 · 点击管理';

  @override
  String get tetherProxyNeedsVpnBadge => '已暂停 · VPN 未开启';

  @override
  String tetherProxyVpnOffSubtitle(int port) {
    return 'VPN 未开启 — 启动 VPN 以开放端口 :$port';
  }

  @override
  String get tetherProxyStartVpnNow => '启动 VPN 以启用局域网代理';

  @override
  String get carrierDoctorPortsGeneralData =>
      '常规 4G/5G 流量可用（TLS 443 与 HTTP 80 畅通，无需单独免流主机）';

  @override
  String get configApplyFailedTip => '无法应用配置更改';

  @override
  String get tetherProxyHeroSection => '局域网代理共享 (HTTP / SOCKS5)';

  @override
  String get tetherGuideReadyTitle => '权限与连接状态';

  @override
  String get tetherGuideRootEngineAutoShort => 'TestTun';

  @override
  String get tetherGuideRootEngineIptablesShort => 'iptables NAT';

  @override
  String get tetherWaitHotspotArmedTip => '已开启等待热点模式 — 从系统下拉栏开启热点即可自动共享 VPN';

  @override
  String get tetherWaitHotspotSharingTip => '已将 VPN 隧道附加到当前 Wi-Fi 热点';

  @override
  String get tetherWaitHotspotDisabledTip => '已关闭等待热点模式';

  @override
  String get tetherWaitHotspotIdleDesc =>
      '预先就绪而不主动开启 Wi-Fi 热点 — 在系统栏开启热点时自动接管 VPN';

  @override
  String get tetherWaitHotspotWaitingDesc =>
      '已就绪 · 下拉系统控制中心开启 Wi-Fi 热点即可自动共享 VPN';

  @override
  String get tetherWaitHotspotWaitingVpnDesc => '已就绪 · 启动 VPN 并在系统栏开启热点即可共享';

  @override
  String get tetherWaitHotspotNeedPermDesc => '等待权限 — 打开系统权限重新激活';

  @override
  String get tetherWaitHotspotPausedBankDesc =>
      '银行隐身时已暂停 · 恢复调试后自动回到等待模式（不主动开启 Wi-Fi）';

  @override
  String get tetherStartSystemHotspotNowTitle => '立即开启 Wi-Fi 热点';

  @override
  String get tetherStartSystemHotspotNowDesc => '直接开启系统 Wi-Fi 热点并自动附加 VPN';

  @override
  String tetherReqSectionTitle(int met, int total) {
    return 'Prerequisites ($met/$total)';
  }

  @override
  String tetherReqAllReady(int met, int total) {
    return 'All prerequisites met ($met/$total)';
  }

  @override
  String get tetherReqBlockedPrefix => 'Complete first';

  @override
  String get tetherReqSdkTitle => 'Android 11 or newer';

  @override
  String get tetherReqSdkMet => 'Supported by this device';

  @override
  String get tetherReqSdkUnmet =>
      'This device runs Android 10 — switch to Root or Proxy LAN';

  @override
  String get tetherReqPrivTitle => 'System privilege (ADB / Shizuku / Root)';

  @override
  String tetherReqPrivMet(String backend) {
    return 'Ready via $backend';
  }

  @override
  String get tetherReqPrivUnmet =>
      'Pair Wireless ADB, start Shizuku, or grant Root in the guide above';

  @override
  String get tetherReqRootTitle => 'Root permission (su)';

  @override
  String get tetherReqRootMet => 'Root access granted';

  @override
  String get tetherReqRootUnmet =>
      'Grant Root access in Magisk / KernelSU first';

  @override
  String get tetherReqBankTitle => 'Debugging not hidden by Bank Privacy';

  @override
  String get tetherReqBankMet => 'Ready for ADB / Shizuku';

  @override
  String get tetherReqBankUnmet =>
      'Bank Privacy is hiding debugging — restore debugging or use Keep USB Debug mode';

  @override
  String get tetherReqVpnTitle => 'VPN connection running';

  @override
  String get tetherReqVpnMet => 'VPN tunnel active';

  @override
  String get tetherReqVpnUnmet => 'Start VPN first to wrap shared traffic';

  @override
  String get tetherReqLanTitle => 'Wi-Fi Hotspot or shared LAN';

  @override
  String tetherReqLanMet(String endpoint) {
    return 'Clients connect via $endpoint';
  }

  @override
  String get tetherReqLanUnmet => '开启系统普通热点（无需 Root/ADB）或加入同一 Wi-Fi';

  @override
  String get tetherReqActionFix => 'Set up';

  @override
  String get tetherReqActionStartVpn => 'Start VPN';

  @override
  String get tetherReqActionOpenHotspot => 'Open Hotspot';

  @override
  String get tetherSwitchedToProxyDisarmedTip =>
      'Turned off ADB/Root hotspot auto-hook so standard Wi-Fi Hotspot uses Proxy LAN cleanly';

  @override
  String get tetherBadgeWaiting => 'Waiting for Hotspot';

  @override
  String get tetherBadgePausedBank => 'Paused · Bank Privacy';

  @override
  String quickControlHotspotWaiting(String mode) {
    return 'Waiting · $mode';
  }

  @override
  String quickControlHotspotProxyOn(int port) {
    return 'Proxy LAN · :$port';
  }

  @override
  String get quickControlHotspotProxyOff => 'Proxy LAN · Off';

  @override
  String get quickControlHotspotNeedSetup => 'Setup required';

  @override
  String get tetherStatusWaitingLanIp => '正在等待局域网地址';

  @override
  String get tetherBadgeNeedLocalNet => '需要本地网络权限';

  @override
  String get tetherReqLocalNetTitle => '本地网络权限';

  @override
  String get tetherReqLocalNetMet => '已允许访问局域网/热点中的设备';

  @override
  String get tetherReqLocalNetUnmet => 'Android 17 在授予此权限前会阻止局域网代理流量';

  @override
  String get tetherLocalNetOpenSettingsTip =>
      '本地网络权限已被阻止，请在“应用信息 -> 权限 -> 本地网络”中开启。';

  @override
  String get tetherProxyWaitIpGuideHint => '<热点/Wi-Fi IP>';

  @override
  String get tetherWaitHotspotArmFailedTip => '无法开启热点等待模式，请检查权限后重试。';

  @override
  String get tetherVpnNotReadyTip => 'VPN 仍在启动或处于待机状态，请完成连接后再启用局域网代理。';

  @override
  String get adbPairedReconnectStatus => '已配对 · 可随时重连';

  @override
  String get tetherGuideAdbPairedDesc => 'ADB 已配对，开启热点共享时将自动重连，或点击管理。';

  @override
  String get aboutForkEdition => '越南修改版';

  @override
  String get aboutPortalTitle => '官方下载门户';

  @override
  String get aboutReleasesTitle => '发布版本与更新日志';

  @override
  String get aboutReportIssueTitle => '反馈问题与建议';

  @override
  String get aboutCopyDiagnostics => '复制诊断信息';

  @override
  String get aboutSystemSection => '构建与运行环境';

  @override
  String get aboutVersionBuild => '版本与构建号';

  @override
  String get aboutPlatformArch => '平台与架构';

  @override
  String get aboutCoreEngine => '核心引擎';

  @override
  String get aboutReleaseVerify => '发布校验';

  @override
  String get aboutOtaIntegrity => '已通过 SHA-256 与 TLS 校验';

  @override
  String get aboutCoreConnected => '运行中';

  @override
  String get aboutCoreConnecting => '启动中';

  @override
  String get aboutCoreIdle => '待机';

  @override
  String get aboutCoreSeparate => '独立进程';

  @override
  String get aboutCoreEmbedded => '内嵌 JNI';

  @override
  String get aboutInstallSetup => '安装版';

  @override
  String get aboutInstallPortable => '便携版';

  @override
  String get aboutInstallApk => 'Android APK';

  @override
  String get aboutInstallBundle => '应用包';

  @override
  String get aboutMaintainerRole => '分支维护、Smart Hub 与多平台发布';

  @override
  String get aboutUpstreamRole => '上游 FlClash 项目、Concord 核心与 Prism UI';

  @override
  String get aboutTapToCopyHint => '点击复制';

  @override
  String get aboutOpenDeveloperMode => '打开开发者模式';

  @override
  String get aboutFooterNote => '基于 GNU GPL-3.0 开源 · 免费无广告';

  @override
  String get aboutQuickPortal => '下载页';

  @override
  String get aboutQuickChangelog => '更新日志';

  @override
  String get aboutQuickCopy => '复制信息';

  @override
  String get subQrTitle => '订阅二维码卡片';

  @override
  String get subQrSubtitle => '保存带有订阅名称的精美二维码图片';

  @override
  String get subQrBadge => '订阅配置';

  @override
  String get subQrThemeLight => '浅色';

  @override
  String get subQrThemeDark => '深色';

  @override
  String get subQrThemeAccent => '主题色';

  @override
  String get subQrShowHost => '显示域名';

  @override
  String get subQrShowPlan => '显示流量与到期时间';

  @override
  String get subQrEmbedName => '二维码内嵌名称';

  @override
  String get subQrEditName => '编辑卡片名称';

  @override
  String get subQrSaveImage => '保存二维码图片';

  @override
  String get subQrSaveFile => '另存为文件';

  @override
  String subQrSavedGallery(String location) {
    return '已保存到相册 ($location)';
  }

  @override
  String get subQrSavedFile => '二维码图片已保存';

  @override
  String get subQrSaveFailed => '无法保存二维码图片';

  @override
  String get subQrScanHint => '使用 FlClash 或其他 Clash 应用扫码导入';

  @override
  String get subQrScanHintNamed => 'Clash 链接 · 包含订阅名称';

  @override
  String get subQrTrafficLabel => '流量';

  @override
  String get subQrExpireLabel => '到期';

  @override
  String get subQrUnlimited => '不限';

  @override
  String get subQrNameHint => '卡片上显示的订阅名称';
}
