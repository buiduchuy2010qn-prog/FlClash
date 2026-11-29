package com.follow.clash.adbpair

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.ssl.SSLSockets
import android.os.Build
import android.provider.Settings
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.File
import java.math.BigInteger
import java.net.InetSocketAddress
import java.net.Socket
import java.nio.charset.StandardCharsets
import java.security.KeyFactory
import java.security.KeyPair
import java.security.KeyPairGenerator
import java.security.Principal
import java.security.PrivateKey
import java.security.SecureRandom
import java.security.Signature
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import java.security.interfaces.RSAPublicKey
import java.security.spec.PKCS8EncodedKeySpec
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec
import javax.net.ssl.KeyManager
import javax.net.ssl.SSLContext
import javax.net.ssl.SSLSocket
import javax.net.ssl.TrustManager
import javax.net.ssl.X509ExtendedKeyManager
import javax.net.ssl.X509TrustManager

data class DiscoveredAdbService(
    val host: String,
    val port: Int,
    val serviceName: String,
)

data class AdbPairResult(
    val ok: Boolean,
    val message: String,
    val host: String? = null,
    val port: Int? = null,
)

object AdbPairClient {
    private const val NSD_PAIRING_TYPE = "_adb-tls-pairing._tcp."
    private val CLIENT_NAME = "adb pair client\u0000".toByteArray(StandardCharsets.US_ASCII)
    private val SERVER_NAME = "adb pair server\u0000".toByteArray(StandardCharsets.US_ASCII)

    fun openWirelessDebuggingSettings(context: Context): Boolean {
        val candidates = listOf(
            Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS),
            Intent(Settings.ACTION_SETTINGS),
        )
        for (intent in candidates) {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            val launched = runCatching {
                context.startActivity(intent)
                true
            }.getOrDefault(false)
            if (launched) return true
        }
        return false
    }

    @Suppress("DEPRECATION")
    fun discoverPairingService(
        context: Context,
        timeoutMs: Long = 4500L,
    ): DiscoveredAdbService? {
        val nsd = context.getSystemService(Context.NSD_SERVICE) as? NsdManager ?: return null
        val latch = CountDownLatch(1)
        var discovered: DiscoveredAdbService? = null

        val discoveryListener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(regType: String) = Unit
            override fun onDiscoveryStopped(serviceType: String) = Unit
            override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {
                latch.countDown()
            }
            override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) = Unit
            override fun onServiceLost(serviceInfo: NsdServiceInfo) = Unit

            override fun onServiceFound(serviceInfo: NsdServiceInfo) {
                nsd.resolveService(
                    serviceInfo,
                    object : NsdManager.ResolveListener {
                        override fun onResolveFailed(info: NsdServiceInfo, errorCode: Int) = Unit
                        override fun onServiceResolved(resolved: NsdServiceInfo) {
                            val hostAddr = resolved.host?.hostAddress
                            if (!hostAddr.isNullOrBlank() && resolved.port > 0) {
                                discovered = DiscoveredAdbService(
                                    host = hostAddr,
                                    port = resolved.port,
                                    serviceName = resolved.serviceName.orEmpty(),
                                )
                                latch.countDown()
                            }
                        }
                    },
                )
            }
        }

        return try {
            nsd.discoverServices(NSD_PAIRING_TYPE, NsdManager.PROTOCOL_DNS_SD, discoveryListener)
            latch.await(timeoutMs, TimeUnit.MILLISECONDS)
            discovered
        } catch (_: Throwable) {
            null
        } finally {
            runCatching { nsd.stopServiceDiscovery(discoveryListener) }
        }
    }

    fun pairWithAutoDiscovery(context: Context, code: String): AdbPairResult {
        val cleanCode = code.trim()
        if (cleanCode.length != 6 || !cleanCode.all { it.isDigit() }) {
            return AdbPairResult(ok = false, message = "Pairing code must be 6 digits")
        }
        val service = discoverPairingService(context)
            ?: return AdbPairResult(
                ok = false,
                message = "No Android Wireless Debugging pairing service discovered on LAN",
            )
        return pair(context, service.host, service.port, cleanCode)
    }

    fun pair(
        context: Context,
        host: String,
        port: Int,
        code: String,
    ): AdbPairResult {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return AdbPairResult(
                ok = false,
                message = "Wireless ADB pairing requires Android 11+",
            )
        }
        val cleanCode = code.trim()
        if (cleanCode.length != 6 || !cleanCode.all { it.isDigit() }) {
            return AdbPairResult(ok = false, message = "Pairing code must be 6 digits")
        }
        if (host.isBlank() || port !in 1..65535) {
            return AdbPairResult(ok = false, message = "Invalid host or pairing port")
        }

        val identity = loadOrCreateIdentity(context)
            ?: return AdbPairResult(ok = false, message = "Failed to initialize ADB RSA identity")
        val rawSocket = Socket()
        return try {
            rawSocket.connect(InetSocketAddress(host.trim(), port), 3500)
            rawSocket.soTimeout = 8000

            val sslContext = buildTlsContext(identity.first, identity.second)
            val sslSocket = sslContext.socketFactory.createSocket(
                rawSocket,
                host.trim(),
                port,
                true,
            ) as SSLSocket
            sslSocket.useClientMode = true
            sslSocket.enabledProtocols = arrayOf("TLSv1.3")
            sslSocket.soTimeout = 8000
            sslSocket.startHandshake()

            val exportedKey = SSLSockets.exportKeyingMaterial(
                sslSocket,
                "adb-label\u0000",
                null,
                64,
            )
            if (exportedKey == null || exportedKey.size != 64) {
                return AdbPairResult(ok = false, message = "TLSv1.3 keying material export failed")
            }

            val codeBytes = cleanCode.toByteArray(StandardCharsets.US_ASCII)
            val password = ByteArray(codeBytes.size + exportedKey.size)
            System.arraycopy(codeBytes, 0, password, 0, codeBytes.size)
            System.arraycopy(exportedKey, 0, password, codeBytes.size, exportedKey.size)

            val input = DataInputStream(sslSocket.inputStream)
            val output = sslSocket.outputStream

            val spake = Spake2Ed25519(CLIENT_NAME, SERVER_NAME, Spake2Ed25519.Role.CLIENT)
            val clientMsg = spake.generateMsg(password)
            Spake2Ed25519.writeFrame(output, Spake2Ed25519.FRAME_TYPE_SPAKE2_MSG, clientMsg)

            val serverMsg = Spake2Ed25519.readFrame(input)
                ?: return AdbPairResult(ok = false, message = "Timed out waiting for peer SPAKE2 frame")

            val sharedSecret = spake.processMsg(serverMsg)
            val aesKey = Spake2Ed25519.deriveAes128GcmKey(sharedSecret)
            val secretSpec = SecretKeySpec(aesKey, "AES")
            val ivZero = ByteArray(12)

            val rsaPub = identity.second.publicKey as RSAPublicKey
            val pubPayload = Spake2Ed25519.buildAdbPublicKeyPayload(rsaPub)
            val peerInfo = ByteArray(8192)
            peerInfo[0] = 0
            System.arraycopy(pubPayload, 0, peerInfo, 1, minOf(pubPayload.size, 8190))

            val encryptCipher = Cipher.getInstance("AES/GCM/NoPadding")
            encryptCipher.init(Cipher.ENCRYPT_MODE, secretSpec, GCMParameterSpec(128, ivZero))
            val encryptedPeerInfo = encryptCipher.doFinal(peerInfo)
            Spake2Ed25519.writeFrame(output, Spake2Ed25519.FRAME_TYPE_PEER_INFO, encryptedPeerInfo)

            val encryptedResp = Spake2Ed25519.readFrame(input)
                ?: return AdbPairResult(ok = false, message = "Timed out waiting for peer confirmation")

            val decryptCipher = Cipher.getInstance("AES/GCM/NoPadding")
            decryptCipher.init(Cipher.DECRYPT_MODE, secretSpec, GCMParameterSpec(128, ivZero))
            val peerResp = decryptCipher.doFinal(encryptedResp)
            if (peerResp.isEmpty() || (peerResp[0] != 1.toByte() && peerResp[0] != 0.toByte())) {
                return AdbPairResult(ok = false, message = "Device returned invalid PeerInfo confirmation")
            }

            AdbPairResult(
                ok = true,
                message = "Wireless ADB paired cleanly ($host:$port)",
                host = host.trim(),
                port = port,
            )
        } catch (_: AEADBadTagException) {
            AdbPairResult(ok = false, message = "Wrong 6-digit pairing code or expired session")
        } catch (err: Throwable) {
            AdbPairResult(ok = false, message = err.message ?: err::class.java.simpleName)
        } finally {
            runCatching { rawSocket.close() }
        }
    }

    private fun buildTlsContext(
        privateKey: PrivateKey,
        certificate: X509Certificate,
    ): SSLContext {
        val keyManager: KeyManager = object : X509ExtendedKeyManager() {
            override fun getClientAliases(keyType: String?, issuers: Array<out Principal>?) =
                arrayOf("adb")
            override fun chooseClientAlias(
                keyTypes: Array<out String>?,
                issuers: Array<out Principal>?,
                socket: Socket?,
            ) = "adb"
            override fun getServerAliases(keyType: String?, issuers: Array<out Principal>?) = null
            override fun chooseServerAlias(
                keyType: String?,
                issuers: Array<out Principal>?,
                socket: Socket?,
            ) = null
            override fun getCertificateChain(alias: String?) = arrayOf(certificate)
            override fun getPrivateKey(alias: String?) = privateKey
        }
        @SuppressLint("CustomX509TrustManager", "TrustAllX509TrustManager")
        val trustManager: TrustManager = object : X509TrustManager {
            override fun checkClientTrusted(chain: Array<out X509Certificate>?, authType: String?) = Unit
            override fun checkServerTrusted(chain: Array<out X509Certificate>?, authType: String?) = Unit
            override fun getAcceptedIssuers(): Array<X509Certificate> = emptyArray()
        }
        val ctx = SSLContext.getInstance("TLS")
        ctx.init(arrayOf(keyManager), arrayOf(trustManager), SecureRandom())
        return ctx
    }

    private fun loadOrCreateIdentity(context: Context): Pair<PrivateKey, X509Certificate>? {
        val dir = File(context.filesDir, "adbpair")
        val keyFile = File(dir, "adbkey_pkcs8.der")
        val certFile = File(dir, "adbcert.der")
        if (keyFile.exists() && keyFile.length() > 0 && certFile.exists() && certFile.length() > 0) {
            val loaded = runCatching {
                val kf = KeyFactory.getInstance("RSA")
                val priv = kf.generatePrivate(PKCS8EncodedKeySpec(keyFile.readBytes()))
                val cf = CertificateFactory.getInstance("X.509")
                val cert = cf.generateCertificate(ByteArrayInputStream(certFile.readBytes())) as X509Certificate
                priv to cert
            }.getOrNull()
            if (loaded != null) return loaded
        }

        if (!dir.exists() && !dir.mkdirs()) return null
        return runCatching {
            val kpg = KeyPairGenerator.getInstance("RSA")
            kpg.initialize(2048)
            val keyPair = kpg.generateKeyPair()
            val certDer = buildSelfSignedX509Der(keyPair)
            keyFile.writeBytes(keyPair.private.encoded)
            certFile.writeBytes(certDer)
            val cf = CertificateFactory.getInstance("X.509")
            val cert = cf.generateCertificate(ByteArrayInputStream(certDer)) as X509Certificate
            keyPair.private to cert
        }.getOrNull()
    }

    private fun buildSelfSignedX509Der(keyPair: KeyPair): ByteArray {
        val sha256WithRsaOid = derOid(byteArrayOf(0x2A, 0x86.toByte(), 0x48, 0x86.toByte(), 0xF7.toByte(), 0x0D, 0x01, 0x01, 0x0B))
        val algId = derSequence(sha256WithRsaOid, byteArrayOf(0x05, 0x00))
        val cnOid = derOid(byteArrayOf(0x55, 0x04, 0x03))
        val cnUtf8 = derTlv(0x0C, "FlClash".toByteArray(StandardCharsets.UTF_8))
        val dnName = derSequence(derTlv(0x31, derSequence(cnOid, cnUtf8)))

        val now = Date(System.currentTimeMillis() - 86_400_000L)
        val future = Date(now.time + 30L * 365 * 86_400_000L)
        val fmt = SimpleDateFormat("yyyyMMddHHmmss'Z'", Locale.US).apply {
            timeZone = TimeZone.getTimeZone("UTC")
        }
        val validity = derSequence(
            derTlv(0x18, fmt.format(now).toByteArray(StandardCharsets.US_ASCII)),
            derTlv(0x18, fmt.format(future).toByteArray(StandardCharsets.US_ASCII)),
        )

        val version = derTlv(0xA0, derInteger(BigInteger.valueOf(2)))
        val serial = derInteger(BigInteger.ONE)
        val spki = keyPair.public.encoded
        val tbsCert = derSequence(version, serial, algId, dnName, validity, dnName, spki)

        val sig = Signature.getInstance("SHA256withRSA")
        sig.initSign(keyPair.private)
        sig.update(tbsCert)
        val sigBytes = sig.sign()
        val sigBitString = derTlv(0x03, byteArrayOf(0x00) + sigBytes)
        return derSequence(tbsCert, algId, sigBitString)
    }

    private fun derOid(raw: ByteArray): ByteArray = derTlv(0x06, raw)

    private fun derInteger(value: BigInteger): ByteArray = derTlv(0x02, value.toByteArray())

    private fun derSequence(vararg items: ByteArray): ByteArray {
        val body = ByteArrayOutputStream()
        for (item in items) body.write(item)
        return derTlv(0x30, body.toByteArray())
    }

    private fun derTlv(tag: Int, value: ByteArray): ByteArray {
        val out = ByteArrayOutputStream()
        out.write(tag)
        val len = value.size
        when {
            len < 128 -> out.write(len)
            len < 256 -> {
                out.write(0x81)
                out.write(len)
            }
            else -> {
                out.write(0x82)
                out.write((len ushr 8) and 0xFF)
                out.write(len and 0xFF)
            }
        }
        out.write(value)
        return out.toByteArray()
    }
}
