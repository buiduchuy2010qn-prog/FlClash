package com.follow.clash.core

import com.google.gson.JsonObject
import com.google.gson.JsonParser
import java.math.BigInteger
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CopyOnWriteArrayList
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

private const val RPC_HELLO =
    """"result":{"protocol":1,"server":{"implementation":"concord","version":"1.0.0","build":"test"},""" +
        """"platform":{"os":"android","privileged":false,"capabilities":[]},""" +
        """"limits":{"maxMessage":67108864,"maxBatchBytes":51200},"methods":["core.hello"],""" +
        """"features":{"mitm":true,"ech":false,"systemStack":false},"engine":{"state":"running"}}"""

private class StubCore(
    private val answer: (method: String, params: JsonObject?) -> String? = { _, _ -> """"result":{}""" },
) : FrameTransport {
    val sent = CopyOnWriteArrayList<JsonObject>()
    var refuseOpen = false
    private val receivers = ConcurrentHashMap<Long, FrameReceiver>()
    private var nextSession = 0L

    override fun open(receiver: FrameReceiver): Long {
        if (refuseOpen) return 0L
        val id = ++nextSession
        receivers[id] = receiver
        return id
    }

    override fun send(
        session: Long,
        frame: ByteArray,
    ): Boolean {
        val message = JsonParser.parseString(String(frame)).asJsonObject
        val method = message.get("method").asString
        sent.add(message)
        val id = message.get("id") ?: return true
        val tail = if (method == "core.hello") RPC_HELLO else answer(method, message.getAsJsonObject("params"))
        if (tail != null) {
            receivers.getValue(session).onFrame("""{"jsonrpc":"2.0","id":${id.asLong},$tail}""".toByteArray())
        }
        return true
    }

    override fun close(session: Long) {
        receivers.remove(session)
    }
}

class CoreRpcTest {
    @Test
    fun `normalizeDnsAddress strips scheme maps any to 0_0_0_0 and appends port 53 when missing`() {
        assertEquals("0.0.0.0:53", normalizeDnsAddress("0.0.0.0"))
        assertEquals("0.0.0.0:53", normalizeDnsAddress("0.0.0.0:53"))
        assertEquals("10.129.0.1:5353", normalizeDnsAddress("10.129.0.1:5353"))
        assertEquals("[::]:53", normalizeDnsAddress("::"))
        assertEquals("[::]:53", normalizeDnsAddress("[::]:53"))
        assertEquals("[::]:53", normalizeDnsAddress("[::]"))
        assertEquals("[fdfe:dcba:9876::1]:53", normalizeDnsAddress("fdfe:dcba:9876::1"))
        assertEquals("0.0.0.0:53", normalizeDnsAddress("any"))
        assertEquals("0.0.0.0:53", normalizeDnsAddress("ANY"))
        assertEquals("0.0.0.0:53", normalizeDnsAddress("any:53"))
        assertEquals("0.0.0.0:5353", normalizeDnsAddress("any:5353"))
        assertEquals("0.0.0.0:53", normalizeDnsAddress("udp://any"))
        assertEquals("0.0.0.0:53", normalizeDnsAddress("udp://any:53"))
        assertEquals("0.0.0.0:53", normalizeDnsAddress("tcp://ANY:53"))
        assertEquals("0.0.0.0:53", normalizeDnsAddress("any://"))
        assertEquals("0.0.0.0:53", normalizeDnsAddress("any://0.0.0.0:53"))
        assertEquals("0.0.0.0:53", normalizeDnsAddress(":53"))
        assertEquals("10.129.0.1:5353", normalizeDnsAddress("udp://10.129.0.1:5353"))
        assertEquals("[::]:53", normalizeDnsAddress("tcp://[::]:53"))
    }

    @Test
    fun `tetherStartParams splits addresses normalizes dns and preserves camelCase keys`() {
        val params =
            tetherStartParams(
                handle = 42L,
                mtu = 1400,
                address = "10.129.0.1/24, fdfe::1/64 ",
                dns = "0.0.0.0, 10.129.0.1:5353",
                allowQuic = true,
            )

        assertEquals(42L, params["handle"])
        assertEquals(1400, params["mtu"])
        assertEquals(listOf("10.129.0.1/24", "fdfe::1/64"), params["address"])
        assertEquals(listOf("0.0.0.0:53", "10.129.0.1:5353"), params["dns"])
        assertEquals(true, params["allowQuic"])
    }

    @Test
    fun `parseConnectionId accepts u64 range and rejects invalid strings`() {
        assertEquals(42L, parseConnectionId("42"))
        assertEquals(0L, parseConnectionId(" 0 "))
        assertEquals(BigInteger("18446744073709551615"), parseConnectionId("18446744073709551615"))
        assertNull(parseConnectionId(""))
        assertNull(parseConnectionId("-1"))
        assertNull(parseConnectionId("abc"))
        assertNull(parseConnectionId("18446744073709551616"))
    }

    @Test
    fun `isTetherTunRunning reads tun tetherStatus and returns false when core is absent`() {
        val running = StubCore { method, _ ->
            if (method == "tun.tetherStatus") """"result":{"running":true}""" else """"result":{}"""
        }
        assertTrue(CoreClient(running).isTetherTunRunning())

        val stopped = StubCore { method, _ ->
            if (method == "tun.tetherStatus") """"result":{"running":false}""" else """"result":{}"""
        }
        assertFalse(CoreClient(stopped).isTetherTunRunning())

        val absent = StubCore().apply { refuseOpen = true }
        assertFalse(CoreClient(absent).isTetherTunRunning())
    }

    @Test
    fun `listProxiesJson calls proxy groups and returns null when core is absent`() {
        val payload = """{"order":["GLOBAL","Proxy"],"groups":[{"name":"Proxy","type":"Selector","now":"HK"}],"nodes":[{"name":"HK","type":"Shadowsocks"}]}"""
        val core = StubCore { method, _ ->
            if (method == "proxy.groups") """"result":$payload""" else """"result":{}"""
        }

        val json = CoreClient(core).listProxiesJson()

        assertEquals(JsonParser.parseString(payload), JsonParser.parseString(json))
        assertNull(CoreClient(StubCore().apply { refuseOpen = true }).listProxiesJson())
    }

    @Test
    fun `testProxyDelay calls delay test and normalizes non-positive results to -1`() {
        val core = StubCore { method, params ->
            assertEquals("delay.test", method)
            val proxy = params!!.get("proxy").asString
            when (proxy) {
                "fast" -> """"result":{"name":"fast","url":"https://example.com","value":87}"""
                "fail" -> """"result":{"name":"fail","url":"https://example.com","value":-2}"""
                else -> """"result":{"name":"slow","url":"https://example.com","value":-1}"""
            }
        }
        val client = CoreClient(core)

        assertEquals(87, client.testProxyDelay("fast", "https://example.com", 5000, "204"))
        assertEquals(-1, client.testProxyDelay("fail", "https://example.com", 5000, "204"))
        assertEquals(-1, client.testProxyDelay("slow", "https://example.com", 5000, null))

        val firstParams = core.sent.first { it.get("method").asString == "delay.test" }.getAsJsonObject("params")
        assertEquals("fast", firstParams.get("proxy").asString)
        assertEquals("https://example.com", firstParams.get("url").asString)
        assertEquals(5000L, firstParams.get("timeout").asLong)
        assertEquals("204", firstParams.get("expected").asString)
    }

    @Test
    fun `selectProxy calls proxy select with group and proxy fields`() {
        val core = StubCore { method, params ->
            assertEquals("proxy.select", method)
            if (params!!.get("proxy").asString == "missing") {
                """"error":{"code":-32010,"message":"not found","data":{"kind":"not_found"}}"""
            } else {
                """"result":{"changed":true,"seq":3}"""
            }
        }
        val client = CoreClient(core)

        assertTrue(client.selectProxy("Proxy", "HK-01"))
        assertFalse(client.selectProxy("Proxy", "missing"))
        val params = core.sent.first { it.get("method").asString == "proxy.select" }.getAsJsonObject("params")
        assertEquals("Proxy", params.get("group").asString)
        assertEquals("HK-01", params.get("proxy").asString)
    }

    @Test
    fun `listConnectionsJson snapshots connection watch and unsubscribes`() {
        val snapshot = """{"connections":[{"id":7,"network":"tcp","sourceIp":"10.129.0.2","sourcePort":50000,"destinationPort":443,"inboundType":"Tun","inboundName":"FlClashTether","chains":["DIRECT"],"rule":"MATCH","upload":10,"download":20}]}"""
        val core = StubCore { method, _ ->
            if (method == "connection.watch") """"result":{"sub":9,"snapshot":$snapshot}""" else """"result":{}"""
        }

        val json = CoreClient(core).listConnectionsJson()

        assertEquals(JsonParser.parseString(snapshot), JsonParser.parseString(json))
        val request = core.sent.first { it.get("method").asString == "connection.watch" }
        assertEquals(0, request.getAsJsonObject("params").get("credit").asInt)
        assertFalse(request.getAsJsonObject("params").get("counters").asBoolean)
        assertEquals("${'$'}/cancel", core.sent.last().get("method").asString)
    }

    @Test
    fun `closeConnection and closeAllConnections send numeric ids and all flag`() {
        val core = StubCore()
        val client = CoreClient(core)

        assertFalse(client.closeConnection("not-a-number"))
        assertFalse(client.closeConnection("-5"))
        assertTrue(client.closeConnection("123"))
        assertTrue(client.closeAllConnections())

        val closes = core.sent.filter { it.get("method").asString == "connection.close" }
        assertEquals(2, closes.size)
        assertEquals(123L, closes[0].getAsJsonObject("params").getAsJsonArray("ids")[0].asLong)
        assertTrue(closes[1].getAsJsonObject("params").get("all").asBoolean)
    }

    @Test
    fun `TunOptions defaults allowQuic to false and forwards explicit true`() {
        val defaults =
            TunOptions(
                mtu = 1400,
                address = listOf("172.19.0.1/30"),
                dns = listOf("172.19.0.2"),
                congestionController = null,
            )
        assertEquals(false, defaults.params(1L)["allowQuic"])
        assertEquals(true, defaults.copy(allowQuic = true).params(1L)["allowQuic"])
    }

    @Test
    fun `getMode and setMode call config general and config patch`() {
        val core = StubCore { method, params ->
            when (method) {
                "config.general" -> """"result":{"seq":4,"mode":"global"}"""
                "config.patch" -> {
                    if (params?.get("mode")?.asString == "invalid") {
                        """"error":{"code":-32602,"message":"unknown value","data":{"kind":"invalid_field"}}"""
                    } else {
                        """"result":{"seq":5}"""
                    }
                }
                else -> """"result":{}"""
            }
        }
        val client = CoreClient(core)

        assertEquals("global", client.getMode())
        assertTrue(client.setMode("direct"))
        assertFalse(client.setMode("invalid"))

        val patch = core.sent.first { it.get("method").asString == "config.patch" }
        assertEquals("direct", patch.getAsJsonObject("params").get("mode").asString)

        val absent = CoreClient(StubCore().apply { refuseOpen = true })
        assertNull(absent.getMode())
        assertFalse(absent.setMode("rule"))
    }
}
