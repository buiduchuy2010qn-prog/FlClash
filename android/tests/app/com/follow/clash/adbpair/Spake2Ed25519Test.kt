package com.follow.clash.adbpair

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.ByteArrayInputStream
import java.io.DataInputStream
import java.nio.charset.StandardCharsets
import java.security.KeyPairGenerator
import java.security.interfaces.RSAPublicKey

class Spake2Ed25519Test {
    private val clientName = "adb pair client\u0000".toByteArray(StandardCharsets.US_ASCII)
    private val serverName = "adb pair server\u0000".toByteArray(StandardCharsets.US_ASCII)

    @Test
    fun `matching pairing code produces identical session and aes keys`() {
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
    fun `mismatched pairing code diverges session keys`() {
        val client = Spake2Ed25519(clientName, serverName, Spake2Ed25519.Role.CLIENT)
        val server = Spake2Ed25519(serverName, clientName, Spake2Ed25519.Role.SERVER)

        val clientMsg = client.generateMsg("123456same-tls".toByteArray(StandardCharsets.US_ASCII))
        val serverMsg = server.generateMsg("654321same-tls".toByteArray(StandardCharsets.US_ASCII))

        val clientSecret = client.processMsg(serverMsg)
        val serverSecret = server.processMsg(clientMsg)
        assertFalse(clientSecret.contentEquals(serverSecret))
    }

    @Test
    fun `wire frame encodes and validates header`() {
        val payload = "hello-spake2".toByteArray(StandardCharsets.UTF_8)
        val framed = Spake2Ed25519.encodeFrame(Spake2Ed25519.FRAME_TYPE_PEER_INFO, payload)
        assertEquals(1.toByte(), framed[0])
        assertEquals(Spake2Ed25519.FRAME_TYPE_PEER_INFO, framed[1])

        val decoded = Spake2Ed25519.readFrame(DataInputStream(ByteArrayInputStream(framed)))
        assertNotNull(decoded)
        assertArrayEquals(payload, decoded)

        val badVersion = framed.copyOf().apply { this[0] = 2 }
        assertNull(Spake2Ed25519.readFrame(DataInputStream(ByteArrayInputStream(badVersion))))
    }

    @Test
    fun `base point doubling matches point addition`() {
        assertTrue(Spake2Ed25519.verifyBasePointDoubling())
    }

    @Test
    fun `rsa public key payload matches 524 byte adb format`() {
        val kpg = KeyPairGenerator.getInstance("RSA")
        kpg.initialize(2048)
        val rsaPub = kpg.generateKeyPair().public as RSAPublicKey
        val payload = Spake2Ed25519.buildAdbPublicKeyPayload(rsaPub, "FlClash@test")
        val text = String(payload, StandardCharsets.US_ASCII)
        assertTrue(text.endsWith(" FlClash@test"))
        val rawStruct = java.util.Base64.getDecoder().decode(text.substringBefore(' '))
        assertEquals(524, rawStruct.size)
        assertEquals(64, rawStruct[0].toInt() and 0xFF)
    }
}
