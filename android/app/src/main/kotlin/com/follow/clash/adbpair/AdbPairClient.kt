package com.follow.clash.adbpair

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.ssl.SSLSockets
import android.net.wifi.WifiManager
import android.os.Build
import android.provider.Settings
import androidx.annotation.RequiresApi
import com.follow.clash.common.R as CommonR
import com.follow.clash.common.localizedString
import com.follow.clash.service.VpnService
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.math.BigInteger
import java.net.InetSocketAddress
import java.net.Socket
import java.nio.charset.StandardCharsets
import java.nio.file.AtomicMoveNotSupportedException
import java.nio.file.Files
import java.nio.file.StandardCopyOption
import java.security.KeyFactory
import java.security.KeyPair
import java.security.KeyPairGenerator
import java.security.Principal
import java.security.PrivateKey
import java.security.SecureRandom
import java.security.Signature
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import java.security.interfaces.RSAPrivateKey
import java.security.interfaces.RSAPublicKey
import java.security.spec.PKCS8EncodedKeySpec
import java.text.SimpleDateFormat
import java.util.ArrayDeque
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference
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
    val rejected: Boolean = false,
)

object AdbPairClient {
    private const val NSD_PAIRING_TYPE = "_adb-tls-pairing._tcp"
    private const val PREFS_NAME = "flclash_adb_helper"
    private const val KEY_PAIRED = "adb_paired"
    private const val KEY_TCP_MODE = "adb_tcp_mode"
    private const val KEY_TCP_PORT = "adb_tcp_port"
    private const val KEY_TCP_ACTIVE_PORT = "adb_tcp_active_port"
    private const val KEY_TCP_BOOT_COUNT = "adb_tcp_boot_count"
    private const val KEY_LAUNCH_BOOT_COUNT = "adb_launch_boot_count"
    const val DEFAULT_TCP_PORT = 5555

    private val CLIENT_NAME = "adb pair client\u0000".toByteArray(StandardCharsets.US_ASCII)
    private val SERVER_NAME = "adb pair server\u0000".toByteArray(StandardCharsets.US_ASCII)
    private val identityLock = Any()

    @Volatile
    var latestDiscoveredPairingPort: Int = -1
        private set

    @Volatile
    var latestDiscoveredPairingHost: String = "127.0.0.1"
        private set

    fun setDiscoveredPairingEndpoint(host: String, port: Int) {
        if (AdbPorts.isValidPort(port)) {
            latestDiscoveredPairingHost = host.ifBlank { "127.0.0.1" }
            latestDiscoveredPairingPort = port
        }
    }

    fun clearDiscoveredPairingEndpoint() {
        latestDiscoveredPairingPort = -1
        latestDiscoveredPairingHost = "127.0.0.1"
    }

    fun isPaired(context: Context): Boolean =
        prefs(context).getBoolean(KEY_PAIRED, false)

    fun markPaired(context: Context, paired: Boolean) {
        prefs(context).edit().putBoolean(KEY_PAIRED, paired).apply()
    }

    fun isTcpMode(context: Context): Boolean =
        prefs(context).getBoolean(KEY_TCP_MODE, true)

    fun setTcpMode(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_TCP_MODE, enabled).apply()
    }

    fun getTcpPort(context: Context): Int {
        val port = prefs(context).getInt(KEY_TCP_PORT, DEFAULT_TCP_PORT)
        return if (port in 1024..65535) port else DEFAULT_TCP_PORT
    }

    fun setTcpPort(context: Context, port: Int) {
        if (port in 1024..65535) {
            prefs(context).edit().putInt(KEY_TCP_PORT, port).apply()
        }
    }

    fun getActiveTcpPortThisBoot(context: Context): Int {
        val p = prefs(context)
        val savedBoot = p.getInt(KEY_TCP_BOOT_COUNT, -1)
        val currentBoot = bootCount(context)
        if (savedBoot < 0 || savedBoot != currentBoot) return 0
        val port = p.getInt(KEY_TCP_ACTIVE_PORT, 0)
        return if (port in 1024..65535 && AdbPorts.isPortListening(port, 200)) port else 0
    }

    fun setActiveTcpPortThisBoot(context: Context, port: Int) {
        prefs(context).edit()
            .putInt(KEY_TCP_ACTIVE_PORT, if (port in 1024..65535) port else 0)
            .putInt(KEY_TCP_BOOT_COUNT, bootCount(context))
            .apply()
    }

    fun wasHelperLaunchedThisBoot(context: Context): Boolean {
        val saved = prefs(context).getInt(KEY_LAUNCH_BOOT_COUNT, -1)
        val current = bootCount(context)
        return saved >= 0 && saved == current
    }

    fun markHelperLaunchedThisBoot(context: Context) {
        prefs(context).edit().putInt(KEY_LAUNCH_BOOT_COUNT, bootCount(context)).apply()
    }

    private fun bootCount(context: Context): Int {
        return runCatching {
            Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT, -1)
        }.getOrDefault(-1)
    }

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun openWirelessDebuggingSettings(context: Context): Boolean {
        val candidates = listOf(
            Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS),
            Intent("com.android.settings.APPLICATION_DEVELOPMENT_SETTINGS"),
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

    internal fun orderedPairHosts(discoveredHost: String): List<String> {
        val clean = discoveredHost.substringBefore('%').trim()
        if (clean.isEmpty() || clean == "127.0.0.1" || clean == "::1") {
            return listOf("127.0.0.1")
        }
        return listOf(clean, "127.0.0.1")
    }

    fun pickReachablePairHost(discoveredHost: String, port: Int): String {
        val candidates = orderedPairHosts(discoveredHost)
        for (candidate in candidates) {
            if (AdbPorts.isEndpointListening(candidate, port, 300)) {
                return candidate
            }
        }
        return candidates.first()
    }

    @Suppress("DEPRECATION")
    @SuppressLint("WifiManagerPotentialLeak")
    fun discoverPairingService(
        context: Context,
        timeoutMs: Long = 5000L,
    ): DiscoveredAdbService? {
        val cached = latestDiscoveredPairingPort
        val cachedHost = latestDiscoveredPairingHost
        if (AdbPorts.isValidPort(cached)) {
            val host = orderedPairHosts(cachedHost).firstOrNull {
                AdbPorts.isEndpointListening(it, cached, 250)
            }
            if (host != null) {
                return DiscoveredAdbService(host, cached, "cached")
            }
        }
        val appCtx = context.applicationContext
        val wm = appCtx.getSystemService(Context.WIFI_SERVICE) as? WifiManager
        val multicastLock = runCatching {
            wm?.createMulticastLock("flclash:adb_pair_discover")?.apply {
                setReferenceCounted(false)
                acquire()
            }
        }.getOrNull()

        val nsd = appCtx.getSystemService(Context.NSD_SERVICE) as? NsdManager ?: run {
            runCatching {
                if (multicastLock?.isHeld == true) multicastLock.release()
            }
            return null
        }
        val latch = CountDownLatch(1)
        val discovered = AtomicReference<DiscoveredAdbService?>(null)
        val queue = ArrayDeque<NsdServiceInfo>()
        val queueLock = Any()
        val activeCallbacks = mutableListOf<Any>()
        var resolving = false
        var stopped = false

        fun recordDiscovered(hostAddr: String, port: Int, serviceName: String) {
            if (!AdbPorts.isValidPort(port)) return
            val cleanHost = hostAddr.substringBefore('%').trim().ifEmpty { "127.0.0.1" }
            setDiscoveredPairingEndpoint(cleanHost, port)
            discovered.compareAndSet(
                null,
                DiscoveredAdbService(
                    host = cleanHost,
                    port = port,
                    serviceName = serviceName,
                ),
            )
            latch.countDown()
        }

        fun resolveNext() {
            val next: NsdServiceInfo
            synchronized(queueLock) {
                if (stopped || resolving || queue.isEmpty() || latch.count == 0L) return
                next = queue.poll() ?: return
                resolving = true
            }
            runCatching {
                nsd.resolveService(
                    next,
                    object : NsdManager.ResolveListener {
                        override fun onResolveFailed(info: NsdServiceInfo, errorCode: Int) {
                            synchronized(queueLock) { resolving = false }
                            resolveNext()
                        }

                        override fun onServiceResolved(resolved: NsdServiceInfo) {
                            val hostAddr = resolved.host?.let { AdbPorts.preferIpv4Address(listOf(it)) }
                                ?: "127.0.0.1"
                            recordDiscovered(hostAddr, resolved.port, resolved.serviceName.orEmpty())
                            synchronized(queueLock) { resolving = false }
                            resolveNext()
                        }
                    },
                )
            }.onFailure {
                synchronized(queueLock) { resolving = false }
            }
        }

        val discoveryListener = object : NsdManager.DiscoveryListener {
            override fun onDiscoveryStarted(regType: String) = Unit
            override fun onDiscoveryStopped(serviceType: String) = Unit
            override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {
                latch.countDown()
            }
            override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) = Unit
            override fun onServiceLost(serviceInfo: NsdServiceInfo) = Unit

            override fun onServiceFound(serviceInfo: NsdServiceInfo) {
                if (stopped || latch.count == 0L) return
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                    val cb = object : NsdManager.ServiceInfoCallback {
                        override fun onServiceInfoCallbackRegistrationFailed(errorCode: Int) = Unit
                        override fun onServiceInfoCallbackUnregistered() = Unit
                        override fun onServiceLost() = Unit

                        override fun onServiceUpdated(updated: NsdServiceInfo) {
                            if (stopped || latch.count == 0L) return
                            val hostAddr = AdbPorts.preferIpv4Address(updated.hostAddresses) ?: "127.0.0.1"
                            recordDiscovered(hostAddr, updated.port, updated.serviceName.orEmpty())
                        }
                    }
                    synchronized(queueLock) {
                        if (stopped) return
                        activeCallbacks.add(cb)
                    }
                    runCatching { nsd.registerServiceInfoCallback(serviceInfo, AdbPorts.safeNsdExecutor, cb) }
                    return
                }
                synchronized(queueLock) { queue.add(serviceInfo) }
                resolveNext()
            }
        }

        return try {
            nsd.discoverServices(NSD_PAIRING_TYPE, NsdManager.PROTOCOL_DNS_SD, discoveryListener)
            latch.await(timeoutMs, TimeUnit.MILLISECONDS)
            discovered.get()
        } catch (_: Throwable) {
            null
        } finally {
            stopped = true
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                val toUnreg = synchronized(queueLock) {
                    activeCallbacks.toList().also { activeCallbacks.clear() }
                }
                for (cb in toUnreg) {
                    runCatching {
                        nsd.unregisterServiceInfoCallback(cb as NsdManager.ServiceInfoCallback)
                    }
                }
            }
            runCatching { nsd.stopServiceDiscovery(discoveryListener) }
            runCatching {
                if (multicastLock?.isHeld == true) {
                    multicastLock.release()
                }
            }
        }
    }

    fun pairWithAutoDiscovery(context: Context, code: String): AdbPairResult {
        val cleanCode = code.trim()
        if (cleanCode.length != 6 || !cleanCode.all { it.isDigit() }) {
            return AdbPairResult(
                ok = false,
                message = context.localizedString(CommonR.string.adb_err_invalid_code, "Pairing code must be 6 digits"),
            )
        }
        val cachedPort = latestDiscoveredPairingPort
        val cachedHost = latestDiscoveredPairingHost
        if (AdbPorts.isValidPort(cachedPort)) {
            val reachableCachedHost = orderedPairHosts(cachedHost).firstOrNull {
                AdbPorts.isEndpointListening(it, cachedPort, 250)
            }
            if (reachableCachedHost != null) {
                val cachedAttempt = pair(context, reachableCachedHost, cachedPort, cleanCode)
                if (cachedAttempt.ok || cachedAttempt.rejected) return cachedAttempt
            }
        }
        val service = discoverPairingService(context)
            ?: return AdbPairResult(
                ok = false,
                message = context.localizedString(
                    CommonR.string.adb_err_port_missing,
                    "Pairing port not detected yet. Open Pair device with pairing code first.",
                ),
            )
        val primaryHost = pickReachablePairHost(service.host, service.port)
        val primaryResult = pair(context, primaryHost, service.port, cleanCode)
        if (primaryResult.ok || primaryResult.rejected) {
            return primaryResult
        }
        val altHost = orderedPairHosts(service.host).firstOrNull { it != primaryHost }
            ?: return primaryResult
        return pair(context, altHost, service.port, cleanCode)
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
                message = context.localizedString(
                    CommonR.string.adb_err_android11_required,
                    "Wireless ADB pairing requires Android 11+",
                ),
            )
        }
        val cleanCode = code.trim()
        if (cleanCode.length != 6 || !cleanCode.all { it.isDigit() }) {
            return AdbPairResult(
                ok = false,
                message = context.localizedString(CommonR.string.adb_err_invalid_code, "Pairing code must be 6 digits"),
            )
        }
        if (host.isBlank() || !AdbPorts.isValidPort(port)) {
            return AdbPairResult(
                ok = false,
                message = context.localizedString(CommonR.string.adb_err_invalid_endpoint, "Invalid host or pairing port"),
            )
        }

        val identity = loadOrCreateIdentity(context)
            ?: return AdbPairResult(
                ok = false,
                message = context.localizedString(
                    CommonR.string.adb_err_identity_failed,
                    "Failed to initialize ADB RSA identity",
                ),
            )
        val rawSocket = Socket()
        return try {
            rawSocket.tcpNoDelay = true
            runCatching { rawSocket.bind(null) }
            VpnService.protectSocket(rawSocket)
            rawSocket.connect(InetSocketAddress(host.trim(), port), 4500)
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

            val exportedKey = exportKeyingMaterial(
                sslSocket = sslSocket,
                label = "adb-label\u0000",
                length = 64,
            )
            if (exportedKey == null || exportedKey.size != 64) {
                return AdbPairResult(
                    ok = false,
                    message = context.localizedString(
                        CommonR.string.adb_err_pair_rejected,
                        "TLSv1.3 keying material export failed",
                    ),
                )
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
                ?: return AdbPairResult(
                    ok = false,
                    message = context.localizedString(
                        CommonR.string.adb_err_pair_timeout,
                        "Timed out waiting for peer SPAKE2 frame",
                    ),
                )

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
                ?: return AdbPairResult(
                    ok = false,
                    message = context.localizedString(
                        CommonR.string.adb_err_pair_timeout,
                        "Timed out waiting for peer confirmation",
                    ),
                )

            val decryptCipher = Cipher.getInstance("AES/GCM/NoPadding")
            decryptCipher.init(Cipher.DECRYPT_MODE, secretSpec, GCMParameterSpec(128, ivZero))
            val peerResp = decryptCipher.doFinal(encryptedResp)
            if (peerResp.isEmpty() || (peerResp[0] != 1.toByte() && peerResp[0] != 0.toByte())) {
                return AdbPairResult(
                    ok = false,
                    message = context.localizedString(
                        CommonR.string.adb_err_pair_rejected,
                        "Device returned invalid PeerInfo confirmation",
                    ),
                    rejected = true,
                )
            }

            markPaired(context, true)
            clearDiscoveredPairingEndpoint()
            AdbPairResult(
                ok = true,
                message = context.localizedString(
                    CommonR.string.adb_pair_success_inline,
                    "Wireless ADB paired (%1\$s:%2\$d)",
                    host.trim(),
                    port,
                ),
                host = host.trim(),
                port = port,
            )
        } catch (_: AEADBadTagException) {
            AdbPairResult(
                ok = false,
                message = context.localizedString(
                    CommonR.string.adb_err_pair_rejected,
                    "Wrong 6-digit pairing code or expired session",
                ),
                rejected = true,
            )
        } catch (err: Throwable) {
            AdbPairResult(ok = false, message = err.message ?: err::class.java.simpleName)
        } finally {
            runCatching { rawSocket.close() }
        }
    }

    @SuppressLint("PrivateApi", "DiscouragedPrivateApi")
    private fun exportKeyingMaterial(
        sslSocket: SSLSocket,
        label: String,
        length: Int,
    ): ByteArray? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return runCatching {
                SSLSockets.exportKeyingMaterial(sslSocket, label, null, length)
            }.getOrNull()
        }
        val fromConscrypt = runCatching {
            val conscrypt = Class.forName("com.android.org.conscrypt.Conscrypt")
            val method = conscrypt.getMethod(
                "exportKeyingMaterial",
                SSLSocket::class.java,
                String::class.java,
                ByteArray::class.java,
                Int::class.javaPrimitiveType,
            )
            method.invoke(null, sslSocket, label, null, length) as? ByteArray
        }.getOrNull()
        if (fromConscrypt != null) return fromConscrypt
        return runCatching {
            val method = sslSocket.javaClass.getMethod(
                "exportKeyingMaterial",
                String::class.java,
                ByteArray::class.java,
                Int::class.javaPrimitiveType,
            )
            method.invoke(sslSocket, label, null, length) as? ByteArray
        }.getOrNull()
    }

    internal fun buildTlsContext(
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

    internal fun loadOrCreateIdentity(context: Context): Pair<PrivateKey, X509Certificate>? {
        val dir = File(context.applicationContext.filesDir, "adbpair")
        return loadOrCreateIdentityInDir(dir) {
            markPaired(context, false)
        }
    }

    internal fun loadOrCreateIdentityInDir(
        dir: File,
        onIdentityRegenerated: () -> Unit = {},
    ): Pair<PrivateKey, X509Certificate>? = synchronized(identityLock) {
        val keyFile = File(dir, "adbkey_pkcs8.der")
        val certFile = File(dir, "adbcert.der")
        if (keyFile.exists() && keyFile.length() > 0 && certFile.exists() && certFile.length() > 0) {
            val loaded = runCatching {
                val kf = KeyFactory.getInstance("RSA")
                val priv = kf.generatePrivate(PKCS8EncodedKeySpec(keyFile.readBytes()))
                val cf = CertificateFactory.getInstance("X.509")
                val cert = cf.generateCertificate(ByteArrayInputStream(certFile.readBytes())) as X509Certificate
                if (!isMatchingRsaIdentity(priv, cert)) null else priv to cert
            }.getOrNull()
            if (loaded != null) return@synchronized loaded
        }

        if (!dir.exists() && !dir.mkdirs()) return@synchronized null
        runCatching {
            val kpg = KeyPairGenerator.getInstance("RSA")
            kpg.initialize(2048)
            val keyPair = kpg.generateKeyPair()
            val certDer = buildSelfSignedX509Der(keyPair)
            val keyTmp = writeTempFile(dir, "adbkey_pkcs8", keyPair.private.encoded)
            val certTmp = try {
                writeTempFile(dir, "adbcert", certDer)
            } catch (err: Throwable) {
                runCatching { keyTmp.delete() }
                throw err
            }
            var keyMoved = false
            try {
                replaceAtomically(keyTmp, keyFile)
                keyMoved = true
                replaceAtomically(certTmp, certFile)
            } catch (err: Throwable) {
                runCatching { keyTmp.delete() }
                runCatching { certTmp.delete() }
                if (keyMoved) runCatching { keyFile.delete() }
                throw err
            }
            onIdentityRegenerated()
            val cf = CertificateFactory.getInstance("X.509")
            val cert = cf.generateCertificate(ByteArrayInputStream(certDer)) as X509Certificate
            keyPair.private to cert
        }.getOrNull()
    }

    internal fun isMatchingRsaIdentity(privateKey: PrivateKey, certificate: X509Certificate): Boolean {
        val rsaPriv = privateKey as? RSAPrivateKey ?: return false
        val rsaPub = certificate.publicKey as? RSAPublicKey ?: return false
        return rsaPriv.modulus == rsaPub.modulus
    }

    private fun writeTempFile(dir: File, prefix: String, data: ByteArray): File {
        val tmp = File.createTempFile("$prefix.", ".tmp", dir)
        try {
            FileOutputStream(tmp).use { out ->
                out.write(data)
                out.flush()
                runCatching { out.fd.sync() }
            }
            return tmp
        } catch (err: Throwable) {
            runCatching { tmp.delete() }
            throw err
        }
    }

    @RequiresApi(Build.VERSION_CODES.O)
    private fun moveAtomicallyApi26(tmp: File, target: File) {
        try {
            Files.move(
                tmp.toPath(),
                target.toPath(),
                StandardCopyOption.REPLACE_EXISTING,
                StandardCopyOption.ATOMIC_MOVE,
            )
        } catch (_: AtomicMoveNotSupportedException) {
            Files.move(tmp.toPath(), target.toPath(), StandardCopyOption.REPLACE_EXISTING)
        }
    }

    private fun replaceAtomically(tmp: File, target: File) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            moveAtomicallyApi26(tmp, target)
            return
        }
        if (tmp.renameTo(target)) return
        if (target.exists() && !target.delete()) {
            throw IOException("Failed to remove old identity file ${target.name}")
        }
        if (!tmp.renameTo(target)) {
            throw IOException("Failed to rename ${tmp.name} to ${target.name}")
        }
    }

    internal fun buildSelfSignedX509Der(keyPair: KeyPair): ByteArray {
        val sha256WithRsaOid = derOid(
            byteArrayOf(0x2A, 0x86.toByte(), 0x48, 0x86.toByte(), 0xF7.toByte(), 0x0D, 0x01, 0x01, 0x0B),
        )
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
