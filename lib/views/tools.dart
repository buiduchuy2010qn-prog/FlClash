import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/adb_setup_sheet.dart';
import 'package:fl_clash/features/smart_hub/bank_privacy_sheet.dart';
import 'package:fl_clash/features/smart_hub/network_doctor_sheet.dart';
import 'package:fl_clash/features/smart_hub/network_optimize_sheet.dart';
import 'package:fl_clash/features/smart_hub/privacy_safety_sheet.dart';
import 'package:fl_clash/features/smart_hub/tether_hub_sheet.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/about.dart';
import 'package:fl_clash/views/access.dart';
import 'package:fl_clash/views/backup_and_restore.dart';
import 'package:fl_clash/views/config/general.dart';
import 'package:fl_clash/views/config/network.dart';
import 'package:fl_clash/views/config/on_demand.dart';
import 'package:fl_clash/views/hotkey.dart';
import 'package:fl_clash/views/usage/usage.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/advanced.dart';
import 'developer.dart';
import 'disclaimer.dart';
import 'theme.dart';

typedef _HubEntry = ({
  String title,
  String subtitle,
  String keywords,
  bool expert,
  Widget item,
});

class ToolsView extends ConsumerStatefulWidget {
  const ToolsView({super.key});

  @override
  ConsumerState<ToolsView> createState() => _ToolViewState();
}

class _ToolViewState extends ConsumerState<ToolsView>
    with WidgetsBindingObserver {
  late final ScrollController _controller;
  String _query = '';
  var _refreshingTether = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = sheetScrollController(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_refreshTetherLiveState());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshTetherLiveState());
    }
  }

  Future<void> _refreshTetherLiveState() async {
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null || _refreshingTether) return;
    _refreshingTether = true;
    try {
      final actions = ref.read(systemActionProvider.notifier);
      final (tether, rootActive) = await (
        plugin.getShizukuTetherStatus(),
        actions.isRootHotspotActive(),
      ).wait;
      if (!mounted) return;
      ref
          .read(tetherHotspotLiveStateProvider.notifier)
          .update(testtunActive: tether.active, rootActive: rootActive);
    } catch (_) {
    } finally {
      _refreshingTether = false;
    }
  }

  List<_HubEntry> _buildNetworkEntries(AppLocalizations l) {
    return [
      (
        title: l.networkOptimizeTitle,
        subtitle: l.networkMode4gTitle,
        keywords:
            '4g 0d viettel vina speed boost dpi decoy sni fragment adblock',
        expert: false,
        item: const _NetworkOptimizeItem(),
      ),
      (
        title: l.networkDoctorTitle,
        subtitle: l.networkDoctorDesc,
        keywords: 'doctor heal speedtest leak dns ip security sim 4g',
        expert: false,
        item: ListItem.open(
          leading: const GlyphIcon(AppGlyphs.radar),
          title: Text(l.networkDoctorTitle),
          subtitle: Text(l.networkDoctorDesc),
          widget: const NetworkDoctorSheet(),
        ),
      ),
      (
        title: l.trafficUsage,
        subtitle: l.trafficSourceHistoryHint,
        keywords: 'traffic data usage daily live app sqlite quota',
        expert: false,
        item: ListItem.open(
          leading: const GlyphIcon(AppGlyphs.dataUsage),
          title: Text(l.trafficUsage),
          subtitle: Text(l.trafficSourceHistoryHint),
          widget: const UsageView(),
        ),
      ),
    ];
  }

  List<_HubEntry> _buildShareAndPrivilegeEntries(AppLocalizations l) {
    final isStart = ref.watch(isStartProvider);
    final allowLan = ref.watch(
      patchClashConfigProvider.select((state) => state.allowLan),
    );
    final mixedPort = ref.watch(
      patchClashConfigProvider.select((state) => state.mixedPort),
    );
    final liveTether = ref.watch(tetherHotspotLiveStateProvider);
    final adbActive = isStart && liveTether.testtunActive;
    final rootActive = isStart && liveTether.rootActive == true;
    final proxyActive = isStart && allowLan;
    final anyActive = adbActive || rootActive || proxyActive;
    final android =
        system.isAndroid || ref.watch(mobileAppPluginProvider) != null;
    final shareSubtitle = adbActive
        ? l.tetherToolsSubtitleWifiOn
        : rootActive
        ? l.tetherToolsSubtitleRootOn
        : proxyActive
        ? l.tetherToolsSubtitleProxyOn(mixedPort)
        : (allowLan && !isStart)
        ? l.tetherProxyVpnOffSubtitle(mixedPort)
        : (android ? l.tetherToolsSubtitleOverview : l.tetherHubSubtitle);
    return [
      (
        title: l.tetherHubTitle,
        subtitle: shareSubtitle,
        keywords: 'wifi hotspot tether lan proxy qr usb adb shizuku root',
        expert: false,
        item: ListItem(
          leading: GlyphIcon(
            AppGlyphs.wifi,
            color: anyActive ? context.colorScheme.success : null,
          ),
          title: Text(l.tetherHubTitle),
          subtitle: Text(shareSubtitle),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () => unawaited(() async {
            await showTetherHubSheet(context);
            if (mounted) unawaited(_refreshTetherLiveState());
          }()),
        ),
      ),
      if (system.isAndroid)
        (
          title: l.bankPrivacyTitle,
          subtitle: l.bankPrivacySubtitle,
          keywords: 'bank debug adb hide developer banking stealth',
          expert: false,
          item: ListItem.open(
            leading: const GlyphIcon(AppGlyphs.lock),
            title: Text(l.bankPrivacyTitle),
            subtitle: Text(l.bankPrivacySubtitle),
            widget: const BankPrivacySheet(),
          ),
        ),
      if (system.isAndroid)
        (
          title: l.adbSetupTitle,
          subtitle: l.adbSetupDesc,
          keywords: 'root su adb shizuku wireless debug pairing tcp 5555',
          expert: false,
          item: ListItem.open(
            leading: const GlyphIcon(AppGlyphs.key),
            title: Text(l.adbSetupTitle),
            subtitle: Text(l.adbSetupDesc),
            widget: const AdbSetupSheet(),
          ),
        ),
    ];
  }

  List<_HubEntry> _buildEssentialEntries(AppLocalizations l, bool expertMode) {
    return [
      if (system.isAndroid)
        (
          title: l.accessControl,
          subtitle: l.accessQuickExcludeBanks,
          keywords: 'access apps split tunnel bank exclude whitelist blacklist',
          expert: false,
          item: ListItem.open(
            leading: const GlyphIcon(AppGlyphs.appsList),
            title: Text(l.accessControl),
            subtitle: Text(l.accessQuickExcludeBanks),
            widget: const AccessView(),
          ),
        ),
      (
        title: l.onDemand,
        subtitle: l.automationSectionTitle,
        keywords: 'auto vpn wifi ssid boot battery background widget',
        expert: false,
        item: ListItem.open(
          leading: const GlyphIcon(AppGlyphs.refresh),
          title: Text(l.onDemand),
          subtitle: Text(l.automationSectionTitle),
          widget: const OnDemandView(),
        ),
      ),
      (
        title: l.privacySafetyTitle,
        subtitle: l.privacySafetyDesc,
        keywords: 'privacy hide ip screenshot single device kill switch',
        expert: false,
        item: ListItem.open(
          leading: const GlyphIcon(AppGlyphs.verified),
          title: Text(l.privacySafetyTitle),
          subtitle: Text(l.privacySafetyDesc),
          widget: const PrivacySafetySheet(),
        ),
      ),
      (
        title: l.language,
        subtitle: '',
        keywords: 'language locale vietnamese english',
        expert: false,
        item: const _LocaleItem(),
      ),
      (
        title: l.theme,
        subtitle: '',
        keywords: 'theme wallpaper color font dark light',
        expert: false,
        item: ListItem.open(
          leading: const GlyphIcon(AppGlyphs.paintbrush),
          title: Text(l.theme),
          widget: const ThemeView(),
        ),
      ),
      if (system.isDesktop)
        (
          title: l.hotkeyManagement,
          subtitle: '',
          keywords: 'hotkey shortcut keyboard',
          expert: false,
          item: ListItem.open(
            leading: const GlyphIcon(AppGlyphs.keyboard),
            title: Text(l.hotkeyManagement),
            widget: const HotKeyView(),
          ),
        ),
      ..._buildSecondaryEssentialEntries(l, expertMode),
    ];
  }

  List<_HubEntry> _buildSecondaryEssentialEntries(
    AppLocalizations l,
    bool expertMode,
  ) {
    return [
      (
        title: l.backupAndRestore,
        subtitle: '',
        keywords: 'backup restore export import',
        expert: false,
        item: ListItem.open(
          leading: const GlyphIcon(AppGlyphs.cloudSync),
          title: Text(l.backupAndRestore),
          widget: const BackupAndRestore(),
        ),
      ),
      (
        title: l.disclaimer,
        subtitle: '',
        keywords: 'disclaimer terms license',
        expert: false,
        item: ListItem.open(
          leading: const GlyphIcon(AppGlyphs.gavel),
          title: Text(l.disclaimer),
          widget: const DisclaimerView(),
        ),
      ),
      (
        title: l.about,
        subtitle: '',
        keywords: 'about version update ota',
        expert: false,
        item: ListItem.open(
          leading: const GlyphIcon(AppGlyphs.info),
          title: Text(l.about),
          widget: const AboutView(),
        ),
      ),
      (
        title: l.expertModeTitle,
        subtitle: l.expertModeDesc,
        keywords: 'expert advanced tun dns mitm rules scripts logs',
        expert: false,
        item: ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.sliders),
          title: Text(l.expertModeTitle),
          subtitle: Text(l.expertModeDesc),
          value: expertMode,
          onChanged: (value) =>
              ref.read(expertModeProvider.notifier).value = value,
        ),
      ),
    ];
  }

  List<_HubEntry> _buildAdvancedEntries(
    AppLocalizations l,
    bool developerMode,
  ) {
    final moreState = ref.watch(moreToolsSelectorStateProvider);
    final navItems = moreState.navigationItems
        .where((item) => item.label != PageLabel.usage)
        .toList();
    return [
      (
        title: l.network,
        subtitle: 'VPN · TUN · IPv6 · DNS',
        keywords: 'network vpn tun mtu ipv6 bypass pac',
        expert: true,
        item: ListItem.open(
          leading: const GlyphIcon(AppGlyphs.proxies),
          title: Text(l.network),
          subtitle: const Text('VPN · TUN · IPv6 · DNS'),
          widget: BaseScaffold(title: l.network, body: const NetworkListView()),
        ),
      ),
      (
        title: l.general,
        subtitle: l.inbound,
        keywords: 'general port controller hosts auth logcat ua',
        expert: true,
        item: ListItem.open(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.general),
          subtitle: Text(l.inbound),
          widget: const GeneralView(),
        ),
      ),
      (
        title: l.advancedConfig,
        subtitle: 'DNS · MITM · Tailscale · Rules · Scripts',
        keywords: 'advanced dns mitm tailscale rules scripts sniffer ntp',
        expert: true,
        item: ListItem.open(
          leading: const GlyphIcon(AppGlyphs.wrench),
          title: Text(l.advancedConfig),
          subtitle: const Text('DNS · MITM · Tailscale · Rules · Scripts'),
          widget: const AdvancedConfigView(),
        ),
      ),
      for (final nav in navItems)
        (
          title: nav.label.label,
          subtitle: '',
          keywords: nav.label.name,
          expert: true,
          item: ListItem.open(
            leading: GlyphIcon(nav.glyph),
            title: Text(nav.label.label),
            builder: nav.builder,
            forceFull: nav.modes.contains(NavigationItemMode.moreFull),
          ),
        ),
      if (developerMode)
        (
          title: l.developerMode,
          subtitle: '',
          keywords: 'developer debug',
          expert: true,
          item: ListItem.open(
            leading: const GlyphIcon(AppGlyphs.code),
            title: Text(l.developerMode),
            widget: const DeveloperView(),
          ),
        ),
    ];
  }

  List<Widget> _buildSearchSections(
    AppLocalizations l,
    String q,
    List<_HubEntry> all,
  ) {
    final hits = all.where((entry) {
      final hay = '${entry.title} ${entry.subtitle} ${entry.keywords}'
          .toLowerCase();
      return hay.contains(q);
    }).toList();
    if (hits.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Center(
            child: Text(
              l.nullTip(l.hubTitle),
              style: AppTextStyle.body
                  .of(context)
                  .copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          ),
        ),
      ];
    }
    final standardHits = [
      for (final hit in hits)
        if (!hit.expert) hit.item,
    ];
    final expertHits = [
      for (final hit in hits)
        if (hit.expert) hit.item,
    ];
    return [
      if (standardHits.isNotEmpty)
        generateSection(
          title: l.hubTitle,
          last: expertHits.isEmpty,
          items: standardHits,
        ),
      if (expertHits.isNotEmpty)
        generateSection(
          title: l.hubAdvancedSection,
          last: true,
          items: expertHits,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final developerMode = ref.watch(
      appSettingProvider.select((state) => state.developerMode),
    );
    final expertMode = ref.watch(expertModeProvider);
    final networkEntries = _buildNetworkEntries(l);
    final shareEntries = _buildShareAndPrivilegeEntries(l);
    final essentials = _buildEssentialEntries(l, expertMode);
    final advanced = _buildAdvancedEntries(l, developerMode);
    final normalized = _query.trim().toLowerCase();
    final sections = normalized.isNotEmpty
        ? _buildSearchSections(l, normalized, [
            ...networkEntries,
            ...shareEntries,
            ...essentials,
            ...advanced,
          ])
        : [
            generateSection(
              title: l.hubUtilitiesSection,
              items: [for (final e in networkEntries) e.item],
            ),
            generateSection(
              title: l.hubShareAndPrivilegesSection,
              items: [for (final e in shareEntries) e.item],
            ),
            generateSection(
              title: l.hubEssentialsSection,
              last: !expertMode,
              items: [for (final e in essentials) e.item],
            ),
            if (expertMode)
              generateSection(
                title: l.hubAdvancedSection,
                last: true,
                items: [for (final e in advanced) e.item],
              ),
          ];

    return Scaffold(
      title: l.hubTitle,
      searchState: AppBarSearchState(
        onSearch: (query) => setState(() => _query = query),
      ),
      body: Builder(
        builder: (context) => PrismListView(
          key: toolsStoreKey,
          controller: _controller,
          itemCount: sections.length,
          itemBuilder: (_, index) => sections[index],
          padding: context.listInsets.page(
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
        ),
      ),
    );
  }
}

class _NetworkOptimizeItem extends ConsumerWidget {
  const _NetworkOptimizeItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final mode = ref.watch(currentNetworkModeProvider);
    final autoDecoy = ref.watch(autoDecoySniProvider);
    final customDecoy = ref.watch(customDecoySniProvider);
    final tlsFragment = ref.watch(tlsFragmentProvider);
    final modeText = switch (mode) {
      NetworkModeChoice.optimize4g => l.networkMode4gTitle,
      NetworkModeChoice.speedBoost => l.networkModeSpeedTitle,
      NetworkModeChoice.standard => l.networkModeStandardTitle,
    };
    final dpiLabel = (autoDecoy || customDecoy.trim().isNotEmpty)
        ? 'Decoy ON'
        : (tlsFragment ? 'Fragment ON' : null);
    final subtitle = dpiLabel != null ? '$modeText · $dpiLabel' : modeText;
    return ListItem.open(
      leading: const GlyphIcon(AppGlyphs.bolt),
      title: Text(l.networkOptimizeTitle),
      subtitle: Text(subtitle),
      widget: const NetworkOptimizeSheet(),
    );
  }
}

class _LocaleItem extends ConsumerWidget {
  const _LocaleItem();

  String _getLocaleString(BuildContext context, Locale? locale) {
    if (locale == null) return context.appLocalizations.defaultText;
    return locale.label;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(
      appSettingProvider.select((state) => state.locale),
    );
    final currentLocale = getLocaleForString(locale);
    return ListItem<Locale?>.options(
      leading: const GlyphIcon(AppGlyphs.language),
      title: Text(context.appLocalizations.language),
      options: [null, ...AppLocalizations.supportedLocales],
      onChanged: (Locale? locale) {
        ref
            .read(appSettingProvider.notifier)
            .update((state) => state.copyWith(locale: locale?.toString()));
      },
      textBuilder: (locale) => _getLocaleString(context, locale),
      value: currentLocale == null
          ? null
          : basicLocaleListResolution([
              currentLocale,
            ], AppLocalizations.supportedLocales),
    );
  }
}
