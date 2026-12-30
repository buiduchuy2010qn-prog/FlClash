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

import 'carrier_diagnostics_section.dart';
import 'carrier_ip_hunter_section.dart';
import 'carrier_sni_override_section.dart';

Widget _doctorRow({
  required Glyph glyph,
  required Color color,
  required String title,
  required String subtitle,
  Glyph? trailing,
  VoidCallback? onTap,
}) {
  return ListItem(
    leading: GlyphIcon(glyph, color: color),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: trailing == null ? null : GlyphIcon(trailing),
    onTap: onTap,
  );
}

({bool dataOk, bool portsOk, String dataSub, String portsSub})
_doctorDataAndPorts(AppLocalizations l, CarrierPlanProbeResult probe) {
  final tlsCount = probe.reachablePlans
      .where((p) => p.protocol.startsWith('TLS'))
      .length;
  final httpCount = probe.reachablePlans
      .where((p) => p.protocol.startsWith('HTTP'))
      .length;
  final isZeroRated =
      probe.state == 'zero_rated_detected' ||
      probe.state == 'plan_hosts_reachable';
  final dataOk = probe.state == 'general_data_active' || isZeroRated;
  final portsOk =
      !probe.captivePortalDetected &&
      (probe.hasGeneralData ||
          tlsCount > 0 ||
          httpCount > 0 ||
          probe.http80Open);
  final dataSub = switch (probe.state) {
    'general_data_active' => l.carrierDoctorDataGeneral,
    'zero_rated_detected' || 'plan_hosts_reachable' =>
      (probe.http80Open && probe.reachablePlans.isEmpty)
          ? l.carrierDoctorDataHttp80Only
          : l.carrierDoctorDataZeroRated(probe.reachablePlans.length),
    'all_blocked' => l.carrierDoctorDataBlocked,
    _ => l.carrierDoctorSimFail,
  };
  final portsSub = probe.captivePortalDetected
      ? l.carrierDoctorPortsCaptive
      : tlsCount > 0
      ? l.carrierDoctorPortsTlsOk(tlsCount)
      : probe.hasGeneralData
      ? l.carrierDoctorPortsGeneralData
      : probe.http80Open
      ? l.carrierDoctorPortsHttp80Klvtlt
      : httpCount > 0
      ? l.carrierDoctorPortsHttpOnly(httpCount)
      : l.carrierDoctorPortsBlocked;
  return (
    dataOk: dataOk,
    portsOk: portsOk,
    dataSub: dataSub,
    portsSub: portsSub,
  );
}

Widget buildCarrierDoctorSection(
  BuildContext context,
  WidgetRef ref, {
  required CarrierPlanProbeResult probe,
  required bool smoothEnabled,
  required VoidCallback onEnableSmooth,
}) {
  final l = context.appLocalizations;
  final colors = context.colorScheme;
  final dp = _doctorDataAndPorts(l, probe);
  final apnOk = !probe.hasApnProxyIssue && !probe.missingClatIpv4;
  final clockOk = !probe.hasClockSkewIssue;
  final skewAbs = probe.clockSkewSeconds?.abs();

  return generateSection(
    title: l.carrierDoctorSectionTitle,
    items: [
      _doctorRow(
        glyph: probe.ok ? AppGlyphs.checkCircle : AppGlyphs.error,
        color: probe.ok ? colors.success : colors.error,
        title: l.carrierDoctorSimTitle,
        subtitle: probe.ok
            ? l.carrierDoctorSimOk(probe.carrierDisplayLabel)
            : l.carrierDoctorSimFail,
      ),
      _doctorRow(
        glyph: dp.dataOk ? AppGlyphs.checkCircle : AppGlyphs.warning,
        color: dp.dataOk ? colors.success : colors.warning,
        title: l.carrierDoctorDataTitle,
        subtitle: dp.dataSub,
      ),
      _doctorRow(
        glyph: probe.dnsWorks ? AppGlyphs.checkCircle : AppGlyphs.warning,
        color: probe.dnsWorks ? colors.success : colors.warning,
        title: l.carrierDoctorDnsTitle,
        subtitle: probe.dnsWorks
            ? l.carrierDoctorDnsOk(probe.dnsCount > 0 ? probe.dnsCount : 1)
            : l.carrierDoctorDnsFail,
      ),
      _doctorRow(
        glyph: dp.portsOk ? AppGlyphs.checkCircle : AppGlyphs.warning,
        color: dp.portsOk
            ? colors.success
            : (probe.captivePortalDetected ? colors.error : colors.warning),
        title: l.carrierDoctorPortsTitle,
        subtitle: dp.portsSub,
      ),
      _doctorRow(
        glyph: smoothEnabled ? AppGlyphs.checkCircle : AppGlyphs.warning,
        color: smoothEnabled ? colors.success : colors.warning,
        title: l.carrierDoctorSmoothTitle,
        subtitle: smoothEnabled
            ? l.carrierDoctorSmoothOn(probe.mtu > 0 ? probe.mtu : 1400)
            : l.carrierDoctorSmoothOff,
        trailing: smoothEnabled ? null : AppGlyphs.chevronForward,
        onTap: smoothEnabled ? null : onEnableSmooth,
      ),
      _doctorRow(
        glyph: apnOk ? AppGlyphs.checkCircle : AppGlyphs.error,
        color: apnOk ? colors.success : colors.error,
        title: l.carrierDoctorApnTitle,
        subtitle: probe.hasApnProxyIssue
            ? l.carrierDoctorApnProxyWarn(probe.apnHttpProxy)
            : probe.missingClatIpv4
            ? l.carrierDoctorApnClatWarn
            : l.carrierDoctorApnOk,
        trailing: apnOk ? null : AppGlyphs.openExternal,
        onTap: apnOk
            ? null
            : () => unawaited(
                ref.read(mobileAppPluginProvider)?.openApnSettings(),
              ),
      ),
      _doctorRow(
        glyph: clockOk ? AppGlyphs.checkCircle : AppGlyphs.error,
        color: clockOk
            ? (skewAbs != null ? colors.success : colors.onSurfaceVariant)
            : colors.error,
        title: l.carrierDoctorClockTitle,
        subtitle: probe.hasClockSkewIssue
            ? l.carrierDoctorClockSkewWarn(skewAbs ?? 0)
            : skewAbs != null
            ? l.carrierDoctorClockOk(skewAbs)
            : l.carrierDoctorClockUnknown,
        trailing: clockOk ? null : AppGlyphs.openExternal,
        onTap: clockOk
            ? null
            : () => unawaited(
                ref.read(mobileAppPluginProvider)?.openDateSettings(),
              ),
      ),
    ],
  );
}

Future<void> showCarrierPlanSheet(BuildContext context, {Profile? profile}) {
  return showNestedSheet<void>(
    context,
    builder: (_) => CarrierPlanSheet(initialProfile: profile),
  );
}

class CarrierPlanSheet extends ConsumerStatefulWidget {
  const CarrierPlanSheet({
    super.key,
    this.initialProfile,
    this.showCarrierDiagnostics,
    this.yamlLoader,
  });

  final Profile? initialProfile;
  final bool? showCarrierDiagnostics;
  final Future<String> Function(Profile profile)? yamlLoader;

  @override
  ConsumerState<CarrierPlanSheet> createState() => _CarrierPlanSheetState();
}

class _CarrierPlanSheetState extends ConsumerState<CarrierPlanSheet> {
  var _refreshing = false;

  Profile? _resolveTargetProfile(List<Profile> profiles, int? currentId) {
    final initial = widget.initialProfile;
    if (initial != null) {
      return profiles.getProfile(initial.id) ?? initial;
    }
    if (currentId != null) {
      final current = profiles.getProfile(currentId);
      if (current != null) return current;
    }
    return profiles.firstOrNull;
  }

  Future<void> _refreshProfile(Profile profile) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      if (profile.type == ProfileType.url) {
        await ref
            .read(profilesActionProvider.notifier)
            .updateProfile(profile, showLoading: true);
      }
      await ref
          .read(profilesActionProvider.notifier)
          .refreshPortalStatus(profile, force: true);
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final profiles = ref.watch(profilesProvider);
    final currentId = ref.watch(currentProfileIdProvider);
    final target = _resolveTargetProfile(profiles, currentId);

    return Scaffold(
      title: l.carrierAssistantTitle,
      iconActions: [
        if (target != null)
          IconButtonData(
            glyph: AppGlyphs.refresh,
            tooltip: l.update,
            isLoading: _refreshing,
            onPressed: _refreshing
                ? null
                : () => unawaited(_refreshProfile(target)),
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
                  CarrierDiagnosticsSection(
                    profile: target,
                    showDiagnostics: widget.showCarrierDiagnostics,
                    yamlLoader: widget.yamlLoader,
                    doctorBuilder: (ctx, probe, smooth, onEnable) =>
                        buildCarrierDoctorSection(
                          ctx,
                          ref,
                          probe: probe,
                          smoothEnabled: smooth,
                          onEnableSmooth: onEnable,
                        ),
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  const CarrierIpHunterSection(),
                  const SizedBox(height: infoSectionSpacing),
                  const CarrierSniOverrideSection(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
