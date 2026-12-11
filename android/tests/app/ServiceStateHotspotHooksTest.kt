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

        private val system = object : ServiceSystem {
            override suspend fun bind(mode: ServiceMode, onLost: (String) -> Unit): ServiceBinding =
                object : ServiceBinding {
                    override suspend fun service(): ManagedService = service
                    override fun connectedService(): ManagedService = service
                    override fun unbind() = Unit
                }

            override fun stopServices() {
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
        override fun notifyVpnRestarting() {
            events += "hook.notifyVpnRestarting"
        }

        override suspend fun quickSetup(initParams: String, setupParams: String): Result<String> =
            Result.success("")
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
