package com.follow.clash.service.modules

import com.google.gson.JsonArray
import com.google.gson.JsonElement
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import java.util.Locale

internal const val GLOBAL_PROXY_NAME = "GLOBAL"

private val BUILTIN_PROXY_NAMES = setOf("DIRECT", "REJECT", "REJECT-DROP", "PASS")
private val PROXY_GROUP_TYPE_NAMES = setOf(
    "selector", "select", "urltest", "url-test", "fallback", "loadbalance", "load-balance", "relay", "smart",
)

internal data class ProxyGroupSnapshot(
    val name: String,
    val type: String,
    val now: String,
    val all: List<String>,
    val hidden: Boolean,
) {
    val isSelector: Boolean
        get() = type.equals("Selector", ignoreCase = true) || type.equals("Select", ignoreCase = true)
}

internal data class ProxiesSnapshot(
    val order: List<String>,
    val groups: Map<String, ProxyGroupSnapshot>,
    val nodes: Map<String, String>,
    val mode: String? = null,
) {
    fun currentGroupPick(groupName: String): String? = groups[groupName]?.now

    fun isLeafSwitchTarget(name: String): Boolean {
        if (name.isBlank() || isSmartFailoverBuiltinName(name) || name == "COMPATIBLE") return false
        if (groups.containsKey(name)) return false
        if (nodes.isNotEmpty()) {
            val type = nodes[name] ?: return false
            return !isProxyGroupTypeName(type)
        }
        return true
    }
}

internal data class ConnectionRecord(
    val id: String,
    val startMs: Long,
    val destinationPort: Int,
    val host: String,
    val sniffHost: String,
    val chains: List<String>,
    val upload: Long,
    val download: Long,
)

internal data class PrimarySelectorSelection(
    val groupName: String,
    val group: ProxyGroupSnapshot,
    val currentPick: String,
)

internal data class CandidateDelay(val name: String, val delayMs: Int)

internal data class SwitchOutcome(
    val groupName: String,
    val fromLeaf: String,
    val toLeaf: String,
    val delayMs: Int,
)

internal fun isSmartFailoverBuiltinName(name: String): Boolean = name in BUILTIN_PROXY_NAMES

internal fun isProxyGroupTypeName(type: String): Boolean =
    type.trim().lowercase(Locale.ROOT) in PROXY_GROUP_TYPE_NAMES

internal fun findPrimarySelectorGroup(
    snapshot: ProxiesSnapshot,
    isGlobalMode: Boolean,
): PrimarySelectorSelection? {
    fun inspect(name: String, requireVisible: Boolean): PrimarySelectorSelection? {
        val group = snapshot.groups[name] ?: return null
        if (!group.isSelector) return null
        if (requireVisible && group.hidden) return null
        return PrimarySelectorSelection(group.name, group, group.now)
    }

    fun resolveLeafGroup(initial: PrimarySelectorSelection): PrimarySelectorSelection {
        var current = initial
        val visited = HashSet<String>().apply { add(current.groupName) }
        repeat(8) {
            val pick = current.currentPick
            if (pick.isEmpty() || !visited.add(pick)) return current
            val next = inspect(pick, requireVisible = false) ?: return current
            current = next
        }
        return current
    }

    if (isGlobalMode) {
        inspect(GLOBAL_PROXY_NAME, requireVisible = false)?.let { return resolveLeafGroup(it) }
    }
    val orderedNames = LinkedHashSet<String>().apply {
        addAll(snapshot.order)
        addAll(snapshot.groups.keys)
    }
    for (name in orderedNames) {
        inspect(name, requireVisible = true)?.let { return resolveLeafGroup(it) }
    }
    return inspect(GLOBAL_PROXY_NAME, requireVisible = false)?.let(::resolveLeafGroup)
}

internal fun connectionsMatchingGroupLeaf(
    connections: List<ConnectionRecord>,
    groupName: String,
    leafName: String,
): List<ConnectionRecord> {
    if (leafName.isBlank() || isSmartFailoverBuiltinName(leafName)) return emptyList()
    val filterGroup = groupName.isNotEmpty() && groupName != GLOBAL_PROXY_NAME
    return connections.filter { conn ->
        conn.chains.isNotEmpty() &&
            leafName in conn.chains &&
            (!filterGroup || groupName in conn.chains)
    }
}

internal fun parseProxiesSnapshot(rawJson: String?): ProxiesSnapshot? {
    if (rawJson.isNullOrBlank()) return null
    val parsed = runCatching { JsonParser.parseString(rawJson) }.getOrNull() as? JsonObject ?: return null
    val root = parsed.objectOrNull("snapshot") ?: parsed
    val mode = root.stringOrNull("mode")

    // Primary Concord wire format: `proxy.groups` -> { order, groups, nodes }
    val groupsArray = root.arrayOrNull("groups")
    if (groupsArray != null) {
        val order = root.stringList("order")
        val groups = LinkedHashMap<String, ProxyGroupSnapshot>()
        for (elem in groupsArray) {
            val obj = elem.asObjectOrNull() ?: continue
            val name = obj.stringOrNull("name").orEmpty()
            if (name.isEmpty()) continue
            groups[name] = ProxyGroupSnapshot(
                name = name,
                type = obj.stringOrNull("type").orEmpty(),
                now = obj.stringOrNull("now").orEmpty(),
                all = obj.stringList("all"),
                hidden = obj.boolOrFalse("hidden"),
            )
        }
        val nodes = LinkedHashMap<String, String>()
        root.arrayOrNull("nodes")?.forEach { elem ->
            val obj = elem.asObjectOrNull() ?: return@forEach
            val name = obj.stringOrNull("name").orEmpty()
            if (name.isNotEmpty()) nodes[name] = obj.stringOrNull("type").orEmpty()
        }
        return ProxiesSnapshot(order = order, groups = groups, nodes = nodes, mode = mode)
    }

    // Defensive fallback: map-shaped { proxies: { name: { type, now, all, hidden } } }
    val proxiesMap = root.objectOrNull("proxies") ?: return null
    val groups = LinkedHashMap<String, ProxyGroupSnapshot>()
    val nodes = LinkedHashMap<String, String>()
    val order = mutableListOf<String>()
    for ((name, value) in proxiesMap.entrySet()) {
        val obj = value.asObjectOrNull() ?: continue
        val type = obj.stringOrNull("type").orEmpty()
        val all = obj.stringList("all")
        if (all.isNotEmpty() || isProxyGroupTypeName(type)) {
            order += name
            groups[name] = ProxyGroupSnapshot(
                name = name,
                type = type,
                now = obj.stringOrNull("now").orEmpty(),
                all = all,
                hidden = obj.boolOrFalse("hidden"),
            )
        } else {
            nodes[name] = type
        }
    }
    return ProxiesSnapshot(order = order, groups = groups, nodes = nodes, mode = mode)
}

internal fun parseConnectionsSnapshot(rawJson: String?): List<ConnectionRecord> {
    if (rawJson.isNullOrBlank()) return emptyList()
    val parsed = runCatching { JsonParser.parseString(rawJson) }.getOrNull() ?: return emptyList()
    val array = when {
        parsed.isJsonArray -> parsed.asJsonArray
        parsed.isJsonObject -> {
            val obj = parsed.asJsonObject
            obj.arrayOrNull("connections")
                ?: obj.objectOrNull("snapshot")?.arrayOrNull("connections")
                ?: return emptyList()
        }

        else -> return emptyList()
    }
    val out = ArrayList<ConnectionRecord>(array.size())
    for (elem in array) {
        val obj = elem.asObjectOrNull() ?: continue
        val id = obj.stringOrNull("id").orEmpty()
        val rawStart = obj.longOrZero("start")
        val startMs = if (rawStart in 1L until 10_000_000_000L) rawStart * 1_000L else rawStart
        val meta = obj.objectOrNull("metadata")
        val dstPort = obj.intOrNull("destinationPort")
            ?: meta?.intOrNull("destinationPort")
            ?: 0
        val host = obj.stringOrNull("host") ?: meta?.stringOrNull("host").orEmpty()
        val sniffHost = obj.stringOrNull("sniffHost") ?: meta?.stringOrNull("sniffHost").orEmpty()
        val chains = obj.stringList("chains").ifEmpty { obj.stringList("chain") }
        val upload = obj.longOrZero("upload")
        val download = obj.longOrZero("download")
        out += ConnectionRecord(
            id = id,
            startMs = startMs,
            destinationPort = dstPort,
            host = host,
            sniffHost = sniffHost,
            chains = chains,
            upload = upload,
            download = download,
        )
    }
    return out
}

private fun JsonElement.asObjectOrNull(): JsonObject? = if (isJsonObject) asJsonObject else null

private fun JsonObject.objectOrNull(key: String): JsonObject? = get(key)?.takeIf { it.isJsonObject }?.asJsonObject

private fun JsonObject.arrayOrNull(key: String): JsonArray? = get(key)?.takeIf { it.isJsonArray }?.asJsonArray

private fun JsonObject.stringOrNull(key: String): String? =
    get(key)?.takeIf { it.isJsonPrimitive }?.asString

private fun JsonObject.boolOrFalse(key: String): Boolean =
    runCatching { get(key)?.takeIf { it.isJsonPrimitive }?.asBoolean }.getOrNull() == true

private fun JsonObject.intOrNull(key: String): Int? =
    runCatching { get(key)?.takeIf { it.isJsonPrimitive }?.asInt }.getOrNull()

private fun JsonObject.longOrZero(key: String): Long =
    runCatching { get(key)?.takeIf { it.isJsonPrimitive }?.asLong }.getOrNull() ?: 0L

private fun JsonObject.stringList(key: String): List<String> {
    val array = arrayOrNull(key) ?: return emptyList()
    val result = ArrayList<String>(array.size())
    for (item in array) {
        if (item.isJsonPrimitive) {
            val text = item.asString
            if (text.isNotEmpty()) result += text
        }
    }
    return result
}
