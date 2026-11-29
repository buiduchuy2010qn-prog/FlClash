package com.follow.clash.adbpair

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.RemoteInput
import androidx.core.content.ContextCompat
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class AdbPairInputReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_SUBMIT_CODE) return
        val results = RemoteInput.getResultsFromIntent(intent) ?: return
        val code = results.getCharSequence(KEY_PAIR_CODE)?.toString()?.trim().orEmpty()
        val extraHost = intent.getStringExtra(EXTRA_HOST)?.takeIf { it.isNotBlank() }
        val extraPort = intent.getIntExtra(EXTRA_PORT, -1)
        val watchedPort = AdbPairClient.latestDiscoveredPairingPort

        val pendingResult = goAsync()
        CoroutineScope(Dispatchers.IO).launch {
            try {
                val res = when {
                    extraHost != null && extraPort in 1..65535 -> {
                        val localTry = AdbPairClient.pair(context, "127.0.0.1", extraPort, code)
                        if (localTry.ok || extraHost == "127.0.0.1") localTry
                        else AdbPairClient.pair(context, extraHost, extraPort, code)
                    }
                    watchedPort in 1..65535 -> {
                        AdbPairClient.pair(context, "127.0.0.1", watchedPort, code)
                    }
                    else -> AdbPairClient.pairWithAutoDiscovery(context, code)
                }
                if (res.ok) {
                    AdbPairClient.stopPairingPortWatcher()
                    showResultNotification(context, res)
                } else {
                    val retryPort = watchedPort.takeIf { it in 1..65535 } ?: extraPort.takeIf { it in 1..65535 }
                    showPairingPromptNotification(
                        context,
                        host = if (retryPort != null) "127.0.0.1" else extraHost,
                        port = retryPort,
                        statusOverride = "${res.message} — try again",
                    )
                }
            } finally {
                pendingResult.finish()
            }
        }
    }

    companion object {
        const val ACTION_SUBMIT_CODE = "com.follow.clash.adbpair.SUBMIT_CODE"
        const val KEY_PAIR_CODE = "key_adb_pair_code"
        const val EXTRA_HOST = "extra_host"
        const val EXTRA_PORT = "extra_port"
        private const val CHANNEL_ID = "FlClash_ADB_Pair"
        private const val NOTIFICATION_ID = 9332

        fun showPairingPromptNotification(
            context: Context,
            host: String? = null,
            port: Int? = null,
            statusOverride: String? = null,
        ): Boolean {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
            ) {
                return false
            }
            ensureChannel(context)

            val replyIntent = Intent(context, AdbPairInputReceiver::class.java).apply {
                action = ACTION_SUBMIT_CODE
                if (!host.isNullOrBlank()) putExtra(EXTRA_HOST, host)
                if (port != null && port in 1..65535) putExtra(EXTRA_PORT, port)
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
            val pendingIntent = PendingIntent.getBroadcast(context, NOTIFICATION_ID, replyIntent, flags)

            val remoteInput = RemoteInput.Builder(KEY_PAIR_CODE)
                .setLabel("6-digit Wireless Debugging code")
                .build()
            val action = NotificationCompat.Action.Builder(
                android.R.drawable.ic_menu_send,
                "Enter pairing code",
                pendingIntent,
            )
                .addRemoteInput(remoteInput)
                .build()

            val targetHint = statusOverride ?: if (!host.isNullOrBlank() && port != null && port > 0) {
                "Pairing port detected ($port) — tap Enter pairing code"
            } else {
                "Enable Wireless Debugging -> Pair device with pairing code"
            }
            val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.stat_sys_data_bluetooth)
                .setContentTitle("FlClash Wireless ADB Pairing")
                .setContentText(targetHint)
                .setStyle(NotificationCompat.BigTextStyle().bigText(targetHint))
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .addAction(action)
                .setOnlyAlertOnce(true)
                .setAutoCancel(false)
                .build()

            NotificationManagerCompat.from(context).notify(NOTIFICATION_ID, notification)
            return true
        }

        private fun showResultNotification(context: Context, result: AdbPairResult) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
            ) {
                return
            }
            ensureChannel(context)
            val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(
                    if (result.ok) android.R.drawable.stat_sys_upload_done
                    else android.R.drawable.stat_notify_error,
                )
                .setContentTitle(if (result.ok) "ADB Paired" else "ADB Pairing Failed")
                .setContentText(result.message)
                .setStyle(NotificationCompat.BigTextStyle().bigText(result.message))
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setAutoCancel(true)
                .build()
            NotificationManagerCompat.from(context).notify(NOTIFICATION_ID, notification)
        }

        private fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val nm = context.getSystemService(NotificationManager::class.java) ?: return
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Wireless ADB Pairing",
                    NotificationManager.IMPORTANCE_HIGH,
                )
                nm.createNotificationChannel(channel)
            }
        }
    }
}
