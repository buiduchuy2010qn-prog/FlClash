import 'dart:convert';
import 'dart:io' show HttpClient, Platform;

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

const versionGateManifestUrl =
    'https://raw.githubusercontent.com/buiduchuy2010qn-prog/FlClash/main/min_version.json';
const versionGateCacheTtl = Duration(hours: 6);

class VersionGatePolicy {
  const VersionGatePolicy({
    required this.minVersionCode,
    required this.latestVersion,
    required this.downloadUrl,
    required this.message,
    required this.fetchedAt,
  });

  final int minVersionCode;
  final String latestVersion;
  final String downloadUrl;
  final String message;
  final DateTime fetchedAt;

  bool isExpired({DateTime? now}) {
    final current = now ?? DateTime.now();
    return current.difference(fetchedAt) >= versionGateCacheTtl;
  }

  Map<String, Object> toJson() => {
    'minVersionCode': minVersionCode,
    'latestVersion': latestVersion,
    'downloadUrl': downloadUrl,
    'message': message,
    'fetchedAtMs': fetchedAt.millisecondsSinceEpoch,
  };

  static VersionGatePolicy? fromJson(
    Map<dynamic, dynamic>? raw, {
    DateTime? fallbackFetchedAt,
    String? platform,
    bool trustFetchedAt = false,
  }) {
    if (raw == null) return null;
    final fetchedMs = trustFetchedAt
        ? (raw['fetchedAtMs'] as num?)?.toInt()
        : null;
    final fetchedAt = fetchedMs != null
        ? DateTime.fromMillisecondsSinceEpoch(fetchedMs)
        : (fallbackFetchedAt ?? DateTime.now());
    final scoped = platform != null ? raw[platform] : null;
    if (scoped is Map) {
      return fromJson(
        scoped,
        fallbackFetchedAt: fetchedAt,
        trustFetchedAt: false,
      );
    }
    if (platform != null &&
        platform != 'android' &&
        (raw['android'] is Map || raw['windows'] is Map)) {
      return VersionGatePolicy(
        minVersionCode: 0,
        latestVersion: '',
        downloadUrl: '',
        message: '',
        fetchedAt: fetchedAt,
      );
    }
    final minCode = (raw['minVersionCode'] as num?)?.toInt();
    if (minCode == null || minCode < 0) return null;
    return VersionGatePolicy(
      minVersionCode: minCode,
      latestVersion: (raw['latestVersion'] as String?)?.trim() ?? '',
      downloadUrl: (raw['downloadUrl'] as String?)?.trim() ?? '',
      message: (raw['message'] as String?)?.trim() ?? '',
      fetchedAt: fetchedAt,
    );
  }

  static VersionGatePolicy? decodeCache(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = json.decode(raw);
      if (decoded is! Map) return null;
      return fromJson(decoded, trustFetchedAt: true);
    } catch (_) {
      return null;
    }
  }

  String encodeCache() => json.encode(toJson());
}

class VersionGateState {
  const VersionGateState({
    this.policy,
    this.blocked = false,
    this.checking = false,
  });

  final VersionGatePolicy? policy;
  final bool blocked;
  final bool checking;

  VersionGateState copyWith({
    VersionGatePolicy? policy,
    bool? blocked,
    bool? checking,
  }) {
    return VersionGateState(
      policy: policy ?? this.policy,
      blocked: blocked ?? this.blocked,
      checking: checking ?? this.checking,
    );
  }
}

class VersionGateEvaluator {
  const VersionGateEvaluator();

  static bool isBlocked({
    required int currentVersionCode,
    required VersionGatePolicy? policy,
  }) {
    if (policy == null ||
        policy.minVersionCode <= 0 ||
        currentVersionCode <= 0) {
      return false;
    }
    return currentVersionCode < policy.minVersionCode;
  }

  @visibleForTesting
  static HttpClient createVerifyingHttpClient() {
    final client = HttpClient();
    client.badCertificateCallback = (_, _, _) => false;
    return client;
  }

  @visibleForTesting
  Dio createDefaultClient() {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 6),
        responseType: ResponseType.plain,
      ),
    );
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: createVerifyingHttpClient,
    );
    return dio;
  }

  Future<VersionGatePolicy?> fetchPolicy({
    Dio? client,
    String url = versionGateManifestUrl,
    DateTime? now,
    String? platform,
  }) async {
    final dio = client ?? createDefaultClient();
    try {
      final response = await dio.get<String>(url);
      final body = response.data;
      if (body == null || body.trim().isEmpty) return null;
      final decoded = json.decode(body);
      if (decoded is! Map) return null;
      return VersionGatePolicy.fromJson(
        decoded,
        fallbackFetchedAt: now ?? DateTime.now(),
        platform: platform ?? Platform.operatingSystem,
      );
    } catch (_) {
      return null;
    } finally {
      if (client == null) {
        dio.close();
      }
    }
  }
}
