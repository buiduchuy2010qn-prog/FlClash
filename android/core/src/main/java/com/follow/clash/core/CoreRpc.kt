package com.follow.clash.core

import com.google.gson.JsonObject
import java.math.BigInteger

private val MAX_U64 = BigInteger("18446744073709551615")
private val MAX_I64 = BigInteger.valueOf(Long.MAX_VALUE)
private const val MODE_RPC_TIMEOUT_MS = 5_000L

internal fun normalizeDnsAddress(entry: String): String {
    var value = entry.trim()
    val schemeEnd = value.indexOf("://")
    if (schemeEnd > 0) {
        val scheme = value.substring(0, schemeEnd).lowercase()
        if (scheme == "udp" || scheme == "tcp" || scheme == "any") {
            value = value.substring(schemeEnd + 3).trim()
            if (scheme == "any" && value.isEmpty()) {
                value = "0.0.0.0"
            }
        }
    }
    if (value.equals("any", ignoreCase = true)) {
        value = "0.0.0.0"
    } else if (value.startsWith(":") && !value.startsWith("::")) {
        value = "0.0.0.0$value"
    } else if (value.length > 4 && value.substring(0, 4).equals("any:", ignoreCase = true)) {
        value = "0.0.0.0:${value.substring(4)}"
    }
    if (value.startsWith("[")) {
        return if (value.contains("]:")) value else "$value:53"
    }
    return when (value.count { it == ':' }) {
        0 -> "$value:53"
        1 -> value
        else -> "[$value]:53"
    }
}

internal fun tetherStartParams(
    handle: Long,
    mtu: Int,
    address: String,
    dns: String,
    allowQuic: Boolean,
): Map<String, Any?> {
    val addresses = address.split(",").map { it.trim() }.filter { it.isNotEmpty() }
    val dnsServers =
        dns
            .split(",")
            .map { it.trim() }
            .filter { it.isNotEmpty() }
            .map(::normalizeDnsAddress)
    return mapOf(
        "handle" to handle,
        "mtu" to mtu.coerceIn(0, 65_535),
        "address" to addresses,
        "dns" to dnsServers,
        "allowQuic" to allowQuic,
    )
}

internal fun parseConnectionId(id: String): Number? {
    val trimmed = id.trim()
    if (trimmed.isEmpty()) return null
    val value = trimmed.toBigIntegerOrNull() ?: return null
    if (value < BigInteger.ZERO || value > MAX_U64) return null
    return if (value <= MAX_I64) value.toLong() else value
}

internal fun CoreClient.isTetherTunRunning(log: (String) -> Unit = {}): Boolean =
    try {
        val result = call("tun.tetherStatus") as? JsonObject
        result?.get("running")?.takeUnless { it.isJsonNull }?.asBoolean == true
    } catch (error: CoreCallException) {
        if (error.kind != CoreCallException.NOT_RUNNING) log("tun.tetherStatus failed: ${error.message}")
        false
    }

internal fun CoreClient.listProxiesJson(log: (String) -> Unit = {}): String? =
    try {
        call("proxy.groups")?.takeUnless { it.isJsonNull }?.toString()
    } catch (error: CoreCallException) {
        if (error.kind != CoreCallException.NOT_RUNNING) log("proxy.groups failed: ${error.message}")
        null
    }

internal fun CoreClient.testProxyDelay(
    name: String,
    url: String,
    timeoutMs: Int,
    expected: String? = "204",
    log: (String) -> Unit = {},
): Int =
    try {
        val params =
            buildMap<String, Any?> {
                put("proxy", name)
                if (url.isNotEmpty()) put("url", url)
                if (timeoutMs > 0) put("timeout", timeoutMs.toLong())
                expected?.takeIf { it.isNotEmpty() }?.let { put("expected", it) }
            }
        val callTimeout = maxOf(timeoutMs.toLong() + 5_000L, 10_000L)
        val result = call("delay.test", params, timeoutMillis = callTimeout) as? JsonObject
        val delay = result?.get("value")?.takeUnless { it.isJsonNull }?.asInt ?: -1
        if (delay > 0) delay else -1
    } catch (error: CoreCallException) {
        if (error.kind != CoreCallException.NOT_RUNNING) log("delay.test failed for $name: ${error.message}")
        -1
    }

internal fun CoreClient.selectProxy(
    group: String,
    name: String,
    log: (String) -> Unit = {},
): Boolean =
    try {
        call("proxy.select", mapOf("group" to group, "proxy" to name))
        true
    } catch (error: CoreCallException) {
        if (error.kind != CoreCallException.NOT_RUNNING) log("proxy.select failed: ${error.message}")
        false
    }

internal fun CoreClient.listConnectionsJson(log: (String) -> Unit = {}): String? =
    try {
        val opened = snapshot("connection.watch", mapOf("counters" to false))
        opened?.get("snapshot")?.takeUnless { it.isJsonNull }?.toString()
    } catch (error: CoreCallException) {
        if (error.kind != CoreCallException.NOT_RUNNING) log("connection.watch snapshot failed: ${error.message}")
        null
    }

internal fun CoreClient.closeConnection(
    id: String,
    log: (String) -> Unit = {},
): Boolean {
    val parsed = parseConnectionId(id) ?: return false
    return try {
        call("connection.close", mapOf("ids" to listOf(parsed)))
        true
    } catch (error: CoreCallException) {
        if (error.kind != CoreCallException.NOT_RUNNING) log("connection.close failed for $id: ${error.message}")
        false
    }
}

internal fun CoreClient.closeAllConnections(log: (String) -> Unit = {}): Boolean =
    try {
        call("connection.close", mapOf("all" to true))
        true
    } catch (error: CoreCallException) {
        if (error.kind != CoreCallException.NOT_RUNNING) log("connection.close(all) failed: ${error.message}")
        false
    }

internal fun CoreClient.getMode(log: (String) -> Unit = {}): String? =
    try {
        val result = call("config.general", timeoutMillis = MODE_RPC_TIMEOUT_MS) as? JsonObject
        result?.get("mode")?.takeUnless { it.isJsonNull }?.asString?.takeIf { it.isNotBlank() }
    } catch (error: CoreCallException) {
        if (error.kind != CoreCallException.NOT_RUNNING) log("config.general failed: ${error.message}")
        null
    }

internal fun CoreClient.setMode(
    mode: String,
    log: (String) -> Unit = {},
): Boolean =
    try {
        call("config.patch", mapOf("mode" to mode), timeoutMillis = MODE_RPC_TIMEOUT_MS)
        true
    } catch (error: CoreCallException) {
        if (error.kind != CoreCallException.NOT_RUNNING) log("config.patch(mode=$mode) failed: ${error.message}")
        false
    }
