part of '../action.dart';

extension ProfilesAlertsAction on ProfilesAction {
  Future<void> checkCurrentProfileAlerts() async {
    final profile = _alertsRef.read(currentProfileProvider);
    if (profile == null) return;
    await _maybeNotifySubscriptionHealth(_alertsRef, profile);
    if (!_alertsRef.read(profileSecurityProvider).containsKey(profile.id)) {
      unawaited(
        _alertsRef
            .read(profileSecurityProvider.notifier)
            .scanProfile(profile, notifyIfDangerous: true),
      );
    }
  }
}

const _subAlertCooldown = Duration(hours: 12);

Future<void> _maybeNotifySubscriptionHealth(Ref ref, Profile profile) async {
  final alertsEnabled = await ref
      .read(expiryAlertsEnabledProvider.notifier)
      .ensureHydrated();
  final deviceMeta = ref.read(effectiveProfileDeviceMetaProvider(profile.id));
  final alert = evaluateSubscriptionAlert(
    profile.subscriptionInfo,
    deviceMeta: deviceMeta,
  );
  if (alert == null) return;
  final storedLedger = await preferences.getLastSubAlertLedger();
  if (!shouldDispatchSubscriptionAlert(
    storedLedger,
    profile.id,
    alert,
    cooldown: _subAlertCooldown,
  )) {
    return;
  }
  await preferences.setLastSubAlertLedger(
    recordDispatchedSubscriptionAlert(storedLedger, profile.id, alert),
  );
  if (!ref.mounted) return;
  final l = currentAppLocalizations;
  final message = switch (alert.kind) {
    SubscriptionAlertKind.expiredOrExhausted => l.subExpiredOrExhaustedWarning,
    SubscriptionAlertKind.deviceLimitExceeded =>
      l.subDeviceLimitExceededWarning(
        alert.onlineDevices ?? 0,
        alert.deviceLimit ?? 0,
      ),
    SubscriptionAlertKind.lowQuota => l.subQuotaLowWarning(
      alert.remainingPercent ?? 0,
    ),
    SubscriptionAlertKind.expiringSoon =>
      alert.hoursLeft != null
          ? l.subExpiringHoursWarning(alert.hoursLeft!)
          : l.subExpiringSoonWarning(alert.daysLeft ?? 0),
  };
  dialogs.showBanner(message, level: BannerLevel.warning);
  if (alertsEnabled && system.isAndroid) {
    unawaited(
      app?.showAlertNotification(
        id: 2000 + (profile.id.abs() % 500),
        title: l.subAlertNotificationTitle(profile.realLabel),
        body: message,
      ),
    );
  } else if (alertsEnabled && system.isWindows) {
    unawaited(
      showWindowsAlertNotification(
        title: l.subAlertNotificationTitle(profile.realLabel),
        body: message,
      ),
    );
  }
}
