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

Future<bool?> showPortalConnectSheet(BuildContext context, Profile profile) {
  return showNestedSheet<bool>(
    context,
    builder: (_) => PortalConnectSheet(profile: profile),
  );
}

class PortalConnectSheet extends ConsumerStatefulWidget {
  const PortalConnectSheet({super.key, required this.profile});

  final Profile profile;

  @override
  ConsumerState<PortalConnectSheet> createState() => _PortalConnectSheetState();
}

class _PortalConnectSheetState extends ConsumerState<PortalConnectSheet> {
  late final TextEditingController _originController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  var _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(portalAccountsProvider)[widget.profile.id];
    final derived =
        existing?.origin ?? derivePortalOrigin(widget.profile.url) ?? '';
    _originController = TextEditingController(text: derived);
    _emailController = TextEditingController(text: existing?.email ?? '');
    _passwordController = TextEditingController();
    unawaited(preferences.clearLegacyPortalSavedPassword());
  }

  @override
  void dispose() {
    _originController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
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
      await ref
          .read(profilesActionProvider.notifier)
          .connectPortalAccount(
            profile: widget.profile,
            origin: origin,
            email: email,
            password: password,
          );
      _passwordController.clear();
      if (!mounted) return;
      dialogs.showBanner(l.portalConnectedTip, level: BannerLevel.success);
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = compactError(error));
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _disconnect() async {
    final l = context.appLocalizations;
    ref
        .read(profilesActionProvider.notifier)
        .disconnectPortalAccount(widget.profile.id);
    await preferences.setPortalRememberLogin(false);
    await preferences.setPortalSavedOrigin(null);
    await preferences.setPortalSavedEmail(null);
    await preferences.clearLegacyPortalSavedPassword();
    _passwordController.clear();
    if (!mounted) return;
    dialogs.showBanner(l.portalDisconnectedTip);
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final existing = ref.watch(
      portalAccountsProvider.select((s) => s[widget.profile.id]),
    );

    return FormPage(
      title: l.portalAccountSync,
      saveLabel: l.portalSignInSync,
      saving: _submitting,
      error: _error,
      onSave: () => unawaited(_submit()),
      children: [
        generateSection(
          title: widget.profile.realLabel,
          footer: l.portalSecurityFooter,
          last: existing == null,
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
                onFieldSubmitted: (_) => unawaited(_submit()),
              ),
            ),
          ],
        ),
        if (existing != null)
          generateSection(
            items: [
              ListItem(
                leading: GlyphIcon(AppGlyphs.close, color: colors.error),
                title: Text(
                  l.portalDisconnect,
                  style: AppTextStyle.body
                      .of(context)
                      .copyWith(color: colors.error),
                ),
                onTap: _submitting ? null : () => unawaited(_disconnect()),
              ),
            ],
          ),
      ],
    );
  }
}
