package com.follow.clash.common

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import java.nio.charset.StandardCharsets
import java.security.MessageDigest
import java.security.SecureRandom

object QuickActionAuth {
    const val PREFS_NAME = "flclash_quick_action_auth"
    private const val KEY_TOKEN = "quick_action_token"
    const val EXTRA_QUICK_ACTION_TOKEN = "${Components.PACKAGE_NAME}.extra.QUICK_ACTION_TOKEN"
    private val HEX_TOKEN_REGEX = Regex("^[0-9a-fA-F]{32,128}$")

    @Volatile
    private var cachedToken: String? = null

    fun isValidTokenFormat(token: String?): Boolean =
        !token.isNullOrEmpty() && HEX_TOKEN_REGEX.matches(token)

    internal fun getOrCreateToken(
        readStored: () -> String?,
        writeStored: (String) -> Unit,
    ): String {
        val existing = readStored()?.trim()
        if (isValidTokenFormat(existing)) {
            return existing!!
        }
        val bytes = ByteArray(16).also { SecureRandom().nextBytes(it) }
        val created = bytes.joinToString("") { "%02x".format(it) }
        writeStored(created)
        return created
    }

    @Synchronized
    fun token(context: Context): String {
        cachedToken?.takeIf(::isValidTokenFormat)?.let { return it }
        val prefs = context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val resolved = getOrCreateToken(
            readStored = { prefs.getString(KEY_TOKEN, null) },
            writeStored = { created -> prefs.edit().putString(KEY_TOKEN, created).apply() },
        )
        cachedToken = resolved
        return resolved
    }

    fun attach(context: Context, intent: Intent): Intent =
        intent.putExtra(EXTRA_QUICK_ACTION_TOKEN, token(context))

    fun constantTimeTokenEquals(expected: String?, candidate: String?): Boolean {
        if (!isValidTokenFormat(expected) || candidate.isNullOrEmpty()) return false
        return MessageDigest.isEqual(
            expected!!.toByteArray(StandardCharsets.UTF_8),
            candidate.toByteArray(StandardCharsets.UTF_8),
        )
    }

    fun verify(context: Context, intent: Intent?): Boolean {
        val candidate = runCatching { intent?.getStringExtra(EXTRA_QUICK_ACTION_TOKEN) }.getOrNull()
        return constantTimeTokenEquals(token(context), candidate)
    }

    fun isCallerAuthorized(
        sdkInt: Int,
        myUid: Int,
        launchedFromUid: Int,
        expectedToken: String?,
        intentToken: String?,
        launchedFromPackage: String?,
        defaultHomePackage: String?,
    ): Boolean {
        if (sdkInt >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE && myUid > 0 && launchedFromUid == myUid) {
            return true
        }
        if (constantTimeTokenEquals(expectedToken, intentToken)) {
            return true
        }
        val callerPkg = launchedFromPackage?.trim().orEmpty()
        val homePkg = defaultHomePackage?.trim().orEmpty()
        if (callerPkg.isNotEmpty() && homePkg.isNotEmpty() && homePkg != "android" && callerPkg == homePkg) {
            return true
        }
        return false
    }

    fun resolveDefaultHomePackage(context: Context): String? = runCatching {
        val pm = context.packageManager ?: return null
        val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val resolved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.resolveActivity(
                homeIntent,
                PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY.toLong()),
            )
        } else {
            @Suppress("DEPRECATION")
            pm.resolveActivity(homeIntent, PackageManager.MATCH_DEFAULT_ONLY)
        }
        resolved?.activityInfo?.packageName?.trim()?.takeIf { it.isNotEmpty() && it != "android" }
    }.getOrNull()
}
