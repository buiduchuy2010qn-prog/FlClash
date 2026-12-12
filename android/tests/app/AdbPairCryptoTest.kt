package com.follow.clash.adbpair

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.net.Inet6Address
import java.net.InetAddress
import java.net.ServerSocket
import java.nio.charset.StandardCharsets
import java.security.KeyPairGenerator
import java.security.MessageDigest
import java.security.Signature
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import java.security.interfaces.RSAPublicKey
import java.util.Base64
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import kotlin.concurrent.thread

class AdbPairCryptoTest {
    private val clientName = "adb pair client\u0000".toByteArray(StandardCharsets.US_ASCII)
    private val serverName = "adb pair server\u0000".toByteArray(StandardCharsets.US_ASCII)

    @Test
    fun matchingPairingCodeProducesIdenticalSessionAndAesKeys() {
        val sharedPassword = "123456exporter-material".toByteArray(StandardCharsets.US_ASCII)
        val client = Spake2Ed25519(clientName, serverName, Spake2Ed25519.Role.CLIENT)
        val server = Spake2Ed25519(serverName, clientName, Spake2Ed25519.Role.SERVER)

        val clientMsg = client.generateMsg(sharedPassword)
        val serverMsg = server.generateMsg(sharedPassword)
        assertEquals(32, clientMsg.size)
        assertEquals(32, serverMsg.size)

        val clientSecret = client.processMsg(serverMsg)
        val serverSecret = server.processMsg(clientMsg)
        assertEquals(64, clientSecret.size)
        assertArrayEquals(clientSecret, serverSecret)

        val clientAes = Spake2Ed25519.deriveAes128GcmKey(clientSecret)
        val serverAes = Spake2Ed25519.deriveAes128GcmKey(serverSecret)
        assertEquals(16, clientAes.size)
        assertArrayEquals(clientAes, serverAes)
    }

    @Test
    fun mismatchedPairingCodeDivergesSessionKeys() {
        val client = Spake2Ed25519(clientName, serverName, Spake2Ed25519.Role.CLIENT)
        val server = Spake2Ed25519(serverName, clientName, Spake2Ed25519.Role.SERVER)

        val clientMsg = client.generateMsg("123456same-tls".toByteArray(StandardCharsets.US_ASCII))
        val serverMsg = server.generateMsg("654321same-tls".toByteArray(StandardCharsets.US_ASCII))

        val clientSecret = client.processMsg(serverMsg)
        val serverSecret = server.processMsg(clientMsg)
        assertFalse(clientSecret.contentEquals(serverSecret))
    }

    @Test
    fun wireFrameEncodesAndValidatesHeaderAndBasePoint() {
        val payload = "hello-spake2".toByteArray(StandardCharsets.UTF_8)
        val framed = Spake2Ed25519.encodeFrame(Spake2Ed25519.FRAME_TYPE_PEER_INFO, payload)
        assertEquals(1.toByte(), framed[0])
        assertEquals(Spake2Ed25519.FRAME_TYPE_PEER_INFO, framed[1])

        val decoded = Spake2Ed25519.readFrame(DataInputStream(ByteArrayInputStream(framed)))
        assertNotNull(decoded)
        assertArrayEquals(payload, decoded)

        val badVersion = framed.copyOf().apply { this[0] = 2 }
        assertNull(Spake2Ed25519.readFrame(DataInputStream(ByteArrayInputStream(badVersion))))
        assertTrue(Spake2Ed25519.verifyBasePointDoubling())
    }

    @Test
    fun rsaPublicKeyPayloadMatches524ByteAdbFormat() {
        val kpg = KeyPairGenerator.getInstance("RSA")
        kpg.initialize(2048)
        val rsaPub = kpg.generateKeyPair().public as RSAPublicKey
        val payload = Spake2Ed25519.buildAdbPublicKeyPayload(rsaPub, "FlClash@test")
        val text = String(payload, StandardCharsets.US_ASCII)
        assertTrue(text.endsWith(" FlClash@test"))
        val rawStruct = Base64.getDecoder().decode(text.substringBefore(' '))
        assertEquals(524, rawStruct.size)
        assertEquals(64, rawStruct[0].toInt() and 0xFF)
    }

    @Test
    fun adbPortsParsesEndpointsPrefersIpv4AndProtectsExecutor() {
        assertTrue(AdbPorts.isValidPort(1))
        assertTrue(AdbPorts.isValidPort(5555))
        assertTrue(AdbPorts.isValidPort(65535))
        assertFalse(AdbPorts.isValidPort(0))
        assertFalse(AdbPorts.isValidPort(-1))
        assertFalse(AdbPorts.isValidPort(65536))

        assertEquals(37543, AdbPorts.parsePort(" 37543 "))
        assertNull(AdbPorts.parsePort("0"))
        assertNull(AdbPorts.parsePort("70000"))
        assertNull(AdbPorts.parsePort("abc"))
        assertNull(AdbPorts.parsePort(null))

        assertEquals(AdbEndpoint("192.168.1.42", 37123), AdbPorts.parseHostPort("192.168.1.42:37123"))
        assertEquals(AdbEndpoint("::1", 40001), AdbPorts.parseHostPort("[::1]:40001"))
        assertEquals(AdbEndpoint("fe80::1", 40002), AdbPorts.parseHostPort("[fe80::1%wlan0]:40002"))
        assertNull(AdbPorts.parseHostPort("192.168.1.42"))
        assertNull(AdbPorts.parseHostPort("192.168.1.42:0"))
        assertNull(AdbPorts.parseHostPort(":5555"))
        assertNull(AdbPorts.parseHostPort("192.168.1.42 :5555"))

        val linkLocal = Inet6Address.getByAddress(
            null,
            InetAddress.getByName("fe80::1a2b:3c4d:5e6f:7080").address,
            1,
        )
        val addrs = listOf(
            linkLocal,
            InetAddress.getByName("127.0.0.1"),
            InetAddress.getByName("192.168.1.42"),
        )
        assertEquals("192.168.1.42", AdbPorts.preferIpv4Address(addrs))
        assertEquals(listOf("192.168.1.42", "127.0.0.1"), AdbPairClient.orderedPairHosts("192.168.1.42"))
        assertEquals(listOf("127.0.0.1"), AdbPairClient.orderedPairHosts("127.0.0.1"))
        assertEquals(listOf("127.0.0.1"), AdbPairClient.orderedPairHosts(""))

        val delegate = Executors.newSingleThreadExecutor()
        val safe = AdbPorts.createSafeCallbackExecutor(delegate)
        val latch = CountDownLatch(1)
        val count = AtomicInteger(0)
        safe.execute {
            count.incrementAndGet()
            latch.countDown()
        }
        assertTrue(latch.await(2, TimeUnit.SECONDS))
        assertEquals(1, count.get())

        delegate.shutdownNow()
        delegate.awaitTermination(2, TimeUnit.SECONDS)
        safe.execute { count.incrementAndGet() }
        assertEquals(1, count.get())
    }

    @Test
    fun adbProtocolPacketRoundTripSigningAndLoopbackShellWork() {
        val payload = "shell:id\u0000".toByteArray(StandardCharsets.UTF_8)
        val packet = AdbPacket(AdbProtocolClient.A_OPEN, 7, 0, payload)
        val out = ByteArrayOutputStream()
        AdbProtocolClient.writePacket(out, packet)

        val decoded = AdbProtocolClient.readPacket(DataInputStream(ByteArrayInputStream(out.toByteArray())))
        assertEquals(AdbProtocolClient.A_OPEN, decoded.command)
        assertEquals(7, decoded.arg0)
        assertEquals(0, decoded.arg1)
        assertArrayEquals(payload, decoded.payload)

        val kpg = KeyPairGenerator.getInstance("RSA")
        kpg.initialize(2048)
        val kp = kpg.generateKeyPair()
        val message = "adb-challenge-message".toByteArray(StandardCharsets.UTF_8)
        val sha1Digest = MessageDigest.getInstance("SHA-1").digest(message)
        val sig = AdbProtocolClient.signAdbToken(kp.private, sha1Digest)
        val verifier = Signature.getInstance("SHA1withRSA")
        verifier.initVerify(kp.public)
        verifier.update(message)
        assertTrue(verifier.verify(sig))

        val certDer = AdbPairClient.buildSelfSignedX509Der(kp)
        val cert = CertificateFactory.getInstance("X.509")
            .generateCertificate(ByteArrayInputStream(certDer)) as X509Certificate

        val server = ServerSocket(0, 1, InetAddress.getByName("127.0.0.1"))
        val token = ByteArray(20) { (it + 1).toByte() }
        var authVerified = false
        val serverThread = thread {
            server.use { srv ->
                srv.accept().use { sock ->
                    val input = DataInputStream(sock.inputStream)
                    val output = sock.outputStream

                    val cnxn = AdbProtocolClient.readPacket(input)
                    assertEquals(AdbProtocolClient.A_CNXN, cnxn.command)

                    AdbProtocolClient.writePacket(
                        output,
                        AdbPacket(AdbProtocolClient.A_AUTH, AdbProtocolClient.AUTH_TOKEN, 0, token),
                    )
                    val authReply = AdbProtocolClient.readPacket(input)
                    assertEquals(AdbProtocolClient.A_AUTH, authReply.command)
                    assertEquals(AdbProtocolClient.AUTH_SIGNATURE, authReply.arg0)
                    authVerified = authReply.payload.size == 256

                    AdbProtocolClient.writePacket(
                        output,
                        AdbPacket(
                            AdbProtocolClient.A_CNXN,
                            0x01000001,
                            1024 * 1024,
                            "device::\u0000".toByteArray(StandardCharsets.US_ASCII),
                        ),
                    )

                    val open = AdbProtocolClient.readPacket(input)
                    assertEquals(AdbProtocolClient.A_OPEN, open.command)
                    val clientId = open.arg0
                    AdbProtocolClient.writePacket(output, AdbPacket(AdbProtocolClient.A_OKAY, 42, clientId))
                    AdbProtocolClient.writePacket(
                        output,
                        AdbPacket(
                            AdbProtocolClient.A_WRTE,
                            42,
                            clientId,
                            "granted\n".toByteArray(StandardCharsets.UTF_8),
                        ),
                    )
                    val ack = AdbProtocolClient.readPacket(input)
                    assertEquals(AdbProtocolClient.A_OKAY, ack.command)
                    AdbProtocolClient.writePacket(output, AdbPacket(AdbProtocolClient.A_CLSE, 42, clientId))
                    runCatching { AdbProtocolClient.readPacket(input) }
                }
            }
        }

        val shellOut = AdbProtocolClient.connect(
            host = "127.0.0.1",
            port = server.localPort,
            privateKey = kp.private,
            certificate = cert,
            timeoutMs = 5000,
        ).use { client ->
            client.execShell("pm grant com.follow.clash android.permission.WRITE_SECURE_SETTINGS")
        }
        serverThread.join(5000)

        assertTrue(authVerified)
        assertEquals("granted\n", shellOut)
    }

    @Test
    fun classifyPairingStateTransitionsMatchPriorityOrder() {
        assertEquals(
            "unsupported",
            AdbShellGrant.classifyPairingState(
                supported = false,
                paired = true,
                isVerifying = true,
                serviceRunning = true,
                discoveredPort = 37123,
            ),
        )
        assertEquals(
            "verifying",
            AdbShellGrant.classifyPairingState(
                supported = true,
                paired = false,
                isVerifying = true,
                serviceRunning = true,
                discoveredPort = 37123,
            ),
        )
        assertEquals(
            "port_detected",
            AdbShellGrant.classifyPairingState(
                supported = true,
                paired = false,
                isVerifying = false,
                serviceRunning = true,
                discoveredPort = 37123,
            ),
        )
        assertEquals(
            "searching",
            AdbShellGrant.classifyPairingState(
                supported = true,
                paired = false,
                isVerifying = false,
                serviceRunning = true,
                discoveredPort = -1,
            ),
        )
        assertEquals(
            "paired",
            AdbShellGrant.classifyPairingState(
                supported = true,
                paired = true,
                isVerifying = false,
                serviceRunning = false,
                discoveredPort = -1,
            ),
        )
        assertEquals(
            "idle",
            AdbShellGrant.classifyPairingState(
                supported = true,
                paired = false,
                isVerifying = false,
                serviceRunning = false,
                discoveredPort = -1,
            ),
        )
    }

    @Test
    fun parsePairingInputSupportsSixDigitsAndPortCodeVariants() {
        assertEquals(ParsedPairingInput("684442"), AdbPorts.parsePairingInput("684442"))
        assertEquals(ParsedPairingInput("684442"), AdbPorts.parsePairingInput(" 684442 "))
        assertEquals(ParsedPairingInput("684442", port = 34547), AdbPorts.parsePairingInput("34547 684442"))
        assertEquals(ParsedPairingInput("684442", port = 34547), AdbPorts.parsePairingInput("34547   684442"))
        assertEquals(ParsedPairingInput("684442", port = 34547), AdbPorts.parsePairingInput("34547:684442"))
        assertEquals(ParsedPairingInput("684442", port = 34547), AdbPorts.parsePairingInput("34547-684442"))
        assertEquals(ParsedPairingInput("684442", port = 34547), AdbPorts.parsePairingInput("34547,684442"))
        assertEquals(ParsedPairingInput("684442", port = 34547), AdbPorts.parsePairingInput("684442 34547"))
        assertEquals(
            ParsedPairingInput("684442", host = "192.168.1.5", port = 34547),
            AdbPorts.parsePairingInput("192.168.1.5:34547 684442"),
        )
        assertEquals(
            ParsedPairingInput("684442", host = "::1", port = 34547),
            AdbPorts.parsePairingInput("[::1]:34547 684442"),
        )
        assertEquals(
            ParsedPairingInput("684442", host = "192.168.1.5", port = 34547),
            AdbPorts.parsePairingInput("684442 192.168.1.5:34547"),
        )

        assertNull(AdbPorts.parsePairingInput(null))
        assertNull(AdbPorts.parsePairingInput(""))
        assertNull(AdbPorts.parsePairingInput("   "))
        assertNull(AdbPorts.parsePairingInput("12345"))
        assertNull(AdbPorts.parsePairingInput("1234567"))
        assertNull(AdbPorts.parsePairingInput("0 684442"))
        assertNull(AdbPorts.parsePairingInput("70000 684442"))
        assertNull(AdbPorts.parsePairingInput("abc 684442"))
        assertNull(AdbPorts.parsePairingInput("34547 684442 extra"))
    }
}
