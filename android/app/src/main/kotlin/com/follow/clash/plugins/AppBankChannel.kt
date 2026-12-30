package com.follow.clash.plugins

import android.content.Context
import com.follow.clash.BankGuardService
import com.follow.clash.DeveloperPrivacyManager
import com.follow.clash.OemCompatHelper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel.Result
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

/**
 * Handles MethodChannel actions for Bank Privacy / Developer Hide,
 * continuous Bank Guard, Usage Access, Safe Bank shortcuts, and state export/import.
 */
internal class AppBankChannel(
    private val application: Context,
    private val requestNotificationPermission: (Boolean, (Boolean) -> Unit) -> Unit,
    private val reply: (Result, suspend () -> Any?) -> Unit,
    private val onMainThread: (() -> Unit) -> Unit,
) {
    fun handle(call: MethodCall, result: Result): Boolean {
        when (call.method) {
            "getBankPrivacyStatus", "getDeveloperPrivacyStatus" -> reply(result) {
                DeveloperPrivacyManager.getStatusMap(application)
            }

            "enableBankPrivacy" -> reply(result) {
                DeveloperPrivacyManager.enableBankPrivacy(
                    application,
                    modeOverride = call.argument<String>("mode"),
                    persistMode = call.argument<Boolean>("persistMode") ?: true,
                )
            }

            "disableBankPrivacy" -> reply(result) {
                DeveloperPrivacyManager.disableBankPrivacy(application)
            }

            "setBankStealthMode" -> reply(result) {
                DeveloperPrivacyManager.setBankStealthMode(
                    context = application,
                    hide = call.argument<Boolean>("hide") ?: true,
                    modeOverride = call.argument<String>("mode"),
                    persistMode = call.argument<Boolean>("persistMode") ?: true,
                )
            }

            "setBankStealthModePreference" -> reply(result) {
                DeveloperPrivacyManager.setStealthModePreference(
                    context = application,
                    mode = call.argument<String>("mode").orEmpty(),
                )
            }

            "setDeveloperPrivacyFlag" -> reply(result) {
                DeveloperPrivacyManager.setSingleFlag(
                    context = application,
                    flag = call.argument<String>("flag").orEmpty(),
                    enabled = call.argument<Boolean>("enabled") ?: false,
                )
            }

            "autoGrantBankPermissionViaAdb", "grantDeveloperPrivacyPermission" -> reply(result) {
                DeveloperPrivacyManager.grantPermission(application)
            }

            "setBankAutoRestoreMinutes" -> reply(result) {
                val minutes = call.argument<Number>("minutes")?.toInt() ?: 0
                DeveloperPrivacyManager.setAutoRestoreMinutes(application, minutes)
            }

            "launchBankAppWithStealth" -> reply(result) {
                DeveloperPrivacyManager.launchBankAppWithStealth(
                    context = application,
                    packageName = call.argument<String>("packageName").orEmpty(),
                    bankLabel = call.argument<String>("label").orEmpty(),
                )
            }

            "pinSafeBankShortcut" -> reply(result) {
                DeveloperPrivacyManager.pinSafeBankShortcut(
                    context = application,
                    packageName = call.argument<String>("packageName").orEmpty(),
                    label = call.argument<String>("label").orEmpty(),
                )
            }

            "setBankCustomSafeApp" -> reply(result) {
                DeveloperPrivacyManager.setCustomSafeApp(
                    context = application,
                    packageName = call.argument<String>("packageName").orEmpty(),
                    added = call.argument<Boolean>("added") ?: false,
                )
            }

            "setBankPersistentGuard" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                reply(result) {
                    if (enabled && !BankGuardService.hasNotificationPermission(application)) {
                        suspendCancellableCoroutine<Boolean> { cont ->
                            requestNotificationPermission(true) { ok ->
                                if (cont.isActive) cont.resume(ok)
                            }
                        }
                    }
                    DeveloperPrivacyManager.setPersistentGuardEnabled(application, enabled)
                }
            }

            "grantBankUsageAccess" -> reply(result) {
                DeveloperPrivacyManager.grantUsageStatsPermission(application)
            }

            "openUsageAccessSettings" -> onMainThread {
                result.success(OemCompatHelper.openUsageAccessSettings(application))
            }

            "openAccessibilitySettings" -> onMainThread {
                result.success(OemCompatHelper.openAccessibilitySettings(application))
            }

            "exportBankPrivacyState" -> reply(result) {
                DeveloperPrivacyManager.exportPreferencesJson(application)
            }

            "importBankPrivacyState" -> reply(result) {
                DeveloperPrivacyManager.importPreferencesJson(
                    application,
                    call.argument<String>("rawJson").orEmpty(),
                )
            }

            else -> return false
        }
        return true
    }
}
