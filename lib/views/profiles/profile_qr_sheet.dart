import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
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
    showNestedSheet<void>(
      context,
      builder: (_) => ProfileQrSheet(profile: profile),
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
  final _posterKey = GlobalKey();
  late final ScrollController _controller;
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
    _controller = sheetScrollController(context);
    _displayName = widget.profile.realLabel;
    _showHost = _host.isNotEmpty;
    _showPlanInfo = _hasPlanInfo;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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

  Future<void> _handleSave({required bool forceFilePicker}) async {
    if (_saving || !QrCodeView.fits(_qrPayload)) return;
    final l = context.appLocalizations;
    setState(() => _saving = true);
    try {
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final capture = widget.captureOverride ?? captureRepaintBoundaryPng;
      final bytes = await capture(_posterKey);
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

  Widget _buildSecondaryAction(
    BuildContext context, {
    required bool glass,
    required Glyph glyph,
    required String label,
    required VoidCallback? onPressed,
  }) {
    if (!glass) {
      return TonalButton(
        size: TonalButtonSize.section,
        glyph: glyph,
        label: label,
        onPressed: onPressed,
      );
    }
    final colors = context.colorScheme;
    final foreground = onPressed == null
        ? colors.onSurface.withValues(alpha: 0.38)
        : colors.onSurface;
    return ElasticPress(
      enabled: onPressed != null,
      child: LiquidGlass(
        style: LiquidGlassStyle.regular(colors),
        child: PressSurface(
          fill: Colors.transparent,
          shape: AppShape.full,
          minimum: const BoxConstraints(minHeight: 36),
          tapTarget: Size.zero,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          onPressed: onPressed,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              ExcludeSemantics(
                child: GlyphIcon(glyph, size: 16, fill: 1, color: foreground),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyle.footnote
                        .of(context, emphasized: true)
                        .copyWith(color: foreground),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActions(BuildContext context, {required bool glass}) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final canSave = !_saving && QrCodeView.fits(_qrPayload);
    final primaryStyle = ButtonStyle.from(
      backgroundColor: glass ? Colors.transparent : colors.primary,
      disabledBackgroundColor: glass ? Colors.transparent : null,
      foregroundColor: colors.onPrimary,
      disabledForegroundColor: colors.onSurface.withValues(alpha: 0.38),
      backgroundBuilder: glass
          ? LiquidGlass.buttonBackground(
              (states) => states.contains(WidgetState.disabled)
                  ? LiquidGlassStyle.regular(colors)
                  : LiquidGlassStyle.tinted(colors, colors.primary),
            )
          : null,
      minimumSize: const Size.fromHeight(46),
      shape: AppShape.full,
      pressLook: glass ? PressLook.none : PressLook.tint,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        ElasticPress(
          enabled: canSave,
          child: FilledButton(
            style: primaryStyle,
            onPressed: canSave
                ? () => unawaited(_handleSave(forceFilePicker: false))
                : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                if (_saving)
                  ActivityIndicator(size: 18, color: colors.onPrimary)
                else
                  GlyphIcon(
                    AppGlyphs.cloudDownload,
                    size: 18,
                    fill: 1,
                    color: canSave
                        ? colors.onPrimary
                        : colors.onSurface.withValues(alpha: 0.38),
                  ),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(l.subQrSaveImage, maxLines: 1, softWrap: false),
                  ),
                ),
              ],
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _buildSecondaryAction(
              context,
              glass: glass,
              glyph: AppGlyphs.edit,
              label: l.subQrEditName,
              onPressed: _saving ? null : () => unawaited(_handleEditName()),
            ),
            if (system.isAndroid)
              _buildSecondaryAction(
                context,
                glass: glass,
                glyph: AppGlyphs.export,
                label: l.subQrSaveFile,
                onPressed: canSave
                    ? () => unawaited(_handleSave(forceFilePicker: true))
                    : null,
              ),
            _buildSecondaryAction(
              context,
              glass: glass,
              glyph: AppGlyphs.copy,
              label: l.copyLink,
              onPressed: () => unawaited(dialogs.copy(_qrPayload)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOptionsSection(BuildContext context) {
    final l = context.appLocalizations;
    final hostDistinct = profileQrShouldShowHost(
      displayName: _displayName,
      host: _host,
      showHost: true,
    );
    final items = <Widget>[
      if (hostDistinct)
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.link),
          title: Text(l.subQrShowHost),
          subtitle: Text(_host, maxLines: 1, overflow: TextOverflow.ellipsis),
          value: _showHost,
          onChanged: (value) => setState(() => _showHost = value),
        ),
      if (_hasPlanInfo)
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.dataUsage),
          title: Text(l.subQrShowPlan),
          value: _showPlanInfo,
          onChanged: (value) => setState(() => _showPlanInfo = value),
        ),
      if (_clashUriFits)
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.qrCode),
          title: Text(l.subQrEmbedName),
          subtitle: Text(
            l.subQrScanHintNamed,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          value: _embedName,
          onChanged: (value) => setState(() => _embedName = value),
        ),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return generateSection(title: l.options, items: items);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final glassMode = liquidGlassModeOf(context);
    final glass = glassMode != LiquidGlassMode.none;
    final margin = context.listInsets.margin;
    final horizontalInsets = EdgeInsets.symmetric(horizontal: margin);

    return Scaffold(
      title: l.subQrTitle,
      body: ListView(
        controller: _controller,
        padding: EdgeInsets.only(
          top: math.max(0, context.contentTopPadding - 12),
          bottom: 28 + context.bottomInset,
        ),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final maxPosterWidth = math.min(
                420.0 + margin * 2,
                constraints.maxWidth,
              );
              final posterWidth = math.max(292.0, maxPosterWidth);
              return Center(
                child: RepaintBoundary(
                  key: _posterKey,
                  child: ProfileQrPosterCard(
                    width: posterWidth,
                    outerPadding: EdgeInsets.symmetric(
                      horizontal: margin,
                      vertical: 12,
                    ),
                    displayName: _displayName,
                    qrData: _qrPayload,
                    host: _host,
                    glassMode: glassMode,
                    showHost: _showHost,
                    showPlanInfo: _showPlanInfo,
                    embedName: _embedName && _clashUriFits,
                    subscriptionInfo: widget.profile.subscriptionInfo,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 6),
          Padding(
            padding: horizontalInsets,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: _buildActions(context, glass: glass),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: horizontalInsets,
            child: _buildOptionsSection(context),
          ),
        ],
      ),
    );
  }
}
