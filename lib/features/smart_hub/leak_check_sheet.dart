import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/service_probe.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_text.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:fl_clash/common/subscription_insights.dart'
    show isEncryptedDnsConfig, isEncryptedDnsUrl, resolveEffectiveDns;

const _leakProbeTimeoutMs = 6000;
const _ipv4ProbeUrls = [
  'https://1.1.1.1/cdn-cgi/trace',
  'https://www.cloudflare.com/cdn-cgi/trace',
  'https://api.ipify.org',
];
const _ipv6ProbeUrls = [
  'https://[2606:4700:4700::1111]/cdn-cgi/trace',
  'https://api6.ipify.org',
];

class LeakProbeRecord {
  const LeakProbeRecord({
    this.ip,
    this.loc,
    this.tls,
    this.exit,
    this.delayMs,
    this.error,
  });

  final String? ip;
  final String? loc;
  final String? tls;
  final String? exit;
  final int? delayMs;
  final String? error;

  bool get hasIp => ip != null && ip!.isNotEmpty;
}

LeakProbeRecord parseLeakProbeResult(OutboundIpResult result) {
  if (result.error != null || result.body.trim().isEmpty) {
    return LeakProbeRecord(error: result.error);
  }
  final trace = parseCloudflareTrace(result.body);
  final exit = result.chains.firstOrNull?.trim();
  final delayMs = result.delay > 0 ? result.delay : null;
  final parsedInfo = parseOutboundIp(result);
  if (parsedInfo != null && parsedInfo.ip.trim().isNotEmpty) {
    return LeakProbeRecord(
      ip: parsedInfo.ip.trim(),
      loc: parsedInfo.countryCode.trim().isEmpty
          ? trace['loc']
          : parsedInfo.countryCode.trim(),
      tls: trace['tls'],
      exit: exit != null && exit.isNotEmpty ? exit : null,
      delayMs: delayMs,
    );
  }
  final traceIp = trace['ip'];
  if (traceIp != null && traceIp.isNotEmpty) {
    return LeakProbeRecord(
      ip: traceIp,
      loc: trace['loc'],
      tls: trace['tls'],
      exit: exit != null && exit.isNotEmpty ? exit : null,
      delayMs: delayMs,
    );
  }
  final trimmed = result.body.trim();
  if (InternetAddress.tryParse(trimmed) != null) {
    return LeakProbeRecord(
      ip: trimmed,
      exit: exit != null && exit.isNotEmpty ? exit : null,
      delayMs: delayMs,
    );
  }
  return const LeakProbeRecord();
}

bool isIpv6LeakDetected({
  required bool isStart,
  required bool tunEnabled,
  required bool ipv6Enabled,
  required LeakProbeRecord? tunnelIpv6,
  required LeakProbeRecord? directIpv6,
}) {
  final tunnelHasIp = tunnelIpv6?.hasIp ?? false;
  final directHasIp = directIpv6?.hasIp ?? false;
  if (tunnelHasIp && directHasIp && tunnelIpv6!.ip == directIpv6!.ip) {
    return true;
  }
  if (isStart &&
      !(tunEnabled && ipv6Enabled) &&
      directHasIp &&
      !(tunnelHasIp && tunnelIpv6!.ip != directIpv6!.ip)) {
    return true;
  }
  return false;
}

Future<void> showLeakCheckSheet(BuildContext context) {
  return showNestedSheet<void>(context, builder: (_) => const LeakCheckSheet());
}

class LeakCheckSheet extends ConsumerStatefulWidget {
  const LeakCheckSheet({super.key, this.autoRun = true});

  final bool autoRun;

  @override
  ConsumerState<LeakCheckSheet> createState() => _LeakCheckSheetState();
}

class _LeakCheckSheetState extends ConsumerState<LeakCheckSheet> {
  var _running = false;
  LeakProbeRecord? _tunnelIpv4;
  LeakProbeRecord? _directIpv4;
  LeakProbeRecord? _tunnelIpv6;
  LeakProbeRecord? _directIpv6;
  int? _loadedProfileDnsId;
  Map<String, dynamic>? _profileDns;

  @override
  void initState() {
    super.initState();
    if (widget.autoRun) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_runCheck());
        }
      });
    }
  }

  Future<LeakProbeRecord> _probe({
    required CoreController core,
    required String proxyName,
    required List<String> urls,
  }) async {
    try {
      final res = await core.api.probeOutboundIp(
        OutboundIpParams(
          proxyName: proxyName,
          urls: urls,
          timeout: _leakProbeTimeoutMs,
        ),
      );
      return parseLeakProbeResult(res);
    } catch (error) {
      return LeakProbeRecord(error: compactError(error));
    }
  }

  Future<Map<String, dynamic>?> _loadProfileRawDns(Profile? profile) async {
    if (profile == null || profile.type == ProfileType.custom) return null;
    try {
      final path = await appPath.getProfilePath(profile.id.toString());
      final file = File(path);
      if (!await file.exists() ||
          await file.length() > defaultMaxAuditYamlBytes) {
        return null;
      }
      final parsed = loadPlainYaml(await file.readAsString());
      if (parsed is! Map) return null;
      for (final entry in parsed.entries) {
        if (entry.key?.toString().toLowerCase() == 'dns' &&
            entry.value is Map) {
          return {
            for (final sub in (entry.value as Map).entries)
              if (sub.key != null) sub.key.toString().toLowerCase(): sub.value,
          };
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _runCheck() async {
    if (_running) return;
    if (mounted) {
      setState(() => _running = true);
    }
    final core = ref.read(coreHandlerProvider);
    final isStart = ref.read(isStartProvider);
    final profile = ref.read(currentProfileProvider);
    final tunnelTarget = isStart ? routedOutbound : directOutbound;
    try {
      final (probes, rawDns) = await (
        Future.wait([
          _probe(core: core, proxyName: tunnelTarget, urls: _ipv4ProbeUrls),
          _probe(core: core, proxyName: directOutbound, urls: _ipv4ProbeUrls),
          _probe(core: core, proxyName: tunnelTarget, urls: _ipv6ProbeUrls),
          _probe(core: core, proxyName: directOutbound, urls: _ipv6ProbeUrls),
        ]),
        _loadProfileRawDns(profile),
      ).wait;
      if (!mounted) return;
      setState(() {
        _tunnelIpv4 = probes[0];
        _directIpv4 = probes[1];
        _tunnelIpv6 = probes[2];
        _directIpv6 = probes[3];
        _loadedProfileDnsId = profile?.id;
        _profileDns = rawDns;
      });
    } finally {
      if (mounted) {
        setState(() => _running = false);
      }
    }
  }

  String _formatIpValue(LeakProbeRecord? record, {required bool hideIp}) {
    if (record == null || !record.hasIp) return '-';
    final ipText = hideIp ? IpQualityText.mask : record.ip!;
    final loc = record.loc;
    if (loc != null && loc.isNotEmpty) {
      return '$ipText · $loc';
    }
    return ipText;
  }

  Widget _buildReportSection(
    BuildContext context, {
    required bool isStart,
    required bool tunEnabled,
    required bool ipv6Enabled,
    required bool hideIp,
    required bool dnsProtected,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final tunnelIp = _tunnelIpv4?.ip;
    final directIp = _directIpv4?.ip;
    final hasAnyProbeResult =
        (_tunnelIpv4?.hasIp ?? false) ||
        (_directIpv4?.hasIp ?? false) ||
        (_tunnelIpv6?.hasIp ?? false) ||
        (_directIpv6?.hasIp ?? false);
    final probesAttempted =
        _tunnelIpv4 != null ||
        _directIpv4 != null ||
        _tunnelIpv6 != null ||
        _directIpv6 != null;
    final tunnelProtected =
        isStart &&
        tunnelIp != null &&
        (directIp == null || tunnelIp != directIp);
    final ipv6Leaked = isIpv6LeakDetected(
      isStart: isStart,
      tunEnabled: tunEnabled,
      ipv6Enabled: ipv6Enabled,
      tunnelIpv6: _tunnelIpv6,
      directIpv6: _directIpv6,
    );
    final overallSafe =
        hasAnyProbeResult && tunnelProtected && dnsProtected && !ipv6Leaked;
    final (ipv6Text, ipv6Color) = !hasAnyProbeResult
        ? (
            probesAttempted ? l.unknown : '-',
            probesAttempted ? colors.warning : colors.onSurfaceVariant,
          )
        : ipv6Leaked
        ? (l.leakCheckIpv6Warn, colors.error)
        : (l.leakCheckIpv6Safe, colors.success);
    final metaParts = <String>[
      if (_tunnelIpv4?.exit case final exit? when exit.isNotEmpty) exit,
      if (_tunnelIpv4?.delayMs case final delay? when delay > 0) '$delay ms',
      if (_tunnelIpv4?.tls case final tls? when tls.isNotEmpty) tls,
    ];

    return generateSection(
      title: l.leakCheckTitle,
      footer: l.leakCheckWebRtcNote,
      last: true,
      items: [
        ListItem(
          leading: _running
              ? const ActivityIndicator(size: 18)
              : GlyphIcon(
                  overallSafe ? AppGlyphs.verified : AppGlyphs.warning,
                  color: overallSafe ? colors.success : colors.warning,
                ),
          title: Text(overallSafe ? l.leakCheckProtected : l.leakCheckExposed),
          subtitle: Text(l.leakCheckDesc),
        ),
        if (metaParts.isNotEmpty && !_running)
          DetailRow(title: l.outbound, value: Text(metaParts.join(' · '))),
        DetailRow(
          title: l.leakCheckTunnelIp,
          copyText: hideIp ? null : _tunnelIpv4?.ip,
          value: _running && _tunnelIpv4 == null
              ? const SkeletonText(width: 96)
              : Text(_formatIpValue(_tunnelIpv4, hideIp: hideIp)),
        ),
        DetailRow(
          title: l.leakCheckDirectIp,
          copyText: hideIp ? null : _directIpv4?.ip,
          value: _running && _directIpv4 == null
              ? const SkeletonText(width: 96)
              : Text(_formatIpValue(_directIpv4, hideIp: hideIp)),
        ),
        DetailRow(
          title: l.leakCheckDnsStatus,
          value: Text(
            dnsProtected ? l.leakCheckDnsSafe : l.leakCheckDnsWarn,
            style: AppTextStyle.subheadline
                .of(context, emphasized: true)
                .copyWith(
                  color: dnsProtected ? colors.success : colors.warning,
                ),
          ),
        ),
        DetailRow(
          title: 'IPv6',
          value: _running && _tunnelIpv6 == null
              ? const SkeletonText(width: 96)
              : Text(
                  ipv6Text,
                  style: AppTextStyle.subheadline
                      .of(context, emphasized: true)
                      .copyWith(color: ipv6Color),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final isStart = ref.watch(isStartProvider);
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    final currentProfileId = ref.watch(currentProfileIdProvider);
    final overrides = ref.watch(profileOverridesProvider(currentProfileId));
    final rawProfileDns =
        currentProfileId != null && currentProfileId == _loadedProfileDnsId
        ? _profileDns
        : null;
    final effectiveDns = resolveEffectiveDns(
      overrides: overrides,
      profileDns: rawProfileDns,
    );
    final dnsProtected = isEncryptedDnsConfig(effectiveDns);
    final safeMode = ref.watch(safeModeProvider);
    final tunEnabled =
        !safeMode &&
        (system.isAndroid
            ? ref.watch(vpnSettingProvider.select((s) => s.enable))
            : (ref.watch(
                    patchClashConfigProvider.select((s) => s.tun.enable),
                  ) &&
                  !ref.watch(tunDisabledThisRunProvider)));
    final ipv6Enabled = system.isAndroid
        ? ref.watch(vpnSettingProvider.select((s) => s.ipv6))
        : ref.watch(patchClashConfigProvider.select((s) => s.ipv6));

    return Scaffold(
      title: l.leakCheckTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.update,
          isLoading: _running,
          onPressed: _running ? null : () => unawaited(_runCheck()),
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
                  _buildReportSection(
                    context,
                    isStart: isStart,
                    tunEnabled: tunEnabled,
                    ipv6Enabled: ipv6Enabled,
                    hideIp: hideIp,
                    dnsProtected: dnsProtected,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
