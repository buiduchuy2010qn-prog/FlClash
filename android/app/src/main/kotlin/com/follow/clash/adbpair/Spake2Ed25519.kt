package com.follow.clash.adbpair

import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.OutputStream
import java.math.BigInteger
import java.nio.charset.StandardCharsets
import java.security.MessageDigest
import java.security.SecureRandom
import java.security.interfaces.RSAPublicKey
import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec

class Spake2Ed25519(
    private val myName: ByteArray,
    private val theirName: ByteArray,
    private val role: Role = Role.CLIENT,
    private val random: SecureRandom = SecureRandom(),
) {
    enum class Role {
        CLIENT,
        SERVER,
    }

    private var secretScalar: BigInteger? = null
    private var pwScalar: BigInteger? = null
    private var pwHash: ByteArray? = null
    private var myMsg: ByteArray? = null

    fun generateMsg(password: ByteArray): ByteArray {
        check(myMsg == null) { "SPAKE2 message already generated" }
        val randBytes = ByteArray(64)
        random.nextBytes(randBytes)
        val x = fromLittleEndian(randBytes).mod(L).shiftLeft(3)

        val hash = MessageDigest.getInstance("SHA-512").digest(password)
        val w = adjustPasswordScalar(fromLittleEndian(hash).mod(L))

        val basePoint = decompress(BASE_COMPRESSED)
        val xB = scalarMul(x, basePoint)
        val wMask = scalarMul(w, myMaskPoint())
        val encoded = compress(pointAdd(xB, wMask))

        secretScalar = x
        pwScalar = w
        pwHash = hash
        myMsg = encoded
        return encoded
    }

    fun processMsg(theirMsg: ByteArray): ByteArray {
        val x = checkNotNull(secretScalar) { "generateMsg must be called first" }
        val w = checkNotNull(pwScalar) { "generateMsg must be called first" }
        val hash = checkNotNull(pwHash) { "generateMsg must be called first" }
        val sentMsg = checkNotNull(myMsg) { "generateMsg must be called first" }
        require(theirMsg.size == 32) { "Bad SPAKE2 message length: ${theirMsg.size}" }

        val peerAffine = decompress(theirMsg)
        val peerExt = toExtended(peerAffine)
        val wMask = scalarMul(w, theirMaskPoint())
        val negMask = arrayOf(
            wMask[0].negate().mod(P),
            wMask[1],
            wMask[2],
            wMask[3].negate().mod(P),
        )
        val unmasked = pointAdd(peerExt, negMask)
        val sharedPoint = compress(scalarMul(x, unmasked))

        val digest = MessageDigest.getInstance("SHA-512")
        if (role == Role.CLIENT) {
            updateLengthPrefixed(digest, myName)
            updateLengthPrefixed(digest, theirName)
            updateLengthPrefixed(digest, sentMsg)
            updateLengthPrefixed(digest, theirMsg)
        } else {
            updateLengthPrefixed(digest, theirName)
            updateLengthPrefixed(digest, myName)
            updateLengthPrefixed(digest, theirMsg)
            updateLengthPrefixed(digest, sentMsg)
        }
        updateLengthPrefixed(digest, sharedPoint)
        updateLengthPrefixed(digest, hash)
        return digest.digest().copyOf(64)
    }

    private fun myMaskPoint(): Array<BigInteger> =
        if (role == Role.CLIENT) arrayOf(M_X, M_Y) else arrayOf(N_X, N_Y)

    private fun theirMaskPoint(): Array<BigInteger> =
        if (role == Role.CLIENT) arrayOf(N_X, N_Y) else arrayOf(M_X, M_Y)

    companion object {
        const val FRAME_VERSION: Byte = 1
        const val FRAME_TYPE_SPAKE2_MSG: Byte = 0
        const val FRAME_TYPE_PEER_INFO: Byte = 1
        private const val MAX_FRAME_BYTES = 16384

        private val P: BigInteger = BigInteger.ONE.shiftLeft(255).subtract(BigInteger.valueOf(19))
        private val D: BigInteger = BigInteger.valueOf(-121665)
            .multiply(BigInteger.valueOf(121666).modInverse(P))
            .mod(P)
        private val TWO_D: BigInteger = D.shiftLeft(1).mod(P)
        private val L: BigInteger = BigInteger.ONE.shiftLeft(252)
            .add(BigInteger("27742317777372353535851937790883648493"))
        private val SQRT_M1: BigInteger = BigInteger.valueOf(2)
            .modPow(P.subtract(BigInteger.ONE).shiftRight(2), P)

        private val M_X: BigInteger =
            fromLittleEndianHex("c8a663c597f1ee40ab6242ee256f326c752ca7d3bd323b1e119cbd04a9786f45")
        private val M_Y: BigInteger =
            fromLittleEndianHex("5ada7e4bf6ddd9adb6626d32131c6b5c51a1e347a3478f53cfcf441b88eed12e")
        private val N_X: BigInteger =
            fromLittleEndianHex("201bc5b343177110441e73b3ae3fbf9ff544c8138fd101c28a1a6dea4d005d6e")
        private val N_Y: BigInteger =
            fromLittleEndianHex("10e3df0ae37d8e7a99b5fe74b44672103dbddcbd06af680d71329a11693bc778")

        private val BASE_COMPRESSED = ByteArray(32).apply {
            this[0] = 0x58
            for (i in 1 until 32) this[i] = 0x66
        }

        fun deriveAes128GcmKey(spake2Key: ByteArray): ByteArray {
            val info = "adb pairing_auth aes-128-gcm key".toByteArray(StandardCharsets.US_ASCII)
            val mac = Mac.getInstance("HmacSHA256")
            mac.init(SecretKeySpec(ByteArray(32), "HmacSHA256"))
            val prk = mac.doFinal(spake2Key)
            mac.init(SecretKeySpec(prk, "HmacSHA256"))
            mac.update(info)
            mac.update(1.toByte())
            return mac.doFinal().copyOf(16)
        }

        fun encodeFrame(type: Byte, payload: ByteArray): ByteArray {
            val len = payload.size
            val out = ByteArray(6 + len)
            out[0] = FRAME_VERSION
            out[1] = type
            out[2] = ((len ushr 24) and 0xFF).toByte()
            out[3] = ((len ushr 16) and 0xFF).toByte()
            out[4] = ((len ushr 8) and 0xFF).toByte()
            out[5] = (len and 0xFF).toByte()
            System.arraycopy(payload, 0, out, 6, len)
            return out
        }

        fun writeFrame(out: OutputStream, type: Byte, payload: ByteArray) {
            out.write(encodeFrame(type, payload))
            out.flush()
        }

        fun readFrame(input: DataInputStream): ByteArray? {
            val header = ByteArray(6)
            var offset = 0
            while (offset < 6) {
                val read = input.read(header, offset, 6 - offset)
                if (read < 0) return null
                offset += read
            }
            if (header[0] != FRAME_VERSION) return null
            val len = ((header[2].toLong() and 0xFF) shl 24) or
                ((header[3].toLong() and 0xFF) shl 16) or
                ((header[4].toLong() and 0xFF) shl 8) or
                (header[5].toLong() and 0xFF)
            if (len <= 0 || len > MAX_FRAME_BYTES) return null

            val total = len.toInt()
            val payload = ByteArray(total)
            var readTotal = 0
            while (readTotal < total) {
                val n = input.read(payload, readTotal, total - readTotal)
                if (n < 0) return null
                readTotal += n
            }
            return payload
        }

        fun buildAdbPublicKeyPayload(
            rsaPublicKey: RSAPublicKey,
            tag: String = "FlClash@android",
        ): ByteArray {
            val modulus = rsaPublicKey.modulus
            val exponent = rsaPublicKey.publicExponent
            val out = ByteArrayOutputStream(524)

            writeUint32Le(out, 64L)
            val two32 = BigInteger.ONE.shiftLeft(32)
            val n0Inv = two32.subtract(modulus.mod(two32).modInverse(two32)).and(BigInteger("ffffffff", 16))
            writeUint32Le(out, n0Inv.toLong())

            writeUint2048Le(out, modulus)
            val rr = BigInteger.ONE.shiftLeft(4096).mod(modulus)
            writeUint2048Le(out, rr)
            writeUint32Le(out, exponent.toLong() and 0xFFFFFFFFL)

            val b64 = encodeBase64(out.toByteArray())
            return "$b64 $tag".toByteArray(StandardCharsets.US_ASCII)
        }

        private fun encodeBase64(bytes: ByteArray): String {
            val table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
            val sb = StringBuilder(((bytes.size + 2) / 3) * 4)
            var i = 0
            while (i < bytes.size) {
                val b0 = bytes[i].toInt() and 0xFF
                val b1 = if (i + 1 < bytes.size) bytes[i + 1].toInt() and 0xFF else 0
                val b2 = if (i + 2 < bytes.size) bytes[i + 2].toInt() and 0xFF else 0
                sb.append(table[b0 ushr 2])
                sb.append(table[((b0 and 0x03) shl 4) or (b1 ushr 4)])
                sb.append(if (i + 1 < bytes.size) table[((b1 and 0x0F) shl 2) or (b2 ushr 6)] else '=')
                sb.append(if (i + 2 < bytes.size) table[b2 and 0x3F] else '=')
                i += 3
            }
            return sb.toString()
        }

        internal fun verifyBasePointDoubling(): Boolean {
            val base = toExtended(decompress(BASE_COMPRESSED))
            val doubled = compress(scalarMul(BigInteger.valueOf(2), base))
            val added = compress(pointAdd(base, base))
            return doubled.contentEquals(added)
        }

        private fun writeUint32Le(out: ByteArrayOutputStream, value: Long) {
            out.write((value and 0xFF).toInt())
            out.write(((value ushr 8) and 0xFF).toInt())
            out.write(((value ushr 16) and 0xFF).toInt())
            out.write(((value ushr 24) and 0xFF).toInt())
        }

        private fun writeUint2048Le(out: ByteArrayOutputStream, value: BigInteger) {
            var bytes = value.toByteArray()
            var lead = 0
            while (lead < bytes.size - 1 && bytes[lead] == 0.toByte()) {
                lead++
            }
            if (lead > 0) {
                bytes = bytes.copyOfRange(lead, bytes.size)
            }
            for (i in 0 until 256) {
                val idx = bytes.size - 1 - i
                out.write(if (idx >= 0) bytes[idx].toInt() and 0xFF else 0)
            }
        }

        private fun adjustPasswordScalar(raw: BigInteger): BigInteger {
            var scalar = raw
            if (scalar.testBit(0)) scalar = scalar.add(L)
            if (scalar.testBit(1)) scalar = scalar.add(L.shiftLeft(1))
            if (scalar.testBit(2)) scalar = scalar.add(L.shiftLeft(2))
            check(scalar.and(BigInteger.valueOf(7)) == BigInteger.ZERO) {
                "Password scalar alignment failed"
            }
            return scalar
        }

        private fun fromLittleEndian(bytes: ByteArray): BigInteger {
            val be = ByteArray(bytes.size)
            for (i in bytes.indices) {
                be[i] = bytes[bytes.size - 1 - i]
            }
            return BigInteger(1, be)
        }

        private fun fromLittleEndianHex(hex: String): BigInteger {
            val bytes = ByteArray(hex.length / 2)
            for (i in bytes.indices) {
                bytes[i] = hex.substring(i * 2, i * 2 + 2).toInt(16).toByte()
            }
            return fromLittleEndian(bytes)
        }

        private fun updateLengthPrefixed(digest: MessageDigest, data: ByteArray) {
            val lenBytes = ByteArray(8)
            var v = data.size.toLong()
            for (i in 0 until 8) {
                lenBytes[i] = (v and 0xFF).toByte()
                v = v ushr 8
            }
            digest.update(lenBytes)
            digest.update(data)
        }

        private fun toExtended(affine: Array<BigInteger>): Array<BigInteger> {
            val x = affine[0].mod(P)
            val y = affine[1].mod(P)
            return arrayOf(x, y, BigInteger.ONE, x.multiply(y).mod(P))
        }

        private fun decompress(encoded: ByteArray): Array<BigInteger> {
            val yMask = BigInteger.ONE.shiftLeft(255).subtract(BigInteger.ONE)
            val y = fromLittleEndian(encoded).and(yMask)
            val y2 = y.multiply(y).mod(P)
            val u = y2.subtract(BigInteger.ONE).mod(P)
            val v = D.multiply(y2).add(BigInteger.ONE).mod(P)
            val cand = u.multiply(v.modInverse(P)).mod(P)
            var x = cand.modPow(P.add(BigInteger.valueOf(3)).shiftRight(3), P)
            if (x.multiply(x).mod(P).multiply(v).mod(P) != u) {
                x = x.multiply(SQRT_M1).mod(P)
                require(x.multiply(x).mod(P).multiply(v).mod(P) == u) {
                    "Ed25519 point not on curve"
                }
            }
            val signBit = (encoded[31].toInt() and 0x80) != 0
            if (x.testBit(0) != signBit) {
                x = P.subtract(x)
            }
            val lhs = y2.subtract(x.multiply(x).mod(P)).mod(P)
            val rhs = BigInteger.ONE.add(D.multiply(x.multiply(x).mod(P)).multiply(y2)).mod(P)
            require(lhs == rhs) { "Invalid decompressed Ed25519 point" }
            return arrayOf(x, y)
        }

        private fun compress(point: Array<BigInteger>): ByteArray {
            val zInv = point[2].modInverse(P)
            val x = point[0].multiply(zInv).mod(P)
            val y = point[1].multiply(zInv).mod(P)
            val out = ByteArray(32)
            val yBytes = y.toByteArray()
            var i = 0
            while (i < yBytes.size && i < 32) {
                out[i] = yBytes[yBytes.size - 1 - i]
                i++
            }
            if (x.testBit(0)) {
                out[31] = (out[31].toInt() or 0x80).toByte()
            }
            return out
        }

        private fun pointAdd(
            p1: Array<BigInteger>,
            p2: Array<BigInteger>,
        ): Array<BigInteger> {
            val x1 = p1[0]
            val y1 = p1[1]
            val z1 = p1[2]
            val t1 = p1[3]
            val x2 = p2[0]
            val y2 = p2[1]
            val z2 = p2[2]
            val t2 = p2[3]

            val a = y1.subtract(x1).multiply(y2.subtract(x2)).mod(P)
            val b = y1.add(x1).multiply(y2.add(x2)).mod(P)
            val c = t1.multiply(TWO_D).multiply(t2).mod(P)
            val dTerm = z1.shiftLeft(1).multiply(z2).mod(P)
            val e = b.subtract(a).mod(P)
            val f = dTerm.subtract(c).mod(P)
            val g = dTerm.add(c).mod(P)
            val h = b.add(a).mod(P)

            return arrayOf(
                e.multiply(f).mod(P),
                g.multiply(h).mod(P),
                f.multiply(g).mod(P),
                e.multiply(h).mod(P),
            )
        }

        private fun pointDouble(pt: Array<BigInteger>): Array<BigInteger> {
            val x1 = pt[0]
            val y1 = pt[1]
            val z1 = pt[2]
            val a = x1.multiply(x1).mod(P)
            val b = y1.multiply(y1).mod(P)
            val c = z1.multiply(z1).mod(P).shiftLeft(1).mod(P)
            val dNeg = P.subtract(a)
            val e = x1.add(y1).mod(P).pow(2).subtract(a).subtract(b).mod(P)
            val g = dNeg.add(b).mod(P)
            val f = g.subtract(c).mod(P)
            val h = dNeg.subtract(b).mod(P)
            return arrayOf(
                e.multiply(f).mod(P),
                g.multiply(h).mod(P),
                f.multiply(g).mod(P),
                e.multiply(h).mod(P),
            )
        }

        private fun scalarMul(
            scalar: BigInteger,
            point: Array<BigInteger>,
        ): Array<BigInteger> {
            val base = if (point.size == 4) point else toExtended(point)
            var r = arrayOf(BigInteger.ZERO, BigInteger.ONE, BigInteger.ONE, BigInteger.ZERO)
            for (bit in scalar.bitLength() - 1 downTo 0) {
                r = pointDouble(r)
                if (scalar.testBit(bit)) {
                    r = pointAdd(r, base)
                }
            }
            return r
        }
    }
}
