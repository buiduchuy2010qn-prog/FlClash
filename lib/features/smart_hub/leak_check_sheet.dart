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
  const LeakProbeRecord({this.ip, this.loc, this.tls, this.error});

  final String? ip;
  final String? loc;
  final String? tls;
  final String? error;

  bool get hasIp => ip != null && ip!.isNotEmpty;
}

LeakProbeRecord parseLeakProbeResult(OutboundIpResult result) {
  if (result.error != null || result.body.trim().isEmpty) {
    return LeakProbeRecord(error: result.error);
  }
  final parsedInfo = parseOutboundIp(result);
  if (parsedInfo != null && parsedInfo.ip.trim().isNotEmpty) {
    return LeakProbeRecord(
      ip: parsedInfo.ip.trim(),
      loc: parsedInfo.countryCode.trim().isEmpty
          ? null
          : parsedInfo.countryCode.trim(),
    );
  }
  final trimmed = result.body.trim();
  String? ip;
  String? loc;
  String? tls;
  for (final rawLine in trimmed.split('\n')) {
    final line = rawLine.trim();
    final sep = line.indexOf('=');
    if (sep <= 0) continue;
    final key = line.substring(0, sep).trim();
    final value = line.substring(sep + 1).trim();
    if (key == 'ip' && value.isNotEmpty) {
      ip = value;
    } else if (key == 'loc' && value.isNotEmpty) {
      loc = value;
    } else if (key == 'tls' && value.isNotEmpty) {
      tls = value;
    }
  }
  if (ip != null) {
    return LeakProbeRecord(ip: ip, loc: loc, tls: tls);
  }
  if (InternetAddress.tryParse(trimmed) != null) {
    return LeakProbeRecord(ip: trimmed);
  }
  return const LeakProbeRecord();
}

bool isEncryptedDnsConfig(Dns dns) {
  if (!dns.enable) return false;
  if (dns.enhancedMode == DnsMode.fakeIp) return true;
  return dns.nameserver.any((entry) {
    final lower = entry.trim().toLowerCase();
    return lower.startsWith('https://') ||
        lower.startsWith('tls://') ||
        lower.startsWith('quic://') ||
        lower.startsWith('h3://');
  });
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

  Future<void> _runCheck() async {
    if (_running) return;
    if (mounted) {
      setState(() => _running = true);
    }
    final core = ref.read(coreHandlerProvider);
    final isStart = ref.read(isStartProvider);
    final tunnelTarget = isStart ? routedOutbound : directOutbound;
    try {
      final results = await Future.wait([
        _probe(core: core, proxyName: tunnelTarget, urls: _ipv4ProbeUrls),
        _probe(core: core, proxyName: directOutbound, urls: _ipv4ProbeUrls),
        _probe(core: core, proxyName: tunnelTarget, urls: _ipv6ProbeUrls),
        _probe(core: core, proxyName: directOutbound, urls: _ipv6ProbeUrls),
      ]);
      if (!mounted) return;
      setState(() {
        _tunnelIpv4 = results[0];
        _directIpv4 = results[1];
        _tunnelIpv6 = results[2];
        _directIpv6 = results[3];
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
    required bool hideIp,
    required bool dnsProtected,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final tunnelIp = _tunnelIpv4?.ip;
    final directIp = _directIpv4?.ip;
    final tunnelProtected =
        isStart &&
        tunnelIp != null &&
        (directIp == null || tunnelIp != directIp);
    final ipv6Leaked =
        isStart &&
        _tunnelIpv6?.ip != null &&
        _directIpv6?.ip != null &&
        _tunnelIpv6!.ip == _directIpv6!.ip;
    final overallSafe = tunnelProtected && dnsProtected && !ipv6Leaked;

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
                  ipv6Leaked ? l.leakCheckIpv6Warn : l.leakCheckIpv6Safe,
                  style: AppTextStyle.subheadline
                      .of(context, emphasized: true)
                      .copyWith(
                        color: ipv6Leaked ? colors.error : colors.success,
                      ),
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
    final dns = ref.watch(
      patchClashConfigProvider.select((state) => state.dns),
    );
    final dnsProtected = isEncryptedDnsConfig(dns);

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
