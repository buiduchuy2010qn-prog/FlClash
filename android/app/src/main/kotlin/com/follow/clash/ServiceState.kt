package com.follow.clash

import com.follow.clash.common.BroadcastAction
import com.follow.clash.core.Core
import com.follow.clash.core.SESSION_REOPEN_DELAY_MILLIS
import io.flutter.embedding.engine.FlutterEngine
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

object ServiceState {
    internal val machine = ServiceStateMachine(AndroidServiceStateHost)

    init {
        AndroidServiceStateHost.scope.launch { machine.observeTunFaults(Core::watchTunFault) }
    }

    val runState = machine.runState
    val tileState = machine.tileState

    val isRunRequested: Boolean
        get() = machine.isRunRequested

    val isRunning: Boolean
        get() = machine.isRunning

    val isVpnRunning: Boolean
        get() = machine.isVpnRunning

    fun attachFlutterEngine(engine: FlutterEngine) =
        AndroidServiceStateHost.attachFlutterEngine(engine)

    fun detachFlutterEngine(engine: FlutterEngine) =
        AndroidServiceStateHost.detachFlutterEngine(engine)

    suspend fun handleToggleAction() = machine.handleToggleAction()

    suspend fun handleStartAction() = machine.handleStartAction()

    suspend fun handleStartActionWithResult(): Boolean = machine.handleStartActionWithResult()

    suspend fun resumeFromStandby(): Boolean = machine.resumeFromStandby()

    suspend fun handleStopAction() = machine.handleStopAction()

    suspend fun handleBroadcast(action: BroadcastAction, extra: (String) -> Long?) =
        machine.handleBroadcast(action, extra)
}

// A new subscription includes the current fault even if the stack exited between attach and commit.
internal suspend fun ServiceStateMachine.observeTunFaults(
    watch: (onLost: () -> Unit, onFault: (String) -> Unit) -> AutoCloseable,
) {
    activeVpnRun.collectLatest { run ->
        if (run == null) return@collectLatest
        while (true) {
            val fault = CompletableDeferred<String?>()
            val reason = watch({ fault.complete(null) }, { fault.complete(it) }).use { fault.await() }
            if (reason != null) {
                handleTunFault(run, reason).await()
                return@collectLatest
            }
            delay(SESSION_REOPEN_DELAY_MILLIS)
        }
    }
}
