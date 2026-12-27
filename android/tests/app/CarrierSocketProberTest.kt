package com.follow.clash.carrier

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.BufferedReader
import java.io.StringReader

class CarrierSocketProberTest {

    @Test
    fun readResponseHeadersPreservesLocationAndDateBeyondHeader16() {
        val rawHeaders = buildString {
            for (i in 1..22) {
                append("X-Cdn-Header-$i: val-$i\r\n")
            }
            append("Location: https://naptien.viettel.vn/captive\r\n")
            append("Date: Mon, 30 Nov 2026 08:00:00 GMT\r\n")
            append("\r\n")
            append("BODY-SHOULD-NOT-BE-READ")
        }
        val reader = BufferedReader(StringReader(rawHeaders))
        val headers = CarrierSocketProber.readResponseHeaders(reader)
        assertEquals(24, headers.size)
        assertTrue(headers.any { it == "Location: https://naptien.viettel.vn/captive" })
        assertTrue(headers.any { it == "Date: Mon, 30 Nov 2026 08:00:00 GMT" })
        assertEquals("BODY-SHOULD-NOT-BE-READ", reader.readLine())
    }

    @Test
    fun readResponseHeadersCapsAt64Lines() {
        val rawHeaders = buildString {
            for (i in 1..80) {
                append("X-Header-$i: value-$i\r\n")
            }
            append("\r\n")
        }
        val reader = BufferedReader(StringReader(rawHeaders))
        val headers = CarrierSocketProber.readResponseHeaders(reader)
        assertEquals(CarrierSocketProber.MAX_RESPONSE_HEADERS, headers.size)
        assertEquals(64, headers.size)
        assertEquals("X-Header-1: value-1", headers.first())
        assertEquals("X-Header-64: value-64", headers.last())
    }

    @Test
    fun shouldReadHttpBodySkipsNoContentNotModified1xxAndZeroLength() {
        assertFalse(CarrierSocketProber.shouldReadHttpBody("HTTP/1.1 204 No Content", emptyList()))
        assertFalse(CarrierSocketProber.shouldReadHttpBody("HTTP/1.1 304 Not Modified", emptyList()))
        assertFalse(CarrierSocketProber.shouldReadHttpBody("HTTP/1.1 100 Continue", emptyList()))
        assertFalse(CarrierSocketProber.shouldReadHttpBody("HTTP/1.1 101 Switching Protocols", emptyList()))
        assertFalse(
            CarrierSocketProber.shouldReadHttpBody(
                "HTTP/1.1 200 OK",
                listOf("Server: nginx", "Content-Length: 0"),
            ),
        )
        assertTrue(
            CarrierSocketProber.shouldReadHttpBody(
                "HTTP/1.1 200 OK",
                listOf("Server: nginx", "Content-Length: 128"),
            ),
        )
        assertTrue(
            CarrierSocketProber.shouldReadHttpBody(
                "HTTP/1.1 200 OK",
                listOf("Server: nginx"),
            ),
        )
    }
}
