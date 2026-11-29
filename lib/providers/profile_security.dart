import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/database.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/smart_hub/profile_security_sheet.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/app.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/mobile_features.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/banner.dart';

bool isProfileReportTrusted(
  Map<int, Set<String>> trustedMap,
  int profileId,
  ProfileSecurityReport? report,
) {
  final acked = trustedMap[profileId];
  if (acked == null) return false;
  if (report == null) return true;
  return report.hardDangerCodes.difference(acked).isEmpty;
}

class TrustedProfileSecurityNotifier extends Notifier<Map<int, Set<String>>> {
  var _disposed = false;
  Completer<void>? _hydratedCompleter;

  Future<void> ensureHydrated() =>
      _hydratedCompleter?.future ?? Future<void>.value();

  @override
  Map<int, Set<String>> build() {
    _disposed = false;
    final completer = Completer<void>();
    _hydratedCompleter = completer;
    ref.onDispose(() {
      _disposed = true;
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    unawaited(_hydrate(completer));
    return const {};
  }

  Future<void> _hydrate(Completer<void> completer) async {
    try {
      final raw = await preferences.getTrustedSecurityProfiles();
      if (_disposed || raw == null || raw.isEmpty) return;
      final decoded = json.decode(raw);
      if (decoded is! Map) return;
      final rawEntries = decoded['entries'];
      if (rawEntries is! Map) return;
      final parsed = <int, Set<String>>{};
      for (final entry in rawEntries.entries) {
        final id = int.tryParse(entry.key.toString());
        if (id == null) continue;
        final codes = <String>{
          if (entry.value is List)
            for (final item in entry.value as List) item.toString(),
        };
        parsed[id] = Set.unmodifiable(codes);
      }
      state = Map.unmodifiable(parsed);
    } catch (_) {
    } finally {
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  bool isTrustedFor(int profileId, ProfileSecurityReport? report) =>
      isProfileReportTrusted(state, profileId, report);

  Future<void> _persist() async {
    final payload = json.encode({
      'v': 1,
      'entries': {
        for (final entry in state.entries)
          entry.key.toString(): entry.value.toList()..sort(),
      },
    });
    await preferences.setTrustedSecurityProfiles(payload);
  }

  Future<void> trustProfile(
    int profileId,
    ProfileSecurityReport? report,
  ) async {
    await ensureHydrated();
    if (_disposed) return;
    final acked = Set<String>.unmodifiable(
      report?.hardDangerCodes ?? const <String>{},
    );
    state = Map.unmodifiable({...state, profileId: acked});
    await _persist();
  }

  Future<void> untrustProfile(int profileId) async {
    await ensureHydrated();
    if (_disposed || !state.containsKey(profileId)) return;
    final next = Map<int, Set<String>>.from(state)..remove(profileId);
    state = Map.unmodifiable(next);
    await _persist();
  }
}

final trustedProfileSecurityProvider =
    NotifierProvider<TrustedProfileSecurityNotifier, Map<int, Set<String>>>(
      TrustedProfileSecurityNotifier.new,
    );

class ProfileSecurityNotifier
    extends Notifier<Map<int, ProfileSecurityReport>> {
  var _disposed = false;
  final Set<int> _notifiedDangerIds = {};

  @override
  Map<int, ProfileSecurityReport> build() {
    _disposed = false;
    _notifiedDangerIds.clear();
    ref.onDispose(() => _disposed = true);
    return const {};
  }

  Future<String> _readProfileYaml(Profile profile) async {
    if (profile.type == ProfileType.custom) {
      final (proxies, rules) = await (
        database.customProxiesDao.query().get(),
        database.rulesDao.queryProfileRules(profile.id).get(),
      ).wait;
      return yaml.encode({
        'proxies': [for (final p in proxies) p.definition],
        'rules': [for (final r in rules) r.rawValue],
      });
    }
    final path = await appPath.getProfilePath(profile.id.toString());
    final file = File(path);
    if (!await file.exists()) {
      return '';
    }
    final length = await file.length();
    if (length > 4 * 1024 * 1024) {
      return '';
    }
    final text = await file.readAsString();
    if (profile.ageSecretKey.isNotEmpty &&
        text.startsWith('age-encryption.org/')) {
      try {
        final decoded = await ref
            .read(coreHandlerProvider)
            .readConfig(profile.id);
        return yaml.encode(decoded);
      } catch (_) {
        return '';
      }
    }
    return text;
  }

  Future<ProfileSecurityReport?> scanProfile(
    Profile profile, {
    bool notifyIfDangerous = false,
  }) async {
    try {
      final rawYaml = await _readProfileYaml(profile);
      final report = await compute(auditProfileSecurityTask, (
        rawYaml: rawYaml,
        subscriptionUrl: profile.type == ProfileType.url ? profile.url : null,
      ));
      if (_disposed) return report;
      state = {...state, profile.id: report};
      if (notifyIfDangerous && report.isDangerous) {
        await ref
            .read(trustedProfileSecurityProvider.notifier)
            .ensureHydrated();
        final isTrusted = ref
            .read(trustedProfileSecurityProvider.notifier)
            .isTrustedFor(profile.id, report);
        if (!isTrusted && _notifiedDangerIds.add(profile.id)) {
          final l = currentAppLocalizations;
          final title = l.securityAlertTitle(profile.realLabel);
          final body = l.securityAlertBody(report.score, report.criticalCount);
          dialogs.showBanner(
            '$title: $body',
            level: BannerLevel.warning,
            onTap: () {
              final ctx = globalState.navigatorKey.currentContext;
              if (ctx != null && ctx.mounted) {
                unawaited(showProfileSecuritySheet(ctx, profile));
              }
            },
          );
          if (ref.read(expiryAlertsEnabledProvider)) {
            if (system.isAndroid) {
              unawaited(
                app?.showAlertNotification(
                  id: 3000 + (profile.id.abs() % 500),
                  title: title,
                  body: body,
                ),
              );
            } else if (system.isWindows) {
              unawaited(
                windows?.showAlertNotification(title: title, body: body),
              );
            }
          }
        }
      }
      return report;
    } catch (error) {
      commonPrint.log(
        'scanProfile(${profile.id}) failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  void remove(int profileId) {
    _notifiedDangerIds.remove(profileId);
    unawaited(
      ref
          .read(trustedProfileSecurityProvider.notifier)
          .untrustProfile(profileId),
    );
    if (!state.containsKey(profileId)) return;
    final next = Map<int, ProfileSecurityReport>.from(state)..remove(profileId);
    state = Map.unmodifiable(next);
  }
}

final profileSecurityProvider =
    NotifierProvider<ProfileSecurityNotifier, Map<int, ProfileSecurityReport>>(
      ProfileSecurityNotifier.new,
    );
