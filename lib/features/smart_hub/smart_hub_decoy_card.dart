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
  late final TextEditingController _hexController;
  late final TextEditingController _fragLenController;
  late final TextEditingController _fragIntController;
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
    final adv = ref.read(dpiAdvancedConfigProvider);
    _hexController = TextEditingController(text: adv.decoyHex);
    _fragLenController = TextEditingController(text: adv.fragmentLength);
    _fragIntController = TextEditingController(text: adv.fragmentInterval);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_refreshReadout());
    });
  }

  @override
  void dispose() {
    _sniController.dispose();
    _ttlController.dispose();
    _hexController.dispose();
    _fragLenController.dispose();
    _fragIntController.dispose();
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
        adv,
        sniOverride,
      ) = await (
        ref.read(autoDecoySniProvider.notifier).ensureHydrated(),
        ref.read(customDecoySniProvider.notifier).ensureHydrated(),
        ref.read(decoyMethodProvider.notifier).ensureHydrated(),
        ref.read(decoyTtlProvider.notifier).ensureHydrated(),
        ref.read(tlsFragmentProvider.notifier).ensureHydrated(),
        ref.read(dpiAdvancedConfigProvider.notifier).ensureHydrated(),
        ref.read(customSniOverrideProvider.notifier).ensureHydrated(),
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
      final effectiveRaw = sniOverride.isNotEmpty
          ? applySniOverrideToRawConfig(raw, sniOverride).config
          : raw;
      final settings = TlsEvasionSettings(
        autoDecoySni: autoDecoy,
        customDecoySni: customDecoy,
        decoyMethod: decoyMethod,
        decoyTtl: decoyTtl,
        tlsFragment: tlsFragment,
        decoyDropMode: adv.decoyDropMode,
        decoyHex: adv.decoyHex,
        fragmentLength: adv.fragmentLength,
        fragmentInterval: adv.fragmentInterval,
        fragmentMaxSplit: adv.fragmentMaxSplit,
        rawTcpSplit: adv.rawTcpSplit,
      );
      setState(() {
        _loadedProfileId = profileId;
        _counts = countTlsEvasionStrategies(effectiveRaw, settings);
      });
    } catch (_) {
      if (mounted) setState(() => _counts = null);
    }
  }

  void _safeRestore(void Function() restore) {
    try {
      restore();
    } on StateError catch (_) {}
  }

  Future<void> _syncAndRefresh(
    String tip,
    BannerLevel level, {
    VoidCallback? onRollback,
  }) async {
    final bool applied;
    try {
      applied = await ref
          .read(setupActionProvider.notifier)
          .applyPresetAndSyncTunnel();
    } catch (e) {
      onRollback?.call();
      if (mounted) {
        unawaited(_refreshReadout());
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
      return;
    }
    if (!mounted) {
      if (!applied) onRollback?.call();
      return;
    }
    if (!applied) {
      onRollback?.call();
      unawaited(_refreshReadout());
      dialogs.showBanner(
        context.appLocalizations.configApplyFailedTip,
        level: BannerLevel.error,
      );
      return;
    }
    unawaited(_refreshReadout());
    dialogs.showBanner(tip, level: level);
  }

  Future<void> _toggleAutoDecoy(bool enable) async {
    if (_busy) return;
    final l = context.appLocalizations;
    final notifier = ref.read(autoDecoySniProvider.notifier);
    final prev = notifier.value;
    setState(() => _busy = true);
    try {
      notifier.value = enable;
      await _syncAndRefresh(
        enable ? l.autoDecoySniEnabledTip : l.autoDecoySniDisabledTip,
        enable ? BannerLevel.success : BannerLevel.info,
        onRollback: () => _safeRestore(() => notifier.value = prev),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleTlsFragment(bool enable) async {
    if (_busy) return;
    final l = context.appLocalizations;
    final notifier = ref.read(tlsFragmentProvider.notifier);
    final prev = notifier.value;
    setState(() => _busy = true);
    try {
      notifier.value = enable;
      await _syncAndRefresh(
        enable ? l.tlsFragmentEnabledTip : l.tlsFragmentDisabledTip,
        enable ? BannerLevel.success : BannerLevel.info,
        onRollback: () => _safeRestore(() => notifier.value = prev),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyFragmentPreset(DpiFragmentPreset preset) async {
    if (_busy) return;
    final l = context.appLocalizations;
    final advNotifier = ref.read(dpiAdvancedConfigProvider.notifier);
    final fragNotifier = ref.read(tlsFragmentProvider.notifier);
    final prevAdv = advNotifier.value;
    final prevFrag = fragNotifier.value;
    setState(() => _busy = true);
    try {
      final next = DpiAdvancedConfig.fromPreset(preset, base: prevAdv);
      advNotifier.value = next;
      fragNotifier.value = true;
      _fragLenController.text = next.fragmentLength;
      _fragIntController.text = next.fragmentInterval;
      await _syncAndRefresh(
        l.decoyManualAppliedTip,
        BannerLevel.success,
        onRollback: () {
          _safeRestore(() {
            advNotifier.value = prevAdv;
            fragNotifier.value = prevFrag;
          });
          if (mounted) {
            _fragLenController.text = prevAdv.fragmentLength;
            _fragIntController.text = prevAdv.fragmentInterval;
          }
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleRawTcpSplit(bool enable) async {
    if (_busy) return;
    final l = context.appLocalizations;
    final advNotifier = ref.read(dpiAdvancedConfigProvider.notifier);
    final prevAdv = advNotifier.value;
    setState(() => _busy = true);
    try {
      advNotifier.value = prevAdv.copyWith(rawTcpSplit: enable);
      await _syncAndRefresh(
        enable ? l.decoyManualAppliedTip : l.tlsFragmentDisabledTip,
        enable ? BannerLevel.success : BannerLevel.info,
        onRollback: () => _safeRestore(() => advNotifier.value = prevAdv),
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
    final method = sanitizeDecoyMethod(ref.read(decoyMethodProvider));
    final rawHex = _hexController.text.trim();
    final cleanHex = sanitizeDecoyHex(rawHex);
    if (method == 'hex' && rawHex.isNotEmpty && cleanHex.isEmpty) {
      dialogs.showBanner(l.dpiHexInvalidTip, level: BannerLevel.warning);
      return;
    }
    final cleanLen = sanitizeFragmentRange(
      _fragLenController.text,
      defaultFragmentLength,
    );
    final cleanInt = sanitizeFragmentRange(
      _fragIntController.text,
      defaultFragmentInterval,
    );
    final sniNotifier = ref.read(customDecoySniProvider.notifier);
    final ttlNotifier = ref.read(decoyTtlProvider.notifier);
    final advNotifier = ref.read(dpiAdvancedConfigProvider.notifier);
    final prevSni = sniNotifier.value;
    final prevTtl = ttlNotifier.value;
    final prevAdv = advNotifier.value;
    void rollback() {
      _safeRestore(() {
        sniNotifier.value = prevSni;
        ttlNotifier.value = prevTtl;
        advNotifier.value = prevAdv;
      });
      if (!mounted) return;
      _sniController.text = prevSni;
      _ttlController.text = prevTtl > 0 ? '$prevTtl' : '';
      _hexController.text = prevAdv.decoyHex;
      _fragLenController.text = prevAdv.fragmentLength;
      _fragIntController.text = prevAdv.fragmentInterval;
      unawaited(_refreshReadout());
    }

    setState(() => _busy = true);
    try {
      sniNotifier.value = cleanSni;
      ttlNotifier.value = ttl;
      final adv = prevAdv.copyWith(
        decoyHex: cleanHex,
        fragmentLength: cleanLen,
        fragmentInterval: cleanInt,
      );
      advNotifier.value = adv;
      _sniController.text = cleanSni;
      _ttlController.text = ttl > 0 ? '$ttl' : '';
      _hexController.text = cleanHex;
      _fragLenController.text = cleanLen;
      _fragIntController.text = cleanInt;
      final applied = await ref
          .read(setupActionProvider.notifier)
          .applyPresetAndSyncTunnel();
      if (!applied) {
        rollback();
        if (mounted) {
          dialogs.showBanner(l.configApplyFailedTip, level: BannerLevel.error);
        }
        return;
      }
      if (!mounted) return;
      unawaited(_refreshReadout());
      if (cleanSni.isEmpty && ttl == 0 && adv.isDefault) {
        dialogs.showBanner(l.decoyManualClearedTip);
      } else if (method != 'hex' &&
          cleanSni.isEmpty &&
          ttl > 0 &&
          !ref.read(autoDecoySniProvider)) {
        dialogs.showBanner(l.decoyTtlNeedsSniTip, level: BannerLevel.warning);
      } else {
        dialogs.showBanner(l.decoyManualAppliedTip, level: BannerLevel.success);
      }
    } catch (e) {
      rollback();
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _selectDecoyMethod(String method) async {
    if (_busy) return;
    final l = context.appLocalizations;
    final cleanMethod = sanitizeDecoyMethod(method);
    final methodNotifier = ref.read(decoyMethodProvider.notifier);
    final advNotifier = ref.read(dpiAdvancedConfigProvider.notifier);
    final prevMethod = methodNotifier.value;
    final prevAdv = advNotifier.value;
    var nextAdv = prevAdv;
    if (cleanMethod == 'hex') {
      final existingHex = sanitizeDecoyHex(
        _hexController.text.trim().isNotEmpty
            ? _hexController.text
            : prevAdv.decoyHex,
      );
      if (existingHex.length < 12) {
        dialogs.showBanner(l.dpiHexInvalidTip, level: BannerLevel.warning);
        return;
      }
      nextAdv = prevAdv.copyWith(decoyHex: existingHex);
    }
    setState(() => _busy = true);
    try {
      if (nextAdv != prevAdv) advNotifier.value = nextAdv;
      methodNotifier.value = cleanMethod;
      await _syncAndRefresh(
        l.decoyManualAppliedTip,
        BannerLevel.success,
        onRollback: () {
          _safeRestore(() {
            methodNotifier.value = prevMethod;
            if (nextAdv != prevAdv) advNotifier.value = prevAdv;
          });
          if (nextAdv != prevAdv && mounted) {
            _hexController.text = prevAdv.decoyHex;
          }
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _selectDropMode(String dropMode) async {
    if (_busy) return;
    final l = context.appLocalizations;
    final advNotifier = ref.read(dpiAdvancedConfigProvider.notifier);
    final prevAdv = advNotifier.value;
    setState(() => _busy = true);
    try {
      advNotifier.value = prevAdv.copyWith(decoyDropMode: dropMode);
      await _syncAndRefresh(
        l.decoyManualAppliedTip,
        BannerLevel.success,
        onRollback: () => _safeRestore(() => advNotifier.value = prevAdv),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _decoyMethodText(AppLocalizations l, String method) {
    return switch (sanitizeDecoyMethod(method)) {
      'swap' => l.decoyMethodSwap,
      'get' => l.decoyMethodGet,
      'post' => l.decoyMethodPost,
      'hex' => l.decoyMethodHex,
      _ => l.decoyMethodHello,
    };
  }

  String _dropModeText(AppLocalizations l, String mode) {
    return switch (sanitizeDecoyDropMode(mode)) {
      'ipopt' => l.dpiDropModeIpOpt,
      'md5' => l.dpiDropModeMd5,
      _ => l.dpiDropModeAuto,
    };
  }

  Future<void> _resetManual() async {
    if (_busy) return;
    final l = context.appLocalizations;
    final sniNotifier = ref.read(customDecoySniProvider.notifier);
    final methodNotifier = ref.read(decoyMethodProvider.notifier);
    final ttlNotifier = ref.read(decoyTtlProvider.notifier);
    final advNotifier = ref.read(dpiAdvancedConfigProvider.notifier);
    final prevSni = sniNotifier.value;
    final prevMethod = methodNotifier.value;
    final prevTtl = ttlNotifier.value;
    final prevAdv = advNotifier.value;
    setState(() => _busy = true);
    try {
      _sniController.clear();
      _ttlController.clear();
      _hexController.clear();
      _fragLenController.text = defaultFragmentLength;
      _fragIntController.text = defaultFragmentInterval;
      sniNotifier.value = '';
      methodNotifier.value = defaultDecoyMethod;
      ttlNotifier.value = 0;
      advNotifier.value = const DpiAdvancedConfig();
      await _syncAndRefresh(
        l.decoyManualClearedTip,
        BannerLevel.info,
        onRollback: () {
          _safeRestore(() {
            sniNotifier.value = prevSni;
            advNotifier.value = prevAdv;
            methodNotifier.value = prevMethod;
            ttlNotifier.value = prevTtl;
          });
          if (mounted) {
            _sniController.text = prevSni;
            _ttlController.text = prevTtl > 0 ? '$prevTtl' : '';
            _hexController.text = prevAdv.decoyHex;
            _fragLenController.text = prevAdv.fragmentLength;
            _fragIntController.text = prevAdv.fragmentInterval;
          }
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _presetPill(
    BuildContext context, {
    required String label,
    required bool selected,
    required DpiFragmentPreset preset,
  }) {
    if (selected) {
      return FilledButton(
        style: ButtonStyle.from(
          minimumSize: const Size(0, 34),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        ),
        onPressed: _busy ? null : () => unawaited(_applyFragmentPreset(preset)),
        child: Text(label, style: AppTextStyle.caption1.of(context)),
      );
    }
    return OutlinedButton(
      style: ButtonStyle.from(
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      onPressed: _busy ? null : () => unawaited(_applyFragmentPreset(preset)),
      child: Text(label, style: AppTextStyle.caption1.of(context)),
    );
  }

  Widget _buildPresetRow(AppLocalizations l, DpiAdvancedConfig adv) {
    final activePreset = adv.matchingPreset;
    return GroupedSectionItem(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            l.dpiPresetRowLabel,
            style: AppTextStyle.caption1
                .of(context, emphasized: true)
                .copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _presetPill(
                context,
                label: l.dpiPresetFastMerge,
                selected: activePreset == DpiFragmentPreset.fastMerge,
                preset: DpiFragmentPreset.fastMerge,
              ),
              _presetPill(
                context,
                label: l.dpiPresetBalanced,
                selected: activePreset == DpiFragmentPreset.balanced,
                preset: DpiFragmentPreset.balanced,
              ),
              _presetPill(
                context,
                label: l.dpiPresetAggressive,
                selected: activePreset == DpiFragmentPreset.aggressive,
                preset: DpiFragmentPreset.aggressive,
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildManualFields(AppLocalizations l, String savedMethod) {
    return [
      if (savedMethod == 'hex')
        FormRow(
          title: l.dpiHexPayloadLabel,
          trailing: FormRowTextField(
            controller: _hexController,
            hintText: '1603010010...',
            autocorrect: false,
            textInputAction: TextInputAction.next,
          ),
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
      FormRow(
        title: l.decoyTtlLabel,
        trailing: FormRowTextField(
          controller: _ttlController,
          hintText: l.decoyTtlHint,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textInputAction: TextInputAction.next,
        ),
      ),
      FormRow(
        title: l.dpiFragmentLengthLabel,
        trailing: FormRowTextField(
          controller: _fragLenController,
          hintText: defaultFragmentLength,
          autocorrect: false,
          textInputAction: TextInputAction.next,
        ),
      ),
      FormRow(
        title: l.dpiFragmentIntervalLabel,
        trailing: FormRowTextField(
          controller: _fragIntController,
          hintText: defaultFragmentInterval,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => unawaited(_applyManual()),
        ),
      ),
    ];
  }

  List<Widget> _buildAdvancedItems(
    AppLocalizations l,
    String savedSni,
    String savedMethod,
    int savedTtl,
    DpiAdvancedConfig adv,
  ) {
    final colors = context.colorScheme;
    return [
      _buildPresetRow(l, adv),
      ListItem.toggle(
        leading: GlyphIcon(
          AppGlyphs.bolt,
          color: adv.rawTcpSplit ? colors.warning : null,
        ),
        title: Text(l.dpiRawTcpSplitTitle),
        subtitle: Text(l.dpiRawTcpSplitDesc),
        value: adv.rawTcpSplit,
        onChanged: _busy
            ? null
            : (value) => unawaited(_toggleRawTcpSplit(value)),
      ),
      ConfigOptionsItem<String>(
        leading: const GlyphIcon(AppGlyphs.layers),
        title: (l) => l.decoyMethodLabel,
        options: supportedDecoyMethods,
        textBuilder: (method) => _decoyMethodText(l, method),
        selector: decoyMethodProvider,
        onChanged: (_, value) => unawaited(_selectDecoyMethod(value)),
      ),
      ConfigOptionsItem<String>(
        leading: const GlyphIcon(AppGlyphs.sliders),
        title: (l) => l.dpiDropModeLabel,
        options: supportedDecoyDropModes,
        textBuilder: (mode) => _dropModeText(l, mode),
        selector: dpiAdvancedConfigProvider.select((s) => s.decoyDropMode),
        onChanged: (_, value) => unawaited(_selectDropMode(value)),
      ),
      ..._buildManualFields(l, savedMethod),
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
                savedMethod != defaultDecoyMethod ||
                !adv.isDefault)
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

  void _listenFormControllers() {
    ref.listen<String>(customDecoySniProvider, (_, next) {
      if (next != _sniController.text) _sniController.text = next;
    });
    ref.listen<int>(decoyTtlProvider, (_, next) {
      final text = next > 0 ? '$next' : '';
      if (text != _ttlController.text) _ttlController.text = text;
    });
    ref.listen<DpiAdvancedConfig>(dpiAdvancedConfigProvider, (_, next) {
      if (next.decoyHex != _hexController.text) {
        _hexController.text = next.decoyHex;
      }
      if (next.fragmentLength != _fragLenController.text) {
        _fragLenController.text = next.fragmentLength;
      }
      if (next.fragmentInterval != _fragIntController.text) {
        _fragIntController.text = next.fragmentInterval;
      }
    });
    ref.listen<String>(customSniOverrideProvider, (prev, next) {
      if (prev != next) unawaited(_refreshReadout());
    });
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
    final adv = ref.watch(dpiAdvancedConfigProvider);
    final oversizedWarning = ref.watch(sniOverrideOversizedWarningProvider);
    final profileId = ref.watch(currentProfileIdProvider);

    if (profileId != _loadedProfileId) {
      _loadedProfileId = profileId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_refreshReadout());
      });
    }
    _listenFormControllers();

    final counts = _counts;
    final summary =
        '${_decoyMethodText(l, savedMethod)}'
        '${savedSni.isNotEmpty ? ' · $savedSni' : ''}'
        '${savedTtl > 0 ? ' · TTL $savedTtl' : ''}'
        '${adv.rawTcpSplit ? ' · Raw TCP' : ''}';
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
            (autoDecoy ||
                tlsFragment ||
                savedSni.isNotEmpty ||
                adv.rawTcpSplit))
          ListItem(
            leading: GlyphIcon(AppGlyphs.warning, color: colors.warning),
            title: Text(l.customSniOversizedWarning),
          ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.sliders),
          title: Text(l.dpiAdvancedSection),
          subtitle: Text(summary, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: GlyphIcon(
            _showAdvanced ? AppGlyphs.chevronUp : AppGlyphs.chevronDown,
          ),
          onTap: () => setState(() => _showAdvanced = !_showAdvanced),
        ),
        if (_showAdvanced)
          ..._buildAdvancedItems(l, savedSni, savedMethod, savedTtl, adv),
      ],
    );
  }
}
