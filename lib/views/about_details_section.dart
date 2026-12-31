import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

const aboutPortalUrl = 'https://buiduchuy2010qn-prog.github.io/FlClash/';
const aboutCoreRepository = 'buiduchuy2010qn-prog/concord';
const aboutUpstreamUrl = 'https://github.com/concord-net/FlClash';
const aboutMaintainerUrl = 'https://github.com/buiduchuy2010qn-prog';
const aboutAndroidCertSha256 =
    '598f9a010b2ac49856a426b281e737c05735fc8877df665d787340eb905d81ce';

String aboutOsDisplayName(ReleaseOs? os) {
  return switch (os) {
    ReleaseOs.android => 'Android',
    ReleaseOs.windows => 'Windows',
    ReleaseOs.macos => 'macOS',
    ReleaseOs.linux => 'Linux',
    null => Platform.operatingSystem,
  };
}

String aboutArchDisplayName(Abi abi) {
  return switch (abi) {
    Abi.androidArm64 ||
    Abi.windowsArm64 ||
    Abi.macosArm64 ||
    Abi.linuxArm64 => 'arm64',
    Abi.androidArm || Abi.linuxArm => 'armv7',
    Abi.androidX64 || Abi.windowsX64 || Abi.macosX64 || Abi.linuxX64 => 'amd64',
    Abi.androidIA32 || Abi.windowsIA32 || Abi.linuxIA32 => 'x86',
    _ => abi.toString(),
  };
}

String aboutPlatformLabel({ReleaseOs? os, Abi? abi}) {
  final resolvedAbi = abi ?? Abi.current();
  final resolvedOs = os ?? releaseOsForAbi(resolvedAbi);
  return '${aboutOsDisplayName(resolvedOs)} · ${aboutArchDisplayName(resolvedAbi)}';
}

String aboutShortFingerprint(String sha256) {
  if (sha256.length <= 16) return sha256;
  return '${sha256.substring(0, 8)}…${sha256.substring(sha256.length - 6)}';
}

String aboutInstallFormLabel(
  AppLocalizations l, {
  ReleaseOs? os,
  SelfUpdateAsset? asset,
}) {
  final resolvedOs = os ?? currentReleaseOs;
  if (resolvedOs == ReleaseOs.android) return l.aboutInstallApk;
  if (resolvedOs == ReleaseOs.windows) {
    return asset?.form == ReleaseForm.setup
        ? l.aboutInstallSetup
        : l.aboutInstallPortable;
  }
  if (resolvedOs == ReleaseOs.macos) return l.aboutInstallBundle;
  return l.aboutInstallPortable;
}

String aboutCoreStatusLabel(AppLocalizations l, CoreStatus status) {
  return switch (status) {
    CoreStatus.connected => l.aboutCoreConnected,
    CoreStatus.connecting => l.aboutCoreConnecting,
    CoreStatus.disconnected => l.aboutCoreIdle,
  };
}

String aboutReleaseTagUrl(String packageVersion, {String? builtTag}) {
  final label = builtTag == null
      ? installedVersionLabel(packageVersion)
      : installedVersionLabel(packageVersion, builtTag: builtTag);
  return 'https://github.com/$repository/releases/tag/$label';
}

String buildAboutDiagnosticsText({
  required String versionLabel,
  required String buildNumber,
  required String platformLabel,
  required String installModeLabel,
  required String coreStatusLabel,
  required String coreProcessLabel,
  required String channelLabel,
  required bool isAndroid,
  required bool developerMode,
  required bool safeMode,
}) {
  final flags = <String>[
    if (developerMode) 'Developer mode',
    if (safeMode) 'Safe mode',
  ];
  return [
    '$appName $versionLabel (build $buildNumber)',
    'Platform: $platformLabel ($installModeLabel)',
    'Core: Concord Rust ($coreStatusLabel · $coreProcessLabel)',
    'Channel: $channelLabel',
    if (isAndroid) 'Android V2 SHA-256: $aboutAndroidCertSha256',
    if (flags.isNotEmpty) 'Flags: ${flags.join(', ')}',
    'Repo: https://github.com/$repository',
  ].join('\n');
}

class AboutGlyphBadge extends StatelessWidget {
  final Glyph glyph;
  final Color? backgroundColor;
  final Color? iconColor;

  const AboutGlyphBadge({
    super.key,
    required this.glyph,
    this.backgroundColor,
    this.iconColor,
  });

  static double rowHeightOf(BuildContext context) =>
      MeasureScope.of(context).listTwoLineRowHeight(ListTextScope.of(context));

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color:
              backgroundColor ??
              context.raisedSurfaceLevel.colorOf(colorScheme),
          shape: AppShape.md,
        ),
        child: SizedBox.square(
          dimension: 40,
          child: Center(
            child: GlyphIcon(
              glyph,
              size: 20,
              color: iconColor ?? colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class AboutRuntimeStrip extends StatelessWidget {
  final CoreStatus coreStatus;
  final UpdateChannel updateChannel;
  final String buildNumber;
  final String installModeLabel;
  final bool isAndroid;
  final VoidCallback onCopyBuild;

  const AboutRuntimeStrip({
    super.key,
    required this.coreStatus,
    required this.updateChannel,
    required this.buildNumber,
    required this.installModeLabel,
    required this.isAndroid,
    required this.onCopyBuild,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final statusColor = switch (coreStatus) {
      CoreStatus.connected => colors.success,
      CoreStatus.connecting => colors.warning,
      CoreStatus.disconnected => colors.onSurfaceVariant,
    };
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: _RuntimeTile(
            label: l.aboutCoreEngine,
            value: aboutCoreStatusLabel(l, coreStatus),
            leading: _StatusDot(color: statusColor),
          ),
        ),
        Expanded(
          child: _RuntimeTile(
            label: 'OTA',
            value: '${updateChannel.label} · SHA-256',
            leading: GlyphIcon(
              AppGlyphs.verified,
              size: 13,
              color: colors.primary,
            ),
          ),
        ),
        Expanded(
          child: _RuntimeTile(
            label: installModeLabel,
            value: '#$buildNumber',
            leading: GlyphIcon(
              isAndroid ? AppGlyphs.devices : AppGlyphs.computer,
              size: 13,
              color: colors.onSurfaceVariant,
            ),
            tabular: true,
            onTap: onCopyBuild,
          ),
        ),
      ],
    );
  }
}

class _StatusDot extends StatelessWidget {
  final Color color;

  const _StatusDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 8,
        child: DecoratedBox(
          decoration: ShapeDecoration(color: color, shape: AppShape.circle),
        ),
      ),
    );
  }
}

class _RuntimeTile extends StatelessWidget {
  final String label;
  final String value;
  final Widget leading;
  final bool tabular;
  final VoidCallback? onTap;

  const _RuntimeTile({
    required this.label,
    required this.value,
    required this.leading,
    this.tabular = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final fill = context.raisedSurfaceLevel.colorOf(colors);
    final shape = AppShape.md.copyWith(
      side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.45)),
    );
    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          Row(
            spacing: 5,
            children: [
              leading,
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.caption2
                      .of(context)
                      .copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.footnote
                .of(context, emphasized: true)
                .copyWith(
                  color: colors.onSurface,
                  fontFeatures: tabular
                      ? const [FontFeature.tabularFigures()]
                      : null,
                ),
          ),
        ],
      ),
    );
    if (onTap == null) {
      return DecoratedBox(
        decoration: ShapeDecoration(color: fill, shape: shape),
        child: body,
      );
    }
    return Semantics(
      button: true,
      label: '$label $value',
      child: Card(
        shape: shape,
        fill: fill,
        padding: EdgeInsets.zero,
        onPressed: onTap,
        child: body,
      ),
    );
  }
}

class AboutQuickActionsRow extends StatelessWidget {
  final String releaseTagUrl;
  final VoidCallback onCopyDiagnostics;

  const AboutQuickActionsRow({
    super.key,
    required this.releaseTagUrl,
    required this.onCopyDiagnostics,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        TonalButton(
          size: TonalButtonSize.section,
          glyph: AppGlyphs.cloudDownload,
          label: l.aboutQuickPortal,
          onPressed: () => unawaited(dialogs.openUrl(aboutPortalUrl)),
        ),
        TonalButton(
          size: TonalButtonSize.section,
          glyph: AppGlyphs.logs,
          label: l.aboutQuickChangelog,
          onPressed: () => unawaited(dialogs.openUrl(releaseTagUrl)),
        ),
        TonalButton(
          size: TonalButtonSize.section,
          glyph: AppGlyphs.copy,
          label: l.aboutQuickCopy,
          onPressed: onCopyDiagnostics,
        ),
      ],
    );
  }
}

class AboutSystemSection extends StatelessWidget {
  final String versionLabel;
  final String buildNumber;
  final String platformLabel;
  final String installModeLabel;
  final CoreStatus coreStatus;
  final bool separateCore;
  final bool isAndroid;
  final String diagnosticsText;

  const AboutSystemSection({
    super.key,
    required this.versionLabel,
    required this.buildNumber,
    required this.platformLabel,
    required this.installModeLabel,
    required this.coreStatus,
    required this.separateCore,
    required this.isAndroid,
    required this.diagnosticsText,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final versionDetail = '$versionLabel · #$buildNumber';
    final platformDetail = '$platformLabel · $installModeLabel';
    final coreMode = separateCore ? l.aboutCoreSeparate : l.aboutCoreEmbedded;
    final coreDetail =
        'Concord Rust · ${aboutCoreStatusLabel(l, coreStatus)} · $coreMode';
    final verifySubtitle = isAndroid
        ? 'Android V2 · ${aboutShortFingerprint(aboutAndroidCertSha256)}'
        : l.aboutOtaIntegrity;

    return generateSection(
      title: l.aboutSystemSection,
      items: [
        ListItem(
          leading: const AboutGlyphBadge(glyph: AppGlyphs.info),
          title: Text(l.aboutVersionBuild),
          subtitle: Text(
            versionDetail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const GlyphIcon(AppGlyphs.copy, size: 18),
          onTap: () => unawaited(dialogs.copy('$appName $versionDetail')),
        ),
        ListItem(
          leading: AboutGlyphBadge(
            glyph: isAndroid ? AppGlyphs.devices : AppGlyphs.computer,
          ),
          title: Text(l.aboutPlatformArch),
          subtitle: Text(
            platformDetail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const GlyphIcon(AppGlyphs.copy, size: 18),
          onTap: () => unawaited(dialogs.copy(platformDetail)),
        ),
        ListItem(
          leading: AboutGlyphBadge(
            glyph: AppGlyphs.cpu,
            backgroundColor: coreStatus == CoreStatus.connected
                ? colors.successContainer
                : null,
            iconColor: coreStatus == CoreStatus.connected
                ? colors.onSuccessContainer
                : null,
          ),
          title: Text(l.aboutCoreEngine),
          subtitle: Text(
            coreDetail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const GlyphIcon(AppGlyphs.copy, size: 18),
          onTap: () => unawaited(dialogs.copy(coreDetail)),
        ),
        ListItem(
          leading: AboutGlyphBadge(
            glyph: AppGlyphs.verified,
            backgroundColor: colors.primaryContainer,
            iconColor: colors.onPrimaryContainer,
          ),
          title: Text(l.aboutReleaseVerify),
          subtitle: Text(
            verifySubtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: GlyphIcon(
            isAndroid ? AppGlyphs.copy : AppGlyphs.openExternal,
            size: 18,
          ),
          onTap: () => unawaited(
            isAndroid
                ? dialogs.copy(aboutAndroidCertSha256)
                : dialogs.openUrl('https://github.com/$repository/releases'),
          ),
        ),
        ListItem(
          leading: const AboutGlyphBadge(glyph: AppGlyphs.copy),
          title: Text(l.aboutCopyDiagnostics),
          subtitle: Text(
            l.aboutTapToCopyHint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const GlyphIcon(AppGlyphs.copy, size: 18),
          onTap: () => unawaited(dialogs.copy(diagnosticsText)),
        ),
      ],
    );
  }
}

class AboutFooter extends StatelessWidget {
  const AboutFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Column(
        children: [
          Text(
            l.aboutFooterNote,
            textAlign: TextAlign.center,
            style: AppTextStyle.caption1
                .of(context)
                .copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(
            'github.com/$repository',
            textAlign: TextAlign.center,
            style: AppTextStyle.caption2
                .of(context)
                .copyWith(
                  color: colors.onSurfaceVariant.withValues(alpha: 0.78),
                ),
          ),
        ],
      ),
    );
  }
}
