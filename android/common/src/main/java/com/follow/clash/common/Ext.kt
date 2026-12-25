package com.follow.clash.common

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Context.RECEIVER_EXPORTED
import android.content.Context.RECEIVER_NOT_EXPORTED
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
import android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED
import android.content.res.Configuration
import android.net.VpnService
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.google.gson.JsonParser
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import java.util.Locale
import kotlin.reflect.KClass

val KClass<*>.intent: Intent
    get() = Intent(GlobalState.application, this.java)

val ComponentName.intent: Intent
    get() = Intent().apply {
        component = this@intent
    }

val QuickAction.action: String
    get() = "${GlobalState.application.packageName}.action.${this.name}"

val QuickAction.shortcutId: String
    get() = name.lowercase()

val QuickAction.quickIntent: Intent
    get() = QuickActionAuth.attach(
        GlobalState.application,
        Components.quickActionActivity.intent.apply {
            action = this@quickIntent.action
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_MULTIPLE_TASK)
        },
    )

val BroadcastAction.action: String
    get() = "${GlobalState.application.packageName}.intent.action.${this.name}"

private const val EXTRA_RUN_GENERATION = "run_generation"
private const val EXTRA_RUN_SERIAL = "run_serial"

fun RunId.extras(): Map<String, Long> =
    mapOf(EXTRA_RUN_GENERATION to generation, EXTRA_RUN_SERIAL to serial)

fun runIdOf(extra: (String) -> Long?): RunId? =
    RunId(extra(EXTRA_RUN_GENERATION) ?: return null, extra(EXTRA_RUN_SERIAL) ?: return null)

fun Intent.putRunId(run: RunId): Intent = apply {
    run.extras().forEach { (key, value) -> putExtra(key, value) }
}

fun Intent.longExtra(key: String): Long? = if (hasExtra(key)) getLongExtra(key, 0L) else null

fun BroadcastAction.sendBroadcast(extras: Intent.() -> Unit = {}) {
    val broadcastAction = action
    val intent = Intent(broadcastAction).apply {
        component = Components.serviceBroadcastReceiver
        extras()
    }
    GlobalState.application.sendBroadcast(
        intent,
        GlobalState.receiveBroadcastPermission,
    )
}

val Intent.toPendingIntent: PendingIntent
    get() = PendingIntent.getActivity(
        GlobalState.application,
        0,
        this,
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

fun Context.ensureNotificationChannel() {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
        return
    }
    val manager = getSystemService(NotificationManager::class.java) ?: return
    if (manager.getNotificationChannel(GlobalState.NOTIFICATION_CHANNEL) != null) {
        return
    }
    manager.createNotificationChannel(
        NotificationChannel(
            GlobalState.NOTIFICATION_CHANNEL,
            getString(R.string.service_channel_name),
            NotificationManager.IMPORTANCE_LOW,
        ),
    )
}

fun Context.ensureAlertNotificationChannel() {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
        return
    }
    val manager = getSystemService(NotificationManager::class.java) ?: return
    if (manager.getNotificationChannel(GlobalState.ALERT_NOTIFICATION_CHANNEL) != null) {
        return
    }
    manager.createNotificationChannel(
        NotificationChannel(
            GlobalState.ALERT_NOTIFICATION_CHANNEL,
            getString(R.string.alert_channel_name),
            NotificationManager.IMPORTANCE_HIGH,
        ),
    )
}

@SuppressLint("MissingPermission")
fun Context.postAlertNotification(
    id: Int,
    title: String,
    body: String,
    groupKey: String? = null,
): Boolean = postAlertNotificationInternal(id, title, body, null, null, groupKey)

fun Context.postActionAlertNotification(
    id: Int,
    title: String,
    body: String,
    actionLabel: String,
    actionIntent: PendingIntent,
    groupKey: String? = null,
): Boolean = postAlertNotificationInternal(id, title, body, actionLabel, actionIntent, groupKey)

@SuppressLint("MissingPermission")
fun Context.postAlertGroupSummary(
    id: Int,
    groupKey: String,
    title: String,
    body: String,
): Boolean {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return false
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted) return false
    }
    ensureAlertNotificationChannel()
    val manager = getSystemService(NotificationManager::class.java) ?: return false
    val launchIntent = Components.mainActivity.intent.apply {
        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
    }
    val contentIntent = PendingIntent.getActivity(
        this,
        id,
        launchIntent,
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )
    val summary = NotificationCompat.Builder(
        this,
        GlobalState.ALERT_NOTIFICATION_CHANNEL,
    ).apply {
        setSmallIcon(R.drawable.ic_alert_shield)
        setContentTitle(title)
        setContentText(body)
        setPriority(NotificationCompat.PRIORITY_LOW)
        setCategory(NotificationCompat.CATEGORY_STATUS)
        setAutoCancel(true)
        setOnlyAlertOnce(true)
        setGroup(groupKey)
        setGroupSummary(true)
        setGroupAlertBehavior(NotificationCompat.GROUP_ALERT_CHILDREN)
        setContentIntent(contentIntent)
    }.build()
    manager.notify(id, summary)
    return true
}

@SuppressLint("MissingPermission")
private fun Context.postAlertNotificationInternal(
    id: Int,
    title: String,
    body: String,
    actionLabel: String?,
    actionIntent: PendingIntent?,
    groupKey: String?,
): Boolean {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted) return false
    }
    ensureAlertNotificationChannel()
    val manager = getSystemService(NotificationManager::class.java) ?: return false
    val launchIntent = Components.mainActivity.intent.apply {
        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
    }
    val contentIntent = PendingIntent.getActivity(
        this,
        id,
        launchIntent,
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )
    val notification = NotificationCompat.Builder(
        this,
        GlobalState.ALERT_NOTIFICATION_CHANNEL,
    ).apply {
        setSmallIcon(R.drawable.ic_alert_shield)
        setContentTitle(title)
        setContentText(body)
        setStyle(NotificationCompat.BigTextStyle().bigText(body))
        setPriority(NotificationCompat.PRIORITY_HIGH)
        setCategory(NotificationCompat.CATEGORY_STATUS)
        setAutoCancel(true)
        setContentIntent(contentIntent)
        if (!groupKey.isNullOrBlank()) {
            setGroup(groupKey)
        }
        if (!actionLabel.isNullOrBlank() && actionIntent != null) {
            addAction(0, actionLabel, actionIntent)
        }
    }.build()
    manager.notify(id, notification)
    return true
}

internal fun resolveForegroundServiceType(isVpnService: Boolean): Int =
    if (isVpnService) {
        FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED
    } else {
        FOREGROUND_SERVICE_TYPE_SPECIAL_USE
    }

fun Service.startForeground(notification: Notification) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
        startForeground(
            GlobalState.NOTIFICATION_ID,
            notification,
            resolveForegroundServiceType(this is VpnService),
        )
    } else {
        startForeground(GlobalState.NOTIFICATION_ID, notification)
    }
}

@SuppressLint("UnspecifiedRegisterReceiverFlag")
fun Context.registerReceiverCompat(
    receiver: BroadcastReceiver,
    filter: IntentFilter,
    exported: Boolean = false,
) = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
    registerReceiver(
        receiver,
        filter,
        if (exported) RECEIVER_EXPORTED else RECEIVER_NOT_EXPORTED,
    )
} else if (exported) {
    registerReceiver(receiver, filter)
} else {
    registerReceiver(
        receiver,
        filter,
        GlobalState.receiveBroadcastPermission,
        null,
    )
}

fun Context.receiveBroadcastFlow(
    exported: Boolean = false,
    configure: IntentFilter.() -> Unit,
): Flow<Intent> = callbackFlow {
    val filter = IntentFilter().apply(configure)
    val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (context == null || intent == null) return
            trySend(intent)
        }
    }
    registerReceiverCompat(receiver, filter, exported)
    awaitClose {
        // Cancellation reaches here on another thread, so a Service whose
        // onDestroy cancelled the collector may already have had the system
        // drop its leaked receivers, and unregistering again then throws.
        try {
            unregisterReceiver(receiver)
        } catch (_: IllegalArgumentException) {
        }
    }
}

private const val LOCALE_PREFS_NAME = "flclash_locale_prefs"
private const val KEY_APP_LOCALE = "app_locale"

fun Context.saveAppLocale(localeTag: String?) {
    val clean = localeTag?.trim().orEmpty()
    applicationContext.getSharedPreferences(LOCALE_PREFS_NAME, Context.MODE_PRIVATE)
        .edit()
        .putString(KEY_APP_LOCALE, clean)
        .apply()
}

fun Context.localizedContext(): Context {
    val savedTag = runCatching {
        applicationContext.getSharedPreferences(LOCALE_PREFS_NAME, Context.MODE_PRIVATE)
            .getString(KEY_APP_LOCALE, null)
            ?.trim()
            .orEmpty()
    }.getOrDefault("")
    val configTag = if (savedTag.isNotEmpty()) {
        savedTag
    } else {
        runCatching {
            val raw = applicationContext
                .getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getString("flutter.config", null)
                .orEmpty()
            if (raw.isEmpty()) {
                ""
            } else {
                val root = JsonParser.parseString(raw).asJsonObject
                val props = root.getAsJsonObject("appSettingProps")
                    ?: root.getAsJsonObject("appSetting")
                props?.get("locale")?.takeUnless { it.isJsonNull }?.asString.orEmpty()
            }
        }.getOrDefault("")
    }
    val resolvedTag = configTag.replace('_', '-').trim()
    if (resolvedTag.isEmpty()) return this
    return runCatching {
        val locale = Locale.forLanguageTag(resolvedTag)
        if (locale.language.isNullOrBlank()) return this
        val conf = Configuration(resources.configuration)
        conf.setLocale(locale)
        createConfigurationContext(conf)
    }.getOrDefault(this)
}

fun Context.localizedString(resId: Int, fallback: String, vararg args: Any): String {
    return runCatching {
        val ctx = localizedContext()
        if (args.isEmpty()) ctx.getString(resId) else ctx.getString(resId, *args)
    }.getOrElse {
        if (args.isEmpty()) {
            fallback
        } else {
            runCatching { String.format(Locale.US, fallback, *args) }.getOrDefault(fallback)
        }
    }
}
