package com.follow.clash

import android.content.Context
import com.follow.clash.common.GlobalState
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.io.File
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference
import kotlin.concurrent.thread

/**
 * Routes tethered hotspot/USB interfaces through the active Android VPN TUN
 * interface (`tun*` / `utun*`) using root `iptables` + `ip rule` NAT rules.
 * Independent of VPN core internals (compatible with Concord Rust TUN).
 */
object RootHotspotManager {
    private const val SENTINEL = "FLCLASH_ROOT_GRANTED"
    internal const val RULE_PREF = "17900"
    private const val SU_TIMEOUT_SECONDS = 10L
    private const val PREFS_NAME = "flclash_shizuku_tether"
    internal const val KEY_ROOT_HOTSPOT_ACTIVE = "root_hotspot_active"
    private val CANDIDATE_IFACE_REGEX = Regex("^(ap|swlan|wlan|rndis|ncm|usb)[0-9]*$")
    private val WHITESPACE_REGEX = Regex("\\s+")
    private val scriptLock = Any()

    @Volatile
    private var restoreAfterVpnRestart = false

    private val mutableActiveState = MutableStateFlow(false)

    val activeStateFlow: StateFlow<Boolean> = mutableActiveState.asStateFlow()

    val isActive: Boolean
        get() = mutableActiveState.value

    internal fun parseUpstreamDefaultRouteIfaces(ipRouteTableAllOutput: String): Set<String> {
        val result = linkedSetOf<String>()
        for (rawLine in ipRouteTableAllOutput.lineSequence()) {
            val line = rawLine.trim()
            if (!line.startsWith("default ")) continue
            val tokens = line.split(WHITESPACE_REGEX)
            if ("via" !in tokens) continue
            for (i in 0 until tokens.size - 1) {
                if (tokens[i] == "dev") {
                    val dev = tokens[i + 1].trim()
                    if (dev.isNotEmpty()) result += dev
                }
            }
        }
        return result
    }

    internal fun filterDownstreamInterfaces(
        candidateIfaces: Iterable<String>,
        tunIface: String,
        upstreamDefaultIfaces: Set<String>,
    ): List<String> = candidateIfaces
        .map { it.trim() }
        .filter { iface ->
            iface.isNotEmpty() &&
                CANDIDATE_IFACE_REGEX.matches(iface) &&
                iface != tunIface &&
                iface !in upstreamDefaultIfaces
        }
        .distinct()

    internal fun shouldCleanupOnDisableIfActive(
        inMemoryActive: Boolean,
        persistedActive: Boolean,
    ): Boolean = inMemoryActive || persistedActive

    internal fun buildEnableScript(): String = """
        echo $SENTINEL
        sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1 || true
        TUN_IF=${'$'}(ip -o link show up | awk -F': ' '{print ${'$'}2}' | cut -d'@' -f1 | grep -E '^(tun|utun)[0-9]+' | head -n1)
        if [ -z "${'$'}TUN_IF" ]; then
          echo FLCLASH_NO_TUN
          exit 2
        fi
        TUN_TABLE=${'$'}(ip route show table all | awk -v dev="${'$'}TUN_IF" '${'$'}0 ~ ("dev " dev) {for(i=1;i<=NF;i++) if(${'$'}i=="table") {print ${'$'}(i+1); exit}}')
        if [ -z "${'$'}TUN_TABLE" ]; then
          TUN_TABLE=${'$'}(ip rule show | grep -E "oif ${'$'}TUN_IF|tun" | awk '/lookup/ {for(i=1;i<=NF;i++) if(${'$'}i=="lookup") print ${'$'}(i+1)}' | head -n1)
        fi
        UPSTREAM_IFACES=" ${'$'}(ip -4 route show table all 2>/dev/null | awk '/^default / && / via / {for(i=1;i<=NF;i++) if(${'$'}i=="dev") print ${'$'}(i+1)}' | tr '\n' ' ') "
        iptables -t nat -N FLCLASH_HOTSPOT_NAT 2>/dev/null || true
        iptables -t nat -F FLCLASH_HOTSPOT_NAT
        iptables -N FLCLASH_HOTSPOT_FWD 2>/dev/null || true
        iptables -F FLCLASH_HOTSPOT_FWD
        iptables -t nat -C POSTROUTING -j FLCLASH_HOTSPOT_NAT 2>/dev/null || iptables -t nat -I POSTROUTING 1 -j FLCLASH_HOTSPOT_NAT
        iptables -C FORWARD -j FLCLASH_HOTSPOT_FWD 2>/dev/null || iptables -I FORWARD 1 -j FLCLASH_HOTSPOT_FWD
        iptables -t nat -A FLCLASH_HOTSPOT_NAT -o "${'$'}TUN_IF" -j MASQUERADE
        while ip rule del pref $RULE_PREF 2>/dev/null; do :; done
        for IFACE in ${'$'}(ip -o addr show up scope global | awk '{print ${'$'}2}' | cut -d'@' -f1 | grep -E '^(ap|swlan|wlan|rndis|ncm|usb)[0-9]*' | sort -u); do
          [ "${'$'}IFACE" = "${'$'}TUN_IF" ] && continue
          case "${'$'}UPSTREAM_IFACES" in
            *" ${'$'}IFACE "*) continue ;;
          esac
          iptables -A FLCLASH_HOTSPOT_FWD -i "${'$'}IFACE" -o "${'$'}TUN_IF" -j ACCEPT
          iptables -A FLCLASH_HOTSPOT_FWD -i "${'$'}TUN_IF" -o "${'$'}IFACE" -m state --state RELATED,ESTABLISHED -j ACCEPT
          if [ -n "${'$'}TUN_TABLE" ]; then
            ip rule add iif "${'$'}IFACE" lookup "${'$'}TUN_TABLE" pref $RULE_PREF 2>/dev/null || true
          fi
        done
        echo FLCLASH_HOTSPOT_OK
    """.trimIndent()

    internal fun buildDisableScript(): String = """
        echo $SENTINEL
        while ip rule del pref $RULE_PREF 2>/dev/null; do :; done
        iptables -t nat -D POSTROUTING -j FLCLASH_HOTSPOT_NAT 2>/dev/null || true
        iptables -t nat -F FLCLASH_HOTSPOT_NAT 2>/dev/null || true
        iptables -t nat -X FLCLASH_HOTSPOT_NAT 2>/dev/null || true
        iptables -D FORWARD -j FLCLASH_HOTSPOT_FWD 2>/dev/null || true
        iptables -F FLCLASH_HOTSPOT_FWD 2>/dev/null || true
        iptables -X FLCLASH_HOTSPOT_FWD 2>/dev/null || true
        echo FLCLASH_HOTSPOT_OK
    """.trimIndent()

    fun prepareForVpnRestart(context: Context? = null) {
        synchronized(scriptLock) {
            val app = resolveContext(context)
            if (shouldCleanupOnDisableIfActive(isActive, isPersistedActive(app))) {
                restoreAfterVpnRestart = true
            }
        }
    }

    fun clearPendingRestartRestore() {
        synchronized(scriptLock) {
            restoreAfterVpnRestart = false
        }
    }

    fun restoreAfterVpnRestartIfNeeded(context: Context) {
        synchronized(scriptLock) {
            if (!restoreAfterVpnRestart) return
            restoreAfterVpnRestart = false
            enableLocked(context)
        }
    }

    fun enable(context: Context): Boolean = synchronized(scriptLock) {
        restoreAfterVpnRestart = false
        enableLocked(context)
    }

    private fun enableLocked(context: Context): Boolean {
        val app = context.applicationContext
        if (!hasSuBinary()) {
            mutableActiveState.value = false
            setPersistedActive(app, false)
            HotspotTileService.requestSync(app)
            return false
        }
        val ok = runSuScript(buildEnableScript())
        mutableActiveState.value = ok
        setPersistedActive(app, ok)
        HotspotTileService.requestSync(app)
        return ok
    }

    fun disable(context: Context? = null): Boolean = synchronized(scriptLock) {
        restoreAfterVpnRestart = false
        disableLocked(context)
    }

    private fun disableLocked(context: Context?): Boolean {
        val app = resolveContext(context)
        if (!hasSuBinary()) {
            mutableActiveState.value = false
            setPersistedActive(app, false)
            app?.let(HotspotTileService::requestSync)
            return true
        }
        val ok = runSuScript(buildDisableScript())
        mutableActiveState.value = false
        if (ok) {
            setPersistedActive(app, false)
        }
        app?.let(HotspotTileService::requestSync)
        return ok
    }

    fun disableIfActive(context: Context? = null) {
        synchronized(scriptLock) {
            val app = resolveContext(context)
            if (!shouldCleanupOnDisableIfActive(isActive, isPersistedActive(app))) return
            disableLocked(app)
        }
    }

    private fun resolveContext(context: Context?): Context? =
        context?.applicationContext ?: runCatching { GlobalState.application }.getOrNull()

    private fun isPersistedActive(context: Context?): Boolean = runCatching {
        context?.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            ?.getBoolean(KEY_ROOT_HOTSPOT_ACTIVE, false) == true
    }.getOrDefault(false)

    private fun setPersistedActive(context: Context?, active: Boolean) {
        runCatching {
            context?.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                ?.edit()
                ?.putBoolean(KEY_ROOT_HOTSPOT_ACTIVE, active)
                ?.apply()
        }
    }

    fun hasSuBinary(): Boolean {
        val dirs = System.getenv("PATH").orEmpty().split(':') +
            listOf("/system/xbin", "/sbin", "/system/bin", "/debug_ramdisk", "/system/sbin", "/vendor/bin", "/su/bin")
        return dirs.any { it.isNotEmpty() && File(it, "su").exists() }
    }

    private fun runSuScript(script: String): Boolean {
        var process: Process? = null
        return try {
            val proc = ProcessBuilder("su").redirectErrorStream(true).start()
            process = proc
            val outputRef = AtomicReference("")
            val readerThread = thread(name = "flclash-root-hotspot-io", isDaemon = true) {
                outputRef.set(
                    runCatching { proc.inputStream.bufferedReader().use { it.readText() } }
                        .getOrDefault(""),
                )
            }
            proc.outputStream.bufferedWriter().use { writer ->
                writer.write(script)
                writer.write("\nexit\n")
            }
            val finished = proc.waitFor(SU_TIMEOUT_SECONDS, TimeUnit.SECONDS)
            if (!finished) {
                proc.destroyForcibly()
                GlobalState.log("RootHotspotManager su timed out after ${SU_TIMEOUT_SECONDS}s")
                return false
            }
            runCatching { readerThread.join(1000L) }
            val output = outputRef.get()
            proc.exitValue() == 0 &&
                output.contains(SENTINEL) &&
                output.contains("FLCLASH_HOTSPOT_OK")
        } catch (error: Throwable) {
            runCatching { process?.destroyForcibly() }
            GlobalState.log("RootHotspotManager su failed: $error")
            false
        }
    }
}
