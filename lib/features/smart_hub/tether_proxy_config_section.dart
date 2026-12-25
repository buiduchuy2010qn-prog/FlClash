import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/config/general.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Multi-purpose Proxy LAN configuration section embedded directly inside the
/// Sharing Hub when the user picks Proxy LAN mode:
/// - Interface IP picker (Hotspot gateway vs Wi-Fi LAN)
/// - Mixed Port editor (reuses validated [PortItem])
/// - Proxy Authentication toggle + username/password ([AuthenticationItem])
/// - HTTP & SOCKS5 endpoints with 1-tap copy & QR code
/// - 1-tap System Hotspot settings & Bank Privacy USB-debug off shortcut
class TetherProxyConfigSection extends ConsumerWidget {
  const TetherProxyConfigSection({
    super.key,
    required this.allowLan,
    required this.applyError,
    required this.addresses,
    required this.activeHost,
    required this.mixedPort,
    required this.hideIp,
    required this.bankPrivacy,
    required this.onSelectAddress,
    required this.onOpenProxyQr,
    required this.onOpenSystemTethering,
    required this.onHideDebugNow,
  });

  final bool allowLan;
  final String? applyError;
  final List<String> addresses;
  final String activeHost;
  final int mixedPort;
  final bool hideIp;
  final BankPrivacyStatus? bankPrivacy;
  final ValueChanged<String> onSelectAddress;
  final VoidCallback onOpenProxyQr;
  final VoidCallback onOpenSystemTethering;
  final VoidCallback onHideDebugNow;

  String _formatUrl(
    String scheme, {
    required String host,
    required int port,
    required bool authEnabled,
    required String username,
    required String password,
    required bool masked,
  }) {
    final shownHost = masked ? maskedSensitiveValue : host;
    if (authEnabled && username.isNotEmpty) {
      final creds = masked
          ? '$username:$maskedSensitiveValue'
          : '$username:$password';
      return '$scheme://$creds@$shownHost:$port';
    }
    return '$scheme://$shownHost:$port';
  }

  Future<void> _copyText(
    BuildContext context, {
    required String raw,
    required String shown,
  }) async {
    await Clipboard.setData(ClipboardData(text: raw));
    if (!context.mounted) return;
    dialogs.showBanner(
      context.appLocalizations.hotspotCopiedTip(shown),
      level: BannerLevel.success,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final auth = ref.watch(
      networkSettingProvider.select((state) => state.authentication),
    );
    final rawHttp = _formatUrl(
      'http',
      host: activeHost,
      port: mixedPort,
      authEnabled: auth.enable,
      username: auth.username,
      password: auth.password,
      masked: false,
    );
    final shownHttp = _formatUrl(
      'http',
      host: activeHost,
      port: mixedPort,
      authEnabled: auth.enable,
      username: auth.username,
      password: auth.password,
      masked: hideIp,
    );
    final rawSocks = _formatUrl(
      'socks5',
      host: activeHost,
      port: mixedPort,
      authEnabled: auth.enable,
      username: auth.username,
      password: auth.password,
      masked: false,
    );
    final shownSocks = _formatUrl(
      'socks5',
      host: activeHost,
      port: mixedPort,
      authEnabled: auth.enable,
      username: auth.username,
      password: auth.password,
      masked: hideIp,
    );

    return generateSection(
      title: l.tetherProxyConfigTitle,
      footer: l.tetherProxyAuthHint,
      items: [
        if (applyError case final error?)
          ListItem(
            leading: GlyphIcon(AppGlyphs.error, color: colors.error),
            title: Text(l.tetherAllowLanApplyErrorTitle),
            subtitle: Text(error),
          ),
        if (addresses.length > 1)
          ListItem<String>.options(
            leading: const GlyphIcon(AppGlyphs.wifi),
            title: Text(l.tetherInterfaceIpLabel),
            subtitle: Text(hideIp ? maskedSensitiveValue : activeHost),
            options: addresses,
            value: addresses.contains(activeHost)
                ? activeHost
                : addresses.first,
            textBuilder: (ip) => hideIp ? maskedSensitiveValue : ip,
            onChanged: onSelectAddress,
          ),
        const PortItem(),
        const AuthenticationItem(),
        if (auth.enable) ...[
          const AuthenticationAccountItem(),
          const AuthenticationPasswordItem(),
        ],
        if (allowLan) ...[
          ListItem(
            leading: const GlyphIcon(AppGlyphs.copy),
            title: Text(l.tetherProxyHttpUrl),
            subtitle: Text(shownHttp),
            trailing: const GlyphIcon(AppGlyphs.copy),
            onTap: () =>
                unawaited(_copyText(context, raw: rawHttp, shown: shownHttp)),
          ),
          ListItem(
            leading: const GlyphIcon(AppGlyphs.copy),
            title: Text(l.tetherProxySocksUrl),
            subtitle: Text(shownSocks),
            trailing: const GlyphIcon(AppGlyphs.copy),
            onTap: () =>
                unawaited(_copyText(context, raw: rawSocks, shown: shownSocks)),
          ),
          ListItem(
            leading: GlyphIcon(AppGlyphs.qrCode, color: colors.primary),
            title: Text(l.tetherShowQrButton),
            subtitle: Text(
              hideIp
                  ? '$maskedSensitiveValue:$mixedPort'
                  : '$activeHost:$mixedPort',
            ),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: onOpenProxyQr,
          ),
        ],
        ListItem(
          leading: const GlyphIcon(AppGlyphs.settings),
          title: Text(l.tetherBankProxyOpenSystemHotspot),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: onOpenSystemTethering,
        ),
        if (allowLan && bankPrivacy?.usbDebuggingEnabled == true)
          ListItem(
            leading: GlyphIcon(AppGlyphs.lock, color: colors.primary),
            title: Text(l.tetherBankProxyHideDebugNow),
            trailing: const GlyphIcon(AppGlyphs.chevronForward),
            onTap: onHideDebugNow,
          ),
      ],
    );
  }
}
