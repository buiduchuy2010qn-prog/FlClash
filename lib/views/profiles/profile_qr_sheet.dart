import 'dart:async';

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
  late String _displayName;
  late bool _showHost;
  late bool _showPlanInfo;
  bool _embedName = false;
  bool _saving = false;
  bool _themeInitialized = false;
  ProfileQrCardTheme _theme = ProfileQrCardTheme.dark;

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_themeInitialized) {
      _themeInitialized = true;
      _theme = context.colorScheme.brightness == Brightness.dark
          ? ProfileQrCardTheme.dark
          : ProfileQrCardTheme.light;
    }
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
      await WidgetsBinding.instance.endOfFrame;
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

  Widget _buildThemeSelector(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final options = <(ProfileQrCardTheme, String, Glyph)>[
      (ProfileQrCardTheme.light, l.subQrThemeLight, AppGlyphs.sun),
      (ProfileQrCardTheme.dark, l.subQrThemeDark, AppGlyphs.pureBlack),
      (ProfileQrCardTheme.accent, l.subQrThemeAccent, AppGlyphs.palette),
    ];
    return Row(
      spacing: 8,
      children: [
        for (final (mode, label, glyph) in options)
          Expanded(
            child: Semantics(
              button: true,
              selected: _theme == mode,
              label: label,
              child: Card(
                radius: AppCorner.lg,
                isSelected: _theme == mode,
                fill: _theme == mode
                    ? colors.primaryContainer
                    : context.raisedSurfaceLevel.colorOf(colors),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                onPressed: () => setState(() => _theme = mode),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 6,
                  children: [
                    ExcludeSemantics(
                      child: GlyphIcon(
                        glyph,
                        size: 16,
                        color: _theme == mode
                            ? colors.onPrimaryContainer
                            : colors.onSurfaceVariant,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.footnote
                            .of(context, emphasized: _theme == mode)
                            .copyWith(
                              color: _theme == mode
                                  ? colors.onPrimaryContainer
                                  : colors.onSurface,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final canSave = !_saving && QrCodeView.fits(_qrPayload);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        FilledButton(
          style: ButtonStyle.from(
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
            minimumSize: const Size.fromHeight(46),
            shape: AppShape.full,
          ),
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
                  color: colors.onPrimary,
                ),
              Flexible(
                child: Text(
                  l.subQrSaveImage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            TonalButton(
              size: TonalButtonSize.section,
              glyph: AppGlyphs.edit,
              label: l.subQrEditName,
              onPressed: _saving ? null : () => unawaited(_handleEditName()),
            ),
            if (system.isAndroid)
              TonalButton(
                size: TonalButtonSize.section,
                glyph: AppGlyphs.export,
                label: l.subQrSaveFile,
                onPressed: canSave
                    ? () => unawaited(_handleSave(forceFilePicker: true))
                    : null,
              ),
            TonalButton(
              size: TonalButtonSize.section,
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
    final items = <Widget>[
      if (_host.isNotEmpty)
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
            maxLines: 1,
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
    return Scaffold(
      title: l.subQrTitle,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.contentTopPadding,
          bottom: 28 + context.bottomInset,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: RepaintBoundary(
                        key: _posterKey,
                        child: ProfileQrPosterCard(
                          displayName: _displayName,
                          qrData: _qrPayload,
                          host: _host,
                          theme: _theme,
                          showHost: _showHost,
                          showPlanInfo: _showPlanInfo,
                          embedName: _embedName && _clashUriFits,
                          subscriptionInfo: widget.profile.subscriptionInfo,
                        ),
                      ),
                    ),
                  ),
                  _buildThemeSelector(context),
                  _buildActions(context),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildOptionsSection(context),
        ],
      ),
    );
  }
}
