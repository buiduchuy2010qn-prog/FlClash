package com.follow.clash

import com.follow.clash.common.BroadcastAction
import com.follow.clash.common.RunId
import com.follow.clash.common.RunIntentArbiter
import com.follow.clash.common.runIdOf
import com.follow.clash.models.RunObservation
import com.follow.clash.models.SharedState
import com.follow.clash.service.models.NotificationParams
import com.follow.clash.service.models.VpnOptions
import com.google.gson.Gson
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.async
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlin.coroutines.resume

enum class RunState {
    STARTED,
    STARTING,
    STOPPING,
    STOPPED,
}

internal typealias RunRequest = RunIntentArbiter.Token

internal data class ServiceRuntime(
    val run: RunId,
    val options: VpnOptions,
    val startedAtMillis: Long,
    val satisfiedBy: RunRequest,
) {
    val observation: RunObservation
        get() = RunObservation(options, startedAtMillis)
}

internal const val MISSING_CONFIG_MESSAGE = "No configuration found."
internal const val INVALID_CONFIG_MESSAGE = "Invalid configuration."
internal const val VPN_PERMISSION_MESSAGE = "VPN permission required."
internal const val START_FAILED_MESSAGE = "Failed to start service."

private enum class StartOutcome {
    STARTED,
    FAILED,
    SUPERSEDED,
}

internal enum class StartKind {
    START,

    RESTART,
}

internal sealed class StartFailure(val code: String) {
    data object VPN_PERMISSION : StartFailure("vpn_permission")
    data object SERVICE : StartFailure("service")
    data class TUN(val message: String) : StartFailure("tun")
}

/**
 * Callers request a transition; the newest request always wins. No step assigns [runState]:
 * [publish] derives it from the latest intent, the transition in flight and what the host really
 * runs, so no path can leave it claiming a service that is not there.
 */
internal class ServiceStateMachine(private val host: ServiceStateHost) {
    private val arbiter = RunIntentArbiter()
    private val mutableRunState = MutableStateFlow(RunState.STOPPED)
    private val mutableTileState = MutableStateFlow(RunState.STOPPED)
    private val mutableActiveVpnRun = MutableStateFlow<RunId?>(null)
    private val transitionLock = Mutex()
    private val startPreparationLock = Mutex()
    private val sharedStateLock = Any()

    /** Guards taking a new intent against everything that decides which run answers it. */
    private val runLock = Any()
    private val runner get() = host.runner

    @Volatile
    var runtime: ServiceRuntime? = null
        private set

    private var synced: SharedState? = null

    @Volatile
    private var sharedState = SharedState()

    private var pendingConsent: VpnConsentRequest? = null

    @Volatile
    private var transition: RunState? = null

    val runState = mutableRunState.asStateFlow()

    /** An unavailable tile takes no taps, so a start stays tappable while it waits on a permission dialog. */
    val tileState = mutableTileState.asStateFlow()

    /** The committed VPN run whose TUN stack should be observed for fatal faults. */
    val activeVpnRun = mutableActiveVpnRun.asStateFlow()

    val isRunRequested: Boolean
        get() = arbiter.isRunningRequested

    val isRunning: Boolean
        get() = liveRuntime() != null

    val isVpnRunning: Boolean
        get() = liveRuntime()?.let { ServiceMode.of(it.options) == ServiceMode.VPN } == true

    val isVpnInStandby: Boolean
        get() = host.isVpnInStandby()

    suspend fun handleToggleAction() {
        if (isRunRequested) {
            handleStopAction()
        } else {
            handleStartAction()
        }
    }

    suspend fun awaitRunTime(): Long = transitionLock.withLock {
        liveRuntime()?.startedAtMillis?.takeIf { isRunRequested } ?: 0L
    }

    /**
     * A bound service was lost, on any thread. Its run is stopped before this returns, so whatever
     * arrives next finds it so; only [release] waits for the transition in flight.
     */
    fun handleBindingLost(stillBound: () -> Boolean, release: () -> Unit) {
        val stopped = synchronized(runLock) {
            if (!stillBound()) return
            val lost = runtime
            runtime = null
            lost?.let { settleStopped(it.satisfiedBy) }
        }
        host.scope.launch {
            transitionLock.withLock { release() }
            stopped?.let { notifyStopped(it) }
        }
    }

    suspend fun handleStartAction() {
        handleStartActionWithResult()
    }

    suspend fun handleStartActionWithResult(): Boolean {
        if (isRunRequested) {
            if (host.isVpnInStandby()) {
                return resumeFromStandby()
            }
            return true
        }
        val tile = host.tile()
        if (tile != null) {
            tile.handleStart()
            return true
        }
        return startFromPreferences()
    }

    suspend fun resumeFromStandby(): Boolean {
        val currentRuntime = synchronized(runLock) { liveRuntime() }
        if (currentRuntime != null && host.isVpnInStandby()) {
            val resumedVpn = transitionLock.withLock {
                val live = liveRuntime()
                if (live != null && host.tryExitVpnStandbyInPlace()) {
                    publish()
                    ServiceMode.of(live.options) == ServiceMode.VPN
                } else {
                    null
                }
            }
            if (resumedVpn != null) {
                if (resumedVpn) {
                    host.notifyVpnStarted()
                }
                return true
            }
        }
        val options = synchronized(runLock) { runtime?.options }
            ?: return handleStartActionWithResult()
        return requestRestart(options).await() != null
    }

    suspend fun handleStopAction() {
        if (!isRunRequested) {
            return
        }
        host.showToast(sharedState.stopTip)
        val request = createRequest(running = false)
        if (launchStop(request).await()) notifyStopped(request)
    }

    suspend fun handleBroadcast(action: BroadcastAction, extra: (String) -> Long?) = when (action) {
        BroadcastAction.VPN_START_REQUESTED -> handleStartAction()
        BroadcastAction.VPN_REVOKED -> runIdOf(extra)?.let { handleRevoke(it) }
    }

    fun handleTunFault(run: RunId, reason: String): Deferred<Unit> =
        host.scope.async { handleRevoke(run, StartFailure.TUN(reason)) }

    /** Takes back only the run it names; a newer request keeps its intent and its consent wait. */
    private suspend fun handleRevoke(run: RunId, fault: StartFailure.TUN? = null) {
        val stopped = synchronized(runLock) {
            // The system revokes and detaches the tunnel before broadcasting. A Core fault still has its run.
            val candidate = if (fault == null) runtime else liveRuntime()
            val revoked = candidate?.takeIf { it.run == run } ?: return
            runtime = null
            settleStopped(revoked.satisfiedBy)
        }
        transitionLock.withLock {
            if (runtime == null) stopService()
            publish()
        }
        if (stopped != null && isCurrent(stopped)) {
            if (fault == null) {
                host.showToast(sharedState.stopTip)
            } else if (!host.hasUiAttached()) {
                host.showToast(fault.message)
            }
            notifyStopped(stopped, fault)
        }
    }

    /** Settles to the run adopted for this command, or null. */
    fun requestStart(options: VpnOptions, onClaim: () -> Unit = {}): Deferred<RunObservation?> {
        startedAs(options, onClaim)?.let { return CompletableDeferred(it) }
        return launchStarted(createRequest(running = true, onClaim = onClaim), options, StartKind.START)
    }

    fun requestRestart(options: VpnOptions, onClaim: () -> Unit = {}): Deferred<RunObservation?> =
        launchStarted(createRequest(running = true, onClaim = onClaim), options, StartKind.RESTART)

    private fun launchStarted(
        request: RunRequest,
        options: VpnOptions,
        kind: StartKind,
    ): Deferred<RunObservation?> {
        val outcome = launchStart(request, options, kind)
        return host.scope.async {
            if (outcome.await() == StartOutcome.STARTED) adoptedBy(request) else null
        }
    }

    private fun liveRuntime(): ServiceRuntime? = runtime?.takeIf { runner.holds(it.run) }

    private fun adoptedBy(request: RunRequest): RunObservation? = synchronized(runLock) {
        liveRuntime()?.takeIf { it.satisfiedBy === request }?.observation
    }

    fun requestStop(onClaim: () -> Unit = {}): Deferred<Boolean> =
        launchStop(createRequest(running = false, onClaim = onClaim))

    private fun launchStop(request: RunRequest): Deferred<Boolean> =
        host.scope.async { stop(request) }

    fun applySharedState(state: SharedState) = synchronized(sharedStateLock) {
        val next = state.copy(setupParams = state.setupParams ?: synced?.setupParams)
        synced = next
        sharedState = next
        publishSharedState()
    }

    // The preferences are saved a second after a sync, so a sync wins every field it carried; the
    // stored setup params count only when no full state was synced.
    private fun restoreSharedState(stored: SharedState): SharedState =
        synchronized(sharedStateLock) {
            val base = synced ?: stored
            sharedState = base.copy(setupParams = base.setupParams ?: stored.setupParams)
            publishSharedState()
            sharedState
        }

    // No new request for a settled run: one refused at a prompt would take the service down.
    private fun startedAs(options: VpnOptions, onClaim: () -> Unit): RunObservation? =
        synchronized(runLock) {
            if (host.isVpnInStandby()) return null
            val current = arbiter.current()
            val settled = current.running && runtime?.satisfiedBy === current
            if (settled) adopt(current, options)?.also { onClaim() } else null
        }

    private fun adopt(request: RunRequest, options: VpnOptions): RunObservation? =
        synchronized(runLock) {
            liveRuntime()
                ?.takeIf { isCurrent(request) && ServiceMode.of(it.options) == ServiceMode.of(options) }
                ?.also { runtime = it.copy(satisfiedBy = request) }
                ?.observation
        }

    private fun commit(candidate: ServiceRuntime): Boolean = synchronized(runLock) {
        (isCurrent(candidate.satisfiedBy) && runner.holds(candidate.run)).also { accepted ->
            if (accepted) runtime = candidate
        }
    }

    // The intent is claimed before the Core is set up, so a second action that lands meanwhile
    // toggles this start off instead of racing a second setup against it.
    private suspend fun startFromPreferences(): Boolean {
        val request = createRequest(running = true)
        val state = restoreSharedState(host.loadSharedState())
        val options = state.vpnOptions
        if (state.setupParams == null || options == null) {
            host.showToast(MISSING_CONFIG_MESSAGE)
            abandon(request)
            return false
        }
        if (!setupCore(state)) {
            abandon(request)
            return false
        }
        val outcome = launchStart(request, options, StartKind.START).await()
        if (outcome == StartOutcome.FAILED) {
            host.showToast(START_FAILED_MESSAGE)
            return false
        }
        return true
    }

    private fun launchStart(
        request: RunRequest,
        options: VpnOptions,
        kind: StartKind,
    ): Deferred<StartOutcome> {
        val result = CompletableDeferred<StartOutcome>()
        val launch: (Boolean) -> Unit = { permitted ->
            host.scope.launch {
                result.complete(
                    if (permitted) start(request, options, kind) else abandon(request),
                )
            }
        }
        val app = host.app()
        if (app != null) {
            app.requestNotificationPermission { permitted ->
                if (permitted) {
                    app.requestLocalNetworkPermission { launch(true) }
                } else {
                    launch(false)
                }
            }
        } else {
            launch(true)
        }
        return result
    }

    private fun publishSharedState() {
        host.updateNotificationParams(notificationParams(sharedState))
        host.updateMitm(sharedState.mitm)
    }

    private suspend fun setupCore(state: SharedState): Boolean {
        host.showToast(state.startTip)
        return host.quickSetup(
            initParams(host.homeDirPath, host.sdkInt),
            Gson().toJson(state.setupParams),
        ).fold(
            onSuccess = { message ->
                if (message.isEmpty()) {
                    true
                } else {
                    host.log("Unable to set up core: $message")
                    showConfigError(message)
                    false
                }
            },
            onFailure = { error ->
                host.log("Unable to set up core: $error")
                showConfigError(error.message)
                false
            },
        )
    }

    private fun showConfigError(message: String?) {
        host.showToast(message?.takeIf { it.isNotBlank() } ?: INVALID_CONFIG_MESSAGE)
    }

    private suspend fun start(request: RunRequest, options: VpnOptions, kind: StartKind): StartOutcome {
        val failure = try {
            startPreparationLock.withLock { runStart(request, options, kind) }
        } catch (error: CancellationException) {
            throw error
        } catch (error: Exception) {
            host.log("Unable to process service start request: $error")
            StartFailure.SERVICE
        }
        return if (failure == null) StartOutcome.STARTED else abandon(request, failure)
    }

    private suspend fun abandon(request: RunRequest, failure: StartFailure? = null): StartOutcome {
        val stopped = settleStopped(request)
        reconcileStopped()
        if (stopped == null) return StartOutcome.SUPERSEDED
        notifyStopped(stopped, failure)
        return StartOutcome.FAILED
    }

    /** Null once the service runs as asked; a request no longer current is never reported. */
    private suspend fun runStart(
        request: RunRequest,
        options: VpnOptions,
        kind: StartKind,
    ): StartFailure? {
        if (!isCurrent(request)) {
            return StartFailure.SERVICE
        }
        if (!prepareVpn(request, ServiceMode.of(options))) {
            if (host.app() == null && isCurrent(request)) {
                host.showToast(VPN_PERMISSION_MESSAGE)
            }
            return StartFailure.VPN_PERMISSION
        }
        return transitionLock.withLock {
            when {
                !isCurrent(request) -> StartFailure.SERVICE
                kind == StartKind.START && host.isVpnInStandby() -> {
                    if (host.tryExitVpnStandbyInPlace() && adopt(request, options) != null) {
                        publish()
                        if (ServiceMode.of(options) == ServiceMode.VPN) {
                            host.notifyVpnStarted()
                        }
                        null
                    } else {
                        transitioning(RunState.STARTING) {
                            if (runtime != null) {
                                host.notifyVpnRestarting()
                                stopService()
                            }
                            StartFailure.SERVICE.takeUnless {
                                startRun(request, options) && isCurrent(request)
                            }
                        }
                    }
                }
                kind == StartKind.START && adopt(request, options) != null -> null.also { publish() }

                else -> transitioning(RunState.STARTING) {
                    if (kind == StartKind.RESTART && runtime != null) {
                        host.notifyVpnRestarting()
                        stopService()
                    }
                    StartFailure.SERVICE.takeUnless {
                        startRun(request, options) && isCurrent(request)
                    }
                }
            }
        }
    }

    private suspend fun startRun(request: RunRequest, options: VpnOptions): Boolean {
        if (!isCurrent(request)) return false
        val startedAt = runtime?.startedAtMillis ?: System.currentTimeMillis()
        val started = runner.start(options, admitted = { isCurrent(request) }) { run ->
            commit(ServiceRuntime(run, options, startedAt, request))
        }
        if (!started) {
            dropRuntime()
        } else if (ServiceMode.of(options) == ServiceMode.VPN) {
            host.notifyVpnStarted()
        }
        return started
    }

    private fun dropRuntime() = synchronized(runLock) { runtime = null }

    // The native quickSetup opens the Core's listeners before any service exists to answer for
    // them, and no Flutter engine may be there to hear of a failed start.
    private suspend fun reconcileStopped() = transitionLock.withLock {
        when {
            isRunRequested -> publish()
            runtime != null -> stopLocked()
            else -> {
                stopService()
                publish()
            }
        }
    }

    private suspend fun stop(request: RunRequest): Boolean = transitionLock.withLock {
        if (!isCurrent(request)) {
            return@withLock false
        }
        if (runtime != null) {
            stopLocked()
        }
        isCurrent(request)
    }

    private suspend fun stopLocked() = transitioning(RunState.STOPPING) { stopService() }

    private suspend fun stopService() {
        try {
            runner.stop()
        } catch (error: CancellationException) {
            throw error
        } catch (error: Exception) {
            host.log("Unable to stop service: $error")
        }
        dropRuntime()
    }

    private inline fun <T> transitioning(state: RunState, block: () -> T): T {
        transition = state
        publish()
        try {
            return block()
        } finally {
            transition = null
            publish()
        }
    }

    // A run request reads STARTING until settled, so no stopped toggle shows while it is on the way.
    private fun publish() = synchronized(runLock) {
        val current = arbiter.current()
        val live = liveRuntime()
        mutableRunState.value = transition ?: when {
            live?.satisfiedBy === current -> RunState.STARTED
            current.running -> RunState.STARTING
            runtime == null -> RunState.STOPPED
            else -> RunState.STOPPING
        }
        mutableTileState.value = transition ?: when {
            runtime == null -> RunState.STOPPED
            current.running -> RunState.STARTED
            else -> RunState.STOPPING
        }
        mutableActiveVpnRun.value = live
            ?.takeIf { ServiceMode.of(it.options) == ServiceMode.VPN }
            ?.run
    }

    private suspend fun prepareVpn(request: RunRequest, mode: ServiceMode): Boolean {
        if (mode == ServiceMode.PROXY) {
            return true
        }
        val app = host.app() ?: return host.isVpnPermissionGranted()
        return suspendCancellableCoroutine { continuation ->
            val consent = VpnConsentRequest { granted ->
                if (continuation.isActive) continuation.resume(granted)
            }
            val registered = synchronized(runLock) {
                isCurrent(request).also { current ->
                    if (current) pendingConsent = consent
                }
            }
            if (!registered) {
                consent.settle(false)
                return@suspendCancellableCoroutine
            }
            continuation.invokeOnCancellation { consent.settle(false) }
            app.prepareVpn(consent)
        }
    }

    private fun createRequest(running: Boolean, onClaim: () -> Unit = {}): RunRequest {
        val (request, withdrawn) = synchronized(runLock) {
            onClaim()
            val withdrawn = pendingConsent?.takeIf { it.withdraw() }
            pendingConsent = null
            arbiter.request(running).also { publish() } to withdrawn
        }
        withdrawn?.refuse()
        return request
    }

    private fun settleStopped(request: RunRequest): RunRequest? = synchronized(runLock) {
        val stopped = if (arbiter.resetToStopped(request)) arbiter.current() else null
        publish()
        stopped
    }

    private fun notifyStopped(stopped: RunRequest, failure: StartFailure? = null) {
        host.notifyStopped(failure) { isCurrent(stopped) }
    }

    private fun isCurrent(request: RunRequest): Boolean = arbiter.isCurrent(request)

    internal companion object {
        /** The `core.init` params of the Core protocol; the key spelling is its contract. */
        fun initParams(homeDirPath: String, sdkInt: Int): String = Gson().toJson(
            mapOf(
                "home" to homeDirPath,
                "sdkInt" to sdkInt,
            ),
        )

        fun notificationParams(state: SharedState): NotificationParams = NotificationParams(
            title = state.currentProfileName,
            stopText = state.stopText,
            onlyStatisticsProxy = state.onlyStatisticsProxy,
            showStopAction = state.showStopAction,
        )
    }
}
