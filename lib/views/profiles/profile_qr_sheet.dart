import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/views/profiles/profile_qr_card.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart' show Uint8List, visibleForTesting;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef ProfileQrCaptureFn = Future<Uint8List?> Function(GlobalKey key);
typedef ProfileQrSaveFileFn =
    Future<Uri?> Function(String fileName, Uint8List bytes);

void showProfileQrSheet(BuildContext context, Profile profile) {
  unawaited(
    dialogs.showCommonDialog<void>(
      context: context,
      child: ProfileQrSheet(profile: profile),
    ),
  );
}

class ProfileQrSheet extends ConsumerStatefulWidget {
  final Profile profile;

  @visibleForTesting
  final ProfileQrCaptureFn? captureOverride;

  @visibleForTesting
  final ProfileQrSaveFileFn? saveFileOverride;

  const ProfileQrSheet({
    super.key,
    required this.profile,
    this.captureOverride,
    this.saveFileOverride,
  });

  @override
  ConsumerState<ProfileQrSheet> createState() => _ProfileQrSheetState();
}

class _ProfileQrSheetState extends ConsumerState<ProfileQrSheet> {
  late String _displayName;
  late bool _showHost;
  late bool _showPlanInfo;
  bool _embedName = false;
  bool _saving = false;

  String get _host => profileQrSafeHost(widget.profile.url);

  bool get _hasPlanInfo {
    final info = widget.profile.subscriptionInfo;
    return info != null && (info.total > 0 || info.expire > 0);
  }

  bool get _clashUriFits => QrCodeView.fits(
    profileQrClashUri(url: widget.profile.url, label: _displayName),
  );

  String get _qrPayload => profileQrPayload(
    url: widget.profile.url,
    label: _displayName,
    embedName: _embedName && _clashUriFits,
  );

  @override
  void initState() {
    super.initState();
    _displayName = widget.profile.realLabel;
    _showHost = _host.isNotEmpty;
    _showPlanInfo = _hasPlanInfo;
  }

  Future<void> _handleEditName() async {
    final l = context.appLocalizations;
    final edited = await dialogs.showCommonDialog<String>(
      context: context,
      child: InputDialog(
        title: l.subQrEditName,
        value: _displayName,
        labelText: l.subQrNameHint,
        resetValue: widget.profile.realLabel,
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return l.emptyTip(l.name);
          }
          return null;
        },
      ),
    );
    if (!mounted || edited == null) return;
    final trimmed = edited.trim();
    if (trimmed.isNotEmpty) {
      setState(() => _displayName = trimmed);
    }
  }

  Widget _buildExportPoster(LiquidGlassMode glassMode) {
    return ProfileQrPosterCard(
      displayName: _displayName,
      qrData: _qrPayload,
      host: _host,
      glassMode: glassMode,
      showHost: _showHost,
      showPlanInfo: _showPlanInfo,
      embedName: _embedName && _clashUriFits,
      subscriptionInfo: widget.profile.subscriptionInfo,
    );
  }

  Future<void> _precacheLogo() async {
    try {
      await precacheImage(
        const AssetImage('assets/images/icon.png'),
        context,
        size: const Size(22, 22),
      ).timeout(const Duration(milliseconds: 800));
    } catch (_) {}
  }

  Future<Uint8List?> _captureExportPoster(LiquidGlassMode glassMode) async {
    final exportKey = GlobalKey();
    final capture = widget.captureOverride ?? captureRepaintBoundaryPng;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return capture(exportKey);
    }
    if (widget.captureOverride == null) {
      await _precacheLogo();
      if (!mounted) return null;
    }
    final entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: Opacity(
          opacity: 0.01,
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: 0,
            minHeight: 0,
            maxWidth: double.infinity,
            maxHeight: double.infinity,
            child: RepaintBoundary(
              key: exportKey,
              child: _buildExportPoster(glassMode),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    try {
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
      if (widget.captureOverride == null && mounted) {
        WidgetsBinding.instance.scheduleFrame();
        await WidgetsBinding.instance.endOfFrame;
      }
      if (!mounted) return null;
      return await capture(exportKey);
    } finally {
      entry
        ..remove()
        ..dispose();
    }
  }

  Future<void> _handleSave({required bool forceFilePicker}) async {
    if (_saving || !QrCodeView.fits(_qrPayload)) return;
    final l = context.appLocalizations;
    final glassMode = liquidGlassModeOf(context);
    setState(() => _saving = true);
    try {
      final bytes = await _captureExportPoster(glassMode);
      if (!mounted) return;
      if (bytes == null || bytes.isEmpty) {
        dialogs.showBanner(l.subQrSaveFailed, level: BannerLevel.error);
        return;
      }
      final fileName = profileQrExportFileName(_displayName);
      if (!forceFilePicker && system.isAndroid) {
        final result = await ref
            .read(systemActionProvider.notifier)
            .saveQrImageToGallery(bytes, fileName);
        if (result.saved) {
          dialogs.showBanner(
            l.subQrSavedGallery(
              result.location ?? 'Pictures/FlClash/$fileName',
            ),
            level: BannerLevel.success,
          );
          return;
        }
      }
      final saveFile = widget.saveFileOverride ?? picker.saveFile;
      final uri = await saveFile(fileName, bytes);
      if (uri != null) {
        dialogs.showBanner(l.subQrSavedFile, level: BannerLevel.success);
      }
    } catch (error) {
      commonPrint.log(
        'save profile QR image failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      dialogs.showBanner(l.subQrSaveFailed, level: BannerLevel.error);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _buildHostPill(BuildContext context, Color tileFill) {
    final colors = context.colorScheme;
    return Center(
      child: DecoratedBox(
        decoration: ShapeDecoration(color: tileFill, shape: AppShape.full),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: [
              ExcludeSemantics(
                child: GlyphIcon(
                  AppGlyphs.link,
                  size: 12,
                  color: colors.onSurfaceVariant,
                ),
              ),
              Flexible(
                child: Text(
                  _host,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.caption1
                      .of(context)
                      .copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQrStage(BuildContext context) {
    final l = context.appLocalizations;
    final fits = QrCodeView.fits(_qrPayload);
    final screenW = MediaQuery.sizeOf(context).width;
    final dialogInnerW = math.min(300.0, math.max(196.0, screenW - 112.0));
    final qrSize = math.min(200.0, math.max(152.0, dialogInnerW - 28.0));
    return Center(
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: Colors.white,
          shape: AppShape.all(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: fits
              ? QrCodeView(data: _qrPayload, size: qrSize)
              : Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    l.qrcodeTooLongTip,
                    textAlign: TextAlign.center,
                    style: AppTextStyle.footnote
                        .of(context)
                        .copyWith(color: const Color(0xFF333947)),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildPlanTile(
    BuildContext context, {
    required Color fill,
    required bool glass,
    required String label,
    required String value,
    double? usage,
  }) {
    final colors = context.colorScheme;
    final dark = colors.brightness == Brightness.dark;
    const tabular = [FontFeature.tabularFigures()];
    final trackColor = glass
        ? (dark ? Colors.white : Colors.black).withValues(alpha: 0.12)
        : colors.surfaceContainerHighest;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: fill,
        shape: AppShape.all(DashboardCorner.block),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 3,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: AppTextStyle.caption2
                    .of(context)
                    .copyWith(color: colors.onSurfaceVariant),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                softWrap: false,
                style: AppTextStyle.caption1
                    .of(context, emphasized: true)
                    .copyWith(color: colors.onSurface, fontFeatures: tabular),
              ),
            ),
            if (usage != null)
              ClipPath.shape(
                shape: AppShape.full,
                child: SizedBox(
                  height: 4,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: trackColor,
                      shape: AppShape.full,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: usage.clamp(0.03, 1.0),
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: colors.primary,
                            shape: AppShape.full,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanStrip(
    BuildContext context, {
    required Color tileFill,
    required bool glass,
    required SubscriptionInfo info,
  }) {
    final l = context.appLocalizations;
    final used = info.upload + info.download;
    final hasTotal = info.total > 0;
    final expire = info.expireDate;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (hasTotal)
            Expanded(
              flex: 13,
              child: _buildPlanTile(
                context,
                fill: tileFill,
                glass: glass,
                label: l.subQrTrafficLabel,
                value: '${used.traffic.show} / ${info.total.traffic.show}',
                usage: info.usage,
              ),
            ),
          Expanded(
            flex: 10,
            child: _buildPlanTile(
              context,
              fill: tileFill,
              glass: glass,
              label: l.subQrExpireLabel,
              value: expire != null
                  ? formatProfileQrDate(expire)
                  : l.subQrUnlimited,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUtilityPill(
    BuildContext context, {
    required Color fill,
    required Glyph glyph,
    required String label,
    required VoidCallback? onPressed,
  }) {
    final colors = context.colorScheme;
    final foreground = onPressed == null
        ? colors.onSurface.withValues(alpha: 0.38)
        : colors.onSurface;
    return PressSurface(
      fill: fill,
      shape: AppShape.full,
      minimum: const BoxConstraints(minHeight: 34),
      tapTarget: Size.zero,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          ExcludeSemantics(
            child: GlyphIcon(glyph, size: 14, fill: 1, color: foreground),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: AppTextStyle.caption1
                    .of(context, emphasized: true)
                    .copyWith(color: foreground),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionRow(
    BuildContext context, {
    required Glyph glyph,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final colors = context.colorScheme;
    return Semantics(
      toggled: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            spacing: 10,
            children: [
              ExcludeSemantics(
                child: GlyphIcon(
                  glyph,
                  size: 16,
                  color: colors.onSurfaceVariant,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 1,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.footnote
                          .of(context, emphasized: true)
                          .copyWith(color: colors.onSurface),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.caption2
                            .of(context)
                            .copyWith(color: colors.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionsPanel(
    BuildContext context, {
    required Color tileFill,
    required bool glass,
  }) {
    final l = context.appLocalizations;
    final dark = context.colorScheme.brightness == Brightness.dark;
    final hostDistinct = profileQrShouldShowHost(
      displayName: _displayName,
      host: _host,
      showHost: true,
    );
    final rows = <Widget>[
      if (hostDistinct)
        _buildOptionRow(
          context,
          glyph: AppGlyphs.link,
          title: l.subQrShowHost,
          subtitle: _host,
          value: _showHost,
          onChanged: (value) => setState(() => _showHost = value),
        ),
      if (_hasPlanInfo)
        _buildOptionRow(
          context,
          glyph: AppGlyphs.dataUsage,
          title: l.subQrShowPlan,
          value: _showPlanInfo,
          onChanged: (value) => setState(() => _showPlanInfo = value),
        ),
      if (_clashUriFits)
        _buildOptionRow(
          context,
          glyph: AppGlyphs.qrCode,
          title: l.subQrEmbedName,
          subtitle: l.subQrScanHintNamed,
          value: _embedName,
          onChanged: (value) => setState(() => _embedName = value),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    final dividerColor = (dark ? Colors.white : Colors.black).withValues(
      alpha: glass ? 0.10 : 0.08,
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: tileFill,
        shape: AppShape.all(DashboardCorner.block),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: SizedBox(
                  height: 0.67,
                  child: ColoredBox(color: dividerColor),
                ),
              ),
            rows[i],
          ],
        ],
      ),
    );
  }

  Widget _buildTitleBadge(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.primaryContainer,
          shape: AppShape.full,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              l.subQrBadge,
              maxLines: 1,
              softWrap: false,
              style: AppTextStyle.caption2
                  .of(context, emphasized: true)
                  .copyWith(
                    color: colors.onPrimaryContainer,
                    letterSpacing: 0.4,
                  ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildDialogActions(
    BuildContext context, {
    required bool canSave,
  }) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    return [
      TextButton(
        onPressed: () => Navigator.of(context).maybePop(),
        child: Text(l.close),
      ),
      TextButton(
        onPressed: canSave
            ? () => unawaited(_handleSave(forceFilePicker: false))
            : null,
        child: _saving
            ? Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  ActivityIndicator(size: 16, color: colors.onPrimary),
                  Flexible(
                    child: Text(
                      l.subQrSaveImage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              )
            : Text(l.subQrSaveImage),
      ),
    ];
  }

  Widget _buildUtilityRow(
    BuildContext context, {
    required Color tileFill,
    required bool canSave,
  }) {
    final l = context.appLocalizations;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        _buildUtilityPill(
          context,
          fill: tileFill,
          glyph: AppGlyphs.edit,
          label: l.subQrEditName,
          onPressed: _saving ? null : () => unawaited(_handleEditName()),
        ),
        if (system.isAndroid)
          _buildUtilityPill(
            context,
            fill: tileFill,
            glyph: AppGlyphs.export,
            label: l.subQrSaveFile,
            onPressed: canSave
                ? () => unawaited(_handleSave(forceFilePicker: true))
                : null,
          ),
        _buildUtilityPill(
          context,
          fill: tileFill,
          glyph: AppGlyphs.copy,
          label: l.copyLink,
          onPressed: () => unawaited(dialogs.copy(_qrPayload)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final glass = liquidGlassModeOf(context) != LiquidGlassMode.none;
    final tileFill = glass
        ? glassFillOf(colors)
        : SurfaceLevel.block.colorOf(colors);
    final info = widget.profile.subscriptionInfo;
    final showDistinctHost = profileQrShouldShowHost(
      displayName: _displayName,
      host: _host,
      showHost: _showHost,
    );
    final canSave = !_saving && QrCodeView.fits(_qrPayload);

    return AlertDialog(
      title: l.subQrTitle,
      trailing: _buildTitleBadge(context),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      actions: _buildDialogActions(context, canSave: canSave),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _displayName.trim().isEmpty ? appName : _displayName.trim(),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.title3
                .of(context, emphasized: true)
                .copyWith(color: colors.onSurface, height: 1.22),
          ),
          if (showDistinctHost) ...[
            const SizedBox(height: 6),
            _buildHostPill(context, tileFill),
          ],
          const SizedBox(height: 12),
          _buildQrStage(context),
          const SizedBox(height: 8),
          Text(
            _embedName && _clashUriFits
                ? l.subQrScanHintNamed
                : l.subQrScanHint,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.caption2
                .of(context)
                .copyWith(color: colors.onSurfaceVariant),
          ),
          if (_showPlanInfo && _hasPlanInfo && info != null) ...[
            const SizedBox(height: 10),
            _buildPlanStrip(
              context,
              tileFill: tileFill,
              glass: glass,
              info: info,
            ),
          ],
          const SizedBox(height: 10),
          _buildUtilityRow(context, tileFill: tileFill, canSave: canSave),
          const SizedBox(height: 10),
          _buildOptionsPanel(context, tileFill: tileFill, glass: glass),
        ],
      ),
    );
  }
}
