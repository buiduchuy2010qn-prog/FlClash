package com.follow.clash

import com.follow.clash.common.AccessControlMode
import com.follow.clash.common.RunId
import com.follow.clash.models.SharedState
import com.follow.clash.service.ManagedRuns
import com.follow.clash.service.ManagedService
import com.follow.clash.service.RunResources
import com.follow.clash.service.Tunnel
import com.follow.clash.service.models.AccessControlProps
import com.follow.clash.service.models.NotificationParams
import com.follow.clash.service.models.VpnOptions
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ServiceStateHotspotHooksTest {
    private fun options(enableVpn: Boolean) = VpnOptions(
        enable = enableVpn,
        port = 7890,
        ipv6 = false,
        dnsHijacking = false,
        accessControlProps = AccessControlProps(
            enable = false,
            mode = AccessControlMode.ACCEPT_SELECTED,
            acceptList = emptyList(),
            rejectList = emptyList(),
        ),
        allowBypass = false,
        systemProxy = true,
        bypassDomain = emptyList(),
        routeAddress = emptyList(),
    )

    private class RecordingService : ManagedService, RunResources {
        private val runs = ManagedRuns(this)
        val events = mutableListOf<String>()

        override fun start(run: RunId, options: VpnOptions, admitted: () -> Boolean) {
            events += "service.start"
            runs.start(run, options, admitted)
        }

        override fun holds(run: RunId): Boolean = runs.holds(run)

        override fun stop() {
            events += "service.stop"
            runs.end()
        }

        override fun startModules() = Unit
        override fun stopModules() = Unit

        override fun openTunnel(options: VpnOptions): Tunnel? {
            if (!options.enable) return null
            return object : Tunnel {
                override fun attach() = Unit
                override fun discard() = Unit
                override fun detach() = Unit
            }
        }
    }

    private class RecordingHost(
        override val scope: CoroutineScope,
    ) : ServiceStateHost {
        val service = RecordingService()
        val events = service.events
        var vpnInStandby = false
        var exitStandbyInPlaceResult = false
        var exitStandbyInPlaceCalls = 0

        private val system = object : ServiceSystem {
            override suspend fun bind(mode: ServiceMode, onLost: (String) -> Unit): ServiceBinding =
                object : ServiceBinding {
                    override suspend fun service(): ManagedService = service
                    override fun connectedService(): ManagedService = service
                    override fun unbind() = Unit
                }

            override fun stopServices() {
                vpnInStandby = false
                events += "system.stopServices"
            }

            override fun startListener(): Result<Unit> = Result.success(Unit)
            override fun stopListener() = Unit
        }

        override val runner: ServiceRunner = ServiceRunner(
            system = system,
            log = {},
            onLost = { _, _ -> },
        )
        override val homeDirPath: String = "/tmp"
        override val sdkInt: Int = 34
        override fun log(message: String) = Unit
        override fun showToast(message: String) = Unit
        override fun updateNotificationParams(params: NotificationParams) = Unit
        override fun updateMitm(enabled: Boolean) = Unit
        override fun loadSharedState(): SharedState = SharedState()
        override fun isVpnPermissionGranted(): Boolean = true
        override fun tile(): TileGateway? = null
        override fun app(): AppGateway? = null
        override fun notifyStopped(failure: StartFailure?, stillCurrent: () -> Boolean) = Unit
        override fun notifyVpnStarted() {
            events += "hook.notifyVpnStarted"
        }

        override fun notifyVpnRestarting() {
            events += "hook.notifyVpnRestarting"
        }

        override fun isVpnInStandby(): Boolean = vpnInStandby

        override fun tryExitVpnStandbyInPlace(): Boolean {
            exitStandbyInPlaceCalls++
            if (exitStandbyInPlaceResult) {
                vpnInStandby = false
                events += "standby.exitInPlace"
                return true
            }
            return false
        }

        override suspend fun quickSetup(initParams: String, setupParams: String): Result<String> =
            Result.success("")
    }

    @Test
    fun resumeFromStandbyAndStartHandleBothLockdownDirectInPlaceAndZeroRouteRestart() = runTest {
        val host = RecordingHost(backgroundScope)
        val machine = ServiceStateMachine(host)

        assertNotNull(machine.requestStart(options(enableVpn = true)).await())
        assertTrue(machine.isVpnRunning)

        // Lockdown-Direct standby resumes in-place without tearing down TUN, and still notifies
        // tether listeners so armed hotspot restart-restore hooks run after leaving standby.
        host.events.clear()
        host.vpnInStandby = true
        host.exitStandbyInPlaceResult = true
        assertTrue(machine.resumeFromStandby())
        assertFalse(host.vpnInStandby)
        assertEquals(1, host.exitStandbyInPlaceCalls)
        assertEquals(listOf("standby.exitInPlace", "hook.notifyVpnStarted"), host.events)

        // requestStart while in Lockdown-Direct standby also exits in-place and notifies started.
        host.events.clear()
        host.vpnInStandby = true
        host.exitStandbyInPlaceResult = true
        assertNotNull(machine.requestStart(options(enableVpn = true)).await())
        assertFalse(host.vpnInStandby)
        assertEquals(listOf("standby.exitInPlace", "hook.notifyVpnStarted"), host.events)

        // handleStartActionWithResult while in Zero-Route standby falls back to a clean TUN restart.
        host.events.clear()
        host.vpnInStandby = true
        host.exitStandbyInPlaceResult = false
        assertTrue(machine.handleStartActionWithResult())
        assertFalse(host.vpnInStandby)
        assertTrue(host.events.contains("hook.notifyVpnRestarting"))
        assertTrue(host.events.contains("service.stop"))
        assertTrue(host.events.contains("service.start"))
        assertTrue(host.events.contains("hook.notifyVpnStarted"))
        assertTrue(machine.isVpnRunning)

        // requestStart while in Zero-Route standby also rebuilds TUN instead of silently adopting standby.
        host.events.clear()
        host.vpnInStandby = true
        host.exitStandbyInPlaceResult = false
        assertNotNull(machine.requestStart(options(enableVpn = true)).await())
        assertFalse(host.vpnInStandby)
        assertTrue(host.events.contains("hook.notifyVpnRestarting"))
        assertTrue(host.events.contains("service.stop"))
        assertTrue(host.events.contains("service.start"))
        assertTrue(host.events.contains("hook.notifyVpnStarted"))
    }

    @Test
    fun isRunningAndIsVpnRunningTrackVpnVsProxyAndRestartNotifiesBeforeStopping() = runTest {
        val host = RecordingHost(backgroundScope)
        val machine = ServiceStateMachine(host)

        assertFalse(machine.isRunning)
        assertFalse(machine.isVpnRunning)

        assertNotNull(machine.requestStart(options(enableVpn = true)).await())
        assertTrue(machine.isRunning)
        assertTrue(machine.isVpnRunning)

        host.events.clear()
        assertNotNull(machine.requestRestart(options(enableVpn = true)).await())
        assertTrue(machine.isRunning)
        assertTrue(machine.isVpnRunning)

        val notifyIdx = host.events.indexOf("hook.notifyVpnRestarting")
        val stopIdx = host.events.indexOf("service.stop")
        assertTrue("Expected notifyVpnRestarting before service.stop in ${host.events}", notifyIdx in 0 until stopIdx)

        assertNotNull(machine.requestRestart(options(enableVpn = false)).await())
        assertTrue(machine.isRunning)
        assertFalse(machine.isVpnRunning)

        assertTrue(machine.requestStop().await())
        assertFalse(machine.isRunning)
        assertFalse(machine.isVpnRunning)
        assertEquals(RunState.STOPPED, machine.runState.value)
    }
}
