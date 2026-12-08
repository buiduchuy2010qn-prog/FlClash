import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  final _originController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _rememberLogin = false;
  bool _submitting = false;
  bool _refreshing = false;
  bool _loadingSessions = false;
  String? _errorText;
  List<PortalActiveSession> _sessions = const [];
  int? _sessionsProfileId;

  @override
  void initState() {
    super.initState();
    unawaited(_hydrateFormDefaults());
  }

  Future<void> _hydrateFormDefaults() async {
    final target = _resolveTargetProfile();
    final binding = target != null
        ? ref.read(portalAccountsProvider)[target.id]
        : null;
    final remembered = await preferences.getPortalRememberLogin();
    final savedOrigin = await preferences.getPortalSavedOrigin();
    final savedEmail = await preferences.getPortalSavedEmail();
    // Purge any legacy plaintext password stored by earlier builds; passwords
    // are handled via OS AutofillGroup and scoped session tokens only.
    if ((await preferences.getPortalSavedPassword()) != null) {
      await preferences.setPortalSavedPassword(null);
    }
    if (!mounted) return;
    setState(() {
      _rememberLogin = remembered;
      _originController.text =
          binding?.origin ??
          (savedOrigin?.isNotEmpty == true
              ? savedOrigin!
              : derivePortalOrigin(target?.url) ?? '');
      _emailController.text =
          binding?.email ?? (savedEmail?.isNotEmpty == true ? savedEmail! : '');
      _passwordController.text = '';
    });
    if (target != null && binding != null && !binding.authExpired) {
      unawaited(_loadSessions(target, binding));
    }
  }

  Future<void> _clearSavedPortalCredentials() async {
    await preferences.setPortalRememberLogin(false);
    await preferences.setPortalSavedOrigin(null);
    await preferences.setPortalSavedEmail(null);
    await preferences.setPortalSavedPassword(null);
  }

  @override
  void dispose() {
    _originController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Profile? _resolveTargetProfile() {
    if (widget.initialProfile != null) {
      return ref.read(profilesProvider).getProfile(widget.initialProfile!.id) ??
          widget.initialProfile;
    }
    final current = ref.read(currentProfileProvider);
    if (current != null) return current;
    final profiles = ref.read(profilesProvider);
    final bindings = ref.read(portalAccountsProvider);
    for (final item in profiles) {
      if (bindings[item.id] != null) return item;
    }
    return profiles.firstOrNull;
  }

  Future<void> _loadSessions(
    Profile profile,
    PortalAccountBinding binding,
  ) async {
    if (_loadingSessions) return;
    setState(() {
      _loadingSessions = true;
      _sessionsProfileId = profile.id;
    });
    try {
      final list = await request.fetchPlanPortalActiveSessions(
        origin: binding.origin,
        authToken: binding.authToken,
      );
      if (!mounted) return;
      setState(() => _sessions = list);
    } on PortalAuthExpiredException {
      if (!mounted) return;
      ref
          .read(portalAccountsProvider.notifier)
          .setBinding(profile.id, binding.copyWith(authExpired: true));
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _loadingSessions = false);
      }
    }
  }

  Future<void> _submitLogin() async {
    if (_submitting) return;
    final l = context.appLocalizations;
    final origin = derivePortalOrigin(_originController.text.trim());
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (origin == null) {
      setState(() => _errorText = l.portalInvalidUrl);
      return;
    }
    if (!email.contains('@')) {
      setState(() => _errorText = l.portalInvalidEmail);
      return;
    }
    if (password.isEmpty) {
      setState(() => _errorText = l.emptyTip(l.portalPasswordLabel));
      return;
    }
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      final result = await ref
          .read(profilesActionProvider.notifier)
          .loginAndSyncPortalAccount(
            origin: origin,
            email: email,
            password: password,
            existingProfile: widget.initialProfile,
          );
      await preferences.setPortalRememberLogin(_rememberLogin);
      await preferences.setPortalSavedPassword(null);
      if (_rememberLogin) {
        await preferences.setPortalSavedOrigin(origin);
        await preferences.setPortalSavedEmail(email);
      } else {
        await preferences.setPortalSavedOrigin(null);
        await preferences.setPortalSavedEmail(null);
      }
      if (!mounted) return;
      if (result.profile == null) {
        dialogs.showBanner(l.portalNoUrlReturned, level: BannerLevel.warning);
      } else {
        dialogs.showBanner(l.portalConnectedTip, level: BannerLevel.success);
        final binding = ref.read(portalAccountsProvider)[result.profile!.id];
        if (binding != null) {
          unawaited(_loadSessions(result.profile!, binding));
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorText = compactError(e));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _refreshBound(
    Profile profile,
    PortalAccountBinding binding,
  ) async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await ref
          .read(profilesActionProvider.notifier)
          .refreshPortalStatus(profile, force: true);
      if (mounted) {
        final refreshedBinding =
            ref.read(portalAccountsProvider)[profile.id] ?? binding;
        await _loadSessions(profile, refreshedBinding);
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
    final colors = context.colorScheme;
    final profiles = ref.watch(profilesProvider);
    final currentId = ref.watch(currentProfileIdProvider);
    final bindings = ref.watch(portalAccountsProvider);
    final insights = ref.watch(subscriptionInsightsProvider);

    Profile? target = widget.initialProfile != null
        ? profiles.getProfile(widget.initialProfile!.id)
        : (currentId != null ? profiles.getProfile(currentId) : null);
    target ??= profiles.firstOrNull;

    final binding = target != null ? bindings[target.id] : null;
    final meta = target != null ? insights[target.id] : null;
    final isConnected = binding != null && !binding.authExpired;

    if (target != null &&
        binding != null &&
        !binding.authExpired &&
        _sessionsProfileId != target.id &&
        !_loadingSessions) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_loadingSessions) {
          unawaited(_loadSessions(target!, binding));
        }
      });
    }

    final subInfo = target?.subscriptionInfo;
    final usedBytes = subInfo == null ? 0 : (subInfo.upload + subInfo.download);
    final totalBytes = subInfo?.total ?? 0;
    final ratio = totalBytes > 0
        ? (usedBytes / totalBytes).clamp(0.0, 1.0)
        : 0.0;
    final remainingBytes = totalBytes > usedBytes ? totalBytes - usedBytes : 0;

    return Scaffold(
      title: l.portalAccountTitle,
      iconActions: [
        if (target != null && binding != null)
          IconButtonData(
            glyph: AppGlyphs.refresh,
            tooltip: l.portalRefreshSync,
            isLoading: _refreshing || _loadingSessions,
            onPressed: (_refreshing || _loadingSessions)
                ? null
                : () => unawaited(_refreshBound(target!, binding)),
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
                  if (target != null && isConnected) ...[
                    generateSection(
                      title: target.realLabel,
                      items: [
                        DetailRow(
                          title: l.portalEmailLabel,
                          value: Text(binding.email),
                        ),
                        if (meta?.planName != null)
                          DetailRow(
                            title: l.planName,
                            value: Text(meta!.planName!),
                          ),
                        if (totalBytes > 0) ...[
                          GroupedSectionItem(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        l.portalQuotaUsed,
                                        style: AppTextStyle.footnote.of(
                                          context,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${usedBytes.traffic.show} / ${totalBytes.traffic.show}',
                                      style: AppTextStyle.footnote.of(
                                        context,
                                        emphasized: true,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  height: 8,
                                  width: double.infinity,
                                  decoration: ShapeDecoration(
                                    color: colors.surfaceContainerHighest,
                                    shape: AppShape.all(4),
                                  ),
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: ratio,
                                    child: DecoratedBox(
                                      decoration: ShapeDecoration(
                                        color: ratio > 0.85
                                            ? colors.warning
                                            : colors.primary,
                                        shape: AppShape.all(4),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${l.portalQuotaRemaining}: ${remainingBytes.traffic.show}',
                                  style: AppTextStyle.caption1.of(context),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (meta?.deviceLimit != null ||
                            meta?.onlineDevices != null)
                          DetailRow(
                            title: l.portalDevicesLabel,
                            value: Text(
                              '${meta?.onlineDevices ?? '?'} / ${meta?.deviceLimit ?? '∞'}',
                            ),
                          ),
                        if (meta?.resetDay != null && meta!.resetDay! > 0)
                          DetailRow(
                            title: l.portalQuotaResetDay,
                            value: Text(l.portalResetDayValue(meta.resetDay!)),
                          ),
                        if (target.url.isNotEmpty)
                          ListItem(
                            leading: const GlyphIcon(AppGlyphs.copy),
                            title: Text(l.portalCopySubLink),
                            trailing: const GlyphIcon(AppGlyphs.chevronForward),
                            onTap: () => unawaited(() async {
                              await Clipboard.setData(
                                ClipboardData(text: target!.url),
                              );
                              if (!context.mounted) return;
                              dialogs.showBanner(
                                l.portalSubLinkCopied,
                                level: BannerLevel.success,
                              );
                            }()),
                          ),
                        ListItem(
                          leading: GlyphIcon(
                            AppGlyphs.close,
                            color: colors.error,
                          ),
                          title: Text(
                            l.portalDisconnect,
                            style: AppTextStyle.body
                                .of(context)
                                .copyWith(color: colors.error),
                          ),
                          onTap: () {
                            ref
                                .read(profilesActionProvider.notifier)
                                .disconnectPortalAccount(target!.id);
                            unawaited(_clearSavedPortalCredentials());
                            setState(() {
                              _sessions = const [];
                              _sessionsProfileId = null;
                              _rememberLogin = false;
                              _passwordController.clear();
                            });
                            dialogs.showBanner(l.portalDisconnectedTip);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: infoSectionSpacing),
                    generateSection(
                      title: l.portalActiveSessionsTitle(_sessions.length),
                      items: _sessions.isEmpty
                          ? [
                              ListItem(
                                leading: _loadingSessions
                                    ? const ActivityIndicator(size: 18)
                                    : const GlyphIcon(AppGlyphs.devices),
                                title: Text(l.portalNoActiveSessions),
                              ),
                            ]
                          : [
                              for (final session in _sessions.take(10))
                                ListItem(
                                  leading: const GlyphIcon(AppGlyphs.devices),
                                  title: Text(session.ip),
                                  subtitle: Text(
                                    session.ua,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                    ),
                    const SizedBox(height: infoSectionSpacing),
                    generateSection(
                      title: l.portalQuickActions,
                      items: [
                        for (final (glyph, title, fragment) in [
                          (AppGlyphs.star, l.portalOpenPlans, '/#/plan'),
                          (AppGlyphs.resources, l.portalOpenOrders, '/#/order'),
                          (AppGlyphs.account, l.portalOpenInvite, '/#/invite'),
                          (AppGlyphs.info, l.portalOpenTickets, '/#/ticket'),
                        ])
                          ListItem(
                            leading: GlyphIcon(glyph),
                            title: Text(title),
                            trailing: const GlyphIcon(AppGlyphs.openExternal),
                            onTap: () => unawaited(
                              dialogs.openUrl('${binding.origin}$fragment'),
                            ),
                          ),
                      ],
                    ),
                  ] else ...[
                    if (binding?.authExpired == true) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          l.portalSessionExpired,
                          style: AppTextStyle.footnote
                              .of(context, emphasized: true)
                              .copyWith(color: colors.warning),
                        ),
                      ),
                    ],
                    AutofillGroup(
                      child: generateSection(
                        title: l.portalAccountSync,
                        items: [
                          FormRow(
                            title: l.portalOriginLabel,
                            trailing: FormRowTextField(
                              controller: _originController,
                              hintText: 'https://example.com',
                              keyboardType: TextInputType.url,
                              autofillHints: const [AutofillHints.url],
                              autocorrect: false,
                            ),
                          ),
                          FormRow(
                            title: l.portalEmailLabel,
                            trailing: FormRowTextField(
                              controller: _emailController,
                              hintText: 'name@example.com',
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              autocorrect: false,
                            ),
                          ),
                          FormRow(
                            title: l.portalPasswordLabel,
                            trailing: FormRowSecretTextField(
                              controller: _passwordController,
                              hintText: l.required,
                              autofillHints: const [AutofillHints.password],
                            ),
                          ),
                          ListItem.toggle(
                            title: Text(l.portalRememberLogin),
                            subtitle: Text(l.portalRememberLoginDesc),
                            value: _rememberLogin,
                            onChanged: (value) {
                              setState(() => _rememberLogin = value);
                              if (!value) {
                                unawaited(_clearSavedPortalCredentials());
                              }
                            },
                          ),
                        ],
                        footer: l.portalSecurityFooter,
                      ),
                    ),
                    if (_errorText != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorText!,
                        style: AppTextStyle.footnote
                            .of(context)
                            .copyWith(color: colors.error),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _submitting
                            ? null
                            : () => unawaited(_submitLogin()),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_submitting)
                              const ActivityIndicator(size: 16)
                            else
                              const GlyphIcon(AppGlyphs.account, fill: 1),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _submitting
                                    ? l.portalSigningIn
                                    : l.portalSignInSync,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
