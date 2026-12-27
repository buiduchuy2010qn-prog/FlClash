import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CarrierSniOverrideSection extends ConsumerStatefulWidget {
  const CarrierSniOverrideSection({super.key});

  @override
  ConsumerState<CarrierSniOverrideSection> createState() =>
      _CarrierSniOverrideSectionState();
}

class _CarrierSniOverrideSectionState
    extends ConsumerState<CarrierSniOverrideSection> {
  late final TextEditingController _controller;
  var _applying = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(customSniOverrideProvider),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _applySni() async {
    if (_applying) return;
    final l = context.appLocalizations;
    final raw = _controller.text.trim();
    final clean = sanitizeSniOverrideHost(raw);
    if (raw.isNotEmpty && clean.isEmpty) {
      dialogs.showBanner(l.customSniInvalidTip, level: BannerLevel.warning);
      return;
    }
    final sniNotifier = ref.read(customSniOverrideProvider.notifier);
    final previous = ref.read(customSniOverrideProvider);
    setState(() => _applying = true);
    try {
      sniNotifier.value = clean;
      _controller.text = clean;
      final applied = await ref
          .read(setupActionProvider.notifier)
          .applyPresetAndSyncTunnel();
      if (!applied) {
        try {
          sniNotifier.value = previous;
        } on StateError {
          // Container disposed while tunnel sync was in flight.
        }
        if (!mounted) return;
        _controller.text = previous;
        dialogs.showBanner(l.configApplyFailedTip, level: BannerLevel.error);
        return;
      }
      if (!mounted) return;
      dialogs.showBanner(
        clean.isEmpty ? l.customSniClearedTip : l.customSniAppliedTip(clean),
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  Future<void> _clearSni() async {
    if (_applying) return;
    final l = context.appLocalizations;
    final sniNotifier = ref.read(customSniOverrideProvider.notifier);
    final previous = ref.read(customSniOverrideProvider);
    setState(() => _applying = true);
    try {
      _controller.clear();
      sniNotifier.value = '';
      final applied = await ref
          .read(setupActionProvider.notifier)
          .applyPresetAndSyncTunnel();
      if (!applied) {
        try {
          sniNotifier.value = previous;
        } on StateError {
          // Container disposed while tunnel sync was in flight.
        }
        if (!mounted) return;
        _controller.text = previous;
        dialogs.showBanner(l.configApplyFailedTip, level: BannerLevel.error);
        return;
      }
      if (!mounted) return;
      dialogs.showBanner(l.customSniClearedTip);
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final savedSni = ref.watch(customSniOverrideProvider);
    final oversizedWarning = ref.watch(sniOverrideOversizedWarningProvider);

    ref.listen<String>(customSniOverrideProvider, (_, next) {
      if (next != _controller.text) _controller.text = next;
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        generateSection(
          title: l.customSniSection,
          footer: l.realSniOverrideHint,
          last: true,
          items: [
            FormRow(
              title: l.customSniHostLabel,
              trailing: FormRowTextField(
                controller: _controller,
                hintText: 'cdn.example.com',
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => unawaited(_applySni()),
              ),
            ),
            if (oversizedWarning)
              ListItem(
                leading: GlyphIcon(AppGlyphs.warning, color: colors.warning),
                title: Text(l.customSniOversizedWarning),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: FilledButton(
                  style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                  onPressed: _applying ? null : () => unawaited(_applySni()),
                  child: Text(l.customSniApply),
                ),
              ),
              if (savedSni.isNotEmpty)
                OutlinedButton(
                  style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                  onPressed: _applying ? null : () => unawaited(_clearSni()),
                  child: Text(l.customSniClear),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
