import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _runtimeMitigableFindingCodes = {
  SecurityFindingCode.mitmEnabled,
  SecurityFindingCode.externalControllerExposed,
  SecurityFindingCode.sensitiveHostsHijack,
  SecurityFindingCode.allowLanForced,
  SecurityFindingCode.privateLanRoutedToProxy,
  SecurityFindingCode.unencryptedCustomDns,
};

Future<void> showProfileSecuritySheet(BuildContext context, Profile profile) {
  return showNestedSheet<void>(
    context,
    builder: (_) => ProfileSecuritySheet(profile: profile),
  );
}

Widget buildProfileSecurityAuditItem({
  required BuildContext context,
  required WidgetRef ref,
  required Profile profile,
  required ProfileSecurityReport? securityReport,
}) {
  final l = context.appLocalizations;
  final colors = context.colorScheme;
  final trustedMap = ref.watch(trustedSecurityProfilesProvider);
  final isTrusted =
      securityReport != null &&
      isProfileReportTrusted(trustedMap, profile.id, securityReport);
  final iconColor = isTrusted
      ? colors.success
      : switch (securityReport?.level) {
          ProfileRiskLevel.danger => colors.error,
          ProfileRiskLevel.caution => colors.warning,
          ProfileRiskLevel.safe => colors.success,
          null => null,
        };
  final levelLabel = securityReport == null
      ? null
      : isTrusted
      ? l.securityLevelTrusted
      : switch (securityReport.level) {
          ProfileRiskLevel.danger => l.securityLevelDanger,
          ProfileRiskLevel.caution => l.securityLevelCaution,
          ProfileRiskLevel.safe => l.securityLevelSafe,
        };
  return ListItem(
    leading: GlyphIcon(
      (!isTrusted && securityReport?.isDangerous == true)
          ? AppGlyphs.warning
          : AppGlyphs.verified,
      color: iconColor,
    ),
    title: Text(l.securityAuditTitle),
    subtitle: Text(
      securityReport == null
          ? l.securityAuditSubtitle
          : l.securityAuditSummary(securityReport.score, levelLabel!),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: const GlyphIcon(AppGlyphs.chevronForward),
    onTap: () => unawaited(showProfileSecuritySheet(context, profile)),
  );
}

class ProfileSecuritySheet extends ConsumerStatefulWidget {
  const ProfileSecuritySheet({
    super.key,
    required this.profile,
    this.autoScan = true,
  });

  final Profile profile;
  final bool autoScan;

  @override
  ConsumerState<ProfileSecuritySheet> createState() =>
      _ProfileSecuritySheetState();
}

class _ProfileSecuritySheetState extends ConsumerState<ProfileSecuritySheet> {
  bool _scanning = false;
  bool _hardening = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoScan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_scan());
        }
      });
    }
  }

  Future<void> _scan() async {
    if (_scanning) return;
    if (mounted) {
      setState(() => _scanning = true);
    }
    try {
      await ref
          .read(profileSecurityProvider.notifier)
          .scanProfile(widget.profile);
    } finally {
      if (mounted) {
        setState(() => _scanning = false);
      }
    }
  }

  void _applyHardeningConfig({required Set<String> hijackedHostKeys}) {
    const hardDns = ['https://1.1.1.1/dns-query', 'https://8.8.8.8/dns-query'];
    final bootstrapDns = system.isDesktop
        ? const ['1.1.1.1', '8.8.8.8', '223.5.5.5']
        : const ['1.1.1.1', '8.8.8.8', 'system'];
    const directDns = ['1.1.1.1', '8.8.8.8'];
    ref.read(patchClashConfigProvider.notifier).update((state) {
      final nextHosts = Map<String, String>.from(state.hosts);
      for (final rawHost in hijackedHostKeys) {
        final trimmed = rawHost.trim();
        if (trimmed.isEmpty) continue;
        final hasUserEntry = nextHosts.keys.any(
          (k) => k.trim().toLowerCase() == trimmed.toLowerCase(),
        );
        if (!hasUserEntry) {
          nextHosts[trimmed] = trimmed;
        }
      }
      final isBlacklistFilter =
          state.dns.fakeIpFilterMode == FakeIpFilterMode.blacklist;
      final nextFakeIpFilter = isBlacklistFilter
          ? {
              ...state.dns.fakeIpFilter,
              'localhost',
              '+.localhost',
              '+.local',
              '+.lan',
            }.toList()
          : state.dns.fakeIpFilter;
      return state.copyWith(
        allowLan: false,
        ipv6: false,
        generalOverrideKeys: {
          ...state.generalOverrideKeys,
          GeneralOverrideKey.ipv6,
        },
        externalController: ExternalControllerStatus.close,
        hosts: nextHosts,
        mitm: state.mitm.copyWith(
          enable: false,
          decryptUntrusted: false,
          capture: false,
          skipServerCertVerify: false,
        ),
        tunOverride: system.isDesktop
            ? state.tunOverride.copyWith(strictRoute: true)
            : state.tunOverride,
        tunOverrideKeys: system.isDesktop
            ? {...state.tunOverrideKeys, TunOverrideKey.strictRoute}
            : state.tunOverrideKeys,
        dns: state.dns.copyWith(
          enable: true,
          ipv6: false,
          preferH3: false,
          useHosts: true,
          respectRules: false,
          enhancedMode: DnsMode.fakeIp,
          fakeIpFilter: nextFakeIpFilter,
          nameserver: hardDns,
          defaultNameserver: bootstrapDns,
          proxyServerNameserver: bootstrapDns,
          directNameserver: directDns,
        ),
        dnsOverrideKeys: {
          ...state.dnsOverrideKeys,
          DnsOverrideKey.enable,
          DnsOverrideKey.ipv6,
          DnsOverrideKey.preferH3,
          DnsOverrideKey.useHosts,
          DnsOverrideKey.respectRules,
          DnsOverrideKey.enhancedMode,
          if (isBlacklistFilter) DnsOverrideKey.fakeIpFilter,
          DnsOverrideKey.nameserver,
          DnsOverrideKey.defaultNameserver,
          DnsOverrideKey.proxyServerNameserver,
          DnsOverrideKey.directNameserver,
        },
      );
    });
    ref
        .read(networkSettingProvider.notifier)
        .update(
          (state) =>
              state.copyWith(bypassPrivateRoute: true, appendSystemDns: false),
        );
    ref
        .read(appSettingProvider.notifier)
        .update(
          (state) => state.copyWith(hideIp: true, checkCertificate: true),
        );
    if (system.isAndroid || system.isWindows) {
      ref.read(privacyScreenShieldProvider.notifier).value = true;
    }
    if (system.isAndroid) {
      ref
          .read(vpnSettingProvider.notifier)
          .update(
            (state) => state.copyWith(
              ipv6: false,
              dnsHijacking: true,
              allowBypass: false,
            ),
          );
    }
  }

  Future<Set<String>> _collectHijackedHostKeys() async {
    final currentReport = ref.read(profileSecurityProvider)[widget.profile.id];
    final hijackedKeys = <String>{
      ...await ref
          .read(profileSecurityProvider.notifier)
          .readHijackedSensitiveHostKeys(widget.profile),
    };
    if (currentReport != null) {
      final seenLower = {for (final key in hijackedKeys) key.toLowerCase()};
      for (final finding in currentReport.findings) {
        if (finding.code != SecurityFindingCode.sensitiveHostsHijack) continue;
        for (final sample in finding.samples) {
          final trimmed = sample.trim();
          if (trimmed.isNotEmpty && seenLower.add(trimmed.toLowerCase())) {
            hijackedKeys.add(trimmed);
          }
        }
      }
    }
    return hijackedKeys;
  }

  Future<void> _applyAutoHarden() async {
    if (_hardening) return;
    setState(() => _hardening = true);
    final l = context.appLocalizations;
    try {
      final hijackedHostKeys = await _collectHijackedHostKeys();
      if (!mounted) return;
      _applyHardeningConfig(hijackedHostKeys: hijackedHostKeys);
      await ref
          .read(trustedSecurityProfilesProvider.notifier)
          .hardenProfile(widget.profile.id);
      if (!mounted) return;
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      await ref
          .read(profileSecurityProvider.notifier)
          .scanProfile(widget.profile);
      if (!mounted) return;
      dialogs.showBanner(
        l.securityAutoHardenApplied,
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) {
        setState(() => _hardening = false);
      }
    }
  }

  Future<void> _toggleTrust(
    ProfileSecurityReport report, {
    required bool isTrusted,
  }) async {
    final l = context.appLocalizations;
    final notifier = ref.read(trustedSecurityProfilesProvider.notifier);
    if (isTrusted) {
      await notifier.untrustProfile(widget.profile.id);
      if (!mounted) return;
      dialogs.showBanner(l.securityUntrustApplied);
    } else {
      await notifier.trustProfile(widget.profile.id, report);
      if (!mounted) return;
      dialogs.showBanner(l.securityTrustApplied, level: BannerLevel.success);
    }
  }

  String _findingTitle(AppLocalizations l, SecurityFindingCode code) {
    return switch (code) {
      SecurityFindingCode.mitmEnabled => l.securityFindingMitmTitle,
      SecurityFindingCode.externalControllerExposed =>
        l.securityFindingControllerTitle,
      SecurityFindingCode.sensitiveHostsHijack => l.securityFindingHostsTitle,
      SecurityFindingCode.plaintextNodes => l.securityFindingPlaintextTitle,
      SecurityFindingCode.skipCertVerifyNodes =>
        l.securityFindingSkipVerifyTitle,
      SecurityFindingCode.carrierSniTunnelNodes =>
        l.securityFindingCarrierSniTitle,
      SecurityFindingCode.insecureSubscriptionUrl =>
        l.securityFindingHttpSubTitle,
      SecurityFindingCode.insecureProviderUrls =>
        l.securityFindingHttpProviderTitle,
      SecurityFindingCode.allowLanForced => l.securityFindingAllowLanTitle,
      SecurityFindingCode.privateLanRoutedToProxy =>
        l.securityFindingLanRouteTitle,
      SecurityFindingCode.unencryptedCustomDns =>
        l.securityFindingPlainDnsTitle,
      SecurityFindingCode.unscannedYaml => l.securityFindingUnscannedTitle,
    };
  }

  String _findingDesc(AppLocalizations l, ProfileSecurityFinding finding) {
    final base = switch (finding.code) {
      SecurityFindingCode.mitmEnabled => l.securityFindingMitmDesc,
      SecurityFindingCode.externalControllerExposed =>
        l.securityFindingControllerDesc,
      SecurityFindingCode.sensitiveHostsHijack => l.securityFindingHostsDesc,
      SecurityFindingCode.plaintextNodes => l.securityFindingPlaintextDesc(
        finding.affectedCount,
      ),
      SecurityFindingCode.skipCertVerifyNodes =>
        l.securityFindingSkipVerifyDesc(finding.affectedCount),
      SecurityFindingCode.carrierSniTunnelNodes =>
        l.securityFindingCarrierSniDesc(finding.affectedCount),
      SecurityFindingCode.insecureSubscriptionUrl =>
        l.securityFindingHttpSubDesc,
      SecurityFindingCode.insecureProviderUrls =>
        l.securityFindingHttpProviderDesc(finding.affectedCount),
      SecurityFindingCode.allowLanForced => l.securityFindingAllowLanDesc,
      SecurityFindingCode.privateLanRoutedToProxy =>
        l.securityFindingLanRouteDesc(finding.affectedCount),
      SecurityFindingCode.unencryptedCustomDns => l.securityFindingPlainDnsDesc,
      SecurityFindingCode.unscannedYaml => l.securityFindingUnscannedDesc,
    };
    if (finding.samples.isEmpty) return base;
    return '$base (${finding.samples.join(', ')})';
  }

  Widget _buildOverviewSection(
    BuildContext context, {
    required ProfileSecurityReport? report,
    required bool isTrusted,
    required bool showHardenAction,
    required String levelLabel,
    required Color levelColor,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return generateSection(
      title: widget.profile.realLabel,
      items: [
        DetailRow(
          title: l.status,
          value: _scanning && report == null
              ? const SkeletonText(width: 96)
              : Text(
                  report != null ? '${report.score}/100 · $levelLabel' : '...',
                  style: AppTextStyle.subheadline
                      .of(context, emphasized: true)
                      .copyWith(
                        color: levelColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
        ),
        if (report != null)
          DetailRow(
            title: l.securityScannedCounts,
            value: Text(
              l.securityScannedCountsValue(
                report.scannedProxies,
                report.scannedRules,
              ),
            ),
          ),
        if (showHardenAction)
          ListItem(
            leading: _hardening
                ? const ActivityIndicator(size: 18)
                : const GlyphIcon(AppGlyphs.verified),
            title: Text(l.securityAutoHarden),
            subtitle: Text(l.securityAutoHardenDesc),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: _hardening ? null : () => unawaited(_applyAutoHarden()),
          )
        else
          ListItem(
            leading: GlyphIcon(AppGlyphs.verified, color: colors.success),
            title: Text(l.securityAutoHardenApplied),
            subtitle: Text(l.securityAutoHardenDesc),
          ),
        if (report != null && (report.findings.isNotEmpty || isTrusted))
          ListItem(
            leading: GlyphIcon(
              isTrusted ? AppGlyphs.verified : AppGlyphs.checkCircle,
              color: isTrusted ? colors.success : null,
            ),
            title: Text(
              isTrusted
                  ? l.securityTrustedProfileTitle
                  : l.securityTrustProfile,
            ),
            subtitle: Text(
              isTrusted
                  ? l.securityTrustedProfileDesc
                  : l.securityTrustProfileDesc,
            ),
            trailing: GlyphIcon(
              isTrusted ? AppGlyphs.undo : AppGlyphs.chevronForward,
            ),
            onTap: () => unawaited(_toggleTrust(report, isTrusted: isTrusted)),
          ),
      ],
    );
  }

  Widget _buildFindingsSection(
    BuildContext context,
    ProfileSecurityReport report,
  ) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    if (report.findings.isEmpty) {
      return generateSection(
        title: l.securityFindingsTitle,
        items: [
          ListItem(
            leading: GlyphIcon(AppGlyphs.verified, color: colors.success),
            title: Text(l.securityNoRisksTitle),
            subtitle: Text(l.securityNoRisksDesc),
          ),
        ],
      );
    }
    return generateSection(
      title: l.securityFindingsTitle,
      items: [
        for (final finding in report.findings)
          ListItem(
            leading: GlyphIcon(
              switch (finding.severity) {
                SecurityFindingSeverity.critical => AppGlyphs.error,
                SecurityFindingSeverity.warning => AppGlyphs.warning,
                SecurityFindingSeverity.info => AppGlyphs.info,
              },
              color: switch (finding.severity) {
                SecurityFindingSeverity.critical => colors.error,
                SecurityFindingSeverity.warning => colors.warning,
                SecurityFindingSeverity.info => colors.primary,
              },
            ),
            title: Text(_findingTitle(l, finding.code)),
            subtitle: Text(_findingDesc(l, finding)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final report = ref.watch(
      profileSecurityProvider.select((s) => s[widget.profile.id]),
    );
    final trustedMap = ref.watch(trustedSecurityProfilesProvider);
    final hardenedIds = ref.watch(hardenedSecurityProfilesProvider);
    final checkCert = ref.watch(
      appSettingProvider.select((s) => s.checkCertificate),
    );
    final isTrusted =
        report != null &&
        isProfileReportTrusted(trustedMap, widget.profile.id, report);
    final isHardened = hardenedIds.contains(widget.profile.id);
    final hasMitigableFindings =
        report == null ||
        report.findings.any(
          (f) => _runtimeMitigableFindingCodes.contains(f.code),
        );
    final showHardenAction = !isHardened || hasMitigableFindings || !checkCert;

    final (levelLabel, levelColor) = switch (report?.level) {
      _ when isTrusted => (l.securityLevelTrusted, colors.success),
      ProfileRiskLevel.danger => (l.securityLevelDanger, colors.error),
      ProfileRiskLevel.caution => (l.securityLevelCaution, colors.warning),
      ProfileRiskLevel.safe => (l.securityLevelSafe, colors.success),
      null => ('...', colors.onSurfaceVariant),
    };

    return Scaffold(
      title: l.securityAuditTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.securityRescan,
          isLoading: _scanning,
          onPressed: _scanning ? null : () => unawaited(_scan()),
        ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.contentTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  _buildOverviewSection(
                    context,
                    report: report,
                    isTrusted: isTrusted,
                    showHardenAction: showHardenAction,
                    levelLabel: levelLabel,
                    levelColor: levelColor,
                  ),
                  if (report != null) _buildFindingsSection(context, report),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
