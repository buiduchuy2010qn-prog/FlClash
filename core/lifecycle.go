package core

import (
	"runtime"
	"runtime/debug"
	"sync"
	"sync/atomic"
	"time"

	"github.com/metacubex/mihomo/adapter/inbound"
	"github.com/metacubex/mihomo/component/resolver"
	"github.com/metacubex/mihomo/component/updater"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/constant/features"
	"github.com/metacubex/mihomo/hub/executor"
	"github.com/metacubex/mihomo/hub/route"
	"github.com/metacubex/mihomo/listener"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

var (
	isInit     atomic.Bool
	isRunning  atomic.Bool
	sdkVersion atomic.Int32
)

func handleInit(params *InitParams) error {
	configMu.Lock()
	defer configMu.Unlock()
	sdkVersion.Store(int32(params.Version))
	route.SetEmbedMode(true)
	constant.SetHomeDir(params.HomeDir)
	initOwnership(params.HomeDir)
	clearSpilledResponses()
	isInit.Store(true)
	return nil
}

func handleInitialized() bool {
	return isInit.Load()
}

func setRunning(running bool) {
	if running {
		startSmartFailoverMonitor()
		isRunning.Store(true)
	} else {
		isRunning.Store(false)
		stopSmartFailoverMonitor()
	}
}

func handleStartListener() {
	configMu.Lock()
	defer configMu.Unlock()
	setRunning(true)
	if currentConfig != nil {
		ensureResilientProxyHostResolver()
	}
	updateListeners(currentConfig)
	resolver.ResetConnection()
	// A probe already out left before the TUN routes and over the DNS
	// connections just dropped, so its answer must not stand for this route.
	bumpRouteEpoch()
	if currentConfig != nil {
		schedulePrewarmProxyServerHosts(1500 * time.Millisecond)
	}
	scheduleDeferredGeoDownloads()
	scheduleStartupDeadNodeCheck(startupDeadNodeCheckDelay)
}

var stopTetherTunHook = func() {}

func handleStopListener() {
	configMu.Lock()
	defer configMu.Unlock()
	setRunning(false)
	cancelPrewarmProxyServerHosts()
	// Keep resilientProxyHostResolver installed while stopped: the Core still
	// tests proxy delays and updates providers while stopped, and restarting
	// listeners does not re-run applyConfig when inputs are unchanged.
	stopTetherTunHook()
	stopPacServer()
	listener.PatchInboundListeners(nil, tunnel.Tunnel, true)
	listener.StopListener()
	resolver.ResetConnection()
	bumpRouteEpoch()
}

func updateListeners(cfg *config.Config) {
	if cfg == nil || !isRunning.Load() {
		return
	}
	general := cfg.General
	listener.PatchInboundListeners(cfg.Listeners, tunnel.Tunnel, true)

	listener.SetAllowLan(general.AllowLan)
	inbound.SetSkipAuthPrefixes(general.SkipAuthPrefixes)
	inbound.SetAllowedIPs(general.LanAllowedIPs)
	inbound.SetDisAllowedIPs(general.LanDisAllowedIPs)

	listener.SetBindAddress(general.BindAddress)
	listener.ReCreateHTTP(general.Port, tunnel.Tunnel)
	listener.ReCreateSocks(general.SocksPort, tunnel.Tunnel)
	listener.ReCreateRedir(general.RedirPort, tunnel.Tunnel)
	listener.ReCreateTProxy(general.TProxyPort, tunnel.Tunnel)
	listener.ReCreateMixed(general.MixedPort, tunnel.Tunnel)
	listener.ReCreateShadowSocks(general.ShadowSocksConfig, tunnel.Tunnel)
	listener.ReCreateVmess(general.VmessConfig, tunnel.Tunnel)
	listener.ReCreateTuic(general.TuicServer, tunnel.Tunnel)
	if !features.Android {
		listener.ReCreateTun(general.Tun, tunnel.Tunnel)
	}
	reconcilePacServer(general.AllowLan, general.MixedPort)
}

func handleShutdown() {
	handleStopLog()
	stopRouteWatch()

	configMu.Lock()
	setRunning(false)
	cancelPrewarmProxyServerHosts()
	disableResilientProxyHostResolver()
	stopTetherTunHook()
	stopPacServer()
	listener.PatchInboundListeners(nil, tunnel.Tunnel, true)
	listener.StopListener()
	updater.StopGeoUpdater()
	executor.Shutdown()
	currentConfig = nil
	isInit.Store(false)
	configMu.Unlock()

	handleForceGC()
}

func handleForceGC() {
	tunnel.InvalidateAllProxies()
	debug.FreeOSMemory()
}

// mihomo loads providers without waiting for them, so its own GC misses their decode buffers.
var (
	loadReleaseDelay  = 2 * time.Second
	releaseLoadMemory = debug.FreeOSMemory

	loadReleaseMu    sync.Mutex
	loadReleaseTimer *time.Timer
)

func scheduleLoadMemoryRelease() {
	loadReleaseMu.Lock()
	defer loadReleaseMu.Unlock()
	if loadReleaseTimer == nil {
		loadReleaseTimer = time.AfterFunc(loadReleaseDelay, func() { releaseLoadMemory() })
		return
	}
	loadReleaseTimer.Reset(loadReleaseDelay)
}

// HeapIdle still counts spans the runtime has already handed back to the OS,
// so the retained-but-unused figure subtracts HeapReleased.
func handleGetMemoryStats() MemoryStats {
	var stats runtime.MemStats
	runtime.ReadMemStats(&stats)
	return MemoryStats{
		Rss:          statistic.DefaultManager.Memory(),
		HeapInuse:    stats.HeapInuse,
		HeapIdle:     stats.HeapIdle - stats.HeapReleased,
		StackInuse:   stats.StackInuse,
		RuntimeOther: stats.MSpanInuse + stats.MCacheInuse + stats.BuckHashSys + stats.GCSys + stats.OtherSys,
	}
}
