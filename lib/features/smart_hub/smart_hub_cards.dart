import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/usage/usage.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bank_privacy_sheet.dart';
import 'carrier_plan_sheet.dart';
import 'leak_check_sheet.dart';
import 'portal_account_sheet.dart';
import 'portal_connect_sheet.dart';
import 'profile_security_sheet.dart';
import 'speedtest_sheet.dart';
import 'tether_hub_sheet.dart';

class SmartHubSniOverrideSection extends ConsumerStatefulWidget {
  const SmartHubSniOverrideSection({super.key});

  @override
  ConsumerState<SmartHubSniOverrideSection> createState() =>
      _SmartHubSniOverrideSectionState();
}

class _SmartHubSniOverrideSectionState
    extends ConsumerState<SmartHubSniOverrideSection> {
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
    setState(() => _applying = true);
    try {
      ref.read(customSniOverrideProvider.notifier).value = clean;
      _controller.text = clean;
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      dialogs.showBanner(
        clean.isEmpty ? l.customSniClearedTip : l.customSniAppliedTip(clean),
        level: BannerLevel.success,
      );
    } finally {
      if (mounted) {
        setState(() => _applying = false);
      }
    }
  }

  Future<void> _clearSni() async {
    if (_applying) return;
    final l = context.appLocalizations;
    setState(() => _applying = true);
    try {
      _controller.clear();
      ref.read(customSniOverrideProvider.notifier).value = '';
      await ref.read(setupActionProvider.notifier).applyPresetAndSyncTunnel();
      if (!mounted) return;
      dialogs.showBanner(l.customSniClearedTip);
    } finally {
      if (mounted) {
        setState(() => _applying = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final savedSni = ref.watch(customSniOverrideProvider);
    final oversizedWarning = ref.watch(sniOverrideOversizedWarningProvider);

    ref.listen<String>(customSniOverrideProvider, (previous, next) {
      if (next != _controller.text) {
        _controller.text = next;
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        generateSection(
          title: l.customSniSection,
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

class SmartHubQuickActionsSection extends ConsumerWidget {
  const SmartHubQuickActionsSection({
    super.key,
    required this.profile,
    this.showBankPrivacy,
  });

  final Profile? profile;
  final bool? showBankPrivacy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final current = profile;
    final includeBankPrivacy = showBankPrivacy ?? system.isAndroid;
    final securityReport = current == null
        ? null
        : ref.watch(profileSecurityProvider.select((s) => s[current.id]));
    final binding = current == null
        ? null
        : ref.watch(portalAccountsProvider.select((s) => s[current.id]));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        generateSection(
          title: l.smartDiagnosticsSection,
          items: [
            ListItem(
              leading: const GlyphIcon(AppGlyphs.dataUsage),
              title: Text(l.traffic),
              subtitle: Text(l.dataPlanOpenUsageDesc),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () => showUsageSheet(context),
            ),
            if (current != null)
              buildProfileSecurityAuditItem(
                context: context,
                ref: ref,
                profile: current,
                securityReport: securityReport,
              ),
            ListItem(
              leading: const GlyphIcon(AppGlyphs.speed),
              title: Text(l.speedtestTitle),
              subtitle: Text(l.speedtestSubtitle),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () => unawaited(showSpeedtestSheet(context)),
            ),
            ListItem(
              leading: const GlyphIcon(AppGlyphs.radar),
              title: Text(l.leakCheckTitle),
              subtitle: Text(l.leakCheckDesc),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () => unawaited(showLeakCheckSheet(context)),
            ),
            ListItem(
              leading: const GlyphIcon(AppGlyphs.wifi),
              title: Text(l.tetherHubTitle),
              subtitle: Text(l.tetherHubSubtitle),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () => unawaited(showTetherHubSheet(context)),
            ),
            if (includeBankPrivacy)
              ListItem(
                leading: const GlyphIcon(AppGlyphs.lock),
                title: Text(l.bankPrivacyTitle),
                subtitle: Text(l.bankPrivacySubtitle),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onTap: () => unawaited(showBankPrivacySheet(context)),
              ),
          ],
        ),
        generateSection(
          title: l.smartAccountSection,
          last: true,
          items: [
            ListItem(
              leading: const GlyphIcon(AppGlyphs.clock),
              title: Text(l.dataPlanTitle),
              subtitle: Text(l.dataPlanSubtitle),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () {
                unawaited(showCarrierPlanSheet(context, profile: current));
              },
            ),
            ListItem(
              leading: const GlyphIcon(AppGlyphs.account),
              title: Text(l.portalAccountTitle),
              subtitle: Text(
                binding != null
                    ? l.portalConnectedAs(binding.email)
                    : l.portalAccountSubtitle,
              ),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () {
                unawaited(showPortalAccountSheet(context, profile: current));
              },
            ),
            if (current != null && binding == null)
              ListItem(
                leading: const GlyphIcon(AppGlyphs.link),
                title: Text(l.portalAccountSync),
                subtitle: Text(l.portalConnectSubtitle),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onTap: () {
                  unawaited(showPortalConnectSheet(context, current));
                },
              ),
          ],
        ),
      ],
    );
  }
}
