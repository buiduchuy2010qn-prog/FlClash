import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'smart_hub_diagnostics_section.dart';

Future<void> showNetworkDoctorSheet(BuildContext context) {
  return showNestedSheet<void>(
    context,
    builder: (_) => const NetworkDoctorSheet(),
  );
}

class NetworkDoctorSheet extends ConsumerStatefulWidget {
  const NetworkDoctorSheet({super.key});

  @override
  ConsumerState<NetworkDoctorSheet> createState() => _NetworkDoctorSheetState();
}

class _NetworkDoctorSheetState extends ConsumerState<NetworkDoctorSheet>
    with ConnectionCountersMixin<NetworkDoctorSheet> {
  late final ScrollController _controller;
  SessionFootprint? _footprint;
  var _footprintLoading = false;
  var _refreshing = false;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_refreshFootprint());
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refreshFootprint({bool manual = false}) async {
    final profile = ref.read(currentProfileProvider);
    if (profile != null &&
        (manual ||
            !ref.read(profileSecurityProvider).containsKey(profile.id))) {
      unawaited(
        ref.read(profileSecurityProvider.notifier).scanProfile(profile),
      );
    }
    if (ref.read(coreStatusProvider) != CoreStatus.connected) {
      if (mounted) {
        setState(() {
          _footprint = null;
          _footprintLoading = false;
        });
      }
      return;
    }
    if (mounted) setState(() => _footprintLoading = true);
    try {
      final trackers = ref.read(connectionBookProvider).read().trackers;
      final footprint = analyzeSessionFootprint(trackers);
      if (!mounted) return;
      setState(() {
        _footprint = footprint;
        _footprintLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _footprintLoading = false);
    }
  }

  Future<void> _refreshAll() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await _refreshFootprint(manual: true);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final profile = ref.watch(currentProfileProvider);
    final failover = ref.watch(smartFailoverControllerProvider);
    final from = failover.lastSwitchedFrom;
    final to = failover.lastSwitchedTo;

    return Scaffold(
      title: l.networkDoctorTitle,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l.update,
          isLoading: _refreshing,
          onPressed: _refreshing ? null : () => unawaited(_refreshAll()),
        ),
      ],
      body: Builder(
        builder: (context) => CustomScrollView(
          controller: _controller,
          slivers: [
            SliverPadding(
              padding: context.listInsets.page(
                top: context.sectionsTopPadding,
                bottom: 20 + context.bottomInset,
              ),
              sliver: SliverList.list(
                children: [
                  generateSection(
                    title: l.status,
                    atTop: true,
                    items: [
                      DetailRow(
                        title: l.smartHealthTitle,
                        value: SmartHubHealthValue(footprint: _footprint),
                      ),
                      if (profile != null)
                        DetailRow(
                          title: l.profile,
                          value: Text(
                            profile.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      if (from != null && to != null)
                        DetailRow(
                          title: l.smartFailoverTitle,
                          value: Text(
                            '$from → $to',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyle.caption1.of(context),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: infoSectionSpacing),
                  SmartHubDiagnosticsSection(
                    profile: profile,
                    footprint: _footprint,
                    footprintLoading: _footprintLoading,
                    onRefreshFootprint: _refreshFootprint,
                  ),
                  if (_footprint != null) ...[
                    const SizedBox(height: infoSectionSpacing),
                    SmartHubTopConsumersSection(footprint: _footprint),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
