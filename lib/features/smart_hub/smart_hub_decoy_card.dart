import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SmartHubDecoySniSection extends ConsumerStatefulWidget {
  const SmartHubDecoySniSection({super.key});

  @override
  ConsumerState<SmartHubDecoySniSection> createState() =>
      _SmartHubDecoySniSectionState();
}

class _SmartHubDecoySniSectionState
    extends ConsumerState<SmartHubDecoySniSection> {
  late final TextEditingController _sniController;
  late final TextEditingController _ttlController;
  var _busy = false;
  var _showAdvanced = false;
  ({int decoy, int fragment, int plain})? _counts;
  int? _loadedProfileId;

  @override
  void initState() {
    super.initState();
    _sniController = TextEditingController(
      text: ref.read(customDecoySniProvider),
    );
    final savedTtl = ref.read(decoyTtlProvider);
    _ttlController = TextEditingController(
      text: savedTtl > 0 ? '$savedTtl' : '',
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_refreshReadout());
    });
  }

  @override
  void dispose() {
    _sniController.dispose();
    _ttlController.dispose();
    super.dispose();
  }

  Future<void> _refreshReadout() async {
    final profile = ref.read(currentProfileProvider);
    final profileId = profile?.id ?? ref.read(currentProfileIdProvider);
    if (profileId == null) {
      if (mounted) setState(() => _counts = null);
      return;
    }
    try {
      final isCustom = profile?.type == ProfileType.custom;
      if (!isCustom) {
        final path = await appPath.getProfilePath(profileId.toString());
        if (await exceedsDartSniOverrideLimit(path)) {
          if (mounted) setState(() => _counts = null);
          return;
        }
      }
      final (
        autoDecoy,
        customDecoy,
        decoyMethod,
        decoyTtl,
        tlsFragment,
      ) = await (
        ref.read(autoDecoySniProvider.notifier).ensureHydrated(),
        ref.read(customDecoySniProvider.notifier).ensureHydrated(),
        ref.read(decoyMethodProvider.notifier).ensureHydrated(),
        ref.read(decoyTtlProvider.notifier).ensureHydrated(),
        ref.read(tlsFragmentProvider.notifier).ensureHydrated(),
      ).wait;
      final Map<String, dynamic> raw;
      if (isCustom) {
        final setupState = await ref.read(setupStateProvider(profileId).future);
        raw = {
          'proxies': appProxiesPayload(
            setupState.appProxies,
            dialers: setupState.proxyDialers,
            groups: setupState.proxyGroups,
          ),
        };
      } else {
        raw = await ref.read(coreHandlerProvider).readConfig(profileId);
      }
      if (!mounted) return;
      final settings = TlsEvasionSettings(
        autoDecoySni: autoDecoy,
        customDecoySni: customDecoy,
        decoyMethod: decoyMethod,
        decoyTtl: decoyTtl,
        tlsFragment: tlsFragment,
      );
      setState(() {
        _loadedProfileId = profileId;
        _counts = countTlsEvasionStrategies(raw, settings);
      });
    } catch (_) {
      if (mounted) setState(() => _counts = null);
    }
  }

  Future<void> _toggleAutoDecoy(bool enable) async {
    if (_busy) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      ref.read(autoDecoySniProvider.notifier).value = enable;
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      unawaited(_refreshReadout());
      dialogs.showBanner(
        enable ? l.autoDecoySniEnabledTip : l.autoDecoySniDisabledTip,
        level: enable ? BannerLevel.success : BannerLevel.info,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleTlsFragment(bool enable) async {
    if (_busy) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      ref.read(tlsFragmentProvider.notifier).value = enable;
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      unawaited(_refreshReadout());
      dialogs.showBanner(
        enable ? l.tlsFragmentEnabledTip : l.tlsFragmentDisabledTip,
        level: enable ? BannerLevel.success : BannerLevel.info,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyManual() async {
    if (_busy) return;
    final l = context.appLocalizations;
    final rawSni = _sniController.text.trim();
    final cleanSni = sanitizeSniOverrideHost(rawSni);
    if (rawSni.isNotEmpty && cleanSni.isEmpty) {
      dialogs.showBanner(l.customSniInvalidTip, level: BannerLevel.warning);
      return;
    }
    final rawTtl = _ttlController.text.trim();
    var ttl = 0;
    if (rawTtl.isNotEmpty) {
      final parsed = int.tryParse(rawTtl);
      if (parsed == null || parsed < 0 || parsed > 255) {
        dialogs.showBanner(l.decoyTtlInvalidTip, level: BannerLevel.warning);
        return;
      }
      ttl = parsed;
    }
    setState(() => _busy = true);
    try {
      ref.read(customDecoySniProvider.notifier).value = cleanSni;
      ref.read(decoyTtlProvider.notifier).value = ttl;
      _sniController.text = cleanSni;
      _ttlController.text = ttl > 0 ? '$ttl' : '';
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      unawaited(_refreshReadout());
      if (cleanSni.isEmpty && ttl == 0) {
        dialogs.showBanner(l.decoyManualClearedTip);
      } else if (cleanSni.isEmpty &&
          ttl > 0 &&
          !ref.read(autoDecoySniProvider)) {
        dialogs.showBanner(l.decoyTtlNeedsSniTip, level: BannerLevel.warning);
      } else {
        dialogs.showBanner(l.decoyManualAppliedTip, level: BannerLevel.success);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _selectDecoyMethod(String method) async {
    if (_busy) return;
    final l = context.appLocalizations;
    final clean = sanitizeDecoyMethod(method);
    setState(() => _busy = true);
    try {
      ref.read(decoyMethodProvider.notifier).value = clean;
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      unawaited(_refreshReadout());
      dialogs.showBanner(l.decoyManualAppliedTip, level: BannerLevel.success);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _decoyMethodText(AppLocalizations l, String method) {
    return switch (sanitizeDecoyMethod(method)) {
      'swap' => l.decoyMethodSwap,
      'get' => l.decoyMethodGet,
      'post' => l.decoyMethodPost,
      _ => l.decoyMethodHello,
    };
  }

  Future<void> _resetManual() async {
    if (_busy) return;
    final l = context.appLocalizations;
    setState(() => _busy = true);
    try {
      _sniController.clear();
      _ttlController.clear();
      ref.read(customDecoySniProvider.notifier).value = '';
      ref.read(decoyMethodProvider.notifier).value = defaultDecoyMethod;
      ref.read(decoyTtlProvider.notifier).value = 0;
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      unawaited(_refreshReadout());
      dialogs.showBanner(l.decoyManualClearedTip);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> _buildAdvancedItems(
    AppLocalizations l,
    String savedSni,
    String savedMethod,
    int savedTtl,
  ) {
    return [
      ConfigOptionsItem<String>(
        leading: const GlyphIcon(AppGlyphs.layers),
        title: (l) => l.decoyMethodLabel,
        options: supportedDecoyMethods,
        textBuilder: (method) => _decoyMethodText(l, method),
        selector: decoyMethodProvider,
        onChanged: (_, value) => unawaited(_selectDecoyMethod(value)),
      ),
      FormRow(
        title: l.customDecoySniLabel,
        trailing: FormRowTextField(
          controller: _sniController,
          hintText: 'free.example.com',
          autocorrect: false,
          textInputAction: TextInputAction.next,
        ),
      ),
      GroupedSectionItem(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Text(
          l.dpiDecoySniHint,
          style: AppTextStyle.caption1
              .of(context)
              .copyWith(color: context.colorScheme.onSurfaceVariant),
        ),
      ),
      FormRow(
        title: l.decoyTtlLabel,
        trailing: FormRowTextField(
          controller: _ttlController,
          hintText: l.decoyTtlHint,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => unawaited(_applyManual()),
        ),
      ),
      GroupedSectionItem(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          spacing: 8,
          children: [
            Expanded(
              child: FilledButton(
                style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                onPressed: _busy ? null : () => unawaited(_applyManual()),
                child: Text(l.decoyManualApply),
              ),
            ),
            if (savedSni.isNotEmpty ||
                savedTtl > 0 ||
                savedMethod != defaultDecoyMethod)
              OutlinedButton(
                style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                onPressed: _busy ? null : () => unawaited(_resetManual()),
                child: Text(l.decoyManualReset),
              ),
          ],
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final autoDecoy = ref.watch(autoDecoySniProvider);
    final tlsFragment = ref.watch(tlsFragmentProvider);
    final savedSni = ref.watch(customDecoySniProvider);
    final savedMethod = ref.watch(decoyMethodProvider);
    final savedTtl = ref.watch(decoyTtlProvider);
    final oversizedWarning = ref.watch(sniOverrideOversizedWarningProvider);
    final profileId = ref.watch(currentProfileIdProvider);

    if (profileId != _loadedProfileId) {
      _loadedProfileId = profileId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_refreshReadout());
      });
    }
    ref.listen<String>(customDecoySniProvider, (_, next) {
      if (next != _sniController.text) _sniController.text = next;
    });
    ref.listen<int>(decoyTtlProvider, (_, next) {
      final text = next > 0 ? '$next' : '';
      if (text != _ttlController.text) _ttlController.text = text;
    });
    ref.listen<String>(customSniOverrideProvider, (prev, next) {
      if (prev != next) unawaited(_refreshReadout());
    });

    final counts = _counts;
    return generateSection(
      title: l.decoyEvasionSection,
      footer: l.decoyEvasionFooter,
      last: true,
      items: [
        if (counts != null)
          DetailRow(
            title: l.status,
            value: Text(
              l.dpiStrategyReadout(counts.decoy, counts.fragment, counts.plain),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.caption1
                  .of(context, emphasized: true)
                  .copyWith(color: colors.primary)
                  .toTabular,
            ),
          ),
        ListItem.toggle(
          leading: GlyphIcon(
            AppGlyphs.verified,
            color: autoDecoy ? colors.success : null,
          ),
          title: Text(l.autoDecoySniTitle),
          subtitle: Text(l.autoDecoySniDesc),
          value: autoDecoy,
          onChanged: _busy
              ? null
              : (value) => unawaited(_toggleAutoDecoy(value)),
        ),
        ListItem.toggle(
          leading: GlyphIcon(
            AppGlyphs.bolt,
            color: tlsFragment ? colors.primary : null,
          ),
          title: Text(l.tlsFragmentTitle),
          subtitle: Text(l.tlsFragmentDesc),
          value: tlsFragment,
          onChanged: _busy
              ? null
              : (value) => unawaited(_toggleTlsFragment(value)),
        ),
        if (oversizedWarning &&
            (autoDecoy || tlsFragment || savedSni.isNotEmpty))
          ListItem(
            leading: GlyphIcon(AppGlyphs.warning, color: colors.warning),
            title: Text(l.customSniOversizedWarning),
          ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.sliders),
          title: Text(l.dpiAdvancedSection),
          subtitle: Text(
            '${_decoyMethodText(l, savedMethod)}'
            '${savedSni.isNotEmpty ? ' · $savedSni' : ''}'
            '${savedTtl > 0 ? ' · TTL $savedTtl' : ''}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: GlyphIcon(
            _showAdvanced ? AppGlyphs.chevronUp : AppGlyphs.chevronDown,
          ),
          onTap: () => setState(() => _showAdvanced = !_showAdvanced),
        ),
        if (_showAdvanced)
          ..._buildAdvancedItems(l, savedSni, savedMethod, savedTtl),
      ],
    );
  }
}
