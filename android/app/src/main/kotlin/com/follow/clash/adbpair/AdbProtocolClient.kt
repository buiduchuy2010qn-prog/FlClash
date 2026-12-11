package com.follow.clash.adbpair

import com.follow.clash.service.VpnService
import java.io.ByteArrayOutputStream
import java.io.Closeable
import java.io.DataInputStream
import java.io.EOFException
import java.io.IOException
import java.io.OutputStream
import java.net.InetSocketAddress
import java.net.Socket
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.charset.StandardCharsets
import java.security.PrivateKey
import java.security.cert.X509Certificate
import java.security.interfaces.RSAPublicKey
import javax.crypto.Cipher
import javax.net.ssl.SSLSocket

internal data class AdbPacket(
    val command: Int,
    val arg0: Int,
    val arg1: Int,
    val payload: ByteArray = ByteArray(0),
)

class AdbAuthRejectedException(
    message: String = "ADB authentication rejected by device",
) : IOException(message)

class AdbProtocolClient private constructor(
    private var socket: Socket,
    private var input: DataInputStream,
    private var output: OutputStream,
) : Closeable {

    private var nextLocalId = 1

    fun enableTcpip(port: Int): Boolean {
        val localId = nextLocalId++
        val dest = "tcpip:$port\u0000".toByteArray(StandardCharsets.UTF_8)
        runCatching {
            writePacket(output, AdbPacket(A_OPEN, localId, 0, dest))
            val deadline = System.currentTimeMillis() + 3000L
            while (System.currentTimeMillis() < deadline) {
                val pkt = readPacket(input)
                if (pkt.command == A_WRTE && pkt.arg1 == localId) {
                    writePacket(output, AdbPacket(A_OKAY, localId, pkt.arg0))
                } else if (pkt.command == A_CLSE && pkt.arg1 == localId) {
                    writePacket(output, AdbPacket(A_CLSE, localId, pkt.arg0))
                    break
                }
            }
        }
        close()
        val deadline = System.currentTimeMillis() + 5000L
        while (System.currentTimeMillis() < deadline) {
            if (AdbPorts.isPortListening(port, 150)) return true
            runCatching { Thread.sleep(150L) }
        }
        return false
    }

    fun execShell(command: String, maxBytes: Int = 16384): String {
        val localId = nextLocalId++
        val dest = "shell:$command\u0000".toByteArray(StandardCharsets.UTF_8)
        writePacket(output, AdbPacket(A_OPEN, localId, 0, dest))
        val buf = ByteArrayOutputStream()
        var remoteId = 0
        try {
            while (true) {
                val pkt = readPacket(input)
                when (pkt.command) {
                    A_OKAY -> if (pkt.arg1 == localId) {
                        remoteId = pkt.arg0
                    }
                    A_WRTE -> if (pkt.arg1 == localId) {
                        remoteId = pkt.arg0
                        if (buf.size() < maxBytes && pkt.payload.isNotEmpty()) {
                            val toCopy = minOf(pkt.payload.size, maxBytes - buf.size())
                            buf.write(pkt.payload, 0, toCopy)
                        }
                        writePacket(output, AdbPacket(A_OKAY, localId, remoteId))
                    }
                    A_CLSE -> if (pkt.arg1 == localId) {
                        runCatching { writePacket(output, AdbPacket(A_CLSE, localId, pkt.arg0)) }
                        break
                    }
                }
            }
        } catch (_: EOFException) {
            // Stream closed cleanly when shell command finishes.
        } catch (_: IOException) {
            // Ignore read close after detached command finishes.
        }
        return buf.toString(StandardCharsets.UTF_8.name())
    }

    override fun close() {
        runCatching { socket.close() }
    }

    companion object {
        const val A_CNXN = 0x4E584E43
        const val A_STLS = 0x534C5453
        const val A_AUTH = 0x48545541
        const val A_OPEN = 0x4E45504F
        const val A_OKAY = 0x59414B4F
        const val A_WRTE = 0x45545257
        const val A_CLSE = 0x45534C43

        const val AUTH_TOKEN = 1
        const val AUTH_SIGNATURE = 2
        const val AUTH_RSAPUBLICKEY = 3

        private const val ADB_VERSION = 0x01000001
        private const val ADB_STLS_VERSION = 0x01000000
        private const val ADB_MAX_DATA = 1024 * 1024

        private val SHA1_DIGEST_INFO_PREFIX = byteArrayOf(
            0x30, 0x21, 0x30, 0x09, 0x06, 0x05, 0x2B, 0x0E,
            0x03, 0x02, 0x1A, 0x05, 0x00, 0x04, 0x14,
        )

        fun connect(
            host: String = "127.0.0.1",
            port: Int,
            privateKey: PrivateKey,
            certificate: X509Certificate,
            timeoutMs: Int = 8000,
        ): AdbProtocolClient {
            val rawSocket = Socket()
            try {
                rawSocket.tcpNoDelay = true
                runCatching { rawSocket.bind(null) }
                VpnService.protectSocket(rawSocket)
                rawSocket.connect(InetSocketAddress(host, port), timeoutMs)
                rawSocket.soTimeout = timeoutMs

                var activeSocket: Socket = rawSocket
                var input = DataInputStream(activeSocket.inputStream)
                var output = activeSocket.outputStream

                val banner = "host::features=shell_v2,cmd\u0000".toByteArray(StandardCharsets.US_ASCII)
                writePacket(output, AdbPacket(A_CNXN, ADB_VERSION, ADB_MAX_DATA, banner))

                var sentSignature = false
                var sentPublicKey = false
                while (true) {
                    val reply = readPacket(input)
                    when (reply.command) {
                        A_CNXN -> return AdbProtocolClient(activeSocket, input, output)
                        A_STLS -> {
                            writePacket(output, AdbPacket(A_STLS, ADB_STLS_VERSION, 0))
                            val tlsCtx = AdbPairClient.buildTlsContext(privateKey, certificate)
                            val ssl = tlsCtx.socketFactory.createSocket(
                                activeSocket,
                                host,
                                port,
                                true,
                            ) as SSLSocket
                            ssl.useClientMode = true
                            val supported = ssl.supportedProtocols.toSet()
                            val wanted = listOf("TLSv1.3", "TLSv1.2").filter { it in supported }
                            if (wanted.isNotEmpty()) {
                                ssl.enabledProtocols = wanted.toTypedArray()
                            }
                            ssl.soTimeout = timeoutMs
                            ssl.startHandshake()
                            activeSocket = ssl
                            input = DataInputStream(ssl.inputStream)
                            output = ssl.outputStream
                        }
                        A_AUTH -> {
                            if (reply.arg0 != AUTH_TOKEN) {
                                throw IOException("Unexpected ADB auth type: ${reply.arg0}")
                            }
                            if (!sentSignature) {
                                sentSignature = true
                                val sig = signAdbToken(privateKey, reply.payload)
                                writePacket(output, AdbPacket(A_AUTH, AUTH_SIGNATURE, 0, sig))
                            } else if (!sentPublicKey) {
                                sentPublicKey = true
                                val rsaPub = certificate.publicKey as RSAPublicKey
                                val keyPayload = Spake2Ed25519.buildAdbPublicKeyPayload(rsaPub)
                                val pubLine = keyPayload + byteArrayOf(0)
                                activeSocket.soTimeout = maxOf(timeoutMs, 12000)
                                writePacket(output, AdbPacket(A_AUTH, AUTH_RSAPUBLICKEY, 0, pubLine))
                            } else {
                                throw AdbAuthRejectedException("ADB authentication rejected by device")
                            }
                        }
                        else -> throw IOException(
                            "Unexpected ADB command during handshake: 0x${reply.command.toString(16)}",
                        )
                    }
                }
            } catch (err: Throwable) {
                runCatching { rawSocket.close() }
                throw err
            }
        }

        internal fun payloadChecksum(payload: ByteArray): Int {
            var sum = 0
            for (b in payload) {
                sum += b.toInt() and 0xFF
            }
            return sum
        }

        internal fun signAdbToken(privateKey: PrivateKey, token20: ByteArray): ByteArray {
            val digestInfo = ByteArray(SHA1_DIGEST_INFO_PREFIX.size + token20.size)
            System.arraycopy(SHA1_DIGEST_INFO_PREFIX, 0, digestInfo, 0, SHA1_DIGEST_INFO_PREFIX.size)
            System.arraycopy(token20, 0, digestInfo, SHA1_DIGEST_INFO_PREFIX.size, token20.size)
            val cipher = Cipher.getInstance("RSA/ECB/PKCS1Padding")
            cipher.init(Cipher.ENCRYPT_MODE, privateKey)
            return cipher.doFinal(digestInfo)
        }

        internal fun writePacket(out: OutputStream, packet: AdbPacket) {
            val header = ByteBuffer.allocate(24).order(ByteOrder.LITTLE_ENDIAN)
            header.putInt(packet.command)
            header.putInt(packet.arg0)
            header.putInt(packet.arg1)
            header.putInt(packet.payload.size)
            header.putInt(payloadChecksum(packet.payload))
            header.putInt(packet.command.inv())
            out.write(header.array())
            if (packet.payload.isNotEmpty()) {
                out.write(packet.payload)
            }
            out.flush()
        }

        internal fun readPacket(input: DataInputStream): AdbPacket {
            val rawHeader = ByteArray(24)
            input.readFully(rawHeader)
            val bb = ByteBuffer.wrap(rawHeader).order(ByteOrder.LITTLE_ENDIAN)
            val command = bb.int
            val arg0 = bb.int
            val arg1 = bb.int
            val length = bb.int
            bb.int
            val magic = bb.int
            if (magic != command.inv()) {
                throw IOException("Invalid ADB packet magic")
            }
            if (length < 0 || length > 4 * 1024 * 1024) {
                throw IOException("Invalid ADB packet length: $length")
            }
            val payload = ByteArray(length)
            if (length > 0) {
                input.readFully(payload)
            }
            return AdbPacket(command, arg0, arg1, payload)
        }
    }
}
