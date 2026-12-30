import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_text.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'carrier_plan_helpers.dart';

Future<void> showPortalAccountSheet(BuildContext context, {Profile? profile}) {
  return showNestedSheet<void>(
    context,
    builder: (_) => PortalAccountSheet(initialProfile: profile),
  );
}

class PortalAccountSheet extends ConsumerStatefulWidget {
  const PortalAccountSheet({super.key, this.initialProfile});

  final Profile? initialProfile;

  @override
  ConsumerState<PortalAccountSheet> createState() => _PortalAccountSheetState();
}

class _PortalAccountSheetState extends ConsumerState<PortalAccountSheet> {
  final TextEditingController _originController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  var _rememberLogin = false;
  var _submitting = false;
  var _refreshing = false;
  var _loadingSessions = false;
  int? _activeProfileId;
  String? _error;
  List<PortalActiveSession> _sessions = const [];

  @override
  void initState() {
    super.initState();
    _activeProfileId = widget.initialProfile?.id;
    unawaited(_hydrateFormDefaults());
  }

  @override
  void dispose() {
    _originController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Profile? _resolveTargetProfile(
    List<Profile> profiles,
    PortalAccountsLedger accounts,
    int? currentId,
  ) {
    final activeId = _activeProfileId;
    if (activeId != null) {
      final found = profiles.getProfile(activeId);
      if (found != null) return found;
    }
    if (widget.initialProfile case final initial?) {
      return profiles.getProfile(initial.id) ?? initial;
    }
    if (currentId != null) {
      final current = profiles.getProfile(currentId);
      if (current != null && accounts[current.id] != null) {
        return current;
      }
    }
    for (final profile in profiles) {
      if (accounts[profile.id] != null) {
        return profile;
      }
    }
    if (currentId != null) {
      return profiles.getProfile(currentId);
    }
    return profiles.firstOrNull;
  }

  Future<void> _clearSavedCredentials() async {
    await preferences.setPortalRememberLogin(false);
    await preferences.setPortalSavedOrigin(null);
    await preferences.setPortalSavedEmail(null);
    await preferences.clearLegacyPortalSavedPassword();
  }

  Future<void> _hydrateFormDefaults() async {
    try {
      await preferences.clearLegacyPortalSavedPassword();
      final remember = await preferences.getPortalRememberLogin();
      final savedOrigin = await preferences.getPortalSavedOrigin();
      final savedEmail = await preferences.getPortalSavedEmail();
      if (!mounted) return;
      final profiles = ref.read(profilesProvider);
      final accounts = ref.read(portalAccountsProvider);
      final currentId = ref.read(currentProfileIdProvider);
      final target = _resolveTargetProfile(profiles, accounts, currentId);
      final binding = target == null ? null : accounts[target.id];
      final origin =
          binding?.origin ??
          (remember ? savedOrigin : null) ??
          (target != null ? derivePortalOrigin(target.url) : null) ??
          '';
      final email = binding?.email ?? (remember ? savedEmail : null) ?? '';
      setState(() {
        _rememberLogin = remember;
        if (_originController.text.isEmpty && origin.isNotEmpty) {
          _originController.text = origin;
        }
        if (_emailController.text.isEmpty && email.isNotEmpty) {
          _emailController.text = email;
        }
        _passwordController.clear();
      });
      if (target != null && binding != null && !binding.authExpired) {
        unawaited(_loadActiveSessions(target.id, binding));
      }
    } catch (error) {
      commonPrint.log(
        'hydrateFormDefaults failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
    }
  }

  Future<void> _setRememberLogin(bool enabled) async {
    final previous = _rememberLogin;
    setState(() => _rememberLogin = enabled);
    try {
      if (!enabled) {
        await _clearSavedCredentials();
        return;
      }
      await preferences.setPortalRememberLogin(true);
      final origin = derivePortalOrigin(_originController.text);
      final email = _emailController.text.trim();
      if (origin != null) {
        await preferences.setPortalSavedOrigin(origin);
      }
      if (email.isNotEmpty) {
        await preferences.setPortalSavedEmail(email);
      }
      await preferences.clearLegacyPortalSavedPassword();
    } catch (e) {
      if (mounted) {
        setState(() => _rememberLogin = previous);
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    }
  }

  Future<void> _loadActiveSessions(
    int profileId,
    PortalAccountBinding binding,
  ) async {
    if (_loadingSessions) return;
    setState(() => _loadingSessions = true);
    try {
      final sessions = await ref
          .read(portalApiClientProvider)
          .fetchActiveSessions(
            origin: binding.origin,
            authToken: binding.authToken,
          );
      if (!mounted) return;
      setState(() => _sessions = sessions);
    } on PortalAuthExpiredException {
      if (!mounted) return;
      ref
          .read(portalAccountsProvider.notifier)
          .setBinding(profileId, binding.copyWith(authExpired: true));
      setState(() => _sessions = const []);
    } catch (error) {
      commonPrint.log(
        'loadActiveSessions failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
    } finally {
      if (mounted) {
        setState(() => _loadingSessions = false);
      }
    }
  }

  Future<void> _submitLogin(Profile? target) async {
    if (_submitting) return;
    final l = context.appLocalizations;
    final origin = derivePortalOrigin(_originController.text);
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (origin == null) {
      setState(() => _error = l.portalInvalidUrl);
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = l.portalInvalidEmail);
      return;
    }
    if (password.isEmpty) {
      setState(() => _error = l.emptyTip(l.portalPasswordLabel));
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(profilesActionProvider.notifier)
          .loginAndSyncPortalAccount(
            origin: origin,
            email: email,
            password: password,
            existingProfile: target,
          );
      if (_rememberLogin) {
        await preferences.setPortalRememberLogin(true);
        await preferences.setPortalSavedOrigin(origin);
        await preferences.setPortalSavedEmail(email);
        await preferences.clearLegacyPortalSavedPassword();
      } else {
        await _clearSavedCredentials();
      }
      _passwordController.clear();
      if (!mounted) return;
      final synced = result.profile;
      setState(() {
        _activeProfileId = synced?.id ?? _activeProfileId;
      });
      if (synced == null && (result.snapshot.subscribeUrl?.isEmpty ?? true)) {
        dialogs.showBanner(l.portalNoUrlReturned, level: BannerLevel.warning);
      } else {
        dialogs.showBanner(l.portalConnectedTip, level: BannerLevel.success);
      }
      final binding = synced == null
          ? null
          : ref.read(portalAccountsProvider)[synced.id];
      if (synced != null && binding != null && !binding.authExpired) {
        unawaited(_loadActiveSessions(synced.id, binding));
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = compactError(error));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _refreshStatus(
    Profile target,
    PortalAccountBinding binding,
  ) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await ref
          .read(profilesActionProvider.notifier)
          .refreshPortalStatus(target, force: true);
      if (!mounted) return;
      final updated = ref.read(portalAccountsProvider)[target.id];
      if (updated != null && !updated.authExpired) {
        await _loadActiveSessions(target.id, updated);
      }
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

  Future<void> _disconnect(Profile target) async {
    final l = context.appLocalizations;
    try {
      ref
          .read(profilesActionProvider.notifier)
          .disconnectPortalAccount(target.id);
      await _clearSavedCredentials();
      if (!mounted) return;
      _originController.clear();
      _emailController.clear();
      _passwordController.clear();
      setState(() {
        _rememberLogin = false;
        _sessions = const [];
        _error = null;
      });
      dialogs.showBanner(l.portalDisconnectedTip);
    } catch (e) {
      if (mounted) {
        dialogs.showBanner(compactError(e), level: BannerLevel.error);
      }
    }
  }

  Widget _buildOverviewSection(
    BuildContext context, {
    required Profile target,
    required PortalAccountBinding binding,
    required SubscriptionDeviceMeta? meta,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final summary = summarizeDataPlan(target.subscriptionInfo);
    final subUrl = target.url.trim();

    return generateSection(
      title: l.portalConnectedAs(binding.email),
      items: [
        if (binding.authExpired)
          ListItem(
            leading: GlyphIcon(AppGlyphs.warning, color: colors.warning),
            title: Text(l.portalSessionExpired),
          ),
        if (meta?.planName case final planName?)
          DetailRow.text(title: l.portalPlanName, value: planName),
        if (summary != null && summary.hasQuota)
          DecorationListItem(
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              children: [
                Flexible(
                  child: Text(
                    '${summary.usedBytes.traffic.show} / '
                    '${summary.totalBytes.traffic.show}',
                    style: AppTextStyle.subheadline
                        .of(context, emphasized: true)
                        .toTabular,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${(summary.usageRatio * 100).round()}%',
                  style: AppTextStyle.footnote
                      .of(context, emphasized: true)
                      .toTabular,
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(
                minHeight: 6,
                value: summary.usageRatio,
                backgroundColor: colors.primary.opacity15,
              ),
            ),
          ),
        if (summary != null)
          DetailRow.text(
            title: l.dataPlanCountdownLabel,
            value: formatDataPlanCountdown(l, summary),
          ),
        if (meta != null && meta.hasCounts)
          DetailRow.text(
            title: l.portalDevicesLabel,
            value: meta.badgeLabel ?? '-',
          ),
        if (meta?.resetDay case final resetDay?)
          DetailRow.text(
            title: l.portalResetDayLabel,
            value: l.portalResetDayValue(resetDay),
          ),
        ListItem(
          leading: _refreshing
              ? const ActivityIndicator(size: 18)
              : const GlyphIcon(AppGlyphs.refresh),
          title: Text(l.portalRefreshSync),
          onTap: _refreshing
              ? null
              : () => unawaited(_refreshStatus(target, binding)),
        ),
        if (subUrl.isNotEmpty)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.copy),
            title: Text(l.portalCopySubLink),
            onTap: () => dialogs.copy(subUrl),
          ),
      ],
    );
  }

  Widget _buildSessionsSection(BuildContext context, {required bool hideIp}) {
    final l = context.appLocalizations;
    return generateSection(
      title: l.portalActiveSessionsTitle(_sessions.length),
      items: [
        if (_loadingSessions && _sessions.isEmpty)
          const ListItem(
            leading: ActivityIndicator(size: 18),
            title: SkeletonText(width: 140),
          )
        else if (_sessions.isEmpty)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.devices),
            title: Text(l.portalNoActiveSessions),
          )
        else
          for (final session in _sessions)
            ListItem(
              leading: const GlyphIcon(AppGlyphs.devices),
              title: Text(session.ua),
              subtitle: session.ip == '-'
                  ? null
                  : Text(hideIp ? IpQualityText.mask : session.ip),
            ),
      ],
    );
  }

  Widget _buildShortcutsSection(
    BuildContext context,
    PortalAccountBinding binding,
  ) {
    final l = context.appLocalizations;
    final links = <(String, String)>[
      (l.portalOpenPlans, '${binding.origin}/#/plan'),
      (l.portalOpenOrders, '${binding.origin}/#/order'),
      (l.portalOpenInvite, '${binding.origin}/#/invite'),
      (l.portalOpenTickets, '${binding.origin}/#/ticket'),
    ];
    return generateSection(
      title: l.portalQuickActions,
      items: [
        for (final (label, url) in links)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.openExternal),
            title: Text(label),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: () => unawaited(dialogs.openUrl(url)),
          ),
      ],
    );
  }

  Widget _buildLoginSection(
    BuildContext context, {
    required Profile? target,
    required bool hasBinding,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ErrorBanner(message: _error),
        generateSection(
          title: l.portalAccountSync,
          footer: l.portalSecurityFooter,
          last: true,
          items: [
            FormRow(
              title: l.portalOriginLabel,
              trailing: FormRowTextField(
                controller: _originController,
                hintText: 'https://portal.example.com',
                keyboardType: TextInputType.url,
                autocorrect: false,
              ),
            ),
            FormRow(
              title: l.portalEmailLabel,
              trailing: FormRowTextField(
                controller: _emailController,
                hintText: 'user@example.com',
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
              ),
            ),
            FormRow(
              title: l.portalPasswordLabel,
              trailing: FormRowSecretTextField(
                controller: _passwordController,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => unawaited(_submitLogin(target)),
              ),
            ),
            ListItem.toggle(
              leading: const GlyphIcon(AppGlyphs.key),
              title: Text(l.portalRememberLogin),
              subtitle: Text(l.portalRememberLoginDesc),
              value: _rememberLogin,
              onChanged: (value) => unawaited(_setRememberLogin(value)),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: FilledButton.icon(
            style: ButtonStyle.from(minimumSize: const Size(64, 44)),
            onPressed: _submitting
                ? null
                : () => unawaited(_submitLogin(target)),
            icon: _submitting
                ? const ActivityIndicator(size: 16)
                : const GlyphIcon(AppGlyphs.account, fill: 1),
            label: Text(_submitting ? l.portalSigningIn : l.portalSignInSync),
          ),
        ),
        if (hasBinding && target != null)
          generateSection(
            last: true,
            items: [
              ListItem(
                leading: GlyphIcon(AppGlyphs.close, color: colors.error),
                title: Text(
                  l.portalDisconnect,
                  style: AppTextStyle.body
                      .of(context)
                      .copyWith(color: colors.error),
                ),
                onTap: _submitting
                    ? null
                    : () => unawaited(_disconnect(target)),
              ),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final profiles = ref.watch(profilesProvider);
    final accounts = ref.watch(portalAccountsProvider);
    final currentId = ref.watch(currentProfileIdProvider);
    final hideIp = ref.watch(
      appSettingProvider.select((state) => state.hideIp),
    );
    final target = _resolveTargetProfile(profiles, accounts, currentId);
    final binding = target == null ? null : accounts[target.id];
    final meta = target == null
        ? null
        : ref.watch(subscriptionInsightsProvider.select((s) => s[target.id]));

    return Scaffold(
      title: l.portalAccountTitle,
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
                  if (target != null && binding != null) ...[
                    _buildOverviewSection(
                      context,
                      target: target,
                      binding: binding,
                      meta: meta,
                    ),
                    _buildSessionsSection(context, hideIp: hideIp),
                    _buildShortcutsSection(context, binding),
                  ],
                  _buildLoginSection(
                    context,
                    target: target,
                    hasBinding: target != null && binding != null,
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
