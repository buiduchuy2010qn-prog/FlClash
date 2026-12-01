package com.follow.clash.adbpair

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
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
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger
import kotlin.concurrent.thread

class AdbProtocolClientTest {

    @Test
    fun packetRoundTripPreservesHeaderChecksumAndPayload() {
        val payload = "shell:id\u0000".toByteArray(StandardCharsets.UTF_8)
        val packet = AdbPacket(AdbProtocolClient.A_OPEN, 7, 0, payload)
        val out = ByteArrayOutputStream()
        AdbProtocolClient.writePacket(out, packet)

        val decoded = AdbProtocolClient.readPacket(DataInputStream(ByteArrayInputStream(out.toByteArray())))
        assertEquals(AdbProtocolClient.A_OPEN, decoded.command)
        assertEquals(7, decoded.arg0)
        assertEquals(0, decoded.arg1)
        assertArrayEquals(payload, decoded.payload)
    }

    @Test
    fun signAdbTokenMatchesSha1WithRsaDigestVerification() {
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
    }

    @Test
    fun loopbackAuthHandshakeAndExecShellWorkEndToEnd() {
        val kpg = KeyPairGenerator.getInstance("RSA")
        kpg.initialize(2048)
        val kp = kpg.generateKeyPair()

        val certDerMethod = AdbPairClient::class.java.getDeclaredMethod(
            "buildSelfSignedX509Der",
            java.security.KeyPair::class.java,
        )
        certDerMethod.isAccessible = true
        val certDer = certDerMethod.invoke(AdbPairClient, kp) as ByteArray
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
                            "launched uid=2000\n".toByteArray(StandardCharsets.UTF_8),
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
            client.execShell("echo launched uid=2000")
        }
        serverThread.join(5000)

        assertTrue(authVerified)
        assertEquals("launched uid=2000\n", shellOut)
    }

    @Test
    fun preferIpv4AddressSkipsLinkLocalIpv6AndOrderedPairHostsPrioritizesWifiIpv4() {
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
    }

    @Test
    fun safeCallbackExecutorSwallowsRejectedExecutionAfterShutdown() {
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

        // Late callbacks from NsdManager after shutdown must be ignored safely rather than throwing RejectedExecutionException.
        safe.execute { count.incrementAndGet() }
        assertEquals(1, count.get())
    }
}
