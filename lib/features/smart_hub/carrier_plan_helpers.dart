import 'dart:math' as math;

import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter/foundation.dart';

enum DataPlanAlertLevel { healthy, caution, critical, expired }

@immutable
class DataPlanSummary {
  const DataPlanSummary({
    required this.usedBytes,
    required this.totalBytes,
    required this.remainingBytes,
    required this.usageRatio,
    required this.expireDate,
    required this.daysUntilExpiry,
    required this.hoursUntilExpiry,
    required this.dailyBudgetBytes,
    required this.alertLevel,
  });

  final int usedBytes;
  final int totalBytes;
  final int remainingBytes;
  final double usageRatio;
  final DateTime? expireDate;
  final int? daysUntilExpiry;
  final int? hoursUntilExpiry;
  final int? dailyBudgetBytes;
  final DataPlanAlertLevel alertLevel;

  bool get hasQuota => totalBytes > 0;

  bool get isExpired => alertLevel == DataPlanAlertLevel.expired;
}

DataPlanSummary? summarizeDataPlan(SubscriptionInfo? info, {DateTime? now}) {
  if (info == null) {
    return null;
  }
  final hasQuota = info.total > 0;
  final hasExpiry = info.expire > 0;
  if (!hasQuota && !hasExpiry) {
    return null;
  }
  final refNow = now ?? DateTime.now();
  final usedBytes = math.max(0, info.upload + info.download);
  final totalBytes = math.max(0, info.total);
  final remainingBytes = hasQuota ? math.max(0, totalBytes - usedBytes) : 0;
  final usageRatio = hasQuota
      ? (usedBytes / totalBytes).clamp(0.0, 1.0).toDouble()
      : 0.0;
  final expireDate = info.expireDate;

  int? daysUntilExpiry;
  int? hoursUntilExpiry;
  var expiredByDate = false;
  if (expireDate != null) {
    final diff = expireDate.difference(refNow);
    if (diff.isNegative || diff == Duration.zero) {
      expiredByDate = true;
      daysUntilExpiry = 0;
      hoursUntilExpiry = 0;
    } else {
      hoursUntilExpiry = diff.inHours;
      daysUntilExpiry = diff.inDays;
    }
  }

  final dailyBudgetBytes =
      hasQuota &&
          !expiredByDate &&
          daysUntilExpiry != null &&
          daysUntilExpiry > 0
      ? remainingBytes ~/ daysUntilExpiry
      : null;

  final DataPlanAlertLevel alertLevel;
  if (expiredByDate || (hasQuota && remainingBytes <= 0)) {
    alertLevel = DataPlanAlertLevel.expired;
  } else if ((hasQuota && usageRatio >= 0.90) ||
      (hoursUntilExpiry != null && hoursUntilExpiry <= 24)) {
    alertLevel = DataPlanAlertLevel.critical;
  } else if ((hasQuota && usageRatio >= 0.75) ||
      (daysUntilExpiry != null && daysUntilExpiry <= 3)) {
    alertLevel = DataPlanAlertLevel.caution;
  } else {
    alertLevel = DataPlanAlertLevel.healthy;
  }

  return DataPlanSummary(
    usedBytes: usedBytes,
    totalBytes: totalBytes,
    remainingBytes: remainingBytes,
    usageRatio: usageRatio,
    expireDate: expireDate,
    daysUntilExpiry: daysUntilExpiry,
    hoursUntilExpiry: hoursUntilExpiry,
    dailyBudgetBytes: dailyBudgetBytes,
    alertLevel: alertLevel,
  );
}

String formatDataPlanCountdown(AppLocalizations l, DataPlanSummary summary) {
  if (summary.expireDate == null) {
    return l.infiniteTime;
  }
  if (summary.isExpired && (summary.hoursUntilExpiry ?? 0) <= 0) {
    return l.dataPlanExpired;
  }
  final days = summary.daysUntilExpiry ?? 0;
  if (days >= 1) {
    return l.dataPlanDaysLeft(days);
  }
  final hours = math.max(1, summary.hoursUntilExpiry ?? 1);
  return l.dataPlanHoursLeft(hours);
}
