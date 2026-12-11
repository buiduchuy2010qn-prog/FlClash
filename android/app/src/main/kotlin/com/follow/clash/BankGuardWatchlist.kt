package com.follow.clash

internal enum class GuardSyncOutcome {
    FOREGROUND_SERVICE,
    FALLBACK_NOTIFICATION,
    STOPPED,
}

internal interface BankGuardHost {
    val isBankPrivacyActive: Boolean
    val hasNotificationPermission: Boolean

    fun ensureChannel()

    fun startForegroundService()

    fun stopService()

    fun postFallbackNotification(notificationId: Int)

    fun cancelNotification(notificationId: Int)
}

internal fun syncBankGuard(host: BankGuardHost): GuardSyncOutcome {
    if (!host.isBankPrivacyActive || !host.hasNotificationPermission) {
        runCatching { host.stopService() }
        runCatching { host.cancelNotification(BankGuardService.NOTIFICATION_ID) }
        return GuardSyncOutcome.STOPPED
    }
    runCatching { host.ensureChannel() }
    return try {
        host.startForegroundService()
        GuardSyncOutcome.FOREGROUND_SERVICE
    } catch (_: SecurityException) {
        runCatching { host.postFallbackNotification(BankGuardService.NOTIFICATION_ID) }
        GuardSyncOutcome.FALLBACK_NOTIFICATION
    } catch (_: IllegalStateException) {
        runCatching { host.postFallbackNotification(BankGuardService.NOTIFICATION_ID) }
        GuardSyncOutcome.FALLBACK_NOTIFICATION
    }
}

internal val BUILTIN_BANK_PACKAGES = setOf(
    "vn.gov.etax.etaxmobile",
    "com.vnid",
    "com.bhxhapp",
    "com.VCB",
    "com.mbmobile",
    "vn.com.techcombank.bb.app",
    "com.vnpay.bidv",
    "com.vietinbank.ipay",
    "mobile.acb.com.vn",
    "com.vnpay.vpbankonline",
    "com.tpb.mb.gprsandroid",
    "com.sacombank.ewallet",
    "vn.shb.mbanking",
    "com.vnpay.hdbank",
    "com.ocb.omniextra",
    "com.vnpay.Agribank3g",
    "vn.cake.bank",
    "xyz.be.cake",
    "io.lifestyle.timo",
    "com.mservice.momotransfer",
    "vn.zalopay.app",
    "vn.com.vng.zalopay",
    "vn.vnpay.wallet",
    "com.bplus.vtpay",
    "com.MSB.mbank",
    "com.msb.digibank.retail",
    "ops.namabank.com.vn",
    "com.seabank.mbanking",
    "com.lpbank.lv24h",
    "vn.com.lpbank.digibank",
    "com.vib.myvib2",
    "com.shopee.sz",
    "com.beeasy.toppay",
    "com.shinhan.global.vn.bank",
    "vn.banvietbank.digimi",
    "com.pvcombank.pvconnect",
    "com.pvcombank.retail",
    "com.vetc.customer",
    "com.viettel.etc.epass",
    "com.wooribank.smart.vn",
    "com.uob.mightyvn",
    "com.kienlongbank.klbplus",
    "com.abbank.abditizen",
    "vn.abbank.retail",
    "com.bacabank.mobile",
    "vn.com.eximbank.edigi",
    "vn.com.ncb.izimobile",
    "vn.bankhub.mobile",
)

internal val BUILTIN_BANK_PREFIXES = listOf(
    "vn.gov.",
    "gov.vn.",
    "com.vnpay.",
)

internal fun isWatchedBankPackage(
    packageName: String?,
    customSafeApps: Collection<String> = emptyList(),
): Boolean {
    val clean = packageName?.trim().orEmpty()
    if (clean.isEmpty()) return false
    if (clean in BUILTIN_BANK_PACKAGES || clean in customSafeApps) return true
    return BUILTIN_BANK_PREFIXES.any { clean.startsWith(it) }
}

internal fun shouldTriggerBankAlert(
    foregroundPkg: String?,
    isWatched: Boolean,
    debuggingExposed: Boolean,
    lastAlertPkg: String?,
    lastAlertAtMs: Long,
    nowMs: Long,
    cooldownMs: Long = 20_000L,
): Boolean {
    if (!debuggingExposed || !isWatched) return false
    val pkg = foregroundPkg?.trim().orEmpty()
    if (pkg.isEmpty()) return false
    if (pkg != lastAlertPkg) return true
    return nowMs - lastAlertAtMs >= cooldownMs
}
