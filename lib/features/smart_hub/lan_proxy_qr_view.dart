import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/ip_quality/ip_quality_text.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tether_hub_extras.dart';

enum LanProxyScheme { http, socks5 }

@immutable
class LanProxyQrState {
  const LanProxyQrState({
    required this.host,
    required this.port,
    required this.allowLan,
    required this.isVpnRunning,
    required this.hasDetectedAddress,
    this.lanPermissionDenied = false,
    this.lanPermissionVerified = true,
  });

  const LanProxyQrState.empty()
    : host = '',
      port = 0,
      allowLan = false,
      isVpnRunning = false,
      hasDetectedAddress = false,
      lanPermissionDenied = false,
      lanPermissionVerified = false;

  final String host;
  final int port;
  final bool allowLan;
  final bool isVpnRunning;
  final bool hasDetectedAddress;
  final bool lanPermissionDenied;
  final bool lanPermissionVerified;

  bool get isAvailable =>
      allowLan &&
      isVpnRunning &&
      hasDetectedAddress &&
      !lanPermissionDenied &&
      lanPermissionVerified &&
      host.trim().isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is LanProxyQrState &&
      other.host == host &&
      other.port == port &&
      other.allowLan == allowLan &&
      other.isVpnRunning == isVpnRunning &&
      other.hasDetectedAddress == hasDetectedAddress &&
      other.lanPermissionDenied == lanPermissionDenied &&
      other.lanPermissionVerified == lanPermissionVerified;

  @override
  int get hashCode => Object.hash(
    host,
    port,
    allowLan,
    isVpnRunning,
    hasDetectedAddress,
    lanPermissionDenied,
    lanPermissionVerified,
  );
}

void scheduleLanQrStateSync(
  ValueNotifier<LanProxyQrState> notifier,
  LanProxyQrState next, {
  required bool Function() isMounted,
}) {
  if (notifier.value == next) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (isMounted() && notifier.value != next) {
      notifier.value = next;
    }
  });
}

LanProxyQrState buildAndroidLanQrState(
  TetherAndroidHubViewData data, {
  required bool lanPermissionDenied,
  required bool lanPermissionVerified,
}) => LanProxyQrState(
  host: data.host,
  port: data.mixedPort,
  allowLan: data.allowLan,
  isVpnRunning: data.isVpnRunning,
  hasDetectedAddress: data.hasDetectedProxyAddress,
  lanPermissionDenied: lanPermissionDenied,
  lanPermissionVerified: lanPermissionVerified,
);

LanProxyQrState buildDesktopLanQrState({
  required String? activeIp,
  required int mixedPort,
  required bool allowLan,
  required bool isVpnRunning,
}) => LanProxyQrState(
  host: activeIp ?? '',
  port: mixedPort,
  allowLan: allowLan,
  isVpnRunning: isVpnRunning,
  hasDetectedAddress: activeIp != null && activeIp.trim().isNotEmpty,
);

String formatLanProxyEndpoint(
  String host,
  int port, {
  LanProxyScheme scheme = LanProxyScheme.http,
  bool authEnabled = false,
  String username = '',
  String password = '',
  bool masked = false,
  String mask = maskedSensitiveValue,
}) => formatProxyLanUrl(
  scheme: scheme == LanProxyScheme.socks5 ? 'socks5' : 'http',
  host: host,
  port: port,
  authEnabled: authEnabled,
  username: username,
  password: password,
  masked: masked,
  mask: mask,
);

class LanProxyQrContent extends ConsumerWidget {
  const LanProxyQrContent({
    super.key,
    required this.controller,
    required this.state,
    required this.scheme,
    required this.onSchemeChanged,
    this.onFixLocalNetwork,
  });

  final ScrollController controller;
  final LanProxyQrState state;
  final LanProxyScheme scheme;
  final ValueChanged<LanProxyScheme> onSchemeChanged;
  final VoidCallback? onFixLocalNetwork;

  Widget _buildQrCard(
    BuildContext context, {
    required String endpoint,
    required String displayEndpoint,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Card(
        inert: true,
        shape: AppShape.all(AppCorner.lg),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(
          children: [
            Center(child: QrCodeView(data: endpoint, size: 220)),
            const SizedBox(height: 12),
            Text(
              displayEndpoint,
              textAlign: TextAlign.center,
              style: AppTextStyle.headline
                  .of(context, emphasized: true)
                  .copyWith(color: colors.onSurface)
                  .toTabular,
            ),
            const SizedBox(height: 4),
            Text(
              l.tetherQrScanHint,
              textAlign: TextAlign.center,
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnavailableCard(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final isPermDenied = state.lanPermissionDenied;
    final isPermPending = !isPermDenied && !state.lanPermissionVerified;
    final isLanOff = !isPermDenied && !isPermPending && !state.allowLan;
    final isVpnOff =
        !isPermDenied &&
        !isPermPending &&
        state.allowLan &&
        !state.isVpnRunning;
    final title = isPermDenied || isPermPending
        ? l.tetherReqLocalNetTitle
        : (isLanOff
              ? l.tetherStatusLanOff
              : (isVpnOff
                    ? l.tetherProxyNeedsVpnBadge
                    : l.tetherNoLanAddressTitle));
    final subtitle = isPermDenied || isPermPending
        ? l.tetherReqLocalNetUnmet
        : (isLanOff
              ? l.tetherModeProxyLanDesc
              : (isVpnOff
                    ? l.tetherProxyVpnOffSubtitle(state.port)
                    : l.tetherNoLanAddressDesc));
    return generateSection(
      title: l.tetherEndpointSection,
      last: true,
      items: [
        ListItem(
          leading: GlyphIcon(
            isPermDenied || isPermPending ? AppGlyphs.lock : AppGlyphs.wifiOff,
            color: colors.warning,
          ),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: isPermDenied && onFixLocalNetwork != null
              ? const GlyphIcon(AppGlyphs.chevronForward)
              : null,
          onTap: isPermDenied ? onFixLocalNetwork : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final hideIp = ref.watch(appSettingProvider.select((s) => s.hideIp));
    final auth = ref.watch(
      networkSettingProvider.select((s) => s.authentication),
    );
    if (!state.isAvailable) {
      return CustomScrollView(
        controller: controller,
        slivers: [
          SliverPadding(
            padding: context.listInsets.page(
              top: context.contentTopPadding,
              bottom: 20 + context.bottomInset,
            ),
            sliver: SliverList.list(children: [_buildUnavailableCard(context)]),
          ),
        ],
      );
    }

    final rawHost = state.host.trim();
    final port = state.port;
    final displayHost = hideIp ? IpQualityText.mask : rawHost;
    final endpoint = formatLanProxyEndpoint(
      rawHost,
      port,
      scheme: scheme,
      authEnabled: auth.enable,
      username: auth.username,
      password: auth.password,
    );
    final displayEndpoint = formatLanProxyEndpoint(
      rawHost,
      port,
      scheme: scheme,
      authEnabled: auth.enable,
      username: auth.username,
      password: auth.password,
      masked: hideIp,
      mask: IpQualityText.mask,
    );

    return CustomScrollView(
      controller: controller,
      slivers: [
        SliverPadding(
          padding: context.listInsets.page(
            top: context.contentTopPadding,
            bottom: 20 + context.bottomInset,
          ),
          sliver: SliverList.list(
            children: [
              ConnectedButtonBar<LanProxyScheme>(
                segments: const [
                  (LanProxyScheme.http, 'HTTP'),
                  (LanProxyScheme.socks5, 'SOCKS5'),
                ],
                value: scheme,
                onChanged: onSchemeChanged,
              ),
              _buildQrCard(
                context,
                endpoint: endpoint,
                displayEndpoint: displayEndpoint,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: ButtonStyle.from(minimumSize: const Size(64, 44)),
                    onPressed: () => unawaited(dialogs.copy(endpoint)),
                    icon: const GlyphIcon(AppGlyphs.copy, fill: 1),
                    label: Text(
                      l.tetherCopyEndpoint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              generateSection(
                title: l.tetherEndpointSection,
                items: [
                  ListItem(
                    title: Text(l.tetherHostIpLabel),
                    subtitle: Text(displayHost),
                    trailing: const GlyphIcon(AppGlyphs.copy),
                    onTap: () => unawaited(dialogs.copy(rawHost)),
                  ),
                  DetailRow.text(
                    title: l.tetherPortLabel,
                    value: '$port',
                    copyable: true,
                  ),
                ],
              ),
              generateSection(
                title: l.tetherGuideSection,
                footer: l.tetherQrSameWifiNote,
                last: true,
                items: [
                  DetailRow.stacked(
                    title: l.tetherGuideMobileTitle,
                    value: l.tetherGuideMobileSteps(displayHost, port),
                  ),
                  DetailRow.stacked(
                    title: l.tetherGuideDesktopTitle,
                    value: l.tetherGuideDesktopSteps(displayHost, port),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
