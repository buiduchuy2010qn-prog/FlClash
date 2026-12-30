import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/plugins/app_ip_hunter.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const defaultIpHunterPrefixes = '10.;100.64.;171.224.';

class CarrierIpHunterSection extends ConsumerStatefulWidget {
  const CarrierIpHunterSection({super.key});

  @override
  ConsumerState<CarrierIpHunterSection> createState() =>
      _CarrierIpHunterSectionState();
}

class _CarrierIpHunterSectionState
    extends ConsumerState<CarrierIpHunterSection> {
  late final TextEditingController _prefixController;
  CellularIpHunterStatus _status = const CellularIpHunterStatus();
  Timer? _pollTimer;
  var _pollSeq = 0;
  var _polling = false;
  var _stopping = false;
  var _useRootRadio = false;
  var _rootPreferenceInitialized = false;
  var _useAirplaneFallback = false;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _prefixController = TextEditingController(text: defaultIpHunterPrefixes);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_refreshStatus());
    });
  }

  @override
  void dispose() {
    _pollSeq++;
    _pollTimer?.cancel();
    _pollTimer = null;
    _prefixController.dispose();
    super.dispose();
  }

  void _syncPolling(bool running) {
    if (running) {
      _pollTimer ??= Timer.periodic(
        const Duration(milliseconds: 1200),
        (_) => unawaited(_refreshStatus()),
      );
    } else {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  Future<void> _refreshStatus({bool showError = false}) async {
    if (_polling) return;
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return;
    final seq = ++_pollSeq;
    _polling = true;
    try {
      final next = await plugin.getIpHunterStatus();
      if (!mounted || seq != _pollSeq) return;
      final wasRunning = _status.running;
      final wasStopping = _stopping;
      if (!next.running) {
        _stopping = false;
      }
      setState(() {
        _status = next;
        if (!_rootPreferenceInitialized) {
          _rootPreferenceInitialized = true;
          if (next.rootAvailable) {
            _useRootRadio = true;
          }
        }
      });
      _syncPolling(next.running || _stopping);
      if (wasRunning && !next.running && !wasStopping) {
        final l = context.appLocalizations;
        if (next.matched) {
          dialogs.showBanner(
            l.ipHunterMatchedTip(next.currentIp, next.matchedPrefix),
            level: BannerLevel.success,
          );
        } else if (next.needPrivilege) {
          dialogs.showBanner(
            l.ipHunterNeedPrivilegeTip,
            level: BannerLevel.warning,
          );
        } else if (!next.cancelled && next.round >= next.maxRounds) {
          dialogs.showBanner(
            l.ipHunterExhaustedTip(next.maxRounds),
            level: BannerLevel.warning,
          );
        }
      }
    } catch (e) {
      if (showError && mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (seq == _pollSeq) {
        _polling = false;
      }
    }
  }

  Future<void> _startHunt() async {
    if (_busy) return;
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return;
    final l = context.appLocalizations;
    final raw = _prefixController.text.trim();
    if (raw.isEmpty) {
      dialogs.showBanner(
        l.ipHunterEmptyPrefixesTip,
        level: BannerLevel.warning,
      );
      return;
    }
    final seq = ++_pollSeq;
    _polling = false;
    _stopping = false;
    _syncPolling(false);
    setState(() => _busy = true);
    try {
      final next = await plugin.startIpHunter(
        prefixes: raw,
        maxRounds: 10,
        useRootRadioRestart: _useRootRadio && _status.rootAvailable,
        airplaneMode: _useAirplaneFallback,
      );
      if (!mounted || seq != _pollSeq) return;
      setState(() => _status = next);
      _syncPolling(next.running);
      if (next.matched) {
        dialogs.showBanner(
          l.ipHunterMatchedTip(next.currentIp, next.matchedPrefix),
          level: BannerLevel.success,
        );
      } else if (next.needPrivilege) {
        dialogs.showBanner(
          l.ipHunterNeedPrivilegeTip,
          level: BannerLevel.warning,
        );
      }
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stopHunt() async {
    if (_busy) return;
    final plugin = ref.read(mobileAppPluginProvider);
    if (plugin == null) return;
    final seq = ++_pollSeq;
    _polling = false;
    _stopping = true;
    _syncPolling(false);
    setState(() => _busy = true);
    try {
      final next = await plugin.stopIpHunter();
      if (!mounted || seq != _pollSeq) return;
      _stopping = next.running;
      setState(() => _status = next);
      _syncPolling(next.running);
    } catch (e) {
      if (seq == _pollSeq) {
        _stopping = false;
        _syncPolling(_status.running);
      }
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _statusSummary(AppLocalizations l) {
    if (_status.running) {
      return _status.nextWaitSec > 0
          ? l.ipHunterWaitingStatus(
              _status.round,
              _status.maxRounds,
              _status.nextWaitSec,
            )
          : l.ipHunterRunningStatus(_status.round, _status.maxRounds);
    }
    if (_status.matched) {
      return l.ipHunterMatchedStatus(_status.matchedPrefix);
    }
    if (_status.needPrivilege) {
      return l.ipHunterNeedPrivilegeShort;
    }
    return l.ipHunterIdleStatus;
  }

  @override
  Widget build(BuildContext context) {
    final plugin = ref.watch(mobileAppPluginProvider);
    if (!system.isAndroid && plugin == null) {
      return const SizedBox.shrink();
    }
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final isRunning = _status.running;

    return generateSection(
      title: l.ipHunterSectionTitle,
      footer: l.ipHunterSectionFooter,
      items: [
        DetailRow(
          title: l.ipHunterCurrentIpLabel,
          value: Text(
            _status.currentIp.isNotEmpty ? _status.currentIp : '—',
            style: AppTextStyle.caption1
                .of(context, emphasized: true)
                .copyWith(
                  color: _status.matched ? colors.success : colors.primary,
                )
                .toTabular,
          ),
        ),
        DetailRow(
          title: l.status,
          value: Text(
            _statusSummary(l),
            style: AppTextStyle.caption1
                .of(context)
                .copyWith(
                  color: _status.matched
                      ? colors.success
                      : _status.needPrivilege
                      ? colors.error
                      : colors.onSurfaceVariant,
                ),
          ),
        ),
        FormRow(
          title: l.ipHunterPrefixesLabel,
          trailing: FormRowTextField(
            controller: _prefixController,
            hintText: defaultIpHunterPrefixes,
            autocorrect: false,
            textInputAction: TextInputAction.done,
          ),
        ),
        if (_status.rootAvailable)
          ListItem.toggle(
            leading: GlyphIcon(
              AppGlyphs.verified,
              color: _useRootRadio ? colors.success : null,
            ),
            title: Text(l.ipHunterRootRadioTitle),
            subtitle: Text(l.ipHunterRootRadioDesc),
            value: _useRootRadio,
            onChanged: isRunning
                ? null
                : (v) => setState(() => _useRootRadio = v),
          ),
        if (!_useRootRadio || !_status.rootAvailable)
          ListItem.toggle(
            leading: const GlyphIcon(AppGlyphs.radar),
            title: Text(l.ipHunterAirplaneModeTitle),
            subtitle: Text(l.ipHunterAirplaneModeDesc),
            value: _useAirplaneFallback,
            onChanged: isRunning
                ? null
                : (v) => setState(() => _useAirplaneFallback = v),
          ),
        GroupedSectionItem(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: FilledButton(
                  style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                  onPressed: _busy
                      ? null
                      : () => unawaited(isRunning ? _stopHunt() : _startHunt()),
                  child: Text(
                    isRunning ? l.ipHunterStopButton : l.ipHunterStartButton,
                  ),
                ),
              ),
              OutlinedButton(
                style: ButtonStyle.from(minimumSize: const Size(48, 44)),
                onPressed: _busy
                    ? null
                    : () => unawaited(_refreshStatus(showError: true)),
                child: const GlyphIcon(AppGlyphs.refresh),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
