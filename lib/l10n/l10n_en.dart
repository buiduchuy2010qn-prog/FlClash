// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get rule => 'Rule';

  @override
  String get rules => 'Rules';

  @override
  String get global => 'Global';

  @override
  String get direct => 'Direct';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get proxies => 'Proxies';

  @override
  String get profile => 'Profile';

  @override
  String get profiles => 'Profiles';

  @override
  String get tools => 'Tools';

  @override
  String get logs => 'Logs';

  @override
  String get resources => 'Resources';

  @override
  String get usageDay => 'Day';

  @override
  String get usageWeek => 'Week';

  @override
  String get usageMonth => 'Month';

  @override
  String get usageToday => 'Today';

  @override
  String get usageYesterday => 'Yesterday';

  @override
  String get usageThisWeek => 'This week';

  @override
  String get usageLastWeek => 'Last week';

  @override
  String get usageThisMonth => 'This month';

  @override
  String get usageLastMonth => 'Last month';

  @override
  String get usagePrevious => 'Previous';

  @override
  String get usageNext => 'Next';

  @override
  String get usageProxy => 'Proxy';

  @override
  String get usageApps => 'Apps';

  @override
  String get usageDomains => 'Domains';

  @override
  String get usageNodes => 'Nodes';

  @override
  String usageAllDay(Object period) {
    return '$period, all day';
  }

  @override
  String usageProxyShare(Object percent) {
    return '$percent% proxied';
  }

  @override
  String usageLargestShown(Object count) {
    return 'Only the largest $count are shown';
  }

  @override
  String get usageAllApps => 'All apps';

  @override
  String get usageAllDomains => 'All domains';

  @override
  String get usageAllNodes => 'All nodes';

  @override
  String get usageAppDetail => 'App details';

  @override
  String get usageDomainDetail => 'Domain details';

  @override
  String get usageNodeDetail => 'Node details';

  @override
  String get usageHosts => 'Hostnames';

  @override
  String usageShare(Object percent) {
    return '$percent% of total';
  }

  @override
  String get usageOff => 'Traffic statistics are off';

  @override
  String get usageOffNotice => 'New traffic isn\'t recorded';

  @override
  String get usageOffDesc =>
      'Turn on to record usage by app, domain and node. The data stays on this device.';

  @override
  String get usageNotRecording => 'Not recording';

  @override
  String get usageNoTraffic => 'No traffic yet';

  @override
  String get usageTodayNarrow => 'Now';

  @override
  String get trafficUsage => 'Traffic usage';

  @override
  String get networkSpeed => 'Network speed';

  @override
  String get outboundMode => 'Outbound mode';

  @override
  String get noProfileDirect => 'No profile, all traffic goes direct';

  @override
  String get serviceStatus => 'Service status';

  @override
  String get serviceRestricted => 'Access restricted';

  @override
  String get serviceAvailable => 'Available';

  @override
  String get serviceUnavailable => 'Unavailable';

  @override
  String get serviceFailed => 'Check failed';

  @override
  String get serviceDisallowedIsp => 'Disallowed ISP';

  @override
  String get serviceBlocked => 'Blocked';

  @override
  String get serviceUnsupportedRegion => 'Region not supported';

  @override
  String get serviceOriginalsOnly => 'Originals only';

  @override
  String get serviceComingSoon => 'Coming soon';

  @override
  String get servicePending => 'Not checked';

  @override
  String get serviceManage => 'Manage services';

  @override
  String get serviceCheckAll => 'Check all';

  @override
  String get upload => 'Upload';

  @override
  String get download => 'Download';

  @override
  String get usedTraffic => 'Used traffic';

  @override
  String get totalTraffic => 'Total traffic';

  @override
  String get expireTime => 'Expiration time';

  @override
  String get nullProfileDesc => 'Add a profile to get started';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get defaultText => 'Default';

  @override
  String get more => 'More';

  @override
  String get other => 'Other';

  @override
  String get about => 'About';

  @override
  String get en => 'English';

  @override
  String get es => 'Spanish';

  @override
  String get fr => 'French';

  @override
  String get ja => 'Japanese';

  @override
  String get ko => 'Korean';

  @override
  String get ru => 'Russian';

  @override
  String get vi => 'Tiếng Việt';

  @override
  String get zhCN => 'Simplified Chinese';

  @override
  String get theme => 'Theme';

  @override
  String get extend => 'Extend';

  @override
  String get runtimeConfig => 'Runtime config';

  @override
  String get allowLan => 'Allow LAN';

  @override
  String get tun => 'TUN';

  @override
  String get tailscale => 'Tailscale';

  @override
  String get tunDesc => 'TUN works only in administrator mode.';

  @override
  String get minimizeOnExit => 'Minimize on exit';

  @override
  String get autoLaunch => 'Auto launch';

  @override
  String get silentLaunch => 'Silent launch';

  @override
  String get autoRun => 'Auto run';

  @override
  String get autoRunDesc => 'Auto run starts the proxy when the app opens.';

  @override
  String get logcat => 'Logcat';

  @override
  String get logcatDesc => 'Turning off Logcat hides the logs entry.';

  @override
  String get autoCheckUpdate => 'Auto check for updates';

  @override
  String get updateChannel => 'Update channel';

  @override
  String get updateChannelStable => 'Stable';

  @override
  String get updateChannelPre => 'Prerelease';

  @override
  String get checkCertificate => 'Verify TLS certificates';

  @override
  String get checkCertificateDesc =>
      'With TLS verification off, subscriptions and backups are open to man-in-the-middle attacks.';

  @override
  String get accessControl => 'Access control';

  @override
  String get edit => 'Edit';

  @override
  String get confirm => 'Confirm';

  @override
  String get update => 'Update';

  @override
  String get add => 'Add';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get seconds => 'seconds';

  @override
  String get qrcode => 'QR code';

  @override
  String get qrcodeDesc => 'Scan a QR code to obtain a profile';

  @override
  String get url => 'URL';

  @override
  String get link => 'Link';

  @override
  String get file => 'File';

  @override
  String get name => 'Name';

  @override
  String get profileNameNullValidationDesc => 'Please enter the profile name';

  @override
  String get rename => 'Rename';

  @override
  String get profileUrlNullValidationDesc => 'Please enter the profile URL';

  @override
  String get profileUrlInvalidValidationDesc =>
      'Please enter a valid profile URL';

  @override
  String get autoUpdate => 'Auto update';

  @override
  String get autoUpdateInterval => 'Auto-update interval';

  @override
  String get profileAutoUpdateIntervalNullValidationDesc =>
      'Please enter the auto-update interval';

  @override
  String get profileAutoUpdateIntervalInvalidValidationDesc =>
      'Please enter a valid interval';

  @override
  String get themeMode => 'Theme mode';

  @override
  String get themeColor => 'Theme color';

  @override
  String get preview => 'Preview';

  @override
  String get auto => 'Auto';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get importFromLink => 'Import from link';

  @override
  String get sendFromPhone => 'Send from phone';

  @override
  String get sendFromPhoneTip =>
      'Scan the code with your phone\'s camera and paste the link on the page that opens. Both devices need to be on the same network.';

  @override
  String get sendFromPhoneNoNetwork =>
      'This device is not connected to a local network';

  @override
  String get sendFromPhonePermissionDenied =>
      'Receiving a link from your phone needs the Nearby devices permission, which lets FlClash reach the local network. Turn it on in the app\'s settings.';

  @override
  String get sendFromPhonePageTitle => 'Send a link to FlClash';

  @override
  String get sendFromPhonePageHint => 'Subscription link or proxy share link';

  @override
  String get send => 'Send';

  @override
  String get sendFromPhonePageSent =>
      'Sent. Confirm the import on the other device.';

  @override
  String get sendFromPhoneConfirmTitle => 'Import the link from your phone?';

  @override
  String get shareQrcodeTip =>
      'Scan with FlClash on another device to import this profile.';

  @override
  String get qrcodeTooLongTip =>
      'This link is too long for a QR code. Use Copy link instead.';

  @override
  String get submit => 'Submit';

  @override
  String createProfileFromUrlTip(Object url) {
    return 'Do you want to create a profile from $url?';
  }

  @override
  String get create => 'Create';

  @override
  String get pleaseUploadValidQrcode => 'Please upload a valid QR code';

  @override
  String get blacklistMode => 'Blacklist mode';

  @override
  String get whitelistMode => 'Whitelist mode';

  @override
  String get selectAll => 'Select all';

  @override
  String get cancelSelectAll => 'Deselect all';

  @override
  String get appAccessControl => 'App access control';

  @override
  String get accessControlAllowDesc => 'Only selected apps go through the VPN';

  @override
  String get accessControlNotAllowDesc =>
      'Selected apps are excluded from the VPN';

  @override
  String get accessControlDisabledDesc => 'App access control is disabled';

  @override
  String accessControlSelectedCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
    );
    return '$_temp0';
  }

  @override
  String get port => 'Port';

  @override
  String get logLevel => 'Log level';

  @override
  String get show => 'Show';

  @override
  String get exit => 'Exit';

  @override
  String get systemProxy => 'System proxy';

  @override
  String get safeMode => 'Safe mode';

  @override
  String safeModeAppTitle(Object appName) {
    return '$appName (Safe mode)';
  }

  @override
  String get project => 'Project';

  @override
  String get core => 'Core';

  @override
  String get ui => 'UI';

  @override
  String get tabAnimation => 'Tab animation';

  @override
  String get desc =>
      'A multi-platform proxy client based on the Concord core, simple and easy to use, open-source and ad-free.';

  @override
  String get startVpn => 'Starting VPN…';

  @override
  String get stopVpn => 'Stopping VPN…';

  @override
  String get compatible => 'Compatibility mode';

  @override
  String get notSelectedTip => 'The current proxy group cannot be selected';

  @override
  String get changeProxyFailedTip =>
      'Failed to switch proxy; the previous selection has been restored';

  @override
  String get databaseWriteFailedTip =>
      'Failed to save the change; it has been rolled back';

  @override
  String get tip => 'Tip';

  @override
  String get account => 'Account';

  @override
  String get backup => 'Backup';

  @override
  String get backupSuccess => 'Backup successful';

  @override
  String get noInfo => 'No info';

  @override
  String get pleaseBindWebDAV => 'Please bind WebDAV';

  @override
  String get bind => 'Bind';

  @override
  String get connectivity => 'Connectivity: ';

  @override
  String get webDAVConfiguration => 'WebDAV configuration';

  @override
  String get address => 'Address';

  @override
  String get addressTip => 'Please enter a valid WebDAV address';

  @override
  String get password => 'Password';

  @override
  String get authentication => 'Authentication';

  @override
  String get authenticationSystemProxyDesc =>
      'The system proxy is not applied while authentication is on.';

  @override
  String get checkUpdate => 'Check for updates';

  @override
  String get discoverNewVersion => 'New version found';

  @override
  String get checkUpdateError => 'The app is already up to date';

  @override
  String get goDownload => 'Download';

  @override
  String get unknown => 'Unknown';

  @override
  String get country => 'Region';

  @override
  String get search => 'Search';

  @override
  String get allowBypass => 'Allow apps to bypass VPN';

  @override
  String get externalController => 'External controller';

  @override
  String get externalControllerDesc =>
      'The external controller listens on port 9090.';

  @override
  String get externalControllerSecret => 'External controller secret';

  @override
  String get externalControllerCors => 'Allow cross-origin access';

  @override
  String get externalControllerCorsDesc =>
      'Web dashboards can connect from other sites.';

  @override
  String get ipv6Desc => 'IPv6 traffic is received only while IPv6 is on.';

  @override
  String get app => 'App';

  @override
  String get general => 'General';

  @override
  String get startupAndBackground => 'Startup and background';

  @override
  String get logsAndDiagnostics => 'Logs and diagnostics';

  @override
  String get userAgent => 'User-Agent';

  @override
  String get unifiedDelay => 'Unified delay';

  @override
  String get tcpConcurrent => 'TCP concurrent';

  @override
  String get requests => 'Requests';

  @override
  String get recentRequests => 'Recent requests';

  @override
  String get alwaysFindProcess => 'Always find process';

  @override
  String get init => 'Init';

  @override
  String get infiniteTime => 'Never expires';

  @override
  String get connections => 'Connections';

  @override
  String get liveConnections => 'Live connections';

  @override
  String get speed => 'Speed';

  @override
  String get closeActiveConnections => 'Close all active connections';

  @override
  String closeActiveConnectionsTip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active connections will close.',
      one: '1 active connection will close.',
    );
    return '$_temp0 Apps using them reconnect on their own, though downloads and calls in progress may drop.';
  }

  @override
  String get connectionsAll => 'All';

  @override
  String get connectionsActive => 'Active';

  @override
  String get connectionsFailed => 'Failed';

  @override
  String get connectionsDecrypted => 'Decrypted';

  @override
  String get connectionRuleGlobal => 'Global mode';

  @override
  String get connectionRuleNone => 'No rule';

  @override
  String get failureRefused => 'Refused';

  @override
  String get failureUnreachable => 'Unreachable';

  @override
  String get failureDns => 'DNS failed';

  @override
  String get dnsNoSuchDomain => 'No such domain';

  @override
  String get dnsServerFailure => 'The upstream failed';

  @override
  String get dnsRefused => 'Refused by the upstream';

  @override
  String get dnsTimedOut => 'Query timed out';

  @override
  String get dnsBlockedByRule => 'Blocked by a rule';

  @override
  String get failureHandshake => 'Handshake failed';

  @override
  String get failureOther => 'Other error';

  @override
  String get connectionClosed => 'Closed';

  @override
  String get timeline => 'Timeline';

  @override
  String get connectionInfo => 'Info';

  @override
  String get decryption => 'Decryption';

  @override
  String connectionRuleIndex(Object number) {
    return '#$number';
  }

  @override
  String get handshake => 'Handshake';

  @override
  String get now => 'Now';

  @override
  String get mitmCertificateRefused => 'Certificate refused';

  @override
  String get connectionEndLocal => 'Closed locally';

  @override
  String get connectionEndRemote => 'Closed by the remote';

  @override
  String get connectionEndFinished => 'Finished';

  @override
  String get connectionEndReset => 'Reset';

  @override
  String get connectionEndCore => 'Closed by the Core';

  @override
  String get fakeIpMapping => 'fake-ip mapping';

  @override
  String get dnsFromHosts => 'From hosts';

  @override
  String get condition => 'Condition';

  @override
  String get addCondition => 'Add condition';

  @override
  String get conditionField => 'Field';

  @override
  String get conditionContains => 'Contains';

  @override
  String get conditionEquals => 'Equals';

  @override
  String get conditionTip =>
      'Conditions on one field match any of them, on different fields all. Search takes the same form, as in host:github.com -app:chrome.';

  @override
  String get conditionNotContains => 'Excludes';

  @override
  String get conditionNotEquals => 'Not equal';

  @override
  String get editCondition => 'Edit condition';

  @override
  String conditionValuesIn(String field) {
    return '$field in the list';
  }

  @override
  String conditionShows(String count) {
    return 'Connections shown: $count';
  }

  @override
  String get conditionRows => 'Any in a row, every row';

  @override
  String get clearAll => 'Clear all';

  @override
  String get conditionOr => 'or';

  @override
  String get selectConnection => 'Select a connection';

  @override
  String get selectConnectionHint =>
      'Its timeline, HTTP requests and connection details appear here';

  @override
  String get selectDnsQuery => 'Select a query';

  @override
  String get selectDnsQueryHint =>
      'Its answers, upstream and related connections appear here';

  @override
  String get relatedConnections => 'Related connections';

  @override
  String get upstream => 'Upstream';

  @override
  String get dnsQueryFields => 'Query';

  @override
  String dnsQueryAskedBy(String initiator) {
    return 'Asked by $initiator';
  }

  @override
  String get dnsConditionTip =>
      'Conditions on one field match any of them, on different fields all.';

  @override
  String dnsConditionValuesIn(String field) {
    return '$field in the list';
  }

  @override
  String dnsConditionShows(String count) {
    return 'Queries shown: $count';
  }

  @override
  String get connectionPath => 'Path';

  @override
  String get processPath => 'Process path';

  @override
  String get proxyNode => 'Node';

  @override
  String get closingTime => 'Closed at';

  @override
  String processUid(int uid) {
    return 'UID $uid';
  }

  @override
  String get onlyThisApp => 'Only this app';

  @override
  String get onlyThisDomain => 'Only this domain';

  @override
  String get hideThisHost => 'Hide this host';

  @override
  String get copySummary => 'Copy summary';

  @override
  String get copyDomain => 'Copy domain';

  @override
  String get copyAnswers => 'Copy answers';

  @override
  String get viewHttp => 'View HTTP';

  @override
  String get inbound => 'Inbound';

  @override
  String get intranetIP => 'Intranet IP';

  @override
  String get view => 'View';

  @override
  String get cut => 'Cut';

  @override
  String get copy => 'Copy';

  @override
  String get clipboardWriteFailed =>
      'Couldn\'t copy to the clipboard. The selection may be too large';

  @override
  String get paste => 'Paste';

  @override
  String get testUrl => 'Test URL';

  @override
  String get delayTestTimeout => 'Delay test timeout';

  @override
  String get sync => 'Sync';

  @override
  String get exclude => 'Hide from recent tasks';

  @override
  String get compact => 'Compact';

  @override
  String get tab => 'Tab';

  @override
  String get list => 'List';

  @override
  String get delay => 'Delay';

  @override
  String get style => 'Style';

  @override
  String get size => 'Size';

  @override
  String get sort => 'Sort';

  @override
  String get columns => 'Columns';

  @override
  String get proxyGroup => 'Proxy group';

  @override
  String get go => 'Go';

  @override
  String get externalLink => 'External link';

  @override
  String get otherContributors => 'Other contributors';

  @override
  String get appIconDesign => 'App icon design';

  @override
  String get autoCloseConnections => 'Auto close connections';

  @override
  String get onlyStatisticsProxy => 'Only count proxy traffic';

  @override
  String get showNotificationStopAction => 'Stop button in notification';

  @override
  String get pureBlackMode => 'Pure black mode';

  @override
  String get sidebar => 'Sidebar';

  @override
  String get backgroundBlur => 'Background blur';

  @override
  String get liquidGlass => 'Liquid Glass';

  @override
  String get keepAliveIntervalDesc => 'TCP keep-alive interval';

  @override
  String get entries => ' entries';

  @override
  String get local => 'Local';

  @override
  String get remote => 'Remote';

  @override
  String get mode => 'Mode';

  @override
  String get time => 'Time';

  @override
  String get source => 'Source';

  @override
  String get action => 'Action';

  @override
  String get intelligentSelected => 'Smart selection';

  @override
  String get clipboardImport => 'Import from clipboard';

  @override
  String get clipboardNoPackageNames =>
      'No package names found in the clipboard';

  @override
  String get clipboardExport => 'Export to clipboard';

  @override
  String get layout => 'Layout';

  @override
  String get tight => 'Tight';

  @override
  String get standard => 'Standard';

  @override
  String get ultra => 'Ultra';

  @override
  String get loose => 'Loose';

  @override
  String get profilesSort => 'Sort profiles';

  @override
  String get start => 'Start';

  @override
  String get runTime => 'Run time';

  @override
  String get stop => 'Stop';

  @override
  String get key => 'Key';

  @override
  String get value => 'Value';

  @override
  String get options => 'Options';

  @override
  String get enabled => 'Enabled';

  @override
  String get disabled => 'Disabled';

  @override
  String get loopback => 'UWP loopback exemption';

  @override
  String get providers => 'External resources';

  @override
  String get proxyProviders => 'Proxy providers';

  @override
  String get ruleProviders => 'Rule providers';

  @override
  String get providerUrlTip => 'Only remote providers are supported';

  @override
  String get ruleSetEmptyTip => 'The rule set has no usable entries';

  @override
  String get ruleSetMixedTip =>
      'The rule set mixes domains and IP ranges, so its type cannot be told';

  @override
  String get ruleSetInvalidTip => 'This mrs file cannot be read';

  @override
  String get subscriptionInfo => 'Subscription info';

  @override
  String get server => 'Server';

  @override
  String get ntpInterval => 'Sync interval (minutes)';

  @override
  String get dialerProxy => 'Dialer proxy';

  @override
  String get writeToSystem => 'Write to system';

  @override
  String get writeToSystemDesc => 'Write to system has no effect on Android.';

  @override
  String get sniffer => 'Sniffer';

  @override
  String get overrideDestination => 'Override destination';

  @override
  String get forceDnsMapping => 'Force DNS mapping';

  @override
  String get parsePureIp => 'Parse pure IP';

  @override
  String get forceDomain => 'Force domains';

  @override
  String get forceDomainDesc =>
      'Force domains are sniffed too; other connections that already have a domain are left alone.';

  @override
  String get skipDomain => 'Skip domains';

  @override
  String get skipSrcAddress => 'Skip source addresses';

  @override
  String get skipDstAddress => 'Skip destination addresses';

  @override
  String get sniffProtocols => 'Protocols';

  @override
  String get ports => 'Ports';

  @override
  String get overrideEntries => 'Override entries';

  @override
  String get addOverrideEntry => 'Add override entry';

  @override
  String get dnsOverrideDesc =>
      'Added entries replace the DNS of URL and file profiles.';

  @override
  String get settingEntries => 'settings';

  @override
  String get addSettingEntry => 'Add setting';

  @override
  String get profileSettingsDesc =>
      'Applies to this profile only; anything not added uses its default.';

  @override
  String get healthCheck => 'Health check';

  @override
  String get discardChanges => 'Discard the changes?';

  @override
  String get quickEdit => 'Quick edit';

  @override
  String get status => 'Status';

  @override
  String get statusDesc => 'With DNS off, the system DNS is used.';

  @override
  String get respectRules => 'Respect rules';

  @override
  String get respectRulesDesc =>
      'Respect rules needs a Proxy Server Nameserver.';

  @override
  String get dnsMode => 'DNS mode';

  @override
  String get fakeipRange => 'Fake-IP range';

  @override
  String get fakeipFilter => 'Fake-IP filter';

  @override
  String get useHosts => 'Use hosts';

  @override
  String get useSystemHosts => 'Use system hosts';

  @override
  String get fallbackFilter => 'Fallback filter';

  @override
  String get domain => 'Domain';

  @override
  String get listenRoutingMark => 'Listen routing mark';

  @override
  String get listenRoutingMarkDesc =>
      'Listen routing mark works only on Linux.';

  @override
  String get ipv6Timeout => 'IPv6 timeout (ms)';

  @override
  String get cacheAlgorithm => 'Cache algorithm';

  @override
  String get cacheMaxSize => 'Cache size';

  @override
  String get fakeipRange6 => 'Fake-IP range (IPv6)';

  @override
  String get fakeipFilterMode => 'Fake-IP filter mode';

  @override
  String get fakeipTtl => 'Fake-IP TTL';

  @override
  String get reset => 'Reset';

  @override
  String get actionView => 'Show/Hide';

  @override
  String get actionStart => 'Start/Stop';

  @override
  String get actionMode => 'Switch mode';

  @override
  String get actionProxy => 'System proxy';

  @override
  String get actionTun => 'TUN';

  @override
  String get actionRuleMode => 'Rule mode';

  @override
  String get actionGlobalMode => 'Global mode';

  @override
  String get actionDirectMode => 'Direct mode';

  @override
  String get actionDelayTest => 'Test all delays';

  @override
  String get actionUpdateProfiles => 'Update profiles';

  @override
  String get disclaimer => 'Disclaimer';

  @override
  String get disclaimerDesc =>
      'Before using FlClash (\"the Software\"), please read this statement carefully and make sure you understand it. Tapping \"Agree\" means you have read and understood what follows. If you do not want to continue, tap \"Exit\".';

  @override
  String get disclaimerSoftwareTitle => 'Nature of the software';

  @override
  String get disclaimerSoftwareContent =>
      'The Software is an open-source network proxy client built on the Concord core. It only provides local tooling such as configuration management, rule-based routing, and traffic forwarding.';

  @override
  String get disclaimerNoServiceStatement =>
      'The Software itself does not provide any proxy server, node, subscription, or network access service, and has no partnership, agency, or guarantee relationship with any provider of such services.';

  @override
  String get disclaimerUsageTitle => 'About use';

  @override
  String get disclaimerUsageContent =>
      'Any commercial activity anyone carries out with the Software, including paid distribution, bundled sales, or use as part of a commercial service, is unrelated to the Software\'s developers, who do not endorse, support, or guarantee it.\n\nYou are responsible for complying with the laws where you live, and you bear the consequences of any unlawful use of the Software.';

  @override
  String get disclaimerResponsibilityTitle => 'Your responsibility';

  @override
  String get disclaimerResponsibilityContent =>
      'You are responsible for making sure that using the Software is lawful where you live, and you alone bear the legal responsibility for everything you do with it and its consequences.\n\nThe subscriptions, nodes, and configurations you import are your own choice. Whether their source is lawful, their content is safe, and their service is reliable is a matter between you and their providers.';

  @override
  String get disclaimerThirdPartyTitle => 'Third-party content';

  @override
  String get disclaimerThirdPartyContent =>
      'Subscription links, configuration files, rule sets, scripts, external resources, and external links are all provided by third parties. The developers cannot and do not review or guarantee their legality, accuracy, security, or availability.\n\nAny data leak, financial loss, account ban, or other loss caused by third-party content is to be settled between you and the third party; the developers bear no responsibility for it.';

  @override
  String get disclaimerWarrantyTitle => 'No warranty';

  @override
  String get disclaimerWarrantyContent =>
      'The Software is provided \"as is\" and \"as available\", without warranty of any kind, express or implied, including but not limited to warranties of merchantability, fitness for a particular purpose, non-infringement, uninterrupted availability, freedom from errors, or freedom from security vulnerabilities.\n\nThe developers do not guarantee that the Software will meet your needs or that it will run without interruption or error.';

  @override
  String get disclaimerLiabilityTitle => 'Limitation of liability';

  @override
  String get disclaimerLiabilityContent =>
      'To the maximum extent permitted by applicable law, neither the developers nor any contributor shall be liable for any direct, indirect, incidental, special, punitive, or consequential damages arising from the use of or inability to use the Software, including but not limited to data loss, device damage, network failures, business interruption, lost profits, or any resulting legal dispute, even if advised of the possibility of such damages.';

  @override
  String get disclaimerPrivacyTitle => 'Data collection and privacy';

  @override
  String get disclaimerPrivacyContent =>
      'The Software does not collect or upload your subscription URLs, node details, configuration content, visited websites, connection records, traffic content, or logs. This data stays on your device and the developers have no access to it.\n\nThe Software only reaches the network when you use a feature that needs it, such as fetching the subscription URL you provided when updating a profile, or contacting GitHub when checking for updates.\n\nThe Software includes no analytics or crash reporting service on any platform.';

  @override
  String get disclaimerLicenseTitle => 'Open-source license';

  @override
  String get disclaimerLicenseContent =>
      'The Software is open source under the GPL-3.0 license. Under that license you may run, study, modify, and distribute it; when you distribute the Software or a modified version, you must provide its source code under GPL-3.0 as well and keep the original copyright notices.\n\nThird-party components in the Software, including the Concord core, follow their own licenses. The original authors are not responsible for any problem arising from versions modified or distributed by others.';

  @override
  String get disclaimerChangesTitle => 'Changes to this statement';

  @override
  String get disclaimerChangesContent =>
      'This statement may be revised in later releases; each release carries the version that applies to it.';

  @override
  String get disclaimerAcceptTitle => 'Relation to the open-source license';

  @override
  String get disclaimerAcceptContent =>
      'This statement explains the nature, risks, and responsibilities of using the Software. It is not an additional term beyond GPL-3.0 and does not limit any right that license grants you, including to run, copy, modify, and distribute the Software. Where the two differ, GPL-3.0 prevails.';

  @override
  String get disclaimerRestateTitle => 'Restate the statement';

  @override
  String get disclaimerRestateTip =>
      'To confirm you understand, enter the following statement in full in the field below:';

  @override
  String get disclaimerRestateHint => 'Enter the statement above';

  @override
  String get disclaimerRestateMismatch => 'Does not match the statement';

  @override
  String get disclaimerAcknowledgeTitle => 'Confirm the statement';

  @override
  String get disclaimerAcknowledgeTip =>
      'To confirm you understand, read the following statement and check the box below:';

  @override
  String get disclaimerAcknowledgeLabel =>
      'I have read and understand this statement';

  @override
  String get agree => 'Agree';

  @override
  String get hotkeyManagement => 'Hotkey management';

  @override
  String get hotkeyDesc =>
      'Global hotkeys work even while the window is hidden. Tap an action to record its key combination.';

  @override
  String get hotkeyNotSet => 'Not set';

  @override
  String get pressKeyboard => 'Press a key combination';

  @override
  String hotkeyNeedsModifier(Object modifiers) {
    return 'Include at least one of $modifiers';
  }

  @override
  String hotkeyConflictWith(Object action) {
    return 'Already used by “$action”. Saving moves it here.';
  }

  @override
  String get hotkeyUnavailable =>
      'Not registered, it may be taken by another app';

  @override
  String get remove => 'Remove';

  @override
  String get noNetwork => 'No network';

  @override
  String get exportLogs => 'Export logs';

  @override
  String get exportSuccess => 'Export successful';

  @override
  String get iconStyle => 'Icon style';

  @override
  String get iconStyleFilled => 'Filled';

  @override
  String get iconStylePlain => 'Plain';

  @override
  String get iconStyleHidden => 'Hidden';

  @override
  String get filter => 'Filter';

  @override
  String get hideTimeoutProxies => 'Hide timed-out proxies';

  @override
  String get network => 'Network';

  @override
  String get bypassDomain => 'Bypass domains';

  @override
  String get pacMode => 'PAC mode';

  @override
  String get pacScript => 'PAC script';

  @override
  String get bypassDomainDesc =>
      'Bypass domains apply only while the system proxy is on.';

  @override
  String get bypassLocalWindowsOnly => 'Windows only: host names without a dot';

  @override
  String get resetTip => 'Are you sure you want to reset?';

  @override
  String get icon => 'Icon';

  @override
  String get noData => 'No data';

  @override
  String get fontFamily => 'Font family';

  @override
  String get installedFonts => 'Installed fonts';

  @override
  String get toggle => 'Toggle';

  @override
  String get system => 'System';

  @override
  String get routeAddress => 'Route addresses';

  @override
  String get interfaceNameMode => 'Outbound interface';

  @override
  String get interfaceNameModeClear => 'Clear';

  @override
  String get interfaceNameModeFollow => 'Follow config';

  @override
  String get interfaceNameModeCustom => 'Custom';

  @override
  String get interfaceName => 'Interface name';

  @override
  String get copyEnvVar => 'Copy environment variables';

  @override
  String get memoryInfo => 'Memory info';

  @override
  String get total => 'Total';

  @override
  String get releaseMemory => 'Release memory';

  @override
  String get memoryCoreHeapInuse => 'Heap in use';

  @override
  String get memoryCoreHeapIdle => 'Heap idle';

  @override
  String get memoryCoreStack => 'Goroutine stacks';

  @override
  String get memoryCoreRuntime => 'Runtime overhead';

  @override
  String get memoryCoreNotRunning => 'Core is not running';

  @override
  String get memoryAppResident => 'Resident memory';

  @override
  String get memoryAppShared => 'App & shared';

  @override
  String get memoryEstimateDesc =>
      'Estimated from process resident memory; it may differ from what the system reports.';

  @override
  String get memoryEstimateSharedDesc =>
      'The Core runs inside the app process. Its share is estimated from runtime stats, and the rest counts as app and shared memory.';

  @override
  String get memoryReleased => 'Memory released';

  @override
  String memoryReleasedSize(Object size) {
    return 'Released $size';
  }

  @override
  String get releaseMemoryFailed => 'Failed to release memory';

  @override
  String get dialog => 'Dialog';

  @override
  String get cancel => 'Cancel';

  @override
  String get fileIsUpdate => 'The file has been modified. Save the changes?';

  @override
  String get profileHasUpdate =>
      'The profile has been modified. Turn off auto update?';

  @override
  String get hasCacheChange => 'Cache the changes?';

  @override
  String get copySuccess => 'Copied successfully';

  @override
  String get copyLink => 'Copy link';

  @override
  String get exportFile => 'Export file';

  @override
  String get cacheCorrupt => 'The cache is corrupted. Clear it?';

  @override
  String get detectionTip => 'Relies on a third-party API; for reference only';

  @override
  String get listen => 'Listen';

  @override
  String get undo => 'Undo';

  @override
  String get redo => 'Redo';

  @override
  String get lineWrap => 'Word wrap';

  @override
  String get none => 'None';

  @override
  String get advancedConfig => 'Advanced configuration';

  @override
  String get addRule => 'Add rule';

  @override
  String get content => 'Content';

  @override
  String get ruleTarget => 'Rule target';

  @override
  String get exitDefault => 'Default';

  @override
  String get customExit => 'Custom exit';

  @override
  String get inputExitName => 'Enter the exit name';

  @override
  String get scriptFailed => 'The script failed';

  @override
  String get noResolve => 'Don\'t resolve IP';

  @override
  String get saveChanges => 'Save the changes?';

  @override
  String get applyNow => 'Apply now';

  @override
  String get applied => 'Applied';

  @override
  String get cannotSave => 'Can\'t save';

  @override
  String get navigationBarStyle => 'Bottom bar';

  @override
  String get floating => 'Floating';

  @override
  String get docked => 'Docked';

  @override
  String get slide => 'Slide';

  @override
  String get fade => 'Fade';

  @override
  String get pureBlack => 'Pure black';

  @override
  String get customColor => 'Custom color';

  @override
  String get colorStyle => 'Color style';

  @override
  String get grid => 'Grid';

  @override
  String get spectrum => 'Spectrum';

  @override
  String get sliders => 'Sliders';

  @override
  String get hue => 'Hue';

  @override
  String get saturation => 'Saturation';

  @override
  String get brightness => 'Brightness';

  @override
  String get hex => 'Hex';

  @override
  String get monochromeScheme => 'Monochrome';

  @override
  String get vividStyle => 'Vivid';

  @override
  String get tintedStyle => 'Tinted';

  @override
  String get softStyle => 'Soft';

  @override
  String get developerMode => 'Developer mode';

  @override
  String get developerModeEnableTip => 'Developer mode is enabled.';

  @override
  String get messageTest => 'Message test';

  @override
  String get messageTestTip => 'This is a message.';

  @override
  String get crashTest => 'Crash test';

  @override
  String get crashDetected => 'Crash detected';

  @override
  String crashDetectedTip(Object name) {
    return 'The app failed to finish launching twice in a row. To break the loop, the profile $name has been deselected and automatic setup was skipped. You can select it again at any time.';
  }

  @override
  String get launchInterrupted => 'Launch did not finish';

  @override
  String get launchInterruptedTip =>
      'The app exited unexpectedly while it was starting up last time. Automatic setup was skipped for this launch; you can start it manually to retry.';

  @override
  String get clearData => 'Clear data';

  @override
  String get textScale => 'Text scaling';

  @override
  String get textScalePreview => 'Text in the app will look like this';

  @override
  String get followSystem => 'Follow system';

  @override
  String get internet => 'Internet';

  @override
  String get systemApp => 'System apps';

  @override
  String get noNetworkApp => 'No-network apps';

  @override
  String get restoreStrategy => 'Restore strategy';

  @override
  String get restoreStrategyOverride => 'Override';

  @override
  String get restoreStrategyCompatible => 'Compatible';

  @override
  String get logsTest => 'Logs test';

  @override
  String emptyTip(Object label) {
    return '$label cannot be empty';
  }

  @override
  String urlTip(Object label) {
    return '$label must be a URL';
  }

  @override
  String get invalidLinkTip => 'Not a subscription link or a proxy share link';

  @override
  String numberTip(Object label) {
    return '$label must be a number';
  }

  @override
  String numberRangeTip(Object label, Object min, Object max) {
    return '$label must be between $min and $max';
  }

  @override
  String get interval => 'Interval';

  @override
  String existsTip(Object label) {
    return '$label already exists';
  }

  @override
  String maxLengthTip(Object label, Object max) {
    return '$label must be at most $max characters';
  }

  @override
  String get singleImport => 'Single import';

  @override
  String get batchImport => 'Batch import';

  @override
  String get batchUrlInputTip => 'One URL per line';

  @override
  String get batchLinkInputTip => 'One link per line';

  @override
  String batchPreviewTip(Object count, Object skipped) {
    return '$count to add, $skipped skipped as existing';
  }

  @override
  String lineIssueTip(Object line, Object message) {
    return 'Line $line: $message';
  }

  @override
  String singleValueTip(Object label) {
    return '$label must be a single item';
  }

  @override
  String deleteTip(Object label) {
    return 'Are you sure you want to delete this $label?';
  }

  @override
  String deleteMultipTip(Object label) {
    return 'Are you sure you want to delete the selected $label?';
  }

  @override
  String nullTip(Object label) {
    return 'No $label yet';
  }

  @override
  String get script => 'Script';

  @override
  String get color => 'Color';

  @override
  String get unnamed => 'Unnamed';

  @override
  String get pleaseEnterScriptName => 'Please enter a script name';

  @override
  String get mixedPort => 'Mixed port';

  @override
  String get socksPort => 'SOCKS port';

  @override
  String get redirPort => 'Redir port';

  @override
  String get tproxyPort => 'TProxy port';

  @override
  String portTip(Object label) {
    return '$label must be between 1024 and 49151';
  }

  @override
  String get portConflictTip => 'Please enter a different port';

  @override
  String get import => 'Import';

  @override
  String get importFile => 'Import from file';

  @override
  String get importUrl => 'Import from URL';

  @override
  String get startFromScratch => 'Start from scratch';

  @override
  String details(Object label) {
    return '$label details';
  }

  @override
  String get creationTime => 'Creation time';

  @override
  String get process => 'Process';

  @override
  String get host => 'Host';

  @override
  String get destination => 'Destination';

  @override
  String get destinationGeoIP => 'Destination GeoIP';

  @override
  String get destinationIPASN => 'Destination IP ASN';

  @override
  String get specialProxy => 'Special proxy';

  @override
  String get specialRules => 'Special rules';

  @override
  String get remoteDestination => 'Remote destination';

  @override
  String get networkType => 'Network type';

  @override
  String get proxyChains => 'Proxy chain';

  @override
  String get log => 'Log';

  @override
  String get connection => 'Connection';

  @override
  String get request => 'Request';

  @override
  String get connected => 'Connected';

  @override
  String get disconnected => 'Disconnected';

  @override
  String get connecting => 'Connecting…';

  @override
  String get dnsHijacking => 'DNS hijacking';

  @override
  String get coreStatus => 'Core status';

  @override
  String get appendSystemDns => 'Append system DNS';

  @override
  String get editRule => 'Edit rule';

  @override
  String get addedRules => 'Added rules';

  @override
  String get addedRulesAfterScript =>
      'Inserted after the script runs, ahead of the profile\'s rules';

  @override
  String get controlGlobalAddedRules => 'Control global added rules';

  @override
  String get quickActions => 'Quick actions';

  @override
  String get rulePresetBlockQuic => 'Block QUIC';

  @override
  String get rulePresetBlockStun => 'Block STUN';

  @override
  String get rulePresetBlockDot => 'Block DNS over TLS';

  @override
  String get rulePresetBlockLoopback => 'Block proxy loopback';

  @override
  String get rulePresetSystemServicesDirect => 'Apple and Microsoft direct';

  @override
  String get rulePresetBittorrentDirect => 'BitTorrent direct';

  @override
  String get rulePresetLanDirect => 'LAN direct';

  @override
  String get extendScript => 'Extend script';

  @override
  String get goToConfigureScript => 'Go to script configuration';

  @override
  String get goToConfigureAddedRules => 'Go to added rules configuration';

  @override
  String get editGlobalRules => 'Edit global rules';

  @override
  String get confirmForceCrashCore =>
      'Are you sure you want to force crash the core?';

  @override
  String get confirmClearAllData => 'Are you sure you want to clear all data?';

  @override
  String get loading => 'Loading…';

  @override
  String yearsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years ago',
      one: '1 year ago',
    );
    return '$_temp0';
  }

  @override
  String monthsAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months ago',
      one: '1 month ago',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String minutesAgo(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String get justNow => 'Just now';

  @override
  String yearsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '${count}y ago',
    );
    return '$_temp0';
  }

  @override
  String monthsAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '${count}mo ago',
    );
    return '$_temp0';
  }

  @override
  String daysAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '${count}d ago',
    );
    return '$_temp0';
  }

  @override
  String hoursAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '${count}h ago',
    );
    return '$_temp0';
  }

  @override
  String minutesAgoShort(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '${count}m ago',
    );
    return '$_temp0';
  }

  @override
  String get noLongerRemind => 'Don\'t remind me again';

  @override
  String get turnOn => 'Turn on';

  @override
  String get turnOff => 'Turn off';

  @override
  String get vpnConfigChangeDetected => 'VPN settings changed. Tap to restart';

  @override
  String get restart => 'Restart';

  @override
  String get speedStatistics => 'Speed statistics';

  @override
  String get resetPageChangesTip =>
      'This page has changes. Are you sure you want to reset?';

  @override
  String get customProfile => 'Custom';

  @override
  String get customResources => 'Custom';

  @override
  String get unknownNetworkError => 'Unknown network error';

  @override
  String get backupFromNewerVersion =>
      'This backup comes from a newer version of the app. Update the app before restoring it';

  @override
  String get networkTimeoutError =>
      'The request timed out. Check your network or proxy, then try again';

  @override
  String get networkHostLookupError =>
      'Couldn\'t resolve the server address. Check that the URL is correct and DNS is working';

  @override
  String get monochromeIcon => 'Monochrome icon';

  @override
  String get networkConnectionError =>
      'Couldn\'t connect to the server. Check your network connection or proxy settings';

  @override
  String get networkTlsError =>
      'Secure connection failed. The server\'s certificate may be invalid, or the connection is being intercepted';

  @override
  String get networkCancelledError => 'The request was cancelled';

  @override
  String networkAccessDeniedError(Object code) {
    return 'The server denied access (HTTP $code). The link may have expired, or the credentials are wrong';
  }

  @override
  String networkNotFoundError(Object code) {
    return 'Nothing was found at this address (HTTP $code). Check that the URL is correct';
  }

  @override
  String get networkRateLimitedError =>
      'Too many requests (HTTP 429). Wait a moment and try again';

  @override
  String networkServerError(Object code) {
    return 'The server ran into a problem (HTTP $code). Try again later';
  }

  @override
  String networkBadResponseError(Object code) {
    return 'The server rejected the request (HTTP $code)';
  }

  @override
  String networkRequestFailed(Object detail) {
    return 'Network request failed: $detail';
  }

  @override
  String get invalidBackupFile => 'Invalid backup file';

  @override
  String backupTooManyFiles(Object count) {
    return 'Backup exceeds the limit of $count files';
  }

  @override
  String backupTooLarge(Object size) {
    return 'Backup exceeds the $size MB uncompressed size limit';
  }

  @override
  String get pruneCache => 'Prune cache';

  @override
  String get backupAndRestore => 'Backup and restore';

  @override
  String get restore => 'Restore';

  @override
  String get restoreSuccess => 'Restore successful';

  @override
  String get restoreOnlyConfig => 'Restore profiles only';

  @override
  String get restoreAllData => 'Restore all data';

  @override
  String get addProfile => 'Add profile';

  @override
  String get delayTest => 'Delay test';

  @override
  String get proxyGroupEmpty => 'Proxy group is empty';

  @override
  String get confirmExitWindow =>
      'Are you sure you want to exit the current window?';

  @override
  String get optional => 'Optional';

  @override
  String get maxFailedTimes => 'Max failures';

  @override
  String get testInterval => 'Test interval';

  @override
  String get excludeFilter => 'Exclude filter';

  @override
  String get expectedStatus => 'Expected status';

  @override
  String get strategy => 'Strategy';

  @override
  String get tolerance => 'Tolerance';

  @override
  String get inputProxyGroupName => 'Enter the proxy group name';

  @override
  String get helperCorruptTip =>
      'Helper service unavailable; TUN mode cannot be enabled. Reinstall FlClash to restore it.';

  @override
  String get helperInsecureDirTip =>
      'The folder the Helper is copied to (FlClashHelperService under Program Files) can be modified by other accounts, so the Helper service cannot be registered. Check that folder\'s permissions and try again.';

  @override
  String get tunAuthorizationFailed =>
      'TUN could not be authorized, so it is not used in this run.';

  @override
  String get sudoPasswordTitle => 'Enter your password for sudo';

  @override
  String coreBlockedByPolicyTip(Object code) {
    return 'Windows refused to run FlClashCore.exe (error $code). An app control policy such as Smart App Control or AppLocker blocks unsigned programs; allow FlClash in that policy or turn it off, then try again.';
  }

  @override
  String get coreBlockedBySmartAppControlTip =>
      'Windows Smart App Control blocked FlClashCore.exe because it is not signed. Open Windows Security → App & browser control → Smart App Control settings, choose Off, then start FlClash again. Smart App Control cannot be turned back on without reinstalling Windows.';

  @override
  String get hideFromList => 'Hide from list';

  @override
  String get testWhenUsed => 'Test when used';

  @override
  String get disableUDP => 'Disable UDP';

  @override
  String get confirmDeleteProxyGroup =>
      'Are you sure you want to delete this proxy group?';

  @override
  String get ruleEmpty => 'Rule is empty';

  @override
  String get inputRuleContent => 'Enter the rule content';

  @override
  String get ruleSet => 'Rule set';

  @override
  String get selectRuleSet => 'Please select a rule set';

  @override
  String get splitStrategy => 'Split strategy';

  @override
  String get selectSplitStrategy => 'Please select a split strategy';

  @override
  String get noResolveHostname => 'Don\'t resolve hostname';

  @override
  String get matchSourceIp => 'Match source IP';

  @override
  String get basicInfo => 'Basic info';

  @override
  String get additionalParameters => 'Additional parameters';

  @override
  String get proxyType => 'Proxy type';

  @override
  String get basicStrategy => 'Basic strategies';

  @override
  String get editProxy => 'Edit proxy';

  @override
  String get addNodes => 'Add nodes';

  @override
  String get addProxyGroup => 'Add proxy group';

  @override
  String get editProxyGroup => 'Edit proxy group';

  @override
  String get iconUrl => 'Icon URL';

  @override
  String get iconRecords => 'Icon records';

  @override
  String get custom => 'Custom';

  @override
  String get ruleActionDomainDesc => 'Match the full domain';

  @override
  String get ruleActionDomainSuffixDesc => 'Match a domain suffix';

  @override
  String get ruleActionDomainKeywordDesc => 'Match a domain keyword';

  @override
  String get ruleActionDomainRegexDesc => 'Match a domain regex';

  @override
  String get ruleActionDomainWildcardDesc =>
      'Wildcard match; only * and ? are supported';

  @override
  String get ruleActionGeositeDesc => 'Match domains in Geosite';

  @override
  String get ruleActionIpCidrDesc => 'Match an IP address range';

  @override
  String get ruleActionIpCidr6Desc =>
      'Match an IP address range; IP-CIDR6 is just an alias';

  @override
  String get ruleActionIpSuffixDesc => 'Match an IP suffix range';

  @override
  String get ruleActionIpAsnDesc => 'Match the IP\'s ASN';

  @override
  String get ruleActionGeoipDesc => 'Match the IP\'s country code';

  @override
  String get ruleActionSrcGeoipDesc => 'Match the source IP\'s country code';

  @override
  String get ruleActionSrcIpAsnDesc => 'Match the source IP\'s ASN';

  @override
  String get ruleActionSrcIpCidrDesc => 'Match a source IP address range';

  @override
  String get ruleActionSrcIpSuffixDesc => 'Match a source IP suffix range';

  @override
  String get ruleActionDstPortDesc => 'Match the destination port range';

  @override
  String get ruleActionSrcPortDesc => 'Match the source port range';

  @override
  String get ruleActionInPortDesc => 'Match the inbound port';

  @override
  String get ruleActionInTypeDesc => 'Match the inbound type';

  @override
  String get ruleActionInUserDesc =>
      'Match the inbound username; separate multiple usernames with /';

  @override
  String get ruleActionInNameDesc => 'Match the inbound name';

  @override
  String get ruleActionRematchNameDesc =>
      'Match the rematch name; separate multiple names with /';

  @override
  String get ruleActionProcessPathDesc => 'Match by the full process path';

  @override
  String get ruleActionProcessPathRegexDesc => 'Match by process path regex';

  @override
  String get ruleActionProcessPathWildcardDesc =>
      'Match by process path wildcard; only * and ? are supported';

  @override
  String get ruleActionProcessNameDesc =>
      'Match by process name; matches the package name on Android';

  @override
  String get ruleActionProcessNameRegexDesc =>
      'Match by process name regex; matches the package name on Android';

  @override
  String get ruleActionProcessNameWildcardDesc =>
      'Match by process name wildcard; only * and ? are supported';

  @override
  String get ruleActionUidDesc => 'Match the Linux user ID';

  @override
  String get ruleActionNetworkDesc => 'Match TCP or UDP';

  @override
  String get ruleActionDscpDesc =>
      'Match the DSCP mark (tproxy UDP inbound only)';

  @override
  String get ruleActionRuleSetDesc =>
      'Reference a rule set; requires rule-providers';

  @override
  String get ruleActionAndDesc => 'Logical rule AND';

  @override
  String get ruleActionOrDesc => 'Logical rule OR';

  @override
  String get ruleActionNotDesc => 'Logical rule NOT';

  @override
  String get ruleActionSubRuleDesc =>
      'Match into a sub-rule; mind the parentheses';

  @override
  String get ruleActionMatchDesc => 'Match all requests, no conditions needed';

  @override
  String get contentNotEmpty => 'Content cannot be empty';

  @override
  String get splitStrategyNotEmpty => 'Split strategy cannot be empty';

  @override
  String get timeout => 'Timeout';

  @override
  String get delayFailed => 'Failed';

  @override
  String invalidSubRule(Object subRule) {
    return '$subRule is an invalid SUB_RULE';
  }

  @override
  String invalidPolicy(Object target) {
    return '$target is an invalid policy';
  }

  @override
  String invalidProxyProvider(Object providerName) {
    return '$providerName is an invalid proxy provider';
  }

  @override
  String invalidRuleSet(Object ruleSet) {
    return '$ruleSet is an invalid rule set';
  }

  @override
  String get invalidNetworkContent => 'Only tcp or udp is supported';

  @override
  String get invalidRangeContent =>
      'Enter numbers or ranges such as 80 or 8000-9000, separated by /';

  @override
  String get invalidDscpContent => 'A DSCP mark cannot exceed 63';

  @override
  String get invalidCidrContent =>
      'Enter an IP range in CIDR form such as 192.168.0.0/16';

  @override
  String get invalidPortRangeContent =>
      'Enter a port or a range such as 443 or 8000-9000';

  @override
  String get invalidHostContent => 'Enter a domain or an IP address';

  @override
  String get invalidListenContent =>
      'Enter an address and port such as 0.0.0.0:1053';

  @override
  String invalidProxy(Object proxyName) {
    return '$proxyName is an invalid proxy';
  }

  @override
  String get locationPermissionRequired => 'Location permission required';

  @override
  String locationPermissionGuide(Object appName) {
    return '1. Open System Settings > Privacy & Security\n2. Choose Location Services\n3. Find and check $appName in the list\n\nWhen you are done, return to the app to continue. Thank you for your cooperation.';
  }

  @override
  String get prerequisites => 'Prerequisites';

  @override
  String get ignoreBatteryOptimization => 'Ignore battery optimization';

  @override
  String get locationPermission => 'Location permission';

  @override
  String get locationPermissionDesc =>
      'The system requires location permission to read the Wi-Fi name. On Android choose \"Allow all the time\", otherwise the Wi-Fi name cannot be read while the app is in the background.';

  @override
  String get excludeSsids => 'Exclude SSIDs';

  @override
  String get excludeSsidsDesc =>
      'When connected to Wi-Fi with an excluded SSID, the app\'s running state switches automatically.';

  @override
  String get ssidsEmpty => 'SSIDs are empty';

  @override
  String get onDemand => 'On demand';

  @override
  String get locationPermissionDeniedMessage =>
      'Location permission was denied, so the current Wi-Fi name cannot be read. Please enable location permission manually in system settings.';

  @override
  String get addSsid => 'Add SSID';

  @override
  String get editSsid => 'Edit SSID';

  @override
  String get authorized => 'Authorized';

  @override
  String get tapToAuthorize => 'Tap to authorize';

  @override
  String get suspended => 'Suspended…';

  @override
  String get resourceUpdateInterval => 'Auto-update interval';

  @override
  String get resourceUpdateIntervalTip =>
      'The auto-update interval must be greater than 0';

  @override
  String get hours => 'hours';

  @override
  String get minutes => 'minutes';

  @override
  String get geoResources => 'Geo';

  @override
  String geoSkipped(Object name) {
    return '$name is already up to date';
  }

  @override
  String geoUpdated(Object name) {
    return '$name updated';
  }

  @override
  String secondsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconds',
      one: '1 second',
    );
    return '$_temp0';
  }

  @override
  String proxiesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label proxies',
      one: '1 proxy',
    );
    return '$_temp0';
  }

  @override
  String rulesCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label rules',
      one: '1 rule',
    );
    return '$_temp0';
  }

  @override
  String proxyGroupsCount(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label proxy groups',
      one: '1 proxy group',
    );
    return '$_temp0';
  }

  @override
  String get changelogBreaking => 'Breaking changes';

  @override
  String get changelogFeatures => 'New features';

  @override
  String get changelogFixes => 'Bug fixes';

  @override
  String get changelogPerformance => 'Performance';

  @override
  String get changelogReverts => 'Reverts';

  @override
  String get close => 'Close';

  @override
  String get back => 'Back';

  @override
  String get minimize => 'Minimize';

  @override
  String get maximize => 'Maximize';

  @override
  String get unmaximize => 'Restore down';

  @override
  String get pinWindow => 'Pin window';

  @override
  String get unpinWindow => 'Unpin window';

  @override
  String get exitFullScreen => 'Exit full screen';

  @override
  String get torch => 'Flashlight';

  @override
  String get pickFromAlbum => 'Choose from album';

  @override
  String get scrollToSelected => 'Scroll to selected';

  @override
  String viewAllInApp(Object count) {
    return 'View all in app ($count total)';
  }

  @override
  String get showMore => 'Expand';

  @override
  String get showLess => 'Collapse';

  @override
  String get previousMatch => 'Previous match';

  @override
  String get nextMatch => 'Next match';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get noSearchResults => 'No matching results';

  @override
  String get noActiveConnections => 'No active connections';

  @override
  String get noFailedConnections => 'No failed connections';

  @override
  String get noFailedDnsQueries => 'No failed DNS queries';

  @override
  String get noCachedDnsQueries => 'No DNS queries answered from cache';

  @override
  String get noFailedHttpRequests => 'No failed HTTP requests';

  @override
  String get noRewrittenHttpRequests => 'No rewritten HTTP requests';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get authorize => 'Authorize';

  @override
  String get installedAppsPermissionRequired => 'App list permission required';

  @override
  String get installedAppsPermissionDesc =>
      'This system hides the installed app list until the permission is granted. Authorize it to configure the per-app proxy.';

  @override
  String get installedAppsPermissionDeniedMessage =>
      'The app list permission was denied, so installed apps cannot be listed. Please grant it manually in system settings.';

  @override
  String get outboundIp => 'Outbound IP';

  @override
  String get ipAddress => 'IP address';

  @override
  String get ipQualityGood => 'Good';

  @override
  String get ipQualityNormal => 'Normal';

  @override
  String get ipQualityRisky => 'Risky';

  @override
  String get ipType => 'Type';

  @override
  String get ipTypeResidential => 'Residential';

  @override
  String get ipTypeMobile => 'Mobile network';

  @override
  String get ipTypeBusiness => 'Business';

  @override
  String get ipTypeHosting => 'Data center';

  @override
  String get ipFlagProxy => 'Proxy';

  @override
  String get ipFlagVpn => 'VPN';

  @override
  String get ipFlagTor => 'Tor';

  @override
  String get ipFlagAbuser => 'Abuse history';

  @override
  String get ipOrganization => 'Organization';

  @override
  String get ipAsn => 'ASN';

  @override
  String get ipQualitySources => 'Sources';

  @override
  String get ipQualityFailed => 'Couldn\'t determine the IP type';

  @override
  String get ipQualityRetry => 'Check again';

  @override
  String get ipSourceNoType => 'No type';

  @override
  String get ipSourceRateLimited => 'Rate limited';

  @override
  String get ipSourceIpMismatch => 'Different outbound IP';

  @override
  String get ipScore => 'Purity';

  @override
  String get ipScoreBreakdown => 'Score breakdown';

  @override
  String get ipScoreClear => 'None';

  @override
  String ipScoreHits(Object hits, Object total) {
    return '$hits/$total sources';
  }

  @override
  String get ipScoreUnavailable => 'No score';

  @override
  String get ipScoreNoDeductions => 'Nothing deducted';

  @override
  String get hideIp => 'Hide IP';

  @override
  String get editorUnavailable => 'Editor unavailable';

  @override
  String get replace => 'Replace';

  @override
  String get replaceAll => 'Replace all';

  @override
  String get cameraPermissionRequired => 'Camera permission required';

  @override
  String get cameraPermissionDesc =>
      'Allow camera access in system settings to scan QR codes, or choose a QR code image from the album.';

  @override
  String get cameraUnavailable => 'Camera unavailable';

  @override
  String get retry => 'Retry';

  @override
  String get invalidProfileQrcode =>
      'This QR code doesn\'t contain a profile link';

  @override
  String get dnsQueries => 'DNS queries';

  @override
  String get recordType => 'Record type';

  @override
  String get answers => 'Answers';

  @override
  String get responseCode => 'Response code';

  @override
  String get error => 'Error';

  @override
  String get initiator => 'Initiator';

  @override
  String get cache => 'Cache';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get nonTextProviderFile => 'This external resource is not a text file';

  @override
  String get addCustomProxy => 'Add proxy';

  @override
  String get definitionNotMap =>
      'The configuration must be a YAML mapping with a name and a type';

  @override
  String get ruleTextInvalid =>
      'The rule must start with a supported type, such as DOMAIN,example.com,DIRECT';

  @override
  String get ruleListInvalid =>
      'The rules must be a YAML list with one rule per item, such as - DOMAIN,example.com,DIRECT';

  @override
  String get shareLinksInvalid => 'No proxy could be read from the links';

  @override
  String shareLinkUnreadable(Object link) {
    return 'No proxy could be read from $link';
  }

  @override
  String proxiesProfileLabel(Object name, Object count) {
    return '$name and others ($count proxies)';
  }

  @override
  String get singleShareLinkOnly =>
      'Enter one link here; edit several from the quick edit of the list';

  @override
  String get username => 'Username';

  @override
  String get emptyFallback => 'Empty fallback';

  @override
  String get defaultSelected => 'Default selection';

  @override
  String get hashByInUser => 'Hash by inbound user';

  @override
  String get appProxiesEmpty => 'No local proxies';

  @override
  String get nodes => 'Nodes';

  @override
  String get localProxies => 'Local proxies';

  @override
  String get customIssueEmptyName => 'The name is empty';

  @override
  String customIssueReservedName(Object name) {
    return '$name is a built-in policy name and cannot be used here';
  }

  @override
  String customIssueDuplicateName(Object name) {
    return 'The name $name is already used by another proxy or proxy group';
  }

  @override
  String customIssueCoreRejected(Object message) {
    return 'The core cannot parse this proxy: $message';
  }

  @override
  String customIssueMissingProxies(Object names) {
    return 'These proxies or policies do not exist: $names';
  }

  @override
  String customIssueMissingProviders(Object names) {
    return 'These proxy providers do not exist: $names';
  }

  @override
  String get customIssueNoProxySource =>
      'No proxies or proxy providers are selected, so the core rejects this group';

  @override
  String customIssueGroupLoop(Object path) {
    return 'Proxy groups reference each other in a loop: $path';
  }

  @override
  String customIssueInvalidEmptyFallback(Object name) {
    return 'The empty fallback must be a proxy, but $name does not exist or is a proxy group';
  }

  @override
  String customIssueInvalidFilter(Object name, Object message) {
    return '$name is not a valid regex: $message';
  }

  @override
  String customIssueMissingDialer(Object name) {
    return 'The dialer proxy $name does not exist';
  }

  @override
  String customIssueDialerLoop(Object proxy, Object target) {
    return '$proxy dials through $target, which leads back to $proxy, so the dial loops';
  }

  @override
  String dialerProxyLoopStopped(Object name) {
    return 'Dialing through $name leads back to the proxy that uses it, so the connection was stopped';
  }

  @override
  String scriptNotification(Object script, Object text) {
    return 'Script $script\n$text';
  }

  @override
  String customIssuesSummary(Object count) {
    return '$count items have problems, and applying this profile may fail';
  }

  @override
  String providerInUse(Object label, Object profiles) {
    return '$label is still used by $profiles, which will not work properly once it is deleted. Are you sure you want to delete it?';
  }

  @override
  String proxyGroupInUse(Object label) {
    return '$label is still named by rules, proxy groups, dialer proxies, DNS or NTP in this profile, which stop working once it is deleted. Are you sure you want to delete it?';
  }

  @override
  String proxiesRemovedTip(Object removed) {
    return 'These proxies will be deleted: $removed. A line whose name changed counts as a new proxy, and custom profiles naming the deleted ones will flag them as missing. Apply anyway?';
  }

  @override
  String proxiesReplacedTip(Object removed, Object added) {
    return 'These proxies will be deleted: $removed. These will be added: $added. A line whose name changed counts as a new proxy, and custom profiles naming the deleted ones will flag them as missing. Apply anyway?';
  }

  @override
  String get fontSize => 'Size';

  @override
  String get large => 'Large';

  @override
  String get extraLarge => 'Extra large';

  @override
  String get switchProfile => 'Switch profile';

  @override
  String get lastUpdated => 'Last updated';

  @override
  String get filters => 'Filters';

  @override
  String get label => 'Label';

  @override
  String get regex => 'Regex';

  @override
  String get matchCase => 'Match case';

  @override
  String get iconSets => 'Icon sets';

  @override
  String get invalidIconSet => 'Not a valid icon set';

  @override
  String get recommendedIcons => 'Suggested';

  @override
  String get localImage => 'Local image';

  @override
  String get iconSetsEmptyTip =>
      'No icon sets yet. Add them in Custom profile resources → Icon sets';

  @override
  String get outbound => 'Outbound';

  @override
  String get strictRoute => 'Strict route';

  @override
  String get congestionController => 'TCP congestion control';

  @override
  String get routeExcludeAddress => 'Route exclude addresses';

  @override
  String get keepAliveIdle => 'TCP keep-alive idle';

  @override
  String get disableKeepAlive => 'Disable TCP keep-alive';

  @override
  String get routingMark => 'Routing mark';

  @override
  String get strictRouteDesc =>
      'With IPv6 off, strict route also blocks this device’s IPv6 connections.';

  @override
  String get initFailed => 'Startup failed';

  @override
  String get initFailedTip =>
      'FlClash ran into an error while starting and can\'t continue. Copy the details to report the problem. If it keeps happening, clearing the data usually lets the app start again.';

  @override
  String get errorDetails => 'Error details';

  @override
  String get stackTrace => 'Stack trace';

  @override
  String get clearDataAndExitTip =>
      'This deletes all profiles, settings, and local data, then closes the app. Open it again to start fresh.';

  @override
  String clearDataFailed(Object detail) {
    return 'Couldn\'t clear the data: $detail';
  }

  @override
  String get bypassPrivateRoute => 'Bypass private addresses';

  @override
  String get disableIcmpForwarding => 'Disable ICMP forwarding';

  @override
  String get disableIcmpForwardingDesc =>
      'With ICMP forwarding disabled, ping no longer shows the real latency.';

  @override
  String get excludeInterface => 'Excluded interfaces';

  @override
  String get includeInterface => 'Included interfaces';

  @override
  String get includeInterfaceDesc =>
      'Once set, excluded interfaces no longer apply.';

  @override
  String get includeUid => 'Included user IDs';

  @override
  String get excludeUid => 'Excluded user IDs';

  @override
  String get excludeSrcPort => 'Excluded source ports';

  @override
  String get excludeDstPort => 'Excluded destination ports';

  @override
  String get udpTimeout => 'UDP timeout';

  @override
  String get udpTimeoutDesc => 'The UDP timeout is in seconds.';

  @override
  String get dnsHijackDesc =>
      'Without this entry, TUN hijacks every DNS query to port 53 (any:53).';

  @override
  String get tunOverrideDesc =>
      'Added entries override every profile; a custom profile’s own entries win.';

  @override
  String get generalOverrideDesc =>
      'Added entries replace every profile’s own setting.';

  @override
  String get profileTunSettingsDesc =>
      'For this profile only; wins over the TUN overrides in network settings.';

  @override
  String settingsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count settings',
      one: '1 setting',
    );
    return '$_temp0';
  }

  @override
  String sectionsInEffect(Object count) {
    return '$count in effect';
  }

  @override
  String itemsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get additionalPrefix => 'Name prefix';

  @override
  String get additionalSuffix => 'Name suffix';

  @override
  String get skipCertVerify => 'Skip certificate verification';

  @override
  String get ipVersion => 'IP version';

  @override
  String get addFilters => 'Add filters';

  @override
  String failedItem(Object label, Object message) {
    return '$label: $message';
  }

  @override
  String failedCount(Object count) {
    return '$count items failed. Tap to view';
  }

  @override
  String get importConfigInvalid =>
      'This file is not a config that can be imported';

  @override
  String get importConfigReplaceTip =>
      'Importing replaces the proxy groups, rules and settings this profile has now';

  @override
  String get networkName => 'Network name';

  @override
  String get networkSecret => 'Network secret';

  @override
  String get peers => 'Peers';

  @override
  String get virtualIpv4 => 'Virtual IPv4';

  @override
  String get hostname => 'Hostname';

  @override
  String get exitNodes => 'Exit nodes';

  @override
  String get cipher => 'Cipher';

  @override
  String get protocol => 'Protocol';

  @override
  String get protocolParam => 'Protocol parameter';

  @override
  String get obfs => 'Obfuscation';

  @override
  String get obfsParam => 'Obfuscation parameter';

  @override
  String get obfsPassword => 'Obfuscation password';

  @override
  String get obfsMode => 'Obfuscation mode';

  @override
  String get obfsHost => 'Obfuscation host';

  @override
  String get plugin => 'Plugin';

  @override
  String get pluginMode => 'Plugin mode';

  @override
  String get pluginHost => 'Plugin host';

  @override
  String get pluginPath => 'Plugin path';

  @override
  String get pluginUsername => 'Plugin username';

  @override
  String get pluginPassword => 'Plugin password';

  @override
  String get pluginCipher => 'Plugin cipher';

  @override
  String get privateKey => 'Private key';

  @override
  String get publicKey => 'Public key';

  @override
  String get privateKeyPassphrase => 'Private key passphrase';

  @override
  String get preSharedKey => 'Pre-shared key';

  @override
  String get secretKey => 'Key';

  @override
  String get transport => 'Transport';

  @override
  String get uploadBandwidth => 'Upload bandwidth';

  @override
  String get downloadBandwidth => 'Download bandwidth';

  @override
  String get protocolVersion => 'Protocol version';

  @override
  String get portHopping => 'Port hopping';

  @override
  String get hopInterval => 'Hop interval';

  @override
  String get congestionControl => 'Congestion control';

  @override
  String get udpRelayMode => 'UDP relay mode';

  @override
  String get allowedIps => 'Allowed IPs';

  @override
  String get remoteDnsResolve => 'Remote DNS resolution';

  @override
  String get clientFingerprint => 'Client fingerprint';

  @override
  String get requestHeaders => 'Request headers';

  @override
  String transportHeaders(Object transport) {
    return '$transport Headers';
  }

  @override
  String get required => 'Required';

  @override
  String get ageSecretKey => 'Age secret key';

  @override
  String get ageEncryptedProfile => 'Encrypted profile';

  @override
  String get ageSecretKeyRequiredTip =>
      'This profile is encrypted with age and needs an age secret key to decrypt';

  @override
  String get currentOutboundDesc =>
      'Holds the start button and can\'t be removed';

  @override
  String get running => 'Running';

  @override
  String get root => 'Root';

  @override
  String get notRunning => 'Not running';

  @override
  String trafficPeak(Object value) {
    return 'Peak $value';
  }

  @override
  String trafficTotal(Object value) {
    return 'Total $value';
  }

  @override
  String get ipTypeUnknown => 'Unknown type';

  @override
  String get tapIconToRetry => 'Tap the icon to retry';

  @override
  String get networkTakeover => 'Traffic takeover';

  @override
  String portValue(Object port) {
    return 'Port $port';
  }

  @override
  String serviceAbnormalCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count issues',
      one: '1 issue',
    );
    return '$_temp0';
  }

  @override
  String get serviceAllAvailable => 'All available';

  @override
  String get serviceShownOnDashboard => 'Shown on the dashboard';

  @override
  String groupTimeoutCount(Object count) {
    return '$count timed out';
  }

  @override
  String get groupCountUnit => 'groups';

  @override
  String groupCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groups',
      one: '1 group',
    );
    return '$_temp0';
  }

  @override
  String get proxyGroupsAfterStart =>
      'Groups show up here once the core starts';

  @override
  String get usedShort => 'used';

  @override
  String profileUpdatedAt(Object time) {
    return 'Updated $time';
  }

  @override
  String profileExpiresIn(Object date, num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'Expires $date, $_temp0 left';
  }

  @override
  String profileDaysLeft(num days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String get target => 'Target';

  @override
  String get outboundExit => 'Exit';

  @override
  String get duration => 'Duration';

  @override
  String get traffic => 'Traffic';

  @override
  String get initiatorShort => 'From';

  @override
  String get result => 'Result';

  @override
  String get elapsed => 'Took';

  @override
  String get connectionStats => 'Connection stats';

  @override
  String get connectionStatsDesc =>
      'Live connections, recent requests and DNS queries';

  @override
  String get memoryInfoDesc => 'Memory the app and the core use';

  @override
  String get done => 'Done';

  @override
  String get dashboardAddableSection => 'Available to add';

  @override
  String get statusCardSettings => 'Status card settings';

  @override
  String get statusExitAddress => 'Exit IP check';

  @override
  String get statusExitAddressDesc =>
      'When off, the card shows the run time, profile and outbound mode';

  @override
  String get statusStyleClassic => 'Classic';

  @override
  String get statusStyleBloom => 'Bloom';

  @override
  String dashboardReplaceCard(Object name) {
    return 'Replace $name';
  }

  @override
  String customImportDroppedSubRules(num count, Object label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$label SUB-RULE rules were dropped, since custom profiles do not support sub-rules',
      one:
          '1 SUB-RULE rule was dropped, since custom profiles do not support sub-rules',
    );
    return '$_temp0';
  }

  @override
  String get autoInclude => 'Auto-include';

  @override
  String get allReferencedProxies => 'All referenced proxies';

  @override
  String get allReferencedProxyProviders => 'All referenced proxy providers';

  @override
  String get clearDnsCache => 'Clear DNS cache';

  @override
  String get dnsCacheCleared => 'DNS cache cleared';

  @override
  String get clearDnsCacheFailed => 'Failed to clear DNS cache';

  @override
  String get select => 'Select';

  @override
  String get preferred => 'Preferred';

  @override
  String get addToLocalProxies => 'Add to local proxies';

  @override
  String addedToLocalProxies(Object name) {
    return 'Added $name to local proxies';
  }

  @override
  String alreadyInLocalProxies(Object name) {
    return '$name is already in local proxies';
  }

  @override
  String get mitm => 'MITM';

  @override
  String get httpsDecryption => 'HTTPS decryption';

  @override
  String get httpCapture => 'HTTP capture';

  @override
  String get httpCaptureNoHosts =>
      'Nothing is recorded until hosts are added under Hostname.';

  @override
  String get httpCaptureLimit => 'Maximum records';

  @override
  String get httpCaptureMemoryOnly => 'Kept in memory only';

  @override
  String get httpRequests => 'HTTP requests';

  @override
  String httpRequestCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count HTTP requests',
      one: '1 HTTP request',
    );
    return '$_temp0';
  }

  @override
  String latestHttpRequest(String request) {
    return 'Latest $request';
  }

  @override
  String get httpRequestsMissing =>
      'Requests made before capture was on, or since cleared, are not listed.';

  @override
  String get noHttpRequests => 'No requests yet';

  @override
  String get noHttpRequestsHint =>
      'This connection is decrypted, and the HTTP requests on it will appear here';

  @override
  String get httpRequestCleared => 'This request is no longer kept';

  @override
  String get httpCaptureOff => 'Capture is off';

  @override
  String get inProgress => 'In progress';

  @override
  String get method => 'Method';

  @override
  String get originalUrl => 'Original URL';

  @override
  String get httpTiming => 'Timing';

  @override
  String get httpWaiting => 'Waiting';

  @override
  String get httpReceiving => 'Receiving';

  @override
  String get requestBody => 'Request body';

  @override
  String get response => 'Response';

  @override
  String get responseBody => 'Response body';

  @override
  String get responseHeaders => 'Response headers';

  @override
  String get matchedRules => 'Matched rules';

  @override
  String get overview => 'Overview';

  @override
  String get viewAll => 'View all';

  @override
  String get copyAsBase64 => 'Copy as Base64';

  @override
  String get copyAsCurl => 'Copy as cURL';

  @override
  String get closeConnection => 'Close connection';

  @override
  String get copyHost => 'Copy host';

  @override
  String get copyDestination => 'Copy destination';

  @override
  String get copyRequest => 'Copy request';

  @override
  String get copyResponse => 'Copy response';

  @override
  String get copyResponseBody => 'Copy response body';

  @override
  String get httpBodyProtobufGuess =>
      'Read as Protobuf without its schema: field numbers only, and the types are guesses.';

  @override
  String get exportHar => 'Export HAR';

  @override
  String get mitmAddRejectRule => 'Add a reject rule';

  @override
  String get mitmAddMapLocalRule => 'Add a map local rule';

  @override
  String get httpExportPrivateTitle => 'Contains private data';

  @override
  String get httpExportPrivate =>
      'A request can carry cookies, tokens, passwords and form contents. Check what you share, and with whom.';

  @override
  String get mitmRuleCopiedForStash =>
      'This module is a Stash override, so the rule was copied for you to add by hand.';

  @override
  String get binaryData => 'Binary data';

  @override
  String get httpBodyNotKept => 'Not recorded while memory was short.';

  @override
  String get httpBodyTruncated => 'Only the start of this body was recorded.';

  @override
  String httpBodyUndecoded(Object encoding) {
    return 'Could not decode $encoding, so this is the data as it was sent.';
  }

  @override
  String get mitmEnableTip =>
      'FlClash will be able to read everything sent to the decrypted hosts, cookies and passwords included. Turn this on only for hosts you mean to rewrite.';

  @override
  String get generateCertificate => 'Generate certificate';

  @override
  String get regenerateCertificate => 'Regenerate certificate';

  @override
  String get regenerateCertificateTip =>
      'The new certificate replaces the current one, which FlClash takes out of this device\'s trusted roots where it can. Every other device that trusts the current one has to install the new one.';

  @override
  String get exportCertificate => 'Export certificate';

  @override
  String get installCertificate => 'Install to system';

  @override
  String get installCertificateSuccess => 'Certificate installed';

  @override
  String validUntil(Object date) {
    return 'Valid until $date';
  }

  @override
  String get mitmCertificateExportTip =>
      'Export it and trust it on the devices you want to decrypt.';

  @override
  String get mitmTrustReady => 'Trusted';

  @override
  String get mitmTrustUntrusted => 'Not fully trusted';

  @override
  String get mitmTrustNotInstalled => 'Not installed';

  @override
  String get mitmTrustChecking => 'Checking…';

  @override
  String get mitmCertificateAndroidReadyTip =>
      'Only apps that trust user certificates, mostly browsers, are decrypted.';

  @override
  String get mitmAndroidRootDesc =>
      'Without root, only apps that trust user certificates are decrypted.';

  @override
  String get mitmCertificateLinuxTip =>
      'Flatpak browsers need the exported certificate imported by hand.';

  @override
  String mitmCertutilMissing(Object command) {
    return 'Chrome and Firefox keep their own certificate stores, which need certutil: $command';
  }

  @override
  String mitmMissingStores(Object stores) {
    return 'Not yet in: $stores';
  }

  @override
  String get httpRequestsReadFailed => 'Couldn\'t read the requests';

  @override
  String get requestBodyReadFailed => 'Couldn\'t read the request body';

  @override
  String get responseBodyReadFailed => 'Couldn\'t read the response body';

  @override
  String mitmGrpcOverLimit(Object size) {
    return 'Inflates past $size MB; shown compressed';
  }

  @override
  String mitmUntrustedStores(Object stores) {
    return 'Installed but not trusted in: $stores';
  }

  @override
  String get mitmSystemStoreFailed =>
      'Adding the certificate to the system\'s trusted roots failed';

  @override
  String get mitmRootUntilReboot =>
      'No Magisk, KernelSU or APatch was found to keep the certificate. Install it again after the device restarts.';

  @override
  String get mitmRootPendingReboot =>
      'The certificate takes effect after the device restarts.';

  @override
  String get mitmInstallSystemCaTip =>
      'Root was found, so the certificate goes into the system\'s trusted certificates as a FlClash MITM CA module for Magisk, KernelSU or APatch. Every app on this device will then trust it, and anyone holding its private key could decrypt this device\'s HTTPS traffic. To undo it, regenerate the certificate or remove the module in the root manager and restart. If root is denied, it is installed as a user certificate instead.';

  @override
  String get mitmInstallUserCaTip =>
      'No root was found, so the certificate can only be installed as a user certificate. Only apps that trust user certificates, mostly browsers, are decrypted; other apps fail on the hosts you list, so leave those hosts out. On Android 11 and later you finish the install yourself in system settings.';

  @override
  String mitmCertificateSavedTip(Object fileName) {
    return 'Saved $fileName to Downloads. Install it in Settings under Security › Encryption & credentials › Install a certificate › CA certificate.';
  }

  @override
  String get openSettings => 'Open settings';

  @override
  String mitmRemoveOldCertificateTip(Object name) {
    return 'Remove the old certificate, $name, in Settings under Security › Encryption & credentials › Trusted credentials › User, then install the new one.';
  }

  @override
  String mitmOldCertificateLeftTip(Object name) {
    return 'The old certificate, $name, could not be removed. Remove it from the trusted roots yourself.';
  }

  @override
  String mitmOldSystemCertificateLeftTip(Object name) {
    return 'The old certificate, $name, is still among the system\'s trusted CAs. Allow FlClash root access in your root manager and regenerate, or remove the FlClash MITM CA module there and restart.';
  }

  @override
  String get removeCertificate => 'Remove certificate';

  @override
  String get removeCertificateSuccess => 'Certificate removed';

  @override
  String get mitmSystemStoreRemoveFailed =>
      'Removing the certificate from the system\'s trusted roots failed';

  @override
  String get mitmRemoveInSettings => 'Remove in Settings';

  @override
  String mitmRemoveUserCertificateTip(Object name) {
    return 'Android doesn\'t let apps remove user certificates. Remove $name in Settings under Security › Encryption & credentials › Trusted credentials › User.';
  }

  @override
  String get mitmCannotRemove => 'Can\'t remove';

  @override
  String get mitmRemoveSystemCertificateTip =>
      'The FlClash MITM CA root module added the certificate to the system. Allow FlClash root access in your root manager and try again, or remove the module there and restart.';

  @override
  String get mitmDecryptHost => 'Decrypt this host';

  @override
  String mitmDecryptHostTip(Object host) {
    return 'Add $host to the hostname list? FlClash can then read what is sent to it, cookies and passwords included.';
  }

  @override
  String get mitmClientRefusedCertificate =>
      'The client refused the certificate. Install the CA, or exclude this host if the app pins its certificate.';

  @override
  String get mitmExcludeHost => 'Exclude from decryption';

  @override
  String mitmExcludeHostTip(Object host) {
    return 'Add -$host to the top of the hostname list? The host is then never decrypted.';
  }

  @override
  String get urlRewrite => 'URL rewrite';

  @override
  String get headerRewrite => 'Header rewrite';

  @override
  String get bodyRewrite => 'Body rewrite';

  @override
  String get mapLocal => 'Map local';

  @override
  String get requestBodyMock => 'Request body mock';

  @override
  String get clientSourceAddress => 'Client addresses';

  @override
  String get skipVerifyHostname => 'Hosts without certificate checks';

  @override
  String get mitmModules => 'Modules';

  @override
  String get mitmModule => 'Module';

  @override
  String get mitmModuleInvalid =>
      'This is not a Surge module, a Loon plugin, a Quantumult X snippet or a Stash override';

  @override
  String get arguments => 'Arguments';

  @override
  String get mitmRoutingRules => 'Routing rules';

  @override
  String get mitmIgnoredLines => 'Ignored lines';

  @override
  String get mitmModuleRulesDesc => 'Matched before the profile’s rules.';

  @override
  String get mitmRequestRulesDesc =>
      'URL-REGEX and USER-AGENT rules run as URL rewrites, on HTTPS only for listed hosts.';

  @override
  String mitmActionModule(Object module) {
    return 'From $module';
  }

  @override
  String mitmModuleSystemTip(Object system) {
    return 'Written for $system; some lines may not match apps on this device.';
  }

  @override
  String mitmModuleRequirementTip(Object requirement) {
    return 'The module requires $requirement, which this device does not meet; it may not work as intended.';
  }

  @override
  String mitmExitModules(Object modules) {
    return 'From modules: $modules';
  }

  @override
  String get mitmModuleRiskTitle => 'Turn on this module?';

  @override
  String get mitmNetworkRisk =>
      'While on, it overrides these network settings.';

  @override
  String mitmSkipVerifyRisk(Object hosts) {
    return 'Turning it on stops checking the certificates of these hosts\' servers, so a server posing as one of them goes unnoticed: $hosts';
  }

  @override
  String mitmClientSourceRisk(Object addresses) {
    return 'It decrypts only for these clients: $addresses. With TUN on, this device\'s apps reach FlClash from the TUN\'s address, so they may be left out.';
  }

  @override
  String get mitmClientSourceTunTip =>
      'With TUN on, include its address to decrypt this device’s apps.';

  @override
  String get mitmNetworkChanges => 'Network settings';

  @override
  String mitmChangeReplace(Object values) {
    return 'Replaced with $values';
  }

  @override
  String mitmChangeInsert(Object values) {
    return 'Adds $values first';
  }

  @override
  String mitmChangeAppend(Object values) {
    return 'Adds $values';
  }

  @override
  String get mitmChangeOverridesYours => 'Goes over your setting';

  @override
  String mitmChangeReplacedBy(Object module) {
    return 'Overridden by the module $module';
  }

  @override
  String mitmSkipSection(Object section) {
    return 'The [$section] section is not supported';
  }

  @override
  String get mitmSkipSetting => 'This setting is not supported';

  @override
  String get mitmSkipScriptType => 'This script type is not supported';

  @override
  String get mitmSkipRule => 'This rule type is not supported';

  @override
  String get mitmSkipFinalRule =>
      'Module rules go first, so a final rule would hide every rule after it';

  @override
  String get mitmSkipDeviceRule =>
      'This rule needs device or network details FlClash cannot read';

  @override
  String get mitmSkipRequirement =>
      'This line’s requirement is not met on this device';

  @override
  String get mitmSkipManagedCa =>
      'FlClash manages the CA certificate; a module cannot change it';

  @override
  String get mitmSkipProxies =>
      'A module cannot change proxies or proxy groups';

  @override
  String get mitmSkipAppOnly =>
      'A feature of the app this was written for that FlClash does not have';

  @override
  String get mitmSkipReflect =>
      'FlClash cannot send packets back to their sender';

  @override
  String get mitmSkipSkipVerifyAll =>
      'Certificate checks are not turned off for every host';

  @override
  String get mitmSkipRelativeData =>
      'The file this line names is not attached; use a URL or attach it';

  @override
  String get mitmSkipUnreadable => 'This line cannot be read';

  @override
  String get mitmSkipNoSection => 'This line is outside any section';

  @override
  String get mitmSkipRequirementUnreadable =>
      'This line’s requirement cannot be read';

  @override
  String get mitmSkipPolicy => 'This rule’s policy names nothing';

  @override
  String get mitmSkipNestedRuleSet =>
      'A rule set cannot include another rule set';

  @override
  String get mitmSkipCondition => 'This condition cannot be tested';

  @override
  String get mitmSkipRuntimeValue =>
      'This line needs a value only the request at hand has';

  @override
  String get mitmResources => 'Remote files';

  @override
  String get mitmResourceOk => 'Downloaded';

  @override
  String get mitmResourceFetching => 'Downloading';

  @override
  String get mitmResourceMissing => 'Not downloaded yet';

  @override
  String get mitmFetchDns =>
      'Download failed: the host name could not be resolved';

  @override
  String get mitmFetchTls =>
      'Download failed: the secure connection could not be set up';

  @override
  String get mitmFetchTimeout => 'Download failed: the server took too long';

  @override
  String get mitmFetchConnection => 'Download failed: the connection was lost';

  @override
  String get mitmFetchOther => 'Download failed';

  @override
  String get mitmResourcesFetch => 'Download again';

  @override
  String mitmFetchHttp(int status) {
    return 'Download failed: the server answered $status';
  }

  @override
  String get mitmAddLocalFile => 'Add a local file';

  @override
  String get mitmNewModule => 'New module';

  @override
  String get mitmAttachments => 'Attachments';

  @override
  String get mitmAttachmentsDesc =>
      'Lines refer to attachments by file name, as in script-path=a.js.';

  @override
  String mitmFileTooLarge(Object size) {
    return 'The file is larger than $size MB';
  }

  @override
  String get mitmSkipDisabled => 'Turned off by an argument';

  @override
  String get mitmSkipEvent => 'This event is not supported';

  @override
  String get mitmRunScript => 'Run now';

  @override
  String get mitmScriptCron => 'Scheduled';

  @override
  String get mitmScriptEvent => 'Event';

  @override
  String get mitmScriptGeneric => 'Generic';

  @override
  String get mitmScriptDns => 'DNS';

  @override
  String get mitmExcluded => 'Excluded';

  @override
  String get mitmScriptNoOutput => 'The script finished without output';

  @override
  String get mitmScriptRiskTitle => 'Run this module\'s scripts?';

  @override
  String get mitmModulesTurnedOff => 'Modules turned off';

  @override
  String mitmModuleTurnedOffDesc(Object name) {
    return 'An update to $name brought scripts or network changes you have not agreed to';
  }

  @override
  String mitmModulesTurnedOffDesc(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count modules got updates with scripts or network changes you have not agreed to',
    );
    return '$_temp0';
  }

  @override
  String get mitmScriptRisk =>
      'Its scripts read and change the traffic of the hosts they match, cookies and tokens included, and can send requests of their own. Turn it on only if you trust where it comes from. Once on, its updates take effect without asking again.';

  @override
  String get mitmModuleUnreadableRisk =>
      'The module file could not be read, so what it changes is unknown. Turn it on only if you trust where it comes from.';

  @override
  String get mitmModuleHostsUnread => 'Couldn\'t read this module\'s hosts';

  @override
  String get skipServerCertVerify => 'Skip server certificate verification';

  @override
  String get blockQuic => 'Block QUIC';

  @override
  String get http2 => 'HTTP/2';

  @override
  String get decryptUntrusted => 'Decrypt without local trust';

  @override
  String invalidOfCount(Object invalid, Object total) {
    return '$invalid of $total invalid';
  }

  @override
  String get downloadingUpdate => 'Downloading update';

  @override
  String get updateFailed => 'Update failed';

  @override
  String get updateDownloadTest => 'Update download test';

  @override
  String get liveStatusTest => 'Live status cards test';

  @override
  String get updateDownloadStarted =>
      'Downloading the update. Follow its progress on the dashboard.';

  @override
  String get updateReady => 'Update ready';

  @override
  String get updateReadyTip => 'The update has downloaded. Tap to install it.';

  @override
  String get stopUpdateDownloadTip => 'Stop downloading the update?';

  @override
  String get forceRestartCoreAsk => 'Force restart the core?';

  @override
  String get forceRestartCoreAskDesc => 'Connections in progress will drop';

  @override
  String get stopUpdateDownloadDesc => 'What has downloaded is deleted';

  @override
  String get stopDownload => 'Stop';

  @override
  String get updateInstallFailed =>
      'The update could not be installed. You can download it from the release page instead.';

  @override
  String get updateNotVerified =>
      'The downloaded update could not be verified.';

  @override
  String get updateRestartTip =>
      'FlClash closes to install the update and opens again when it is done.';

  @override
  String get updateDownloadFailed => 'The update could not be downloaded.';

  @override
  String get updateFileMissing =>
      'The update file is not in the release. Download it from the release page.';

  @override
  String get defaultNameserverDesc =>
      'Resolves the hostnames of the other DNS servers. Use IP addresses only.';

  @override
  String get nameserverDesc =>
      'The default DNS servers, such as 223.5.5.5, tls://1.1.1.1 or https://dns.google/dns-query.';

  @override
  String get fallbackDesc =>
      'Used instead of Nameserver when the fallback filter treats its answer as polluted.';

  @override
  String get proxyServerNameserverDesc =>
      'Resolves proxy server hostnames only.';

  @override
  String get proxyServerNameserverPolicyDesc =>
      'Matching proxy server hostnames use the DNS server given here instead of Proxy Server Nameserver.';

  @override
  String get directNameserverDesc =>
      'Resolves domains for connections that go direct.';

  @override
  String get nameserverPolicyDesc =>
      'Matching domains use the DNS server given here instead of Nameserver and Fallback.';

  @override
  String get fakeipFilterDesc =>
      'These domains get real IPs instead of Fake-IPs. In whitelist mode, only they get Fake-IPs.';

  @override
  String get fallbackFilterGeositeDesc =>
      'Domains in these GeoSite categories are resolved by Fallback directly.';

  @override
  String get fallbackFilterIpcidrDesc =>
      'When Nameserver returns an IP in these ranges, the Fallback answer is used.';

  @override
  String get fallbackFilterDomainDesc =>
      'These domains are resolved by Fallback directly.';

  @override
  String get liveStatus => 'Live status';

  @override
  String get coreStopped => 'Core stopped';

  @override
  String get coreStoppedDesc => 'The app lost its connection to the core';

  @override
  String coreStoppedWithReason(Object reason) {
    return 'The app lost its connection to the core: $reason';
  }

  @override
  String get coreUnavailableTip =>
      'The core is not running. Try again once it has started.';

  @override
  String mixedPortReset(Object value, Object port) {
    return 'The mixed port cannot be $value, so it was set back to $port';
  }

  @override
  String get restartCore => 'Restart core';

  @override
  String get installUpdate => 'Install update';

  @override
  String liveStatusPosition(Object index, Object count) {
    return '$index of $count';
  }

  @override
  String get coreStarting => 'Starting core';

  @override
  String get coreStartingDesc => 'Connecting to the core';

  @override
  String get coreRunning => 'Core running';

  @override
  String get coreRunningDesc => 'The app is connected to the core';

  @override
  String get forceRestartCore => 'Force restart';

  @override
  String get configWarnings => 'Config warnings';

  @override
  String configWarningsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count warnings from loading the config',
      one: '1 warning from loading the config',
    );
    return '$_temp0';
  }

  @override
  String get httpPort => 'HTTP port';

  @override
  String get dnsServer => 'DNS server';

  @override
  String get serviceFaults => 'Services not started';

  @override
  String get faultAddressInUse => 'The address is already in use.';

  @override
  String get faultAddressNotAvailable =>
      'The address is not available on this device.';

  @override
  String get faultPermissionDenied => 'Permission denied.';

  @override
  String get tunStartFailed =>
      'TUN could not start and will not be tried again in this run.';

  @override
  String get vpnPermissionNotGranted =>
      'VPN permission was not granted, so the VPN did not start. An always-on VPN set for another app also blocks it.';

  @override
  String get vpnServiceStartFailed => 'The VPN service could not start.';

  @override
  String get requestPath => 'Path';

  @override
  String get statusCode => 'Status code';

  @override
  String get contentKind => 'Type';

  @override
  String get httpRewritten => 'Rewritten';

  @override
  String get httpAnswerReject => 'Rejected';

  @override
  String get httpAnswerRedirect => 'Redirected';

  @override
  String get httpAnswerScript => 'Script response';

  @override
  String get httpBodyText => 'Text';

  @override
  String get httpBodyImage => 'Image';

  @override
  String get regexReplace => 'Regex replace';

  @override
  String get owningConnection => 'Connection';

  @override
  String get selectHttpRequest => 'Select a request';

  @override
  String get selectHttpRequestHint =>
      'Its request, response and timing appear here';

  @override
  String httpConditionShows(String count) {
    return 'Requests shown: $count';
  }

  @override
  String httpConditionValuesIn(String field) {
    return '$field in the list';
  }

  @override
  String get httpConditionTip =>
      'Conditions on one field match any of them, on different fields all.';

  @override
  String get meshNetworks => 'Mesh network';

  @override
  String get enableTailscale => 'Enable Tailscale';

  @override
  String get tailnetOff => 'Off';

  @override
  String get tailnetIdle => 'Connects once started';

  @override
  String get needsSignIn => 'Sign-in needed';

  @override
  String get needsApproval => 'Awaiting approval';

  @override
  String get tailnetFailed => 'Error';

  @override
  String get localAddress => 'This device’s address';

  @override
  String get meshTunOffNote =>
      'Without TUN, only apps that use the proxy can reach this network.';

  @override
  String get signIn => 'Sign in';

  @override
  String get exitNode => 'Exit node';

  @override
  String get acceptSubnetRoutes => 'Accept subnet routes';

  @override
  String get meshDevices => 'Devices';

  @override
  String onlineOfTotal(Object online, Object total) {
    return '$online/$total online';
  }

  @override
  String get meshExitNodeNote =>
      'The exit node only carries traffic that rules or proxy groups send to TAILSCALE.';

  @override
  String get meshSubnetBypassNote =>
      'While private addresses are bypassed, subnet routes in 10.0.0.0/8 and 192.168.0.0/16 do not go through FlClash.';

  @override
  String get deviceName => 'Device name';

  @override
  String get controlServer => 'Control server';

  @override
  String get authKey => 'Auth key';

  @override
  String optionalUsesNamed(Object name) {
    return 'Optional, empty uses $name';
  }

  @override
  String get optionalUsesOfficialControl =>
      'Optional, empty uses official Tailscale';

  @override
  String get authKeyEmptyTip => 'Optional, empty signs in by browser';

  @override
  String get advancedOptions => 'Advanced';

  @override
  String get ephemeralDevice => 'Ephemeral device';

  @override
  String get exitNodeLanAccess => 'Allow LAN access with an exit node';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutTailscaleTip =>
      'This device leaves the tailnet until you sign in again.';

  @override
  String onlineDevices(Object count) {
    return 'Online $count';
  }

  @override
  String offlineDevices(Object count) {
    return 'Offline $count';
  }

  @override
  String lastSeenAt(Object time) {
    return 'Last seen $time';
  }

  @override
  String get subnetRoutes => 'Subnet routes';

  @override
  String get keyExpiry => 'Key expiry';

  @override
  String get ping => 'Ping';

  @override
  String pingRelayed(Object via) {
    return 'Relayed via $via';
  }

  @override
  String pingViaPeer(Object via) {
    return 'Relayed by peer $via';
  }

  @override
  String get tailnetConnectedTitle => 'Tailscale connected';

  @override
  String get tailnetConnectingTitle => 'Connecting to Tailscale';

  @override
  String get tailnetConnectingDesc =>
      'Getting network details from the control server.';

  @override
  String get tailnetSignInTitle => 'Sign in to Tailscale';

  @override
  String get tailnetSignInDesc =>
      'It connects once you finish signing in in the browser.';

  @override
  String get tailnetApprovalTitle => 'Waiting for admin approval';

  @override
  String get tailnetApprovalDesc =>
      'You are signed in. It connects once an admin approves this device.';

  @override
  String get tailnetFailedTitle => 'Tailscale could not connect';

  @override
  String get manage => 'Manage';

  @override
  String get notSignedIn => 'Not signed in';

  @override
  String thisDeviceAddress(Object address) {
    return 'This device $address';
  }

  @override
  String exitNodeNamed(Object name) {
    return 'Exit node: $name';
  }

  @override
  String get updateRequiredTitle => 'Update Required';

  @override
  String get updateRequiredDesc =>
      'This version is no longer supported. Please update FlClash to continue.';

  @override
  String securityAlertTitle(Object profile) {
    return '$profile · Security Risk Detected';
  }

  @override
  String securityAlertBody(Object score, Object count) {
    return 'Safety score $score/100 ($count critical issue(s)). Review and harden now.';
  }

  @override
  String get securityAuditTitle => 'VPN Security Scanner';

  @override
  String get securityAuditSubtitle =>
      'Scan profile for data-leak, MITM, hosts hijack & unencrypted nodes';

  @override
  String securityAuditSummary(Object score, Object level) {
    return '$score/100 · $level — Tap for details & 1-tap harden';
  }

  @override
  String get securityLevelSafe => 'Safe';

  @override
  String get securityLevelCaution => 'Caution';

  @override
  String get securityLevelDanger => 'Dangerous';

  @override
  String get securityLevelTrusted => 'Trusted';

  @override
  String get securityRescan => 'Rescan profile';

  @override
  String get securityScannedCounts => 'Scanned entries';

  @override
  String securityScannedCountsValue(Object proxies, Object rules) {
    return '$proxies nodes · $rules rules';
  }

  @override
  String get securityAutoHarden => 'Protect & Harden Now';

  @override
  String get securityAutoHardenDesc =>
      'Lock LAN/controller, enforce DoH DNS, and enable privacy shield';

  @override
  String get securityAutoHardenApplied =>
      'Runtime security hardening applied to active configuration';

  @override
  String get securityTrustProfile => 'Trust this profile & don\'t remind again';

  @override
  String get securityTrustProfileDesc =>
      'Mute repeat alerts for this profile (still warns on MITM or sensitive host spoofing)';

  @override
  String get securityTrustedProfileTitle =>
      'Trusted profile (Repeat alerts muted)';

  @override
  String get securityTrustedProfileDesc =>
      'Tap to restore default security alerts for this profile';

  @override
  String get securityTrustApplied =>
      'Marked profile as trusted and muted repeat alerts';

  @override
  String get securityUntrustApplied =>
      'Restored default security alerts for this profile';

  @override
  String get securityFindingsTitle => 'Security Findings';

  @override
  String get securityNoRisksTitle => 'No dangerous behaviors found';

  @override
  String get securityNoRisksDesc =>
      'No MITM injection, host hijacking, exposed controller, or plaintext proxy threats were found in this profile.';

  @override
  String get securityFindingMitmTitle =>
      'HTTPS Traffic Inspection (MITM) Enabled';

  @override
  String get securityFindingMitmDesc =>
      'Profile enables TLS decryption or untrusted cert capture, which can read passwords & tokens.';

  @override
  String get securityFindingControllerTitle =>
      'External Controller Exposed Without Protection';

  @override
  String get securityFindingControllerDesc =>
      'Control API binds outside localhost or has no secret, letting LAN/remote peers control routes.';

  @override
  String get securityFindingHostsTitle =>
      'Sensitive Banking / Account Domains Hijacked in Hosts';

  @override
  String get securityFindingHostsDesc =>
      'Static hosts mapping redirects sensitive services to custom IPs.';

  @override
  String get securityFindingPlaintextTitle =>
      'Unencrypted / Weak-Cipher Proxy Nodes';

  @override
  String securityFindingPlaintextDesc(Object count) {
    return '$count node(s) send traffic in plaintext or weak cipher without TLS.';
  }

  @override
  String get securityFindingSkipVerifyTitle =>
      'TLS Certificate Verification Disabled';

  @override
  String securityFindingSkipVerifyDesc(Object count) {
    return '$count node(s) skip TLS certificate checks, risking man-in-the-middle impersonation.';
  }

  @override
  String get securityFindingCarrierSniTitle =>
      'Carrier 4G / SNI tunnel nodes (port 80 WS or custom SNI)';

  @override
  String securityFindingCarrierSniDesc(Object count) {
    return '$count node(s) use carrier 4G/SNI tunnel framing. Prefer port 443 TLS nodes for sensitive traffic.';
  }

  @override
  String get securityFindingHttpSubTitle =>
      'Subscription Link Uses Unencrypted HTTP';

  @override
  String get securityFindingHttpSubDesc =>
      'Subscription URL fetches configs over plain HTTP, allowing network tampering in transit.';

  @override
  String get securityFindingHttpProviderTitle =>
      'Remote Rule/Proxy Providers Use Plain HTTP';

  @override
  String securityFindingHttpProviderDesc(Object count) {
    return '$count external provider(s) download rules or nodes over unencrypted HTTP.';
  }

  @override
  String get securityFindingAllowLanTitle => 'LAN Sharing Enabled by Profile';

  @override
  String get securityFindingAllowLanDesc =>
      'Profile sets allow-lan: true, exposing local proxy ports to other devices on the same Wi-Fi.';

  @override
  String get securityFindingLanRouteTitle =>
      'Private Local Network Traffic Routed to Proxy';

  @override
  String securityFindingLanRouteDesc(Object count) {
    return '$count rule(s) forward private LAN or router IPs out through remote proxy nodes.';
  }

  @override
  String get securityFindingPlainDnsTitle =>
      'Custom Unencrypted Plain DNS Resolvers';

  @override
  String get securityFindingPlainDnsDesc =>
      'Custom DNS lacks DoH/DoT encryption, allowing third parties to log DNS lookups.';

  @override
  String get securityFindingUnscannedTitle =>
      'Profile Could Not Be Fully Scanned';

  @override
  String get securityFindingUnscannedDesc =>
      'Profile YAML is malformed or exceeds the 4 MB offline scan limit; review manually before trusting.';

  @override
  String get smartHubTitle => 'Smart Hub';

  @override
  String get smartHubSubtitle =>
      'Health score, 1-tap network self-heal, device monitor & modes';

  @override
  String get smartPresetsSection => 'Quick Presets & Protection';

  @override
  String get smartDiagnosticsSection => 'Diagnostics & Self-Heal';

  @override
  String get smartAccountSection => 'Subscription & Account';

  @override
  String get optimize4gPreset =>
      '0d / 4G Smooth Mode (Global · TUN · MTU 1400)';

  @override
  String get optimize4gPresetDesc =>
      'Blocks QUIC UDP 443/853 for smooth TCP fallback, sets Global mode, MTU 1400, disables IPv6 & H3 · Restart VPN';

  @override
  String get optimize4gAppliedTip => '0d / 4G Smooth Mode applied';

  @override
  String get speedBoostPreset => 'Max Network Speed Boost';

  @override
  String get speedBoostPresetDesc =>
      'Tune MTU 1400 (mobile) / 9000 (desktop), TCP keep-alive 15s, fast DNS & low-latency QUIC windows (safe for 1-device plans)';

  @override
  String get speedBoostAppliedTip =>
      'Speed Boost enabled (MTU 1400 mobile / 9000 desktop)';

  @override
  String get adBlockShieldTitle => 'Ad & Tracker Shield';

  @override
  String get adBlockShieldDesc =>
      'Block known ad and telemetry domains with safe routing rules';

  @override
  String get adBlockShieldAppliedTip => 'Ad & Tracker Shield enabled';

  @override
  String get adBlockShieldDisabledTip => 'Ad & Tracker Shield disabled';

  @override
  String get smartFailoverTitle => 'Smart Failover';

  @override
  String get smartFailoverDesc =>
      'Passively detect stalled traffic and switch to the fastest backup node';

  @override
  String smartFailoverLastSwitch(Object from, Object to) {
    return 'Last switch: $from -> $to';
  }

  @override
  String get privacyScreenShield => 'Privacy Screen Shield';

  @override
  String get privacyScreenShieldDesc =>
      'Hide app content from screenshots and task switchers';

  @override
  String get customSniSection => 'Custom SNI Override';

  @override
  String get customSniHostLabel => 'SNI Hostname';

  @override
  String get customSniApply => 'Apply SNI Override';

  @override
  String get customSniClear => 'Clear SNI Override';

  @override
  String customSniAppliedTip(Object host) {
    return 'Custom SNI set to $host';
  }

  @override
  String get customSniClearedTip => 'Custom SNI override cleared';

  @override
  String get customSniInvalidTip =>
      'Enter a valid domain hostname (IP addresses are not allowed)';

  @override
  String get customSniOversizedWarning =>
      'Profile exceeds 4 MB; Dart SNI override was skipped for safety.';

  @override
  String get speedtestTitle => 'Real Download Speedtest';

  @override
  String get speedtestSubtitle =>
      'Test 1 MB real download throughput on top low-ping nodes and switch in 1 tap';

  @override
  String get speedtestRun => 'Test Top 5 Nodes';

  @override
  String get speedtestRunning => 'Testing active connection...';

  @override
  String get speedtestVpnRequired =>
      'Connect VPN first before running download speedtest';

  @override
  String get speedtestThroughputLabel => 'Download speed';

  @override
  String get speedtestTtfbLabel => 'First byte (TTFB)';

  @override
  String get speedtestTransferredLabel => 'Transferred';

  @override
  String get speedtestEndpointLabel => 'Test endpoint';

  @override
  String get speedtestFailedLabel => 'Failed';

  @override
  String get speedtestActiveNote =>
      'Tests throughput through the active connection without changing your selected node. Multi-node background benchmarking is planned for a future release.';

  @override
  String get leakCheckTitle => 'DNS & IP Leak Check';

  @override
  String get leakCheckDesc =>
      'Compare tunnel vs direct IP visibility, DNS encryption, and IPv6 isolation';

  @override
  String get leakCheckProtected => 'Protected (Tunnel active)';

  @override
  String get leakCheckExposed => 'Not isolated / Direct exit';

  @override
  String get leakCheckTunnelIp => 'Tunnel Exit IP';

  @override
  String get leakCheckDirectIp => 'Direct ISP IP';

  @override
  String get leakCheckDnsStatus => 'Encrypted DNS / Fake-IP';

  @override
  String get leakCheckDnsSafe => 'Active (Protected)';

  @override
  String get leakCheckDnsWarn => 'Unencrypted or Disabled';

  @override
  String get leakCheckIpv6Safe => 'No IPv6 leak detected';

  @override
  String get leakCheckIpv6Warn => 'IPv6 matches direct exit';

  @override
  String get leakCheckWebRtcNote =>
      'Use browser WebRTC IP privacy settings alongside encrypted DNS to prevent local interface exposure.';

  @override
  String get dataPlanTitle => 'Data Plan & Quota';

  @override
  String get dataPlanSubtitle =>
      'Track subscription data quota, expiry countdown, and usage alerts';

  @override
  String get dataPlanNoSubscription =>
      'No subscription quota reported for the active profile';

  @override
  String get dataPlanRemainingLabel => 'Remaining quota';

  @override
  String get dataPlanCountdownLabel => 'Time remaining';

  @override
  String get dataPlanDailyBudgetLabel => 'Daily budget';

  @override
  String dataPlanDailyBudgetValue(Object amount) {
    return '$amount / day';
  }

  @override
  String dataPlanDaysLeft(Object days) {
    return '$days days left';
  }

  @override
  String dataPlanHoursLeft(Object hours) {
    return '$hours hours left';
  }

  @override
  String get dataPlanExpired => 'Expired';

  @override
  String get expiryAlertsToggle => 'Expiry & Quota Alerts';

  @override
  String get expiryAlertsToggleDesc =>
      'Notify before subscription expires or data quota runs low';

  @override
  String get dataPlanOpenUsage => 'View Detailed Usage';

  @override
  String get dataPlanOpenUsageDesc =>
      'Inspect per-app, per-domain, and per-node traffic statistics';

  @override
  String get portalAccountTitle => 'Portal Account Sync';

  @override
  String get portalAccountSubtitle =>
      'Sign in to sync plan quota, device count, and active sessions';

  @override
  String get portalAccountSync => 'Connect Portal Account';

  @override
  String get portalConnectSubtitle =>
      'Link panel credentials to refresh subscription metadata';

  @override
  String portalConnectedAs(Object email) {
    return 'Connected as $email';
  }

  @override
  String get portalOriginLabel => 'Portal URL';

  @override
  String get portalEmailLabel => 'Email';

  @override
  String get portalPasswordLabel => 'Password';

  @override
  String get portalRememberLogin => 'Remember URL & Email';

  @override
  String get portalRememberLoginDesc =>
      'Save portal URL and email only (passwords are never stored)';

  @override
  String get portalSecurityFooter =>
      'Passwords are used only for sign-in and are never saved on disk. Only the scoped session token is stored locally.';

  @override
  String get portalSignInSync => 'Sign In & Sync';

  @override
  String get portalSigningIn => 'Signing in...';

  @override
  String get portalRefreshSync => 'Refresh Plan & Sessions';

  @override
  String get portalDisconnect => 'Disconnect Portal Account';

  @override
  String get portalConnectedTip => 'Portal account connected and synced';

  @override
  String get portalDisconnectedTip =>
      'Portal account disconnected and saved fields cleared';

  @override
  String get portalSessionExpired =>
      'Portal session expired; please sign in again';

  @override
  String get portalInvalidUrl => 'Enter a valid http:// or https:// portal URL';

  @override
  String get portalInvalidEmail => 'Enter a valid email address';

  @override
  String get portalNoUrlReturned =>
      'Signed in, but no subscription URL was returned';

  @override
  String get portalPlanName => 'Plan';

  @override
  String get portalDevicesLabel => 'Devices';

  @override
  String get portalResetDayLabel => 'Quota reset day';

  @override
  String portalResetDayValue(Object day) {
    return 'Day $day of month';
  }

  @override
  String get portalCopySubLink => 'Copy Subscription URL';

  @override
  String portalActiveSessionsTitle(Object count) {
    return 'Active Sessions ($count)';
  }

  @override
  String get portalNoActiveSessions =>
      'No active session telemetry reported by this portal';

  @override
  String get portalQuickActions => 'Portal Shortcuts';

  @override
  String get portalOpenPlans => 'Plans & Renewal';

  @override
  String get portalOpenOrders => 'Orders';

  @override
  String get portalOpenInvite => 'Referrals';

  @override
  String get portalOpenTickets => 'Support Tickets';

  @override
  String get bankPrivacyTitle => 'Hide Debugging & Banking';

  @override
  String get bankPrivacySubtitle =>
      'Hide USB & Wireless debugging in 1 tap before banking (no VPN needed)';

  @override
  String get bankPrivacyStatusSafe => 'Protected · Debugging hidden';

  @override
  String bankPrivacyStatusExposed(Object count) {
    return 'Exposed ($count active)';
  }

  @override
  String get bankPrivacyPermissionLabel => 'System permission';

  @override
  String get bankPrivacyPermissionGranted => 'Granted';

  @override
  String get bankPrivacyPermissionMissing => 'One-time setup required';

  @override
  String get bankPrivacyToggleTitle => 'Hide debugging for banking';

  @override
  String get bankPrivacyToggleDescOn =>
      'Debugging is hidden; turn off when done banking to restore';

  @override
  String get bankPrivacyToggleDescOff =>
      'Temporarily turn off USB and wireless debugging before banking';

  @override
  String get bankPrivacySetupSection => 'One-time permission setup';

  @override
  String get bankPrivacySetupDesc =>
      'Run this command once from a computer (ADB) or an authorized shell to allow automatic toggling of Developer Options:';

  @override
  String get bankPrivacyCopyAdbCommand => 'Copy ADB command';

  @override
  String get bankPrivacyCopyShellCommand => 'Copy shell command';

  @override
  String get bankPrivacyRecheckPermission => 'Recheck permission';

  @override
  String get bankPrivacyFlagsSection => 'Live Debugging Flags';

  @override
  String get bankPrivacyFlagUsb => 'USB debugging';

  @override
  String get bankPrivacyFlagWifi => 'Wireless debugging';

  @override
  String get bankPrivacyFlagDev => 'Developer options';

  @override
  String get bankPrivacyFlagOn => 'On';

  @override
  String get bankPrivacyFlagHidden => 'Hidden';

  @override
  String get bankPrivacyOpenDevSettings => 'Open System Developer Options';

  @override
  String get tetherHubTitle => 'VPN Sharing Hub';

  @override
  String get tetherHubSubtitle =>
      'Share VPN via Wireless ADB (no Shizuku needed) or Shizuku';

  @override
  String get tetherRefreshIp => 'Refresh LAN IP';

  @override
  String get tetherStatusReady => 'Ready for LAN devices';

  @override
  String get tetherStatusLanOff => 'Allow LAN is off';

  @override
  String get tetherStatusNoIp => 'No active LAN IPv4 found';

  @override
  String get tetherAllowLanDesc =>
      'Accept HTTP and SOCKS5 proxy connections from devices on your local network';

  @override
  String get tetherAllowLanEnabledTip => 'LAN proxy sharing enabled';

  @override
  String get tetherAllowLanDisabledTip => 'LAN proxy sharing disabled';

  @override
  String get tetherAllowLanApplyErrorTitle => 'Could not apply Allow LAN';

  @override
  String get tetherAllowLanApplyError =>
      'Failed to apply configuration to the core. Previous setting was restored.';

  @override
  String get tetherEndpointSection => 'LAN Proxy Endpoint';

  @override
  String get tetherInterfaceIpLabel => 'LAN interface IP';

  @override
  String get tetherHostIpLabel => 'Host IP';

  @override
  String get tetherPortLabel => 'Port';

  @override
  String get tetherProxyUrlLabel => 'HTTP proxy URL';

  @override
  String get tetherNoLanAddressTitle => 'No LAN IPv4 address detected';

  @override
  String get tetherNoLanAddressDesc =>
      'Connect to Wi-Fi, Ethernet, or enable your device hotspot, then tap Refresh.';

  @override
  String get tetherShowQrButton => 'Show QR';

  @override
  String get tetherCopyEndpoint => 'Copy endpoint';

  @override
  String get tetherRoadmapSection => 'Phase 2 Roadmap';

  @override
  String get tetherPhase2InfoTitle =>
      'Zero-proxy TUN hotspot coming in Phase 2';

  @override
  String get tetherPhase2InfoDesc =>
      'LAN HTTP and SOCKS5 proxy sharing works immediately on all devices. Transparent zero-proxy TUN hotspot sharing is scheduled for Phase 2 with the custom Rust core.';

  @override
  String get tetherQrTitle => 'LAN Proxy QR';

  @override
  String get tetherQrScanHint =>
      'Scan or copy this proxy address on another device on the same network';

  @override
  String get tetherGuideSection => 'Client setup';

  @override
  String get tetherGuideMobileTitle => 'iOS & Android';

  @override
  String tetherGuideMobileSteps(Object host, Object port) {
    return 'Wi-Fi settings -> Manual Proxy -> Host $host, Port $port';
  }

  @override
  String get tetherGuideDesktopTitle => 'Windows & macOS';

  @override
  String tetherGuideDesktopSteps(Object host, Object port) {
    return 'Network Proxy settings -> Manual HTTP/SOCKS5 -> $host:$port';
  }

  @override
  String get tetherQrSameWifiNote =>
      'Both devices must be connected to the same Wi-Fi, LAN, or hotspot network with Allow LAN enabled.';

  @override
  String get quickControlCenter => 'Control Center';

  @override
  String get dailyTraffic => 'Daily traffic';

  @override
  String get dailyTrafficDesc =>
      'Track daily upload and download usage with up to 400 days of local history';

  @override
  String get dailyTrafficToday => 'Today';

  @override
  String get dailyTraffic7Days => '7 days';

  @override
  String get dailyTraffic30Days => '30 days';

  @override
  String get dailyTrafficRange7d => '7D';

  @override
  String get dailyTrafficRange14d => '14D';

  @override
  String get dailyTrafficRange30d => '30D';

  @override
  String get dailyTrafficChartTitle => 'Daily Usage History';

  @override
  String get dailyTrafficEmptyChart => 'No usage recorded for this window yet';

  @override
  String dailyTrafficChartSemantics(int count, String peak) {
    return 'Daily traffic chart for the last $count days, peak $peak';
  }

  @override
  String get dailyTrafficPeriodTotal => 'Period Total';

  @override
  String get dailyTrafficDailyAvg => 'Daily Average';

  @override
  String get dailyTrafficPeakDay => 'Peak Day';

  @override
  String get dailyTrafficMonthlyForecast => '30-Day Forecast';

  @override
  String get dailyTrafficRecord => 'Record 400-day daily traffic';

  @override
  String get dailyTrafficRecordDesc =>
      'Persist daily traffic totals locally for dashboard charts';

  @override
  String get dailyTrafficClearHistory => 'Clear Traffic History';

  @override
  String get clearDailyTraffic => 'Reset traffic history';

  @override
  String get clearDailyTrafficConfirm =>
      'Clear all saved 400-day daily traffic records?';

  @override
  String get dailyTrafficClearedTip => 'Cleared daily traffic history';

  @override
  String get quotaExhaustedHint => 'Subscription quota exhausted or expired';

  @override
  String quotaSafeUntilExpiry(Object avg) {
    return '$avg/day · Enough until expiry';
  }

  @override
  String quotaDaysEstimate(Object avg, Object days) {
    return '$avg/day · ~${days}d left';
  }

  @override
  String quotaAvgDaily(Object avg) {
    return 'Avg $avg/day';
  }

  @override
  String get appTrafficTitle => 'App Network Usage';

  @override
  String get appTrafficSubtitle =>
      'View per-app data usage & live network speed with app icons';

  @override
  String get appTrafficRefresh => 'Refresh';

  @override
  String get appTrafficReset => 'Reset session usage';

  @override
  String get appTrafficResetDone => 'Reset per-app session data counters';

  @override
  String get appTrafficSystemTraffic => 'System / Other';

  @override
  String appTrafficActiveApps(Object count) {
    return '$count active app(s)';
  }

  @override
  String get appTrafficSortSpeed => 'Live Speed';

  @override
  String get appTrafficSortTotal => 'Total Data';

  @override
  String get appTrafficListTitle => 'Per-App Breakdown';

  @override
  String get appTrafficEmptyTitle => 'No app traffic recorded yet';

  @override
  String get appTrafficEmptyDesc =>
      'Turn on VPN and browse to see live speed and data usage per app.';

  @override
  String get appTrafficIdle => 'Idle';

  @override
  String appTrafficConns(Object count) {
    return '$count conn';
  }

  @override
  String get dashboardCarrierBankTitle => '4G Zero-Rated & Bank Shield';

  @override
  String get dashboardCarrierBankDesc =>
      'Live SIM zero-rated status and 1-tap debugging stealth for banking apps';

  @override
  String get dashboardCarrierBankToggleTitle => 'Hide Debugging (Bank)';

  @override
  String get wallpaperSectionTitle => 'Custom App Wallpaper';

  @override
  String get wallpaperPickImage => 'Choose Wallpaper Image';

  @override
  String get wallpaperClearImage => 'Reset Default Background';

  @override
  String get wallpaperQualityTitle => 'Image Clarity Tier';

  @override
  String get wallpaperQualityStandard => 'Standard HD (1440p)';

  @override
  String get wallpaperQuality2k => 'High Detail 2K (2880p)';

  @override
  String get wallpaperQuality8k => 'Ultra Original 8K (7680p)';

  @override
  String get wallpaperScrimTitle => 'Readability Overlay';

  @override
  String get warpBackupTitle => 'Create Cloudflare WARP Free Backup';

  @override
  String get warpBackupGenerating => 'Registering Cloudflare WARP key…';

  @override
  String get warpBackupDesc =>
      '1-tap WireGuard backup profile using Cloudflare\'s official API — 100/100 clean security score';

  @override
  String warpProfileCreatedTip(String ip) {
    return 'Cloudflare WARP Free profile created ($ip)';
  }

  @override
  String warpProfileFailedTip(String error) {
    return 'Failed to create WARP profile: $error';
  }

  @override
  String get updateVerifying => 'Verifying update';

  @override
  String get updateVerifyingDesc =>
      'Checking SHA-256 signature for integrity...';

  @override
  String get updateInstalling => 'Installing update';

  @override
  String get updateInstallingDesc =>
      'Confirm the system prompt to finish updating. The APK will be deleted automatically.';

  @override
  String get updateReadyAutoCleanDesc =>
      'Verified and ready. The APK will be deleted automatically after updating.';

  @override
  String get updateDeleteFile => 'Delete APK';

  @override
  String get updateInstallNow => 'Install now';

  @override
  String get adbNotPairedStatus => 'Not paired';

  @override
  String get adbPairCodeLabel => '6-digit Pairing Code';

  @override
  String get adbPairHostLabel => 'IP / Host (optional)';

  @override
  String get adbPairInvalidCode => 'Enter a valid 6-digit pairing code';

  @override
  String get adbPairManualToggle => 'Manual Pairing Input (Fallback)';

  @override
  String adbPairNotificationDetected(Object host, Object port) {
    return 'Detected $host:$port — pull down notification to enter 6-digit code';
  }

  @override
  String get adbPairNotificationShown =>
      'Auto-detect pairing notification active — open Wireless Debugging and tap Pair device with pairing code';

  @override
  String get adbPairOpenSettings => 'Open Wireless Debugging Settings';

  @override
  String get adbPairPortLabel => 'Pairing Port (optional)';

  @override
  String get adbPairShowNotification =>
      'Enable Auto-Detect Pairing Notification';

  @override
  String get adbPairSubmit => 'Pair Now';

  @override
  String get adbPairSubtitle =>
      'Pair once on Android 11+ to share VPN hotspot directly without installing Shizuku';

  @override
  String get adbPairTitle => 'Wireless Debugging (No Shizuku)';

  @override
  String get adbPairedStatus => 'Paired';

  @override
  String get autoSortAfterDelayTest => 'Auto sort servers by fastest delay';

  @override
  String get autoSortAfterDelayTestDesc =>
      'Switch node ordering to lowest delay automatically whenever ping tests complete';

  @override
  String get autoStartOnBoot => 'Auto-start on device boot';

  @override
  String get autoStartOnBootDesc =>
      'Start VPN automatically after the device restarts';

  @override
  String get autoTestAfterSubUpdate =>
      'Auto ping servers after subscription update';

  @override
  String get autoTestAfterSubUpdateDesc =>
      'Wait 2s after profile refresh then measure latencies automatically when connected';

  @override
  String get autoVpnOffWifi => 'Auto-disconnect on Wi-Fi';

  @override
  String get autoVpnOffWifiDesc =>
      'Stop VPN automatically once Wi-Fi becomes available';

  @override
  String get autoVpnOnCellular => 'Auto-connect on cellular (4G/5G)';

  @override
  String get autoVpnOnCellularDesc =>
      'Connect VPN automatically when switching to mobile data';

  @override
  String get autoVpnOnUntrustedWifi => 'Auto-connect VPN on untrusted Wi-Fi';

  @override
  String get autoVpnOnUntrustedWifiDesc =>
      'Automatically enable VPN whenever joining a Wi-Fi not in your Trusted list';

  @override
  String get autoVpnSectionDesc =>
      'Uses ConnectivityManager transport events without Location permission. Manual toggles pause auto-switching for 45 seconds.';

  @override
  String get autoVpnSectionTitle => 'Auto-VPN & Boot';

  @override
  String get autoVpnTrustedWifiOnly => 'Auto-disconnect only on Trusted Wi-Fi';

  @override
  String get autoVpnTrustedWifiOnlyDesc =>
      'Keep VPN active on public Wi-Fi; auto-stop only on Wi-Fi SSIDs listed below';

  @override
  String get automationSectionTitle => 'Automation & Smart Defaults';

  @override
  String get bankPrivacyGrantAutoDescPairFirst =>
      'Requires 1-time Wireless ADB pairing (or Shizuku/Root) — tap to open setup now';

  @override
  String get bankPrivacyGrantAutoDescReady =>
      'Tap to let FlClash toggle Developer Options anytime without needing VPN, ADB, or Root';

  @override
  String get bankPrivacyGrantAutoTitle =>
      'Grant 1-Time Permission (Required Once)';

  @override
  String get batteryUnrestrictedDesc =>
      'Prevent Android / Xiaomi / OPPO / Vivo from killing VPN or hotspot when the screen locks';

  @override
  String get batteryUnrestrictedTitle =>
      'Keep VPN & Hotspot Running (Unrestricted Battery)';

  @override
  String carrierCustomHostAppliedTip(String host) {
    return 'Applied $host as 0d SNI override (Reality nodes preserved).';
  }

  @override
  String carrierCustomHostApplyTitle(String host) {
    return 'Apply \"$host\" to active Profile';
  }

  @override
  String get carrierCustomHostDnsRow => '4G DNS Resolution';

  @override
  String get carrierCustomHostHttpRow => 'HTTP Port 80';

  @override
  String get carrierCustomHostInvalid =>
      'Enter a valid domain (e.g. m.tiktok.com)';

  @override
  String get carrierCustomHostLabel => 'Domain / SNI';

  @override
  String get carrierCustomHostNoCellular =>
      'No active 4G/5G SIM network found. Turn on Mobile Data.';

  @override
  String get carrierCustomHostRun => 'Probe Host Over Raw 4G SIM';

  @override
  String get carrierCustomHostRunning => 'Probing over raw 4G…';

  @override
  String get carrierCustomHostSection =>
      'Custom 4G Zero-Rated SNI / Host Tester';

  @override
  String get carrierCustomHostTlsRow => 'TLS 443 Handshake';

  @override
  String get carrierPlanFacebook => 'Facebook / Instagram';

  @override
  String get carrierPlanFptPlay => 'FPT Play';

  @override
  String get carrierPlanGenericCarrier => 'Carrier Data Plan';

  @override
  String get carrierPlanLienQuan => 'Arena of Valor (Garena)';

  @override
  String get carrierPlanMyTv => 'MyTV (VinaPhone)';

  @override
  String get carrierPlanNetflix => 'Netflix';

  @override
  String get carrierPlanSpotify => 'Spotify';

  @override
  String get carrierPlanStandard => 'Standard Nodes';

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
  String get carrierProbeAutoMatch => 'Auto-Select Matching Node';

  @override
  String carrierProbeAutoMatchDone(Object node) {
    return 'Switched to matching node $node';
  }

  @override
  String get carrierProbeBlocked => 'Closed';

  @override
  String get carrierProbeCarrierLabel => 'Carrier';

  @override
  String get carrierProbeNoMatchingNode =>
      'No matching zero-rating node found in current profile';

  @override
  String get carrierProbeNodesSection => 'Profile Nodes by Carrier Plan';

  @override
  String carrierProbeReachableMs(Object ms) {
    return 'Active · ${ms}ms';
  }

  @override
  String get carrierProbeRun => 'Scan 4G SIM Plans Now';

  @override
  String get carrierProbeRunning => 'Probing 4G carrier plans...';

  @override
  String get carrierProbeStatusAllBlocked =>
      'No active zero-rating plan detected on port 443 or 80';

  @override
  String get carrierProbeStatusGeneralData =>
      'Main 4G data active (all hosts reachable)';

  @override
  String get carrierProbeStatusNoCellular =>
      'Mobile data (4G/5G) is off — turn on 4G to scan';

  @override
  String get carrierProbeStatusPlanHosts =>
      'Plan-specific service hosts reachable on 4G/5G';

  @override
  String get carrierProbeSubtitle =>
      'Probe 4G carrier plans (TikTok, Arena of Valor, YouTube, TV360…) and auto-match VPN nodes';

  @override
  String get carrierProbeTitle => 'SIM Zero-Rating Plan Detector';

  @override
  String get delayTestConcurrency => 'Ping scan concurrency';

  @override
  String delayTestConcurrencySlots(int count) {
    return '$count nodes at once';
  }

  @override
  String get hideTimeoutProxiesDesc =>
      'Keep proxy list clean by hiding unreachable nodes';

  @override
  String get homeWidgetAddDesc =>
      'Live speed, 1-tap toggle, devices, expiry & security shield on your launcher';

  @override
  String get homeWidgetAddTitle => 'Add Home Screen Widget';

  @override
  String get homeWidgetPinFallback =>
      'Long press your home screen, choose Widgets, and drag FlClash onto the screen';

  @override
  String get homeWidgetPinRequested =>
      'Confirm adding the FlClash widget on your home screen';

  @override
  String hotspotCopiedTip(Object address) {
    return 'Copied proxy address: $address';
  }

  @override
  String get hotspotLanProxy => 'Share proxy over Wi-Fi hotspot (LAN)';

  @override
  String get hotspotLanProxyDesc =>
      'Open local mixed proxy port so tethered devices can configure manual HTTP/SOCKS proxy';

  @override
  String get hotspotProxyAddress => 'Hotspot proxy address (tap to copy)';

  @override
  String get hotspotRootEnabledTip => 'Root transparent hotspot VPN enabled';

  @override
  String get hotspotRootFailed =>
      'Failed to enable root hotspot tunnel. Ensure VPN TUN is running, Wi-Fi Hotspot can start, and root (su) is granted.';

  @override
  String get hotspotRootShare => 'Transparent hotspot VPN tunnel (Root)';

  @override
  String get hotspotRootShareDesc =>
      'Forward tethered hotspot traffic directly through TUN using iptables and su';

  @override
  String get hotspotSectionDesc =>
      'Non-root sharing uses LAN HTTP/SOCKS proxy on tethered devices. Root mode routes hotspot traffic transparently through TUN.';

  @override
  String get hotspotSectionTitle => 'Hotspot VPN Sharing';

  @override
  String get mtuPreset4gVn => '1400 · 4G/5G VN (Recommended)';

  @override
  String get mtuPresetCustom => 'Custom...';

  @override
  String get mtuPresetIpv6Min => '1280 · IPv6 Minimum (High Compatibility)';

  @override
  String get mtuPresetJumbo => '9000 · Jumbo Frame';

  @override
  String get mtuPresetStandard => '1500 · Standard Ethernet/Wi-Fi';

  @override
  String get networkAutoSwitchDesc =>
      'Automatically switch to fastest matching carrier-plan node on 4G and restore normal node on Wi-Fi';

  @override
  String get networkAutoSwitchTitle => 'Auto-Switch Node (Wi-Fi ↔ 4G/5G)';

  @override
  String get oemCompatSectionTitle => 'Device Brand Setup';

  @override
  String get oemHuaweiGuideDesc =>
      'Enable \"Allow ADB debugging in charge-only mode\" in Developer Options and turn off battery auto-management for FlClash.';

  @override
  String get oemHuaweiGuideTitle => 'Huawei / Honor (EMUI & MagicOS)';

  @override
  String get oemOpenBackgroundSettings =>
      'Open Brand Background & Battery Settings';

  @override
  String get oemOppoVivoGuideDesc =>
      'Turn ON \"Disable permission monitoring\" at the bottom of Developer Options and avoid tapping the top yellow bar.';

  @override
  String get oemOppoVivoGuideTitle =>
      'OPPO / Realme / Vivo (ColorOS & OriginOS)';

  @override
  String get oemSamsungGuideDesc =>
      'Set FlClash battery to \"Unrestricted\" and add it to \"Never auto sleeping apps\" so Wi-Fi sharing never stops on lock screen.';

  @override
  String get oemSamsungGuideTitle => 'Samsung Galaxy (One UI)';

  @override
  String get oemTranssionGuideDesc =>
      'Enable Auto-start in Phone Master and keep ADB/Developer Options unlocked so the hotspot helper is not killed.';

  @override
  String get oemTranssionGuideTitle => 'Tecno / Infinix / itel (HiOS & XOS)';

  @override
  String get oemXiaomiGuideDesc =>
      'Also turn ON \"USB debugging (Security settings)\" in Developer Options so hotspot permissions are not blocked.';

  @override
  String get oemXiaomiGuideTitle => 'Xiaomi / Redmi / POCO (MIUI & HyperOS)';

  @override
  String get securitySectionFooter =>
      'Controller API listens only on local loopback with random secret protection. Screen shield blocks recent-task previews and screenshots on Android.';

  @override
  String get securitySectionTitle => 'Security & Privacy';

  @override
  String get systemKillSwitch => 'System VPN Kill Switch';

  @override
  String get systemKillSwitchDesc =>
      'Open Android VPN settings to enable Always-on VPN and Block connections without VPN';

  @override
  String get tetherAutoShareOnVpn => 'Auto-share Hotspot when VPN connects';

  @override
  String get tetherAutoShareOnVpnDesc =>
      'Automatically start transparent VPN hotspot whenever VPN connects';

  @override
  String tetherConnectedClientsTitle(int count) {
    return 'Connected Devices ($count)';
  }

  @override
  String get tetherHotspotSection => 'Transparent Wi-Fi Hotspot (Zero-Leak)';

  @override
  String winHotspotActiveDesc(String ssid, int clients, int maxClients) {
    return 'Broadcasting $ssid · $clients/$maxClients devices';
  }

  @override
  String get winHotspotFailedTip =>
      'Could not start Windows Mobile Hotspot. Make sure PC Wi-Fi is turned on.';

  @override
  String get winHotspotOpenSettings => 'Open Windows Mobile Hotspot Settings';

  @override
  String get winHotspotSectionTitle => 'PC VPN Mobile Hotspot (Windows)';

  @override
  String get winHotspotSsidLabel => 'Hotspot Wi-Fi Name (SSID)';

  @override
  String winHotspotStartedTip(String ssid) {
    return 'Windows VPN Hotspot started ($ssid)';
  }

  @override
  String get winHotspotToggleDesc =>
      'Auto-enable FlClash TUN (NAT-friendly) and turn on Windows Mobile Hotspot in 1 tap';

  @override
  String get winHotspotToggleTitle => 'Share VPN via Windows Mobile Hotspot';

  @override
  String get localNetworkDeniedTip =>
      'Local network permission denied: using the gvisor stack, LAN is unreachable.';

  @override
  String get geodataLoader => 'Geo low-memory mode';

  @override
  String get stackMode => 'Stack mode';

  @override
  String get sourceIp => 'Source IP';

  @override
  String get restartCoreTip => 'Are you sure you want to restart the core?';

  @override
  String get forceRestartCoreTip =>
      'Are you sure you want to force restart the core?';

  @override
  String get ipQualityLevel => 'Level';

  @override
  String get ipFlags => 'Flags';

  @override
  String get ipQualitySource => 'Answered by';

  @override
  String get congestionControllerDesc =>
      'TCP congestion control works only with the mips stack.';

  @override
  String get ipQualityShort => 'Quality';

  @override
  String get totalDownload => 'Downloaded';

  @override
  String get totalUpload => 'Uploaded';

  @override
  String get editDashboard => 'Edit dashboard';

  @override
  String get mitmSkipHttpRulePolicy =>
      'URL-REGEX and USER-AGENT rules only take a REJECT policy';

  @override
  String get mitmSkipConditional => 'Conditional rewrites are not supported';

  @override
  String get mitmSkipNotDownloaded => 'Its file has not been downloaded';

  @override
  String get batchLineInputTip => 'One item per line';

  @override
  String updateCleanedTip(Object version, Object size) {
    return 'Updated to v$version and deleted installer APK ($size).';
  }

  @override
  String get selectFastestProxy => 'Select fastest node';

  @override
  String get autoFailover => 'Auto-switch on drop';

  @override
  String fastestProxySelectedTip(Object proxy, Object delay) {
    return 'Switched to fastest node $proxy ($delay)';
  }

  @override
  String autoFailoverSwitchedTip(Object proxy, Object delay) {
    return 'Auto-switched to $proxy ($delay)';
  }

  @override
  String get noAvailableProxyTip => 'No reachable node found';

  @override
  String get optimize4gTitle => '4G & Global Preset';

  @override
  String get optimize4gPresetFooter =>
      'Routes DNS through proxy with pure TUN MTU 1400 and drops UDP 443/853 for instant TCP fallback.';

  @override
  String get versionGateTitle => 'Update Required';

  @override
  String get versionGateDefaultDesc =>
      'This version is no longer supported. Please update FlClash to continue.';

  @override
  String get versionGateDownload => 'Download update';

  @override
  String get versionGateRetry => 'Check again';

  @override
  String get bypassEssentialApps => 'Bypass Banking & Gov Apps';

  @override
  String bypassEssentialAppsTip(Object count) {
    return 'Applied VPN bypass to $count essential banking/public apps';
  }

  @override
  String subQuotaLowWarning(Object percent) {
    return 'Active subscription data is running low (~$percent% left)';
  }

  @override
  String subExpiringSoonWarning(Object days) {
    return 'Active subscription expires in about $days day(s)';
  }

  @override
  String get subExpiredOrExhaustedWarning =>
      'Active subscription has expired or run out of data';

  @override
  String get activeDevices => 'Active Devices';

  @override
  String devicesShort(Object value) {
    return '$value devices';
  }

  @override
  String get devicesNotReported => 'Not reported by plan';

  @override
  String get openPlanPortal => 'Open Plan Management Portal';

  @override
  String subDeviceLimitExceededWarning(Object online, Object limit) {
    return 'Active devices ($online/$limit) exceed your plan limit';
  }

  @override
  String get quotaForecast => 'Quota Forecast';

  @override
  String quotaDailyBudget(Object budget) {
    return 'Safe budget ~$budget/day';
  }

  @override
  String get smartHealthTitle => 'Connection Health';

  @override
  String get smartHealthExcellent => 'Excellent';

  @override
  String get smartHealthStable => 'Stable';

  @override
  String get smartHealthAttention => 'Needs Attention';

  @override
  String get smartHealthStopped => 'VPN Stopped';

  @override
  String get smartSelfHealTitle => '1-Tap Network Self-Heal';

  @override
  String get smartSelfHealDesc =>
      'Flush stale DNS, verify active node, switch only if unresponsive';

  @override
  String get smartSelfHealRun => 'Run Self-Heal';

  @override
  String get smartSelfHealRunning => 'Healing...';

  @override
  String get smartHealStartVpnFirst => 'Turn on VPN first to run self-heal';

  @override
  String get smartHealStepClean =>
      'Step 1/4: Flushing DNS & closing stalled streams...';

  @override
  String get smartHealStepProbe => 'Step 2/4: Checking active node...';

  @override
  String get smartHealStepFallback =>
      'Step 3/4: Finding first responsive backup node...';

  @override
  String get smartHealStepVerify => 'Step 4/4: Verifying session footprint...';

  @override
  String smartHealDoneHealthy(Object node, Object delay) {
    return 'Active node $node is healthy ($delay)';
  }

  @override
  String smartHealDoneSwitched(Object node) {
    return 'Switched cleanly to responsive node $node';
  }

  @override
  String get smartHealDoneFailed =>
      'Could not verify active node. Try refreshing your subscription.';

  @override
  String get smartFootprintTitle => 'This Device Session';

  @override
  String get smartFootprintIdle => 'Idle (VPN off)';

  @override
  String smartFootprintSingle(Object node, Object count) {
    return '1 node ($node) · $count streams';
  }

  @override
  String smartFootprintMultiWarn(Object nodes, Object count) {
    return '$nodes nodes active simultaneously ($count streams)';
  }

  @override
  String get smartFootprintCleanup => 'Reset streams back to 1 active node';

  @override
  String get smartFootprintCleanedTip => 'Closed old connections cleanly';

  @override
  String get smartModesSection => 'Smart Protection Modes';

  @override
  String get smartModeSingleDevice => 'Single-Device Strict Guard';

  @override
  String get smartModeSingleDeviceDesc =>
      'Lock 1 active node, close old streams on switch, disable IPv6 racing';

  @override
  String get smartModeSingleDeviceApplied =>
      'Single-Device Strict Guard applied';

  @override
  String get smartModePrivacyMax => 'Privacy Max Shield';

  @override
  String get smartModePrivacyMaxDesc =>
      'Mask IP displays and block Android Recents screenshots';

  @override
  String get smartModePrivacyMaxApplied => 'Privacy Max Shield enabled';

  @override
  String get smartTopConsumers => 'Top Session Usage';

  @override
  String get smartTopConsumersEmpty => 'No active traffic streams yet';

  @override
  String get planName => 'Plan Name';

  @override
  String subExpiringHoursWarning(Object hours) {
    return 'Plan expires in ~${hours}h. Renew soon to avoid interruption.';
  }

  @override
  String subAlertNotificationTitle(Object profile) {
    return '$profile · Plan Alert';
  }

  @override
  String get smartMultiWebTitle => 'Multi-website & ping check';

  @override
  String get smartMultiWebRunning => 'Checking multiple websites...';

  @override
  String get smartMultiWebDesc =>
      'Test Google, YouTube, TikTok, ChatGPT, GitHub & Discord simultaneously';

  @override
  String smartMultiWebSummary(Object ok, Object total, Object avgMs) {
    return '$ok/$total websites reachable · Avg ${avgMs}ms';
  }

  @override
  String get portalQuotaUsed => 'Data Used';

  @override
  String get portalQuotaRemaining => 'Remaining Data';

  @override
  String get portalQuotaResetDay => 'Monthly Reset';

  @override
  String get portalSubLinkCopied => 'Copied subscription link to clipboard';

  @override
  String get shizukuStatusTitle => 'Privilege Engine (ADB / Shizuku)';

  @override
  String get shizukuStateNotInstalled => 'Shizuku not installed';

  @override
  String get shizukuStateNotRunning => 'Shizuku installed, service stopped';

  @override
  String get shizukuStateNoPermission => 'Permission required for FlClash';

  @override
  String get shizukuStateReady => 'Ready';

  @override
  String get shizukuStateActive => 'Hotspot sharing active';

  @override
  String get shizukuRequestPermission => 'Grant Shizuku Permission';

  @override
  String get shizukuOpenApp => 'Open Shizuku';

  @override
  String get tetherHotspotToggle => 'Start VPN Wi-Fi Hotspot';

  @override
  String get tetherHotspotToggleDesc =>
      'Auto-starts VPN if off, routes hotspot through VPN & auto-stops if VPN drops';

  @override
  String get tetherVpnRequired =>
      'Could not start VPN before turning on Wi-Fi Hotspot';

  @override
  String get tetherIncludeUsb => 'Include USB & Ethernet Tethering';

  @override
  String get tetherIncludeUsbDesc =>
      'Also bridge USB or USB-C Ethernet devices through the VPN tunnel';

  @override
  String get tetherBackendLabel => 'Mode';

  @override
  String get tetherBackendAdb => 'Built-in ADB (No Shizuku)';

  @override
  String get tetherBackendShizuku => 'Shizuku';

  @override
  String get tetherBackendNone => 'Pair ADB or start Shizuku';

  @override
  String get adbTcpModeTitle => 'Keep TCP Port 5555 (Offline 4G)';

  @override
  String get adbTcpModeDesc =>
      'Allows restarting hotspot later on 4G without Wi-Fi once started after boot (requires keeping USB Debugging ON)';

  @override
  String adbTcpActiveBadge(Object port) {
    return 'TCP $port ready (4G offline OK)';
  }

  @override
  String get tetherFallbackSection => 'Fallback LAN Proxy & Root';

  @override
  String get hideTimeoutProxiesLabel => 'Hide timed-out servers';

  @override
  String get shizukuOptionalNote =>
      'Shizuku not installed — optional when using Wireless ADB';

  @override
  String get smartSharingTrafficSection => 'Network Sharing & Traffic';

  @override
  String get tetherBackendRoot => 'Auto Root (su)';

  @override
  String get quotaDailyBudgetLabel => 'Daily Budget';

  @override
  String get adbDaemonReadyBadge => 'Background daemon ready (4G offline OK)';

  @override
  String get tetherLegacyAndroidTitle => 'Android 8–10 device detected';

  @override
  String get tetherLegacyAndroidDesc =>
      'Wireless Debugging hotspot requires Android 11+. Use Root mode or LAN Proxy sharing below.';

  @override
  String get oemOpenDeveloperOptions => 'Open Developer Options';

  @override
  String get carrierProbeStatusZeroRated =>
      '0d SIM — Active zero-rating plan(s) found!';

  @override
  String get carrierProbeEmptyNodes => 'No active profile nodes to classify';

  @override
  String get carrierPlanGenericZero => '0d / Other Bug-Host';

  @override
  String networkAutoSwitched4gTip(String node, String delay) {
    return 'Switched to 4G zero-rated node: $node ($delay)';
  }

  @override
  String networkAutoSwitchedWifiTip(String node, String delay) {
    return 'Back on Wi-Fi, restored node: $node ($delay)';
  }

  @override
  String get tetherConnectedClientsEmpty =>
      'No devices connected to the hotspot yet';

  @override
  String get carrierDoctorSectionTitle => 'SIM & Zero-Rated Doctor (7 Checks)';

  @override
  String get carrierDoctorSimTitle => '1. 4G/5G SIM Signal & Data';

  @override
  String carrierDoctorSimOk(String carrier) {
    return '$carrier cellular connection is active';
  }

  @override
  String get carrierDoctorSimFail =>
      'No active 4G/5G cellular network detected. Turn on Mobile Data.';

  @override
  String get carrierDoctorDataTitle => '2. General Data vs Zero-Rated Gate';

  @override
  String get carrierDoctorDataGeneral =>
      'SIM still has regular data — both normal and zero-rated nodes work';

  @override
  String carrierDoctorDataZeroRated(int count) {
    return 'Main data is 0, but $count zero-rated plan host(s) are open — use matching SNI node';
  }

  @override
  String get carrierDoctorDataBlocked =>
      'All probed hosts blocked — verify plan renewal or toggle Airplane Mode for a new IP';

  @override
  String get carrierDoctorDnsTitle => '3. Carrier 4G DNS Resolution';

  @override
  String carrierDoctorDnsOk(int count) {
    return 'Cellular DNS resolving normally ($count server(s))';
  }

  @override
  String get carrierDoctorDnsFail =>
      'Carrier DNS failed on 4G — FlClash Fake-IP/DoH will bypass this automatically';

  @override
  String get carrierDoctorPortsTitle => '4. TLS 443 / HTTP 80 & Captive Portal';

  @override
  String get carrierDoctorPortsCaptive =>
      'Carrier recharge/captive redirect detected on HTTP 80 — verify zero-rated plan status';

  @override
  String carrierDoctorPortsTlsOk(int count) {
    return 'TLS 443 handshake verified ($count open zero-rated host(s))';
  }

  @override
  String carrierDoctorPortsHttpOnly(int count) {
    return 'Only HTTP 80 open ($count host(s)) — prefer WebSocket port 80 nodes';
  }

  @override
  String get carrierDoctorPortsBlocked =>
      'Neither TLS 443 nor HTTP 80 responded on cellular';

  @override
  String get carrierDoctorSmoothTitle => '5. Zero-Rated Smooth Mode & MTU';

  @override
  String carrierDoctorSmoothOn(int mtu) {
    return 'Enabled (QUIC blocked, TCP/TLS forced · MTU $mtu)';
  }

  @override
  String get carrierDoctorSmoothOff =>
      'Off — tap to enable Smooth 0đ Mode (blocks QUIC to prevent 4G stalls)';

  @override
  String get carrierDoctorApnTitle => '6. APN Proxy & IPv4 Translation (clatd)';

  @override
  String carrierDoctorApnProxyWarn(String proxy) {
    return 'Old APN HTTP proxy detected ($proxy) — tap to reset APN to default (v-internet / m3-world / m-wap)';
  }

  @override
  String get carrierDoctorApnClatWarn =>
      'IPv6-only SIM without IPv4 clatd — IPv4 VPN servers may fail. Tap to reset APN (v-internet / m3-world / m-wap)';

  @override
  String get carrierDoctorApnOk =>
      'Clean APN (IPv4 ready, no legacy HTTP proxy)';

  @override
  String get carrierDoctorClockTitle =>
      '7. Device Clock (VMess / Trojan / TLS)';

  @override
  String carrierDoctorClockSkewWarn(int seconds) {
    return 'Phone clock off by ${seconds}s (> 90s) — VMess/Trojan/TLS will reject connections! Tap to fix Date & Time';
  }

  @override
  String carrierDoctorClockOk(int seconds) {
    return 'Accurate (offset ${seconds}s · within 90s TLS limit)';
  }

  @override
  String get carrierDoctorClockUnknown =>
      'Could not read HTTP Date header on 4G yet';

  @override
  String get tetherStrictKillSwitch => 'Auto-stop hotspot if VPN drops';

  @override
  String get tetherStrictKillSwitchDesc =>
      'Off keeps Wi-Fi hotspot on and freezes raw 4G traffic until VPN reconnects';

  @override
  String get tetherClientControlTitle => 'Device Usage & Limits';

  @override
  String get tetherClientNicknameLabel => 'Device Nickname';

  @override
  String get tetherClientNicknameHint => 'e.g. Mom\'s Phone';

  @override
  String get tetherClientUsageToday => 'Today\'s Data';

  @override
  String get tetherClientOnlineTime => 'Online Time Today';

  @override
  String get tetherClientTimeLimit => 'Daily Time Limit (minutes)';

  @override
  String get tetherClientTimeLimitHint => '0 = unlimited';

  @override
  String get tetherClientDataLimit => 'Daily Data Limit (MB)';

  @override
  String get tetherClientDataLimitHint => '0 = unlimited';

  @override
  String get tetherClientUnlimited => 'Unlimited';

  @override
  String tetherClientMinutesShort(int minutes) {
    return '${minutes}m';
  }

  @override
  String get tetherClientBlockToggle => 'Block this device';

  @override
  String get tetherClientBlockDesc =>
      'Disconnect and block this MAC address from Wi-Fi hotspot';

  @override
  String get tetherClientUnblockAndReset => 'Unblock & Reset Today\'s Usage';

  @override
  String get tetherClientBlockedBadge => 'Blocked';

  @override
  String get tetherClientReasonTime => 'Daily time limit reached';

  @override
  String get tetherClientReasonData => 'Daily data limit reached';

  @override
  String get tetherClientReasonManual => 'Manually blocked';

  @override
  String get tetherClientSaveLimits => 'Save Device Limits';

  @override
  String get tetherClientSavedTip => 'Updated hotspot limits for device';

  @override
  String get tetherClientLimitNotice =>
      'Time limits disconnect clients on Android 11+ or Root. Per-device data uses Wi-Fi AP counters when available, or hotspot tunnel totals.';

  @override
  String tetherClientBlockedSection(int count) {
    return 'Blocked Devices ($count)';
  }

  @override
  String get tetherClientHistorySection => 'Daily Hotspot History';

  @override
  String get tetherClientHistoryTitle => 'Hotspot Client History';

  @override
  String get tetherClientHistoryEmpty => 'No client connections recorded yet';

  @override
  String tetherClientHistoryViewAll(int days) {
    return 'View Full Daily History ($days days)';
  }

  @override
  String get tetherClientHistoryClear => 'Clear History';

  @override
  String get tetherClientHistoryCleared => 'Hotspot connection history cleared';

  @override
  String get tetherClientTodayLabel => 'Today';

  @override
  String get tetherClientYesterdayLabel => 'Yesterday';

  @override
  String tetherClientDaySummary(String label, int devices, String data) {
    return '$label · $devices devices · $data';
  }

  @override
  String tetherClientSessionsCount(int count) {
    return '$count session(s)';
  }

  @override
  String get speedtestNoNodes =>
      'No selectable nodes available in current group';

  @override
  String speedtestBestBanner(String node, String mbps) {
    return 'Fastest: $node ($mbps Mbps)';
  }

  @override
  String get speedtestSwitchAction => 'Use';

  @override
  String speedtestSwitchedTip(String node, String mbps) {
    return 'Switched to $node ($mbps Mbps)';
  }

  @override
  String get speedtestQuarantinedTag => 'Quarantined';

  @override
  String get speedtestCurrentBadge => 'Current';

  @override
  String get hotspotQrTitle => 'Hotspot QR & Wi-Fi Config';

  @override
  String get hotspotQrDesc =>
      'Scan QR to connect guests instantly or edit hotspot SSID and password';

  @override
  String get hotspotQrScanHint =>
      'Scan with another phone camera to join VPN hotspot';

  @override
  String get hotspotCopyPassword => 'Copy Password';

  @override
  String get hotspotPasswordCopied => 'Hotspot password copied';

  @override
  String get hotspotSsidLabel => 'Hotspot Name (SSID)';

  @override
  String get hotspotPasswordLabel => 'Password (min 8 chars, blank = open)';

  @override
  String get hotspotHiddenSsidToggle => 'Hide Wi-Fi name (Hidden SSID)';

  @override
  String get hotspotSaveWifiConfig => 'Save Wi-Fi Config';

  @override
  String get hotspotWifiSavedTip => 'Updated hotspot Wi-Fi configuration';

  @override
  String get hotspotSsidEmptyError => 'Hotspot name cannot be empty';

  @override
  String get hotspotPasswordMinLenError =>
      'Password must be blank or 8–63 characters';

  @override
  String get hotspotSoftApUnsupported =>
      'This ROM or current privilege state does not expose SoftAP Wi-Fi configuration';

  @override
  String get hotspotAutoTitle => 'Hotspot Automation & Guest Defaults';

  @override
  String get hotspotAutoDesc =>
      'New-client alerts, guest limits, 80% warning, battery guard, sleep timer & idle stop';

  @override
  String get hotspotAutoNotifyNewClient => 'Alert when a new device joins';

  @override
  String get hotspotAutoNotifyNewClientDesc =>
      'Show a notification with 1-tap Block button for unknown devices';

  @override
  String get hotspotAutoWarn80 => 'Warn at 80% time or data limit';

  @override
  String get hotspotAutoWarn80Desc =>
      'Notify before auto-blocking a client who reaches their daily limit';

  @override
  String get hotspotAutoGuestTimeLabel => 'Default guest time limit';

  @override
  String get hotspotAutoGuestDataLabel => 'Default guest data limit';

  @override
  String get hotspotAutoBatteryGuardLabel => 'Battery guard (auto-stop below)';

  @override
  String get hotspotAutoSleepTimerLabel => 'Sleep timer (auto-stop after)';

  @override
  String get hotspotAutoIdleStopLabel => 'Idle auto-stop (0 clients)';

  @override
  String get hotspotAutoOff => 'Off';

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
    return '${minutes}m';
  }

  @override
  String hotspotAutoSleepActiveUntil(String time) {
    return 'Active until $time';
  }

  @override
  String get hotspotAutoSavedTip => 'Saved hotspot automation settings';

  @override
  String get adbDiagTitle => '1-Tap ADB & Shizuku Diagnostic';

  @override
  String get adbDiagDesc =>
      'Inspect Wireless Debugging, TCP 5555 daemon, contract version & Shizuku readiness';

  @override
  String get adbDiagRun => 'Run Diagnostic';

  @override
  String get adbDiagSdkRow => 'Android SDK';

  @override
  String get adbDiagWifiRow => 'Wi-Fi Internet Connected';

  @override
  String get adbDiagPairedRow => 'Wireless Debugging Paired';

  @override
  String get adbDiagDaemonRow => 'Helper Daemon Alive';

  @override
  String get adbDiagContractRow => 'Helper Contract Version';

  @override
  String get adbDiagTcpRow => 'TCP Port 5555 Ready';

  @override
  String get adbDiagWirelessPortRow => 'mDNS Connect Port';

  @override
  String get adbDiagShizukuRow => 'Shizuku Service / Permission';

  @override
  String get adbDiagRootRow => 'Root (su) Binary';

  @override
  String get adbDiagRecReadyOffline =>
      'Ready — daemon/TCP 5555 is warm; hotspot works offline on 4G.';

  @override
  String get adbDiagRecReadyWifi =>
      'Paired on Wi-Fi — you can start VPN hotspot directly.';

  @override
  String get adbDiagRecReadyShizuku => 'Shizuku permission granted and ready.';

  @override
  String get adbDiagRecReadyRoot => 'Root access available as fallback.';

  @override
  String get adbDiagRecNeedAndroid11 =>
      'Android 11+ is required for Wireless Debugging; use Root or LAN Proxy.';

  @override
  String get adbDiagRecNeedPair =>
      'Tap auto-pair notification, then pair once in Wireless Debugging settings.';

  @override
  String get adbDiagRecNeedWifiOrTcp =>
      'Turn on Wi-Fi + Wireless Debugging briefly after reboot so TCP 5555 warms up for 4G offline use.';

  @override
  String get adbDiagRecNeedToggle =>
      'Toggle Wireless Debugging off and back on while on Wi-Fi so FlClash discovers the connect port.';

  @override
  String get tetherHistoryChart7dTitle => '7-Day Hotspot Usage';

  @override
  String get tetherHistoryTopDevicesTitle => 'Top Data Devices (7 Days)';

  @override
  String get tetherHistoryExportJson => 'Export JSON';

  @override
  String get tetherHistoryImportJson => 'Import JSON';

  @override
  String get tetherHistoryExportCopied =>
      'Copied hotspot rules & history JSON to clipboard';

  @override
  String get tetherHistoryImportHint => 'Paste exported hotspot JSON here';

  @override
  String get tetherHistoryImportSuccess =>
      'Imported hotspot rules & history cleanly';

  @override
  String get tetherHistoryImportFailed => 'Invalid or unsupported hotspot JSON';

  @override
  String get addCurrentWifiSsid => 'Add current Wi-Fi';

  @override
  String addedCurrentWifiSsidTip(String ssid) {
    return 'Added trusted Wi-Fi: $ssid';
  }

  @override
  String get currentWifiSsidUnavailable =>
      'Cannot read current Wi-Fi SSID (connect to Wi-Fi and grant Location permission)';

  @override
  String get adbUsbDebugOfflineWarnTitle =>
      'Keep USB Debugging ON for offline 4G';

  @override
  String get adbUsbDebugOfflineWarnDesc =>
      'Android 11+ stops TCP 5555 when Wi-Fi turns off if USB Debugging is off. Tap to open Developer Options and keep USB Debugging enabled (no cable needed).';

  @override
  String get adbDiagUsbDebugRow => 'USB Debugging (Keeps TCP 5555 Offline)';

  @override
  String get adbDiagRecReadyNeedUsbDebug =>
      'Working now, but USB Debugging is OFF — turning off Wi-Fi will stop TCP 5555 on Android 11+. Keep USB Debugging ON to share 4G offline.';

  @override
  String get adbDiagRecNeedUsbDebugOffline =>
      'Wi-Fi and USB Debugging are both OFF, so Android stopped ADB/TCP 5555. Enable USB Debugging in Developer Options, then turn on Wi-Fi + Wireless Debugging once to warm up TCP 5555.';

  @override
  String get tetherHotspotStarting => 'Starting VPN hotspot...';

  @override
  String get tetherHotspotStopping => 'Stopping VPN hotspot...';

  @override
  String get tetherSystemHotspotOnWarnTitle =>
      'System Hotspot is ON (not routed through VPN)';

  @override
  String get tetherSystemHotspotOnWarnDesc =>
      'Turn on VPN Hotspot above to route clients through VPN and track live devices.';

  @override
  String get tetherUpstreamRouteLabel => 'IP Leak Protection';

  @override
  String tetherUpstreamVpnLocked(String iface) {
    return 'VPN Locked ($iface)';
  }

  @override
  String get tetherUpstreamHealing => 'Reconnecting VPN tunnel...';

  @override
  String get tetherUpstreamVerifying => 'Verifying VPN route...';

  @override
  String get bankPrivacyHeroSafeTitle => 'Safe to Open Banking Apps';

  @override
  String get bankPrivacyHeroSafeDesc =>
      'Developer Options, USB debugging, and Wireless debugging are all hidden. Banking apps and VNeID will not trigger debugging alerts.';

  @override
  String bankPrivacyHeroExposedTitle(int count) {
    return '$count debugging flag(s) still ON';
  }

  @override
  String get bankPrivacyHeroExposedDesc =>
      'Some banking apps & e-wallets may block login while Developer Options or Debugging is enabled.';

  @override
  String get bankPrivacyChipDev => 'Dev Options';

  @override
  String get bankPrivacyChipUsb => 'USB Debug';

  @override
  String get bankPrivacyChipWifi => 'Wireless ADB';

  @override
  String get bankPrivacyChipHidden => 'Hidden';

  @override
  String get bankPrivacyChipOn => 'ON';

  @override
  String get bankPrivacyControlSection => 'Stealth Mode & Setup';

  @override
  String get bankPrivacyMasterToggleTitle => 'Hide Debugging for Banking';

  @override
  String get bankPrivacyMasterToggleDescOff =>
      'Turn ON to hide according to your chosen mode below (settings are saved for 1-tap restore)';

  @override
  String get bankPrivacyMasterToggleDescOn =>
      'All debugging flags are hidden — toggle OFF anytime to restore your developer settings';

  @override
  String get bankPrivacyCopyAdbTitle => 'Copy PC ADB Permission Command';

  @override
  String get bankPrivacyCopyAdbCopied =>
      'Copied ADB grant command to clipboard';

  @override
  String get bankPrivacyHotspotWarnTitle => 'VPN Hotspot is currently active';

  @override
  String get bankPrivacyHotspotWarnDesc =>
      'Hiding USB Debugging stops Android\'s background ADB service on Android 11+, which may pause VPN Hotspot until you turn off Hide Dev Mode.';

  @override
  String get bankPrivacyFlagDevTitle => 'Developer Options';

  @override
  String get bankPrivacyFlagUsbTitle => 'USB Debugging';

  @override
  String get bankPrivacyFlagWifiTitle => 'Wireless Debugging';

  @override
  String get bankPrivacyBankToolsSection =>
      'Banking VPN Bypass & Quick Shortcut';

  @override
  String get bankPrivacyBypassBankTitle => 'Bypass Banking & VNeID from VPN';

  @override
  String get bankPrivacyBypassBankDesc =>
      'Exclude banking apps, e-wallets, and VNeID from VPN IP so they don\'t reject foreign nodes';

  @override
  String get bankPrivacyManageAccessTitle => 'Customize App Access Control';

  @override
  String get bankPrivacyTileTipTitle =>
      'Quick Settings Tile: \"Hide Dev Mode\"';

  @override
  String get bankPrivacyTileTipDesc =>
      'Pull down Quick Settings -> Edit -> drag \"Hide Dev Mode\" tile to toggle stealth in 1 tap from any app';

  @override
  String get bankPrivacyHotspotShortcutTitle =>
      'Hide Dev Mode for Banking Apps';

  @override
  String get bankPrivacyHotspotShortcutDescSafe =>
      'Developer & debugging flags are hidden — safe for banking';

  @override
  String bankPrivacyHotspotShortcutDescExposed(int count) {
    return '$count debugging flag(s) ON — tap to hide before opening banking apps';
  }

  @override
  String get carrierProbeSupportedSimsLabel => 'Supported SIMs';

  @override
  String get carrierProbeSupportedSimsValue =>
      'Viettel · Vina · Mobi · Local · Wintel · Saymee · iTel · VNM · VNSKY';

  @override
  String get carrierPlanHttp80Open => 'HTTP 80 Open (KLVTLT / WebSocket)';

  @override
  String get carrierDoctorDataHttp80Only =>
      'Main data is 0, HTTP port 80 (KLVTLT) is open — pick a WebSocket 80 / KLVTLT node';

  @override
  String get carrierDoctorPortsHttp80Klvtlt =>
      'HTTP port 80 (KLVTLT) is open while TLS 443 is blocked — prefer WebSocket port 80 nodes';

  @override
  String get bankPrivacyHeroHotspotSafeTitle => 'Dev Hidden · USB Debug Kept';

  @override
  String get bankPrivacyHeroHotspotSafeDesc =>
      'Developer Options & Wireless ADB are hidden while keeping USB Debugging active so Wi-Fi VPN Hotspot never drops (works on 4G/5G too).';

  @override
  String get bankPrivacyMasterToggleDescKeepHotspot =>
      'Dev Options hidden · USB Debugging stays ON for Hotspot (strict banks may still check USB Debug)';

  @override
  String get bankPrivacyModeKeepHotspotTitle => 'Keep USB Debug · Hotspot Mode';

  @override
  String get bankPrivacyModeKeepHotspotDesc =>
      'Keeps USB Debugging ON so Wi-Fi VPN Hotspot works on 4G/5G, and only hides Dev Options & Wireless ADB. Strict banks may still block.';

  @override
  String get bankPrivacyModeFullTitle => 'Hide All · Strictest Bank Mode';

  @override
  String get bankPrivacyModeFullDesc =>
      'Hides Dev Options, USB Debugging, and Wireless ADB. Pauses ADB Wi-Fi Hotspot until restored.';

  @override
  String get bankPrivacyOfflineFullWarnTitle =>
      'On 4G/5G without Wi-Fi right now';

  @override
  String get bankPrivacyOfflineFullWarnDesc =>
      'Hiding USB Debugging stops TCP 5555 on Android 11+. Restore while on Wi-Fi (or use Proxy LAN) if you need Wi-Fi sharing again.';

  @override
  String bankPrivacyBypassBankActiveDesc(int count) {
    return 'Bypassed $count banking/wallet & VNeID apps (applied cleanly)';
  }

  @override
  String bankPrivacyBypassBankRemovedTip(int count) {
    return 'Removed VPN bypass for $count banking/wallet apps';
  }

  @override
  String get bankPrivacyBypassBankZeroDongNote =>
      'SIM 0d / zero-rated plan: keep OFF and use a Vietnam VPN server so banks still have internet.';

  @override
  String get bankPrivacyHeroDebugOnlyTitle =>
      '2 Debugging Flags Hidden · Bank Ready';

  @override
  String get bankPrivacyMasterToggleDescDebugOnly =>
      'USB & Wireless Debugging are OFF (Developer Options stayed ON) — toggle OFF anytime to restore';

  @override
  String get bankPrivacyModeDebugOnlyTitle =>
      'Hide 2 Debugging Flags · Keep Dev Options (Default)';

  @override
  String get bankPrivacyModeDebugOnlyDesc =>
      'Turns OFF USB & Wireless Debugging for banking apps while leaving Developer Options ON. Pauses ADB Hotspot until restored.';

  @override
  String get bankPrivacyHotspotCompatLabel => 'VPN Hotspot';

  @override
  String get bankPrivacyHotspotCompatReady => 'Available (USB Debug ON)';

  @override
  String get bankPrivacyHotspotCompatPaused => 'Paused (USB Debug OFF)';

  @override
  String get bankPrivacyFlagUsbDescOn =>
      'Currently ON (needed for ADB Wi-Fi Hotspot · toggle OFF before strict banking)';

  @override
  String get bankPrivacyFlagWifiDescOn =>
      'Currently ON (toggle OFF to hide from banking apps)';

  @override
  String get bankPrivacyFlagDevDescOn =>
      'Currently ON (most banks allow this when USB & Wireless Debugging are OFF)';

  @override
  String get bankPrivacyFlagHiddenDesc =>
      'Turned OFF · Hidden from banking apps';

  @override
  String bankPrivacyFlagToggledOffTip(String flag) {
    return 'Turned OFF & hidden: $flag';
  }

  @override
  String bankPrivacyFlagToggledOnTip(String flag) {
    return 'Turned ON: $flag';
  }

  @override
  String get bankPrivacyQuickLaunchSection => '1-Tap Safe Banking Launcher';

  @override
  String get bankPrivacyQuickLaunchEmpty =>
      'No installed Vietnamese banking apps detected yet';

  @override
  String get bankPrivacyQuickLaunchHint =>
      'Tap to hide debugging and open app directly';

  @override
  String bankPrivacyQuickLaunchMore(int count) {
    return 'Show $count more banking apps';
  }

  @override
  String get bankPrivacyQuickLaunchLess => 'Show fewer banking apps';

  @override
  String bankPrivacyLaunchedTip(String app) {
    return 'Debugging hidden · Opened $app';
  }

  @override
  String get bankPrivacyAutoRestoreTitle => 'Auto-Restore Debugging Timer';

  @override
  String get bankPrivacyAutoRestoreOff => 'Off';

  @override
  String bankPrivacyAutoRestoreMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get bankPrivacyAutoRestoreDesc =>
      'Automatically re-enable debugging after a countdown so Hotspot never stays locked';

  @override
  String bankPrivacyAutoRestoreActiveDesc(int minutes) {
    return 'Auto-restores debugging in about $minutes min (or tap Done in notification)';
  }

  @override
  String bankPrivacyAutoRestoreSetTip(String value) {
    return 'Auto-restore timer: $value';
  }

  @override
  String get tetherBankProxySection =>
      'Bank-Safe Wi-Fi Sharing (Proxy LAN · No ADB)';

  @override
  String get tetherBankProxyToggleTitle =>
      'Share VPN via HTTP Proxy (Allow LAN)';

  @override
  String get tetherBankProxyToggleDesc =>
      'Share 0d/VPN without keeping USB Debugging ON — works alongside strict banking apps';

  @override
  String get tetherBankProxyOpenSystemHotspot =>
      'Open System Wi-Fi Hotspot Settings';

  @override
  String get tetherBankProxyHideDebugNow =>
      'Hide 2 Debugging Flags now (keep Proxy LAN running)';

  @override
  String get tetherBankProxyGuideTitle => '2-Step Client Setup';

  @override
  String tetherBankProxyGuideDesc(String address) {
    return 'Turn on System Hotspot -> On the other device, set Wi-Fi Proxy to Manual: $address';
  }

  @override
  String get carrierCustomHostCaptiveWarn =>
      'Carrier captive/recharge redirect detected on HTTP 80';

  @override
  String get dashboardCarrierBankTapProbe =>
      'Tap to inspect SIM plans & test SNI hosts';

  @override
  String get bankPrivacyAuditSection => 'Pre-Flight Bank Audit';

  @override
  String get bankPrivacyAuditFlagsTitle => 'USB & Wireless Debugging';

  @override
  String get bankPrivacyAuditFlagsOk => 'Hidden · safe for banking';

  @override
  String bankPrivacyAuditFlagsWarn(int count) {
    return '$count debugging flag(s) exposed · Tap to hide';
  }

  @override
  String get bankPrivacyAuditBypassTitle => 'Banking VPN Bypass';

  @override
  String get bankPrivacyAuditBypassNone =>
      'No supported banking apps detected yet';

  @override
  String bankPrivacyAuditBypassOk(int bypassed) {
    return '$bypassed banking app(s) go DIRECT';
  }

  @override
  String bankPrivacyAuditBypassWarn(int bypassed, int total) {
    return '$bypassed/$total banking apps bypassed · Tap to add';
  }

  @override
  String get bankPrivacyAuditA11yTitle => 'Accessibility Services';

  @override
  String get bankPrivacyAuditA11yOk => '0 third-party services enabled · Safe';

  @override
  String bankPrivacyAuditA11yWarn(int count, String names) {
    return '$count enabled ($names) · Strict banks may warn';
  }

  @override
  String get bankPrivacyPinShortcutTooltip =>
      'Pin safe shortcut to Home Screen';

  @override
  String get bankPrivacyManageCustomAppsTitle => 'Pin custom safe apps';

  @override
  String get bankPrivacyManageCustomAppsDesc =>
      'Include extra apps in 1-tap safe banking launcher';

  @override
  String get bankPrivacyManageCustomAppsSearchHint => 'App or package name';

  @override
  String get bankPrivacyManageCustomAppsEmpty => 'No matching apps found.';

  @override
  String get tetherBankProxyPacTitle => 'Auto Proxy Config (PAC URL)';

  @override
  String tetherBankProxyPacCopied(String url) {
    return 'Copied PAC URL: $url';
  }

  @override
  String get tetherBankProxyPacQrTitle => 'Show PAC QR Code & Setup Guide';

  @override
  String get tetherBankProxyPacQrSubtitle =>
      'Auto-direct LAN & Vietnamese banking apps on client devices';

  @override
  String get tetherBankProxyPacQrDesc =>
      'On iPhone/iPad Wi-Fi → HTTP Proxy → Auto, or macOS/Windows Auto Proxy Configuration, paste this PAC URL. Banking & LAN traffic goes DIRECT automatically.';

  @override
  String carrierCustomHostActiveTitle(String host) {
    return 'Active SNI override: $host';
  }

  @override
  String get carrierCustomHostActiveDesc =>
      'Tap to revert all nodes to their original profile SNI/Host';

  @override
  String get carrierCustomHostApplyDesc =>
      'Overrides TLS SNI / WS Host non-destructively (skips Reality nodes)';

  @override
  String get carrierCustomHostRevertedTip =>
      'Reverted Profile back to original SNI/Host settings.';

  @override
  String get bankPrivacyGuardSection => 'Continuous Bank Guard & Alerts';

  @override
  String get bankPrivacyGuardTitle => 'Persistent Status Notification';

  @override
  String get bankPrivacyGuardDesc =>
      'Always show live USB Debugging state (tap to hide/restore) and alert automatically when opening banking apps';

  @override
  String get bankPrivacyGuardUsageTitle => 'Detect Banking App Launch';

  @override
  String get bankPrivacyGuardUsageReady =>
      'Active · Pops a 1-tap alert whenever you open a banking/wallet app with Debugging ON';

  @override
  String get bankPrivacyGuardUsageNeed =>
      'Tap to allow Usage Access (auto-grants via ADB/Shizuku or opens Settings)';

  @override
  String get bankPrivacyGuardUsageNeedGuard =>
      'Usage Access granted — tap here to enable Persistent Guard monitoring';

  @override
  String get bankPrivacyGuardNotifPermTitle =>
      'Notification Permission Required';

  @override
  String get bankPrivacyGuardNotifPermDesc =>
      'Tap to open App Info and allow notifications for FlClash';

  @override
  String get bankPrivacyGuardNeedSecureDesc =>
      'Also grant 1-time Secure Settings permission so tapping the alert can toggle Debugging immediately';

  @override
  String get coreMemoryMode => 'Core memory budget';

  @override
  String get coreMemoryModeDesc =>
      'Soft Go runtime limit to help prevent Android background kills';

  @override
  String get coreMemoryModeLow => 'Low RAM (96 MB)';

  @override
  String get coreMemoryModeBalanced => 'Balanced (160 MB)';

  @override
  String get coreMemoryModeMaximum => 'Maximum (Unlimited)';

  @override
  String get resetCellularIpTitle => 'Reset 4G/5G cellular IP';

  @override
  String get resetCellularIpDesc =>
      'Cycles Airplane Mode (~3s) via Shizuku / ADB / Root to obtain a fresh 4G/5G carrier IP (uses Mobile Data toggle if Hotspot is active)';

  @override
  String get resetCellularIpRunning => 'Resetting 4G/5G IP...';

  @override
  String get resetCellularIpDone =>
      'Cellular data cycled — sockets refreshed for your new IP.';

  @override
  String get resetCellularIpNeedPrivilege =>
      'Start Shizuku or pair Wireless Debugging in Hotspot Hub first to cycle mobile data.';

  @override
  String get resetCellularIpFailed =>
      'Unable to toggle mobile data automatically on this device.';

  @override
  String get resetCellularIpConfirmDesc =>
      'Briefly cycles Airplane Mode (~3s) to force a new 4G/5G carrier IP and refresh active sockets. Automatically switches to Mobile Data toggle when Hotspot or Wireless ADB over Wi-Fi is active. Note: when VPN is on, your VPN server IP only changes when switching proxy nodes.';

  @override
  String get resetCellularIpModeAirplane => 'Airplane Mode';

  @override
  String get resetCellularIpModeData => 'Mobile Data';

  @override
  String resetCellularIpChanged(String mode, String before, String after) {
    return '4G/5G IP changed ($mode): $before -> $after';
  }

  @override
  String resetCellularIpUnchanged(String mode, String ip) {
    return 'Cycled $mode, but the carrier assigned the same IP ($ip). Try again in a few seconds.';
  }

  @override
  String resetCellularIpReconnected(String mode, String ip) {
    return '4G/5G reconnected ($mode): $ip';
  }

  @override
  String resetCellularIpReconnecting(String mode) {
    return 'Cycled $mode, waiting for 4G/5G to reconnect. Check signal before trying again.';
  }

  @override
  String resetCellularIpWifiActive(String mode) {
    return 'Cycled $mode while Wi-Fi is active; turn off Wi-Fi first to see and rotate your 4G/5G IP.';
  }

  @override
  String get resetCellularIpDataOff =>
      'Mobile data is turned off. Enable 4G/5G first to rotate your cellular IP.';

  @override
  String get resetCellularIpAirplaneOn =>
      'Airplane Mode is active. Turn it off before rotating 4G/5G IP.';

  @override
  String get dashboardMoveUp => 'Move up';

  @override
  String get dashboardMoveDown => 'Move down';

  @override
  String vpnAddress(Object family) {
    return '$family CIDR';
  }

  @override
  String invalidVpnAddress(Object family) {
    return 'Enter a valid $family address and prefix.';
  }

  @override
  String get vpnAddressHint =>
      'Keep custom addresses outside the fake-ip range.';

  @override
  String get vpnAddressSpace4 => 'IP and DNS (+1) need two usable hosts.';

  @override
  String get vpnAddressSpace6 => 'DNS (+1) falls outside this subnet.';

  @override
  String get updateInstallPermissionRequired => 'Permission needed';

  @override
  String get updateInstallPermissionDesc =>
      'FlClash is not allowed to install apps yet, so Android would block this update. Turn on \"Install unknown apps\" for FlClash in system settings, then come back and install the update.';

  @override
  String systemProxyFailed(Object reason) {
    return 'Failed to set the system proxy: $reason';
  }

  @override
  String get decoyEvasionSection => 'Anti-DPI (Decoy SNI & TLS Fragment)';

  @override
  String get decoyEvasionFooter =>
      'Uses non-root zero-copy decoy222 on Android and non-admin TransmitFile on Windows. Nodes imported with spoof parameters keep their own decoy settings.';

  @override
  String get autoDecoySniTitle => 'Auto Decoy SNI (decoy222)';

  @override
  String get autoDecoySniDesc =>
      'Automatically sends a short-lived decoy TLS ClientHello naming the node server domain when it differs from the TLS SNI';

  @override
  String get autoDecoySniEnabledTip => 'Auto Decoy SNI enabled';

  @override
  String get autoDecoySniDisabledTip => 'Auto Decoy SNI disabled';

  @override
  String get tlsFragmentTitle => 'TLS ClientHello Fragmentation';

  @override
  String get tlsFragmentDesc =>
      'Splits TLS ClientHello across smaller records on non-decoy TCP TLS nodes';

  @override
  String get tlsFragmentEnabledTip => 'TLS ClientHello fragmentation enabled';

  @override
  String get tlsFragmentDisabledTip => 'TLS ClientHello fragmentation disabled';

  @override
  String get customDecoySniLabel => 'Manual Decoy SNI';

  @override
  String get decoyTtlLabel => 'Decoy TTL';

  @override
  String get decoyTtlHint => 'Auto (0) or 1-255';

  @override
  String get decoyTtlInvalidTip => 'Enter a TTL between 0 (auto) and 255';

  @override
  String get decoyManualApply => 'Apply Anti-DPI';

  @override
  String get decoyManualReset => 'Reset';

  @override
  String get decoyManualAppliedTip => 'Manual decoy SNI and TTL applied';

  @override
  String get decoyManualClearedTip => 'Manual decoy SNI and TTL cleared';

  @override
  String get decoyTtlNeedsSniTip =>
      'Decoy TTL saved. Enable Auto Decoy SNI or enter a Manual Decoy SNI to activate it.';

  @override
  String get decoyMethodLabel => 'Decoy method';

  @override
  String get decoyMethodHello => 'decoy222 (Compact Hello)';

  @override
  String get decoyMethodSwap => 'Swap (Full ClientHello)';

  @override
  String get decoyMethodGet => 'HTTP GET';

  @override
  String get decoyMethodPost => 'HTTP POST';

  @override
  String get allowBypassDesc =>
      'Lets system apps bind directly to a normal network (VoWiFi, captive portal) when IPv6 is active — not bank split-tunnel · Restart VPN';

  @override
  String get subAutoLaunch =>
      'Starts the app after sign-in so protection is ready automatically · Instant';

  @override
  String get subSilentLaunch =>
      'Starts minimized in the tray without popping up a window · Instant';

  @override
  String get subAutoRun =>
      'Connects VPN automatically when the app opens · Instant';

  @override
  String get subMinimizeOnExit =>
      'Keeps VPN running in background when closing the window · Instant';

  @override
  String get subExcludeRecents =>
      'Hides the app card from Recent Apps for cleaner privacy · Instant';

  @override
  String get subNotificationStop =>
      'Adds a Stop button right inside the VPN notification · Instant';

  @override
  String get subAllowLan =>
      'Opens HTTP/SOCKS5 proxy to nearby Wi-Fi/LAN devices · Instant';

  @override
  String get subExternalController =>
      'Exposes local REST API for dashboards or scripts · Instant';

  @override
  String get subExternalControllerCors =>
      'Allows web dashboards to call the local controller API · Instant';

  @override
  String get subAuthentication =>
      'Requires username/password on the local proxy port · Instant';

  @override
  String get subTrafficUsage =>
      'Records app/domain/node usage in SQLite (forces find-process) · Instant';

  @override
  String get subFindProcess =>
      'Matches traffic to app names (needed for per-app rules) · Instant';

  @override
  String get subAutoCloseConnections =>
      'Drops old sockets when switching nodes to avoid stale sessions · Instant';

  @override
  String get subOnlyStatisticsProxy =>
      'Counts only tunneled traffic (excludes Direct) in lightweight daily totals · Instant';

  @override
  String get subCheckCertificate =>
      'Verifies TLS certificates strictly when fetching links/nodes · Instant';

  @override
  String get subAppendSystemDns =>
      'Adds system Wi-Fi/ISP DNS as fallback (can leak queries) · Apply ~2s';

  @override
  String get subOpenLogs =>
      'Captures core diagnostic logs for troubleshooting · Instant';

  @override
  String get subUnifiedDelay =>
      'Measures warm HTTP RTT without TLS handshake spike · Instant';

  @override
  String get subTcpConcurrent =>
      'Races all resolved IPs in parallel for faster connect · Instant';

  @override
  String get subVpnEnable =>
      'Routes device traffic through Android VPN tunnel · Restart VPN';

  @override
  String get subTunEnable =>
      'Creates a virtual network adapter to capture all apps · Instant';

  @override
  String get subVpnSystemProxy =>
      'Declares local HTTP proxy alongside VPN for proxy-aware apps · Restart VPN';

  @override
  String get subDesktopSystemProxy =>
      'Sets OS proxy for browsers and HTTP apps · Instant';

  @override
  String get subVpnIpv6 =>
      'Enables IPv6 inside VPN (keep off on 4G zero-rated SIMs) · Restart VPN';

  @override
  String get subDnsHijacking =>
      'Redirects raw port-53 DNS into the core to stop DNS leaks · Restart VPN';

  @override
  String get subBypassPrivateRoute =>
      'Keeps LAN devices (printers, routers) reachable directly · Apply ~2s';

  @override
  String get subPacMode =>
      'Uses a PAC JavaScript file for selective browser proxying · Instant';

  @override
  String get subDisableKeepAlive =>
      'Turns off TCP keep-alive pings (saves battery, may drop idle sockets) · Instant';

  @override
  String get hubTitle => 'Hub';

  @override
  String get hubUtilitiesSection => 'Network & Optimization';

  @override
  String get hubShareAndPrivilegesSection => 'Sharing & System Privileges';

  @override
  String get hubEssentialsSection => 'Protection & Settings';

  @override
  String get hubAdvancedSection => 'Core & Advanced';

  @override
  String get expertModeTitle => 'Expert mode';

  @override
  String get expertModeDesc =>
      'Shows TUN, DNS, Hosts, MITM, Rules, Requests, Resources and Logs';

  @override
  String get expertBadgeLabel => 'Expert';

  @override
  String get networkOptimizeTitle => 'Network & Anti-DPI';

  @override
  String get networkOptimizeSubtitle =>
      'Network modes, Decoy SNI, 4G SIM assistant & AdBlock';

  @override
  String get networkModeSection => 'Network mode (pick 1)';

  @override
  String get networkModeStandardTitle => 'Standard';

  @override
  String get networkModeStandardDesc =>
      'Keeps your profile\'s default routing, MTU, IPv6 & DNS · Apply ~2s';

  @override
  String get networkModeStandardTip => 'Switched to Standard mode';

  @override
  String get networkMode4gTitle => '4G & Zero-rated SIM';

  @override
  String get networkModeSpeedTitle => 'Wi-Fi & PC Speed Boost';

  @override
  String dpiStrategyReadout(int decoy, int fragment, int plain) {
    return '$decoy decoy · $fragment fragment · $plain direct/HTTP';
  }

  @override
  String get dpiAdvancedSection => 'Advanced DPI options';

  @override
  String get dpiDecoySniHint =>
      'ISP-facing decoy SNI (fake domain sent with short TTL)';

  @override
  String get realSniOverrideHint =>
      'Real server SNI sent to VPN host (for carrier zero-rated plans)';

  @override
  String get carrierAssistantTitle => '4G 0đ SIM Assistant';

  @override
  String get carrierAssistantDesc =>
      '7-point SIM check, zero-rated host tester & real server SNI';

  @override
  String get adbSetupTitle => 'System Privileges';

  @override
  String get adbSetupDesc =>
      'Manage Root, Wireless ADB or Shizuku to unlock Hotspot VPN, 4G IP reset & Bank stealth';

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
  String get tetherLanAndPermissions => 'Proxy LAN & Permissions';

  @override
  String get bankAdvancedFlagsSection => 'Stealth level & system flags';

  @override
  String get bankQuickTileHint =>
      'Tip: add the Bank Privacy tile to Quick Settings for 1-tap toggle before transferring.';

  @override
  String get networkDoctorTitle => 'Network Doctor';

  @override
  String get networkDoctorDesc =>
      'Health score, 1-tap self-heal, speedtest, leak check & security audit';

  @override
  String get serviceUnlockCheckTitle => 'Check web & service unlock';

  @override
  String get serviceUnlockCheckDesc =>
      'Tests Google, YouTube, TikTok, ChatGPT, GitHub & streaming targets';

  @override
  String get privacySafetyTitle => 'Privacy & Safety';

  @override
  String get privacySafetyDesc =>
      'Hide IP, screenshot shield, 1-device guard & kill switch';

  @override
  String get singleDeviceGuardLockedTip =>
      'Disabled while Single-Device Guard is active to keep your IP fixed.';

  @override
  String get singleDeviceGuardDisabledTip =>
      'Single-Device Guard disabled and previous settings restored.';

  @override
  String get trafficLiveTab => 'Live';

  @override
  String get trafficHistoryTab => 'History';

  @override
  String get trafficRecordingTitle => 'Traffic recording tiers';

  @override
  String get trafficTierLightTitle => 'Tier 1 · Lightweight daily totals';

  @override
  String get trafficTierLightDesc =>
      'Minimal battery impact; powers 30-day history & quota forecast';

  @override
  String get trafficTierDeepTitle => 'Tier 2 · Deep SQLite analytics';

  @override
  String get trafficTierDeepDesc =>
      'Records both proxy + direct by app/domain/node (forces find-process)';

  @override
  String get trafficSourceLiveHint =>
      'Session snapshot since app start · clears on exit';

  @override
  String get trafficSourceHistoryHint =>
      'Source: SQLite (proxy + direct) & daily forecast';

  @override
  String get proxySettingsTitle => 'Proxy settings';

  @override
  String get autoFailoverLockedLabel => 'Auto-failover locked';

  @override
  String get autoFailoverOnLabel => 'Auto-failover ON';

  @override
  String get accessQuickExcludeBanks => 'Quick-exclude VN banks';

  @override
  String get quickControlTitle => 'Quick controls';

  @override
  String get quickControlDpiTitle => 'Network & DPI';

  @override
  String get quickControlHotspotTitle => 'Hotspot VPN';

  @override
  String get quickControlHotspotLanTitle => 'Hotspot & LAN';

  @override
  String get quickControlBankTitle => 'Bank guard';

  @override
  String get quickControlDoctorTitle => 'Network Doctor';

  @override
  String get modeExplainRule =>
      'Smart split: domestic & LAN direct, blocked sites via VPN';

  @override
  String get modeExplainGlobal =>
      'All traffic goes through the selected node (best for 0đ SIM)';

  @override
  String get modeExplainDirect =>
      'All traffic bypasses VPN and uses your raw ISP connection';

  @override
  String get onboardingTitle => 'Get started in 3 steps';

  @override
  String get onboardingStep1Title => '1. Add a profile, Portal or WARP Free';

  @override
  String get onboardingStep2Title => '2. Pick 4G 0đ or Standard mode';

  @override
  String get onboardingStep3Title => '3. Tap Connect above';

  @override
  String get trayAutoDecoySni => 'Auto Decoy SNI';

  @override
  String get trayAllowLan => 'Proxy LAN';

  @override
  String get profileSubDetails => 'Plan, countdown & daily budget';

  @override
  String get decoyMethodHex => 'hex (Custom raw hex payload)';

  @override
  String get dpiHexPayloadLabel => 'Hex decoy payload';

  @override
  String get dpiHexInvalidTip =>
      'Hex payload must be valid even-length hex (> 5 bytes).';

  @override
  String get dpiDropModeLabel => 'Decoy drop mode';

  @override
  String get dpiDropModeAuto => 'Auto (hop TTL / fallback)';

  @override
  String get dpiDropModeIpOpt => 'IP Options (IPv4 header)';

  @override
  String get dpiDropModeMd5 => 'TCP MD5 signature';

  @override
  String get dpiPresetRowLabel => 'Quick DPI fragment presets';

  @override
  String get dpiPresetFastMerge => 'Fast 0ms (Merge)';

  @override
  String get dpiPresetBalanced => 'Balanced (50-100B)';

  @override
  String get dpiPresetAggressive => 'Strict (10-20B + Raw TCP)';

  @override
  String get dpiRawTcpSplitTitle => 'Raw TCP split (Non-TLS HTTP/WS)';

  @override
  String get dpiRawTcpSplitDesc =>
      'Split first TCP write on plain port 80 HTTP/WS and Snell nodes';

  @override
  String get dpiFragmentLengthLabel => 'Fragment length (bytes)';

  @override
  String get dpiFragmentIntervalLabel => 'Fragment interval (ms)';

  @override
  String get smartGroupUpgradeTitle =>
      'Smart group auto-upgrade (Parallel race)';

  @override
  String get smartGroupUpgradeDesc =>
      'Upgrade url-test & fallback groups to Smart with diverse-IP staggered racing';

  @override
  String get smartGroupUpgradeLockedDesc =>
      'Disabled while Single-Device Guard is active to keep strict 1-node isolation';

  @override
  String get smartGroupUpgradeEnabledTip =>
      'Enabled Smart group upgrade with staggered parallel racing.';

  @override
  String get smartGroupUpgradeDisabledTip => 'Disabled Smart group upgrade.';

  @override
  String get warpModeSheetTitle => 'Choose Cloudflare WARP mode';

  @override
  String get warpModeSheetSubtitle => 'Protocol & anti-blocking mode';

  @override
  String get warpModeWireguardTitle => 'Standard WireGuard';

  @override
  String get warpModeWireguardDesc =>
      'Fastest and widely compatible UDP tunnel';

  @override
  String get warpModeAmneziaTitle => 'AmneziaWG (Anti-UDP DPI)';

  @override
  String get warpModeAmneziaDesc =>
      'Adds WireGuard handshake junk packets to bypass ISP UDP filtering';

  @override
  String get warpModeMasqueTitle => 'MASQUE (HTTP/3 + H2 443)';

  @override
  String get warpModeMasqueDesc =>
      'Disguised as HTTPS 443 with HTTP/2 TCP fallback for strict firewalls';

  @override
  String get ipHunterSectionTitle => 'Auto 4G/0d IP Hunter';

  @override
  String get ipHunterSectionFooter =>
      'Rotates cellular IP up to 10 rounds (3s-300s backoff) until it matches one of your target prefixes.';

  @override
  String get ipHunterCurrentIpLabel => 'Current 4G IP';

  @override
  String get ipHunterPrefixesLabel => 'Target IP prefixes';

  @override
  String get ipHunterRootRadioTitle =>
      'Root radio restart (Keep Hotspot/Wi-Fi)';

  @override
  String get ipHunterRootRadioDesc =>
      'Restarts com.android.phone (UID 1001) only without dropping Wi-Fi, Bluetooth, or Hotspot';

  @override
  String get ipHunterAirplaneModeTitle => 'Use Airplane Mode fallback';

  @override
  String get ipHunterAirplaneModeDesc =>
      'Off uses mobile data toggle; on cycles Airplane Mode via ADB/Shizuku';

  @override
  String get ipHunterStartButton => 'Start IP Hunt';

  @override
  String get ipHunterStopButton => 'Stop immediately';

  @override
  String get ipHunterIdleStatus => 'Idle';

  @override
  String ipHunterRunningStatus(int round, int maxRounds) {
    return 'Hunting round $round/$maxRounds...';
  }

  @override
  String ipHunterWaitingStatus(int round, int maxRounds, int seconds) {
    return 'Round $round/$maxRounds · next retry in ${seconds}s';
  }

  @override
  String ipHunterMatchedStatus(String prefix) {
    return 'Matched prefix $prefix';
  }

  @override
  String get ipHunterNeedPrivilegeShort => 'ADB / Shizuku / Root required';

  @override
  String get ipHunterEmptyPrefixesTip =>
      'Enter at least one IP prefix (e.g. 10.;100.64.;171.224.).';

  @override
  String ipHunterMatchedTip(String ip, String prefix) {
    return 'Found matching 4G IP $ip (prefix $prefix).';
  }

  @override
  String get ipHunterNeedPrivilegeTip =>
      'Enable Wireless ADB, Shizuku, or Root to let IP Hunter rotate 4G IP.';

  @override
  String ipHunterExhaustedTip(int maxRounds) {
    return 'Reached $maxRounds rounds without matching target prefix.';
  }

  @override
  String get oomGuardRootTitle => 'Root Anti-LMK Guard';

  @override
  String get oomGuardRootDesc =>
      'Keep oom_score_adj at -1000 while screen is on so Android LMK won\'t kill the VPN core (only writes when needed, no Magisk spam)';

  @override
  String get autoVpnStandbyOnWifi => 'Zero-route standby on Wi-Fi (Always-On)';

  @override
  String get autoVpnStandbyOnWifiDesc =>
      'Keep the VPN session parked with no default routes on trusted Wi-Fi instead of tearing down VpnService, then resume instantly on cellular';

  @override
  String get proxyGroupHighTimeoutTip =>
      'High timeout rate in this group — tap to re-test delay';

  @override
  String get certPinSha256 => 'TLS Certificate Pin (SHA-256)';

  @override
  String get certPinInvalidDesc =>
      'Enter a valid 64-character SHA-256 hex fingerprint (colons and sha256: prefix allowed).';

  @override
  String vpnAddressOverlapsFakeIp(String pool) {
    return 'Overlaps the fake-IP pool ($pool).';
  }

  @override
  String get tetherModeSelectorTitle => 'Choose sharing mode';

  @override
  String get tetherModeWifiTransparentTitle =>
      'Transparent Wi-Fi (ADB / Shizuku)';

  @override
  String get tetherModeWifiTransparentDesc =>
      'Connected devices use VPN directly, zero setup needed';

  @override
  String get tetherModeWifiRootTitle => 'Full-Privilege Wi-Fi (Root)';

  @override
  String get tetherModeWifiRootDesc =>
      'System-level Wi-Fi VPN sharing via Root (su)';

  @override
  String get tetherModeProxyTitle => 'LAN Proxy Share (No Root/ADB needed)';

  @override
  String get tetherModeProxyDesc =>
      'Share HTTP/SOCKS5 proxy over normal Wi-Fi or Hotspot';

  @override
  String get tetherBadgeReady => 'Ready';

  @override
  String get tetherBadgeAlwaysReady => 'Always ready';

  @override
  String get tetherBadgeActive => 'Active';

  @override
  String get tetherBadgeNeedAdb => 'Needs ADB / Shizuku';

  @override
  String get tetherBadgeNeedRoot => 'Needs Root (su)';

  @override
  String get tetherBadgeNeedAndroid11 => 'Needs Android 11+';

  @override
  String get tetherGuideAdbTitle => 'ADB / Shizuku Setup Guide';

  @override
  String get tetherGuideAdbLockedTitle => 'Wireless ADB or Shizuku not ready';

  @override
  String get tetherGuideAdbSteps =>
      '1. Enable Wireless Debugging in Developer Options.\n2. Tap Start 6-digit pairing notification and enter the pairing code (or enter manually below).\n3. Keep TCP 5555 enabled (with USB Debugging on) to share 4G even when Wi-Fi is off.';

  @override
  String tetherGuideAdbReadyBadge(String backend) {
    return 'Connected ($backend)';
  }

  @override
  String get tetherGuideAdbManage => 'Open full permissions & diagnostics';

  @override
  String get tetherGuideLegacyTitle => 'Requires Android 11 or newer';

  @override
  String get tetherGuideLegacyDesc =>
      'Android 10 and older do not support native Wireless ADB. Switch to Root Wi-Fi or LAN Proxy below.';

  @override
  String get tetherGuideSwitchToRoot => 'Switch to Root Wi-Fi';

  @override
  String get tetherGuideSwitchToProxy => 'Switch to LAN Proxy';

  @override
  String get tetherGuideRootTitle => 'Root Access (su) & Routing Engine';

  @override
  String get tetherGuideRootLockedTitle => 'Root (su) not granted to FlClash';

  @override
  String get tetherGuideRootSteps =>
      '1. Ensure Magisk, KernelSU, or APatch is installed.\n2. Tap Request Root Access below and choose Grant.\n3. On KernelSU / APatch: open your Root manager, find FlClash, enable Superuser, then re-check here.';

  @override
  String get tetherGuideRootRequestBtn => 'Check & Request Root Now';

  @override
  String get tetherGuideRootReadyTitle => 'Root (su) granted';

  @override
  String get tetherGuideRootEngineTitle => 'Root routing engine';

  @override
  String get tetherGuideRootEngineAuto =>
      'Transparent (TestTun · Client stats & block)';

  @override
  String get tetherGuideRootEngineIptables =>
      'Direct iptables NAT (Deep ROM compat)';

  @override
  String get tetherProxyGuideTitle => 'Client Setup Guide';

  @override
  String get tetherProxyGuideShow =>
      'View step-by-step setup for iPhone, Android & PC';

  @override
  String get tetherProxyGuidePrepSteps =>
      'Step 1: Turn on this device\'s Wi-Fi Hotspot (or join the same Wi-Fi).\nStep 2: Turn on LAN Proxy Share below to get the IP & Port.\nStep 3: Pick the client platform below:';

  @override
  String get tetherProxyPlatformIos => 'iPhone / iPad';

  @override
  String get tetherProxyPlatformAndroid => 'Android';

  @override
  String get tetherProxyPlatformDesktop => 'Windows / macOS';

  @override
  String get tetherProxyPlatformApps => 'Apps / HTTP & SOCKS5';

  @override
  String tetherProxyStepsIos(String host, int port) {
    return 'Settings → Wi-Fi → tap (i) next to the Wi-Fi network → Configure Proxy → Manual → Server: $host, Port: $port → Save.';
  }

  @override
  String tetherProxyStepsAndroid(String host, int port) {
    return 'Settings → Wi-Fi → long-press Wi-Fi network → Modify network → Advanced options → Proxy: Manual → Host: $host, Port: $port → Save.';
  }

  @override
  String tetherProxyStepsDesktop(String host, int port, String httpUrl) {
    return 'Open system Proxy settings on Windows / macOS → enable manual proxy → Host: $host, Port: $port (or URL $httpUrl).';
  }

  @override
  String tetherProxyStepsApps(int port, String httpUrl, String socksUrl) {
    return 'Supports both HTTP and SOCKS5 on port $port:\n• HTTP: $httpUrl\n• SOCKS5: $socksUrl';
  }

  @override
  String get tetherProxyConfigTitle => 'LAN Proxy Configuration';

  @override
  String get tetherProxyHttpUrl => 'HTTP Proxy URL';

  @override
  String get tetherProxySocksUrl => 'SOCKS5 Proxy URL';

  @override
  String get tetherProxyAuthHint =>
      'Enable authentication so strangers on shared Wi-Fi cannot use your VPN';

  @override
  String get tetherConfigSectionTitle => 'Sharing Configuration';

  @override
  String get tetherSoftApConfigTitle => 'Wi-Fi Name, Password, 2.4/5GHz & QR';

  @override
  String get tetherSoftApConfigDesc =>
      'Edit SSID, password, 2.4GHz / 5GHz / Wi-Fi 6 band and share QR code';

  @override
  String get tetherLockedToggleAdb =>
      'Needs Wireless ADB or Shizuku to turn on — tap for setup guide';

  @override
  String get tetherLockedToggleRoot =>
      'Needs Root (su) permission to turn on — tap to request access';

  @override
  String get tetherLockedToggleLegacy =>
      'Requires Android 11+ — tap to switch to Root or LAN Proxy';

  @override
  String get tetherLockedFeatureNeedPriv =>
      'Requires ADB/Shizuku or Root — tap to grant permission';

  @override
  String get tetherLockedFeatureNeedAndroid11 =>
      'Requires Android 11+ with ADB/Shizuku or Root';

  @override
  String get tetherRootToggleTitle => 'Enable Root Wi-Fi Hotspot';

  @override
  String get tetherProxyToggleTitle => 'Enable LAN Proxy Share';

  @override
  String tetherToolsSubtitleProxyOn(int port) {
    return 'LAN Proxy active · port $port';
  }

  @override
  String get tetherToolsSubtitleRootOn =>
      'Root Wi-Fi sharing active · tap to manage';

  @override
  String get tetherToolsSubtitleOverview =>
      'Wi-Fi ADB/Shizuku · Root · LAN Proxy';

  @override
  String get tetherToolsSubtitleWifiOn =>
      'Wi-Fi Hotspot active · tap to manage';

  @override
  String get tetherProxyNeedsVpnBadge => 'Paused · VPN off';

  @override
  String tetherProxyVpnOffSubtitle(int port) {
    return 'VPN is off — start VPN to open port :$port';
  }

  @override
  String get tetherProxyStartVpnNow => 'Start VPN to activate LAN Proxy';

  @override
  String get carrierDoctorPortsGeneralData =>
      'General 4G/5G internet active (TLS 443 & HTTP 80 open — no zero-rated host needed)';

  @override
  String get configApplyFailedTip => 'Failed to apply configuration changes';

  @override
  String get tetherProxyHeroSection => 'LAN Proxy Share (HTTP / SOCKS5)';

  @override
  String get tetherGuideReadyTitle => 'Privilege & Connection Status';

  @override
  String get tetherGuideRootEngineAutoShort => 'TestTun';

  @override
  String get tetherGuideRootEngineIptablesShort => 'iptables NAT';

  @override
  String get tetherWaitHotspotArmedTip =>
      'Hotspot wait mode enabled — turn on Android Wi-Fi Hotspot from Quick Settings to share VPN';

  @override
  String get tetherWaitHotspotSharingTip =>
      'Attached VPN tunnel to active Wi-Fi Hotspot';

  @override
  String get tetherWaitHotspotDisabledTip => 'Hotspot wait mode disabled';

  @override
  String get tetherWaitHotspotIdleDesc =>
      'Arm VPN sharing without turning on Wi-Fi Hotspot — auto-attaches when you enable Android Hotspot';

  @override
  String get tetherWaitHotspotWaitingDesc =>
      'Ready · Pull down Quick Settings and turn on Android Hotspot to share VPN';

  @override
  String get tetherWaitHotspotWaitingVpnDesc =>
      'Armed · Start VPN and turn on Android Hotspot to share';

  @override
  String get tetherWaitHotspotNeedPermDesc =>
      'Waiting for privilege — open System Privileges to restore';

  @override
  String get tetherWaitHotspotPausedBankDesc =>
      'Paused during Bank Privacy · Auto-resumes wait mode when debugging is restored (without starting Wi-Fi)';

  @override
  String get tetherStartSystemHotspotNowTitle => 'Turn on Wi-Fi Hotspot now';

  @override
  String get tetherStartSystemHotspotNowDesc =>
      'Start the system Wi-Fi Hotspot directly and attach VPN';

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
  String get tetherReqLanUnmet =>
      'Turn on standard Android Hotspot (no Root/ADB needed) or join the same Wi-Fi';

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
  String get tetherStatusWaitingLanIp => 'Waiting for LAN address';

  @override
  String get tetherBadgeNeedLocalNet => 'Needs Local Network permission';

  @override
  String get tetherReqLocalNetTitle => 'Local Network permission';

  @override
  String get tetherReqLocalNetMet =>
      'Allowed to reach devices on your LAN / Hotspot';

  @override
  String get tetherReqLocalNetUnmet =>
      'Android 17 blocks LAN proxy traffic until this permission is granted';

  @override
  String get tetherLocalNetOpenSettingsTip =>
      'Local Network permission is blocked. Enable it in App Info -> Permissions -> Local Network.';

  @override
  String get tetherProxyWaitIpGuideHint => '<hotspot/Wi-Fi IP>';

  @override
  String get tetherWaitHotspotArmFailedTip =>
      'Could not enable hotspot waiting mode. Check privileges and try again.';

  @override
  String get tetherVpnNotReadyTip =>
      'VPN is still starting or in Standby. Please finish connecting VPN before enabling Proxy LAN.';

  @override
  String get adbPairedReconnectStatus => 'Paired · Ready to reconnect';

  @override
  String get tetherGuideAdbPairedDesc =>
      'ADB is paired and will reconnect automatically when you turn on hotspot sharing or tap to manage.';

  @override
  String get aboutForkEdition => 'Vietnamese Fork';

  @override
  String get aboutPortalTitle => 'Download portal';

  @override
  String get aboutReleasesTitle => 'Releases & changelog';

  @override
  String get aboutReportIssueTitle => 'Report an issue';

  @override
  String get aboutCopyDiagnostics => 'Copy diagnostics';

  @override
  String get aboutSystemSection => 'Build & environment';

  @override
  String get aboutVersionBuild => 'Version & build';

  @override
  String get aboutPlatformArch => 'Platform & architecture';

  @override
  String get aboutCoreEngine => 'Core engine';

  @override
  String get aboutReleaseVerify => 'Release verification';

  @override
  String get aboutOtaIntegrity => 'SHA-256 & TLS verified';

  @override
  String get aboutCoreConnected => 'Running';

  @override
  String get aboutCoreConnecting => 'Starting';

  @override
  String get aboutCoreIdle => 'Idle';

  @override
  String get aboutCoreSeparate => 'Separate process';

  @override
  String get aboutCoreEmbedded => 'Embedded JNI';

  @override
  String get aboutInstallSetup => 'Installer';

  @override
  String get aboutInstallPortable => 'Portable';

  @override
  String get aboutInstallApk => 'Android APK';

  @override
  String get aboutInstallBundle => 'App bundle';

  @override
  String get aboutMaintainerRole =>
      'Fork maintainer, Smart Hub & multi-platform releases';

  @override
  String get aboutUpstreamRole =>
      'Original FlClash project, Concord core & Prism UI';

  @override
  String get aboutTapToCopyHint => 'Tap to copy';

  @override
  String get aboutOpenDeveloperMode => 'Open Developer mode';

  @override
  String get aboutFooterNote =>
      'Open-source under GNU GPL-3.0 · Free & ad-free';

  @override
  String get aboutQuickPortal => 'Portal';

  @override
  String get aboutQuickChangelog => 'Changelog';

  @override
  String get aboutQuickCopy => 'Copy info';

  @override
  String get subQrTitle => 'Subscription QR card';

  @override
  String get subQrSubtitle => 'Save a styled QR card with subscription name';

  @override
  String get subQrBadge => 'SUBSCRIPTION';

  @override
  String get subQrThemeLight => 'Light';

  @override
  String get subQrThemeDark => 'Dark';

  @override
  String get subQrThemeAccent => 'Accent';

  @override
  String get subQrShowHost => 'Show host';

  @override
  String get subQrShowPlan => 'Show plan & expiry';

  @override
  String get subQrEmbedName => 'Embed name in QR';

  @override
  String get subQrEditName => 'Edit card name';

  @override
  String get subQrSaveImage => 'Save QR image';

  @override
  String get subQrSaveFile => 'Save as file';

  @override
  String subQrSavedGallery(String location) {
    return 'Saved QR card to Gallery ($location)';
  }

  @override
  String get subQrSavedFile => 'Saved QR card image';

  @override
  String get subQrSaveFailed => 'Could not save QR image';

  @override
  String get subQrScanHint => 'Scan with FlClash or any Clash app to import';

  @override
  String get subQrScanHintNamed => 'Clash URI · Includes subscription name';

  @override
  String get subQrTrafficLabel => 'Data';

  @override
  String get subQrExpireLabel => 'Expires';

  @override
  String get subQrUnlimited => 'Unlimited';

  @override
  String get subQrNameHint => 'Subscription name on card';
}
