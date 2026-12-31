import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/about_details_section.dart';
import 'package:fl_clash/views/about_update_card.dart';
import 'package:fl_clash/views/developer.dart';
import 'package:fl_clash/views/disclaimer.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@immutable
class Contributor {
  final String avatar;
  final String name;

  const Contributor({required this.avatar, required this.name});
}

class AboutView extends ConsumerWidget {
  const AboutView({super.key});

  static const _contributors = [
    Contributor(avatar: 'assets/images/avatar/june2.jpg', name: 'June2'),
    Contributor(avatar: 'assets/images/avatar/arue.jpg', name: 'Arue'),
  ];

  Future<void> _checkUpdate(BuildContext context, WidgetRef ref) async {
    if (ref.read(loadingProvider(LoadingTag.checkUpdate))) return;
    final commonAction = ref.read(commonActionProvider.notifier);
    final channel = ref.read(appSettingProvider).updateChannel;
    final result = await globalState.loadingRun(
      () async => (release: await request.checkForUpdate(channel)),
      title: context.appLocalizations.checkUpdate,
      tag: LoadingTag.checkUpdate,
    );
    if (result == null) return;
    unawaited(
      commonAction.checkUpdateResultHandle(data: result.release, isUser: true),
    );
  }

  Widget _buildLinkItem({
    required Glyph glyph,
    required String title,
    required String url,
    required String label,
  }) {
    return ListItem(
      leading: AboutGlyphBadge(glyph: glyph),
      title: Text(title),
      subtitle: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const GlyphIcon(AppGlyphs.openExternal),
      onTap: () {
        unawaited(dialogs.openUrl(url));
      },
    );
  }

  Widget _buildMoreSection(BuildContext context) {
    final l = context.appLocalizations;
    return generateSection(
      title: l.more,
      items: [
        ListItem.open(
          leading: const AboutGlyphBadge(glyph: AppGlyphs.gavel),
          title: Text(l.disclaimerLicenseTitle),
          subtitle: const Text('GNU GPL-3.0'),
          widget: const DisclaimerView(),
        ),
        _buildLinkItem(
          glyph: AppGlyphs.code,
          title: l.project,
          url: 'https://github.com/$repository',
          label: 'github.com/$repository',
        ),
        _buildLinkItem(
          glyph: AppGlyphs.cpu,
          title: l.core,
          url: 'https://github.com/$aboutCoreRepository',
          label: 'github.com/$aboutCoreRepository',
        ),
        _buildLinkItem(
          glyph: AppGlyphs.layers,
          title: l.ui,
          url: 'https://github.com/chen08209/prism_ui',
          label: 'github.com/chen08209/prism_ui',
        ),
        _buildLinkItem(
          glyph: AppGlyphs.send,
          title: 'Telegram',
          url: 'https://t.me/FlClash',
          label: 't.me/FlClash',
        ),
        _buildLinkItem(
          glyph: AppGlyphs.cloudDownload,
          title: l.aboutPortalTitle,
          url: aboutPortalUrl,
          label: 'buiduchuy2010qn-prog.github.io/FlClash',
        ),
        _buildLinkItem(
          glyph: AppGlyphs.logs,
          title: l.aboutReleasesTitle,
          url: 'https://github.com/$repository/releases',
          label: 'github.com/$repository/releases',
        ),
        _buildLinkItem(
          glyph: AppGlyphs.compose,
          title: l.aboutReportIssueTitle,
          url: 'https://github.com/$repository/issues',
          label: 'github.com/$repository/issues',
        ),
      ],
    );
  }

  Widget _buildContributorsSection(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return generateSection(
      title: l.otherContributors,
      items: [
        ListItem(
          leading: ExcludeSemantics(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: colors.primaryContainer,
                shape: AppShape.circle,
              ),
              child: SizedBox.square(
                dimension: 40,
                child: Center(
                  child: Text(
                    'BH',
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .copyWith(color: colors.onPrimaryContainer),
                  ),
                ),
              ),
            ),
          ),
          title: const Text('Bùi Đức Huy'),
          subtitle: Text(
            l.aboutMaintainerRole,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: () => unawaited(dialogs.openUrl(aboutMaintainerUrl)),
        ),
        ListItem(
          leading: AboutGlyphBadge(
            glyph: AppGlyphs.star,
            backgroundColor: colors.secondaryContainer,
            iconColor: colors.onSecondaryContainer,
          ),
          title: const Text('concord-net & chen08209'),
          subtitle: Text(
            l.aboutUpstreamRole,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: () => unawaited(dialogs.openUrl(aboutUpstreamUrl)),
        ),
        for (final contributor in _contributors)
          ListItem(
            leading: ExcludeSemantics(
              child: Container(
                width: 40,
                height: 40,
                foregroundDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  image: DecorationImage(
                    image: AssetImage(contributor.avatar),
                    fit: BoxFit.cover,
                  ),
                ),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primaryContainer,
                ),
              ),
            ),
            title: Text(contributor.name),
            subtitle: Text(l.appIconDesign),
          ),
      ],
    );
  }

  Widget _buildUpdateSection(BuildContext context, double badgeRowHeight) {
    final l = context.appLocalizations;
    return generateSection(
      title: l.update,
      items: [
        ConfigToggleItem(
          leading: const AboutGlyphBadge(glyph: AppGlyphs.autoCheckUpdate),
          minHeight: badgeRowHeight,
          title: (l) => l.autoCheckUpdate,
          selector: appSettingProvider.select((state) => state.autoCheckUpdate),
          onChanged: (ref, value) => ref
              .read(appSettingProvider.notifier)
              .update((state) => state.copyWith(autoCheckUpdate: value)),
        ),
        ConfigOptionsItem<UpdateChannel>(
          leading: const AboutGlyphBadge(glyph: AppGlyphs.updateChannel),
          minHeight: badgeRowHeight,
          title: (l) => l.updateChannel,
          options: UpdateChannel.values,
          textBuilder: (channel) => channel.label,
          selector: appSettingProvider.select((state) => state.updateChannel),
          onChanged: (ref, value) => ref
              .read(appSettingProvider.notifier)
              .update((state) => state.copyWith(updateChannel: value)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final isLoading = ref.watch(loadingProvider(LoadingTag.checkUpdate));
    final updateState = ref.watch(updateDownloadStateProvider);
    final updateChannel = ref.watch(
      appSettingProvider.select((state) => state.updateChannel),
    );
    final developerMode = ref.watch(
      appSettingProvider.select((state) => state.developerMode),
    );
    final coreStatus = ref.watch(coreStatusProvider);
    final separateCore = ref.watch(separateCoreProvider);
    final isSafeMode = ref.watch(safeModeProvider);
    final commonAction = ref.read(commonActionProvider.notifier);
    final badgeRowHeight = AboutGlyphBadge.rowHeightOf(context);

    final packageInfo = globalState.packageInfo;
    final versionLabel = installedVersionLabel(packageInfo.version);
    final buildNumber = packageInfo.buildNumber.isEmpty
        ? '0'
        : packageInfo.buildNumber;
    final releaseOs = currentReleaseOs;
    final isAndroid = releaseOs == ReleaseOs.android;
    final platformLabel = aboutPlatformLabel(os: releaseOs);
    final installModeLabel = aboutInstallFormLabel(
      l,
      os: releaseOs,
      asset: selfUpdateAsset,
    );
    final coreModeLabel = separateCore
        ? l.aboutCoreSeparate
        : l.aboutCoreEmbedded;
    final diagnosticsText = buildAboutDiagnosticsText(
      versionLabel: versionLabel,
      buildNumber: buildNumber,
      platformLabel: platformLabel,
      installModeLabel: installModeLabel,
      coreStatusLabel: aboutCoreStatusLabel(l, coreStatus),
      coreProcessLabel: coreModeLabel,
      channelLabel: updateChannel.label,
      isAndroid: isAndroid,
      developerMode: developerMode,
      safeMode: isSafeMode,
    );

    return Scaffold(
      isLoading: isLoading,
      title: l.about,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.contentTopPadding,
          bottom: 32 + context.bottomInset,
        ),
        children: [
          _AboutHero(
            versionLabel: versionLabel,
            buildNumber: buildNumber,
            platformLabel: platformLabel,
            installModeLabel: installModeLabel,
            isAndroid: isAndroid,
            coreStatus: coreStatus,
            updateChannel: updateChannel,
            developerMode: developerMode,
            isCheckingUpdate: isLoading,
            updateState: updateState,
            releaseTagUrl: aboutReleaseTagUrl(packageInfo.version),
            onCopyVersion: () => unawaited(
              dialogs.copy('$appName $versionLabel · #$buildNumber'),
            ),
            onCopyDiagnostics: () => unawaited(dialogs.copy(diagnosticsText)),
            onOpenDeveloperMode: () => unawaited(
              BaseNavigator.push<void>(context, const DeveloperView()),
            ),
            onCheckUpdate: () => unawaited(_checkUpdate(context, ref)),
            onCancelUpdate: commonAction.cancelUpdateDownload,
            onInstallUpdate: () => unawaited(commonAction.installUpdate()),
            onDiscardUpdate: () => unawaited(commonAction.discardUpdate()),
            onEnterDeveloperMode: () {
              ref
                  .read(appSettingProvider.notifier)
                  .update((state) => state.copyWith(developerMode: true));
              dialogs.showBanner(
                l.developerModeEnableTip,
                level: BannerLevel.success,
              );
            },
          ),
          const SizedBox(height: 8),
          _buildUpdateSection(context, badgeRowHeight),
          _buildMoreSection(context),
          AboutSystemSection(
            versionLabel: versionLabel,
            buildNumber: buildNumber,
            platformLabel: platformLabel,
            installModeLabel: installModeLabel,
            coreStatus: coreStatus,
            separateCore: separateCore,
            isAndroid: isAndroid,
            diagnosticsText: diagnosticsText,
          ),
          _buildContributorsSection(context),
          const AboutFooter(),
        ],
      ),
    );
  }
}

class _AboutHero extends StatelessWidget {
  final String versionLabel;
  final String buildNumber;
  final String platformLabel;
  final String installModeLabel;
  final bool isAndroid;
  final CoreStatus coreStatus;
  final UpdateChannel updateChannel;
  final bool developerMode;
  final bool isCheckingUpdate;
  final UpdateDownload? updateState;
  final String releaseTagUrl;
  final VoidCallback onCopyVersion;
  final VoidCallback onCopyDiagnostics;
  final VoidCallback onOpenDeveloperMode;
  final VoidCallback onCheckUpdate;
  final VoidCallback onCancelUpdate;
  final VoidCallback onInstallUpdate;
  final VoidCallback onDiscardUpdate;
  final VoidCallback onEnterDeveloperMode;

  const _AboutHero({
    required this.versionLabel,
    required this.buildNumber,
    required this.platformLabel,
    required this.installModeLabel,
    required this.isAndroid,
    required this.coreStatus,
    required this.updateChannel,
    required this.developerMode,
    required this.isCheckingUpdate,
    required this.updateState,
    required this.releaseTagUrl,
    required this.onCopyVersion,
    required this.onCopyDiagnostics,
    required this.onOpenDeveloperMode,
    required this.onCheckUpdate,
    required this.onCancelUpdate,
    required this.onInstallUpdate,
    required this.onDiscardUpdate,
    required this.onEnterDeveloperMode,
  });

  static const _logoSize = 76.0;
  static const _logoInset = 11.0;

  Widget _buildLogo(BuildContext context) {
    final colors = context.colorScheme;
    return _DeveloperModeDetector(
      onEnterDeveloperMode: onEnterDeveloperMode,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: context.raisedSurfaceLevel.colorOf(colors),
          shape: AppShape.all(AppCorner.fit(_logoSize)).copyWith(
            side: BorderSide(color: colors.primary.withValues(alpha: 0.24)),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(_logoInset),
          child: Image.asset(
            'assets/images/icon.png',
            width: _logoSize - _logoInset * 2,
            height: _logoSize - _logoInset * 2,
          ),
        ),
      ),
    );
  }

  Widget _buildPills(BuildContext context, {required WrapAlignment alignment}) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final mutedFill = context.raisedSurfaceLevel.colorOf(colors);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: alignment,
      children: [
        AboutPill(
          label: versionLabel,
          color: colors.primary,
          foregroundColor: colors.onPrimary,
          onTap: onCopyVersion,
          semanticsLabel: '${l.aboutVersionBuild} $versionLabel',
        ),
        AboutPill(
          label: platformLabel,
          color: mutedFill,
          foregroundColor: colors.onSurfaceVariant,
        ),
        AboutPill(
          label: 'Concord Rust',
          glyph: AppGlyphs.cpu,
          color: mutedFill,
          foregroundColor: colors.onSurfaceVariant,
        ),
        AboutPill(
          label: 'GPL-3.0',
          color: mutedFill,
          foregroundColor: colors.onSurfaceVariant,
        ),
        if (developerMode)
          AboutPill(
            label: l.developerMode,
            glyph: AppGlyphs.wrench,
            color: colors.primaryContainer,
            foregroundColor: colors.onPrimaryContainer,
            onTap: onOpenDeveloperMode,
            semanticsLabel: l.aboutOpenDeveloperMode,
          ),
      ],
    );
  }

  Widget _buildIdentity(BuildContext context, {required bool horizontal}) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final titleRow = Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: horizontal ? WrapAlignment.start : WrapAlignment.center,
      children: [
        Text(appName, style: AppTextStyle.title2.of(context, emphasized: true)),
        AboutPill(
          label: l.aboutForkEdition,
          color: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
        ),
      ],
    );
    final desc = Text(
      l.desc,
      textAlign: horizontal ? TextAlign.start : TextAlign.center,
      style: AppTextStyle.footnote
          .of(context)
          .copyWith(color: colors.onSurfaceVariant, height: 1.45),
    );
    final pills = _buildPills(
      context,
      alignment: horizontal ? WrapAlignment.start : WrapAlignment.center,
    );
    if (!horizontal) {
      return Column(
        children: [
          _buildLogo(context),
          const SizedBox(height: 12),
          titleRow,
          const SizedBox(height: 8),
          pills,
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: desc,
          ),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 16,
      children: [
        _buildLogo(context),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [titleRow, pills, desc],
          ),
        ),
      ],
    );
  }

  Widget _buildUpdateArea(BuildContext context) {
    final l = context.appLocalizations;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: switch (updateState) {
        null => Column(
          key: const ValueKey('checkUpdateArea'),
          spacing: 10,
          children: [
            TonalButton(
              key: const ValueKey('checkUpdateButton'),
              size: TonalButtonSize.bar,
              glyph: AppGlyphs.sync,
              label: l.checkUpdate,
              onPressed: isCheckingUpdate ? null : onCheckUpdate,
            ),
            AboutQuickActionsRow(
              releaseTagUrl: releaseTagUrl,
              onCopyDiagnostics: onCopyDiagnostics,
            ),
          ],
        ),
        final state => Center(
          key: const ValueKey('updateProgressCard'),
          child: AboutUpdateProgressCard(
            updateState: state,
            onCancel: onCancelUpdate,
            onInstall: onInstallUpdate,
            onDiscard: onDiscardUpdate,
          ),
        ),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final cardLevel = context.raisedSurfaceLevel;
    final cardShape = AppShape.all(AppCorner.xl);
    return Padding(
      padding: context.listInsets.page(top: 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SurfaceScope(
            level: cardLevel,
            child: Builder(
              builder: (context) {
                return DecoratedBox(
                  decoration: ShapeDecoration(
                    color: cardLevel.colorOf(colors),
                    shape: cardShape.copyWith(
                      side: BorderSide(
                        color: colors.outlineVariant.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                  child: ClipPath.shape(
                    shape: cardShape,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            colors.primary.withValues(alpha: 0.07),
                            colors.primary.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.55],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final horizontal = constraints.maxWidth >= 460;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildIdentity(context, horizontal: horizontal),
                                const SizedBox(height: 14),
                                AboutRuntimeStrip(
                                  coreStatus: coreStatus,
                                  updateChannel: updateChannel,
                                  buildNumber: buildNumber,
                                  installModeLabel: installModeLabel,
                                  isAndroid: isAndroid,
                                  onCopyBuild: onCopyVersion,
                                ),
                                const SizedBox(height: 14),
                                _buildUpdateArea(context),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _DeveloperModeDetector extends StatefulWidget {
  final Widget child;
  final VoidCallback onEnterDeveloperMode;

  const _DeveloperModeDetector({
    required this.child,
    required this.onEnterDeveloperMode,
  });

  @override
  State<_DeveloperModeDetector> createState() => _DeveloperModeDetectorState();
}

class _DeveloperModeDetectorState extends State<_DeveloperModeDetector> {
  int _counter = 0;
  Timer? _timer;

  void _handleTap() {
    _counter++;
    if (_counter >= 5) {
      widget.onEnterDeveloperMode();
      _resetCounter();
    } else {
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 1), _resetCounter);
    }
  }

  void _resetCounter() {
    _counter = 0;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: _handleTap, child: widget.child);
  }
}
