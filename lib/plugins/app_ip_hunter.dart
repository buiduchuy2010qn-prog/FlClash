import 'dart:async';

import 'package:fl_clash/plugins/app.dart';
import 'package:flutter/foundation.dart' show immutable;

@immutable
class CellularIpHunterStatus {
  const CellularIpHunterStatus({
    this.running = false,
    this.round = 0,
    this.maxRounds = 10,
    this.currentIp = '',
    this.matched = false,
    this.matchedPrefix = '',
    this.mode = '',
    this.cancelled = false,
    this.needPrivilege = false,
    this.rootAvailable = false,
    this.error = '',
    this.nextWaitSec = 0,
  });

  factory CellularIpHunterStatus.fromMap(Map<dynamic, dynamic>? raw) {
    if (raw == null) return const CellularIpHunterStatus();
    return CellularIpHunterStatus(
      running: raw['running'] == true,
      round: (raw['round'] as num?)?.toInt() ?? 0,
      maxRounds: (raw['maxRounds'] as num?)?.toInt() ?? 10,
      currentIp: raw['currentIp']?.toString().trim() ?? '',
      matched: raw['matched'] == true,
      matchedPrefix: raw['matchedPrefix']?.toString().trim() ?? '',
      mode: raw['mode']?.toString().trim() ?? '',
      cancelled: raw['cancelled'] == true,
      needPrivilege: raw['needPrivilege'] == true,
      rootAvailable: raw['rootAvailable'] == true,
      error: raw['error']?.toString().trim() ?? '',
      nextWaitSec: (raw['nextWaitSec'] as num?)?.toInt() ?? 0,
    );
  }

  final bool running;
  final int round;
  final int maxRounds;
  final String currentIp;
  final bool matched;
  final String matchedPrefix;
  final String mode;
  final bool cancelled;
  final bool needPrivilege;
  final bool rootAvailable;
  final String error;
  final int nextWaitSec;
}

extension AppIpHunter on App {
  Future<CellularIpHunterStatus> startIpHunter({
    required String prefixes,
    int maxRounds = 10,
    bool useRootRadioRestart = false,
    bool airplaneMode = false,
  }) async {
    try {
      final raw = await methodChannel
          .invokeMapMethod<dynamic, dynamic>('startIpHunter', {
            'prefixes': prefixes,
            'maxRounds': maxRounds,
            'useRootRadioRestart': useRootRadioRestart,
            'airplaneMode': airplaneMode,
          })
          .timeout(const Duration(seconds: 6));
      return CellularIpHunterStatus.fromMap(raw);
    } catch (_) {
      return const CellularIpHunterStatus(error: 'channel_error');
    }
  }

  Future<CellularIpHunterStatus> stopIpHunter() async {
    try {
      final raw = await methodChannel
          .invokeMapMethod<dynamic, dynamic>('stopIpHunter')
          .timeout(const Duration(seconds: 4));
      return CellularIpHunterStatus.fromMap(raw);
    } catch (_) {
      return const CellularIpHunterStatus(cancelled: true);
    }
  }

  Future<CellularIpHunterStatus> getIpHunterStatus() async {
    try {
      final raw = await methodChannel
          .invokeMapMethod<dynamic, dynamic>('getIpHunterStatus')
          .timeout(const Duration(seconds: 4));
      return CellularIpHunterStatus.fromMap(raw);
    } catch (_) {
      return const CellularIpHunterStatus();
    }
  }
}
