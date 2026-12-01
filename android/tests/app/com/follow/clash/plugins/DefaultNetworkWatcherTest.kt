package com.follow.clash.plugins

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class DefaultNetworkWatcherTest {

    @Test
    fun emitsInitialAndSuppressesDuplicateCellularVpnCapabilities() {
        val deduplicator = DefaultNetworkDeduplicator()
        val vpnNet = "net-125"

        assertTrue(deduplicator.shouldEmit(NetworkReportKey(vpnNet, wifi = false, vpn = true)))
        assertFalse(deduplicator.shouldEmit(NetworkReportKey(vpnNet, wifi = false, vpn = true)))
        assertFalse(deduplicator.shouldEmit(NetworkReportKey(vpnNet, wifi = false, vpn = true)))
    }

    @Test
    fun emitsWhenWifiOrVpnOrNetworkIdentityChanges() {
        val deduplicator = DefaultNetworkDeduplicator()
        val vpnNet = "net-125"
        val cellNet1 = "net-122"
        val cellNet2 = "net-126"

        assertTrue(deduplicator.shouldEmit(NetworkReportKey(vpnNet, wifi = false, vpn = true)))
        assertTrue(deduplicator.shouldEmit(NetworkReportKey(vpnNet, wifi = true, vpn = true)))
        assertFalse(deduplicator.shouldEmit(NetworkReportKey(vpnNet, wifi = true, vpn = true)))

        assertTrue(deduplicator.shouldEmit(NetworkReportKey(cellNet1, wifi = false, vpn = false)))
        assertTrue(deduplicator.shouldEmit(NetworkReportKey(cellNet2, wifi = false, vpn = false)))
    }

    @Test
    fun handlesNullNetworkLossAndResetCleanly() {
        val deduplicator = DefaultNetworkDeduplicator()
        val net = "net-125"

        assertTrue(deduplicator.shouldEmit(NetworkReportKey(net, wifi = false, vpn = true)))
        assertTrue(deduplicator.shouldEmit(NetworkReportKey(null, wifi = false, vpn = false)))
        assertFalse(deduplicator.shouldEmit(NetworkReportKey(null, wifi = false, vpn = false)))

        deduplicator.reset()
        assertTrue(deduplicator.shouldEmit(NetworkReportKey(null, wifi = false, vpn = false)))
    }
}
