import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<Map<String, dynamic>?> loadProfileRawDnsMap({
  required Profile? profile,
  required CoreController core,
}) async {
  if (profile == null || profile.type == ProfileType.custom) return null;
  try {
    final path = await appPath.getProfilePath(profile.id.toString());
    final file = File(path);
    if (!await file.exists() ||
        await file.length() > defaultMaxAuditYamlBytes) {
      return null;
    }
    final text = await file.readAsString();
    final Object? parsed;
    if (profile.ageSecretKey.isNotEmpty &&
        text.startsWith('age-encryption.org/')) {
      parsed = await core.readConfig(profile.id);
    } else {
      parsed = loadPlainYaml(text);
    }
    if (parsed is! Map) return null;
    for (final entry in parsed.entries) {
      if (entry.key?.toString().toLowerCase() == 'dns' && entry.value is Map) {
        return {
          for (final sub in (entry.value as Map).entries)
            if (sub.key != null) sub.key.toString().toLowerCase(): sub.value,
        };
      }
    }
  } catch (_) {}
  return null;
}

final profileRawDnsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>?, int?>((ref, profileId) async {
      if (profileId == null) return null;
      final profile = ref.watch(
        profilesProvider.select((profiles) => profiles.getProfile(profileId)),
      );
      return loadProfileRawDnsMap(
        profile: profile,
        core: ref.read(coreHandlerProvider),
      );
    });
