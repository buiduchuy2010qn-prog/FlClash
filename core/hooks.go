package core

import (
	"sync"
	"sync/atomic"
	"time"

	"github.com/metacubex/mihomo/adapter"
	mihomoHttp "github.com/metacubex/mihomo/component/http"
	"github.com/metacubex/mihomo/component/proxydialer"
	"github.com/metacubex/mihomo/component/updater"
	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/dns"
	"github.com/metacubex/mihomo/hub/executor"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

var telemetryPaused atomic.Bool

func SetTelemetryPaused(paused bool) {
	telemetryPaused.Store(paused)
	if paused {
		currentRequestTraffic.clear()
	}
}

func isTelemetryPaused() bool {
	return telemetryPaused.Load()
}

func init() {
	mihomoHttp.TLSConfigHook = relaxCertVerify
	adapter.UrlTestHook = func(url string, name string, delay uint16, timedOut bool) {
		sendMessage(DelayMessage, &Delay{Url: url, Name: name, Value: delayValue(delay, timedOut)})
	}
	statistic.DefaultRequestNotify = func(c statistic.Tracker) {
		notifyProbeRoute(c)
		if hasEventListener() && !isTelemetryPaused() {
			sendMessage(RequestMessage, newRequestInfo(c))
			watchRequestTraffic(c)
		}
	}
	tunnel.DefaultDialFailureNotify = func(metadata *C.Metadata, rule C.Rule, proxy C.Proxy, err error) {
		noteDialFailureForFailover(metadata, proxy, err)
		if hasEventListener() && !isTelemetryPaused() {
			sendMessage(RequestMessage, newFailedRequest(metadata, rule, proxy, err, time.Now()))
		}
	}
	dns.DefaultQueryNotify = func(record dns.QueryRecord) {
		if hasEventListener() && !isTelemetryPaused() {
			query := newDnsQuery(record)
			query.Id = currentDnsTrail.note(record)
			sendMessage(DnsMessage, query)
		}
	}
	executor.DefaultProviderLoadedHook = func(providerName string) {
		scheduleReclaimOwnership()
		scheduleLoadMemoryRelease()
		sendMessage(LoadedMessage, providerName)
	}
	updater.GeoUpdateHook = onGeoUpdate
	proxydialer.DefaultLoopNotify = reportDialerLoop
}

// Every dial through a looping dialer fails; one report stands for the burst.
const dialerLoopReportInterval = 3 * time.Second

var dialerLoopReports sync.Map

func reportDialerLoop(proxyName string) {
	now := time.Now()
	if last, ok := dialerLoopReports.Load(proxyName); ok && now.Sub(last.(time.Time)) < dialerLoopReportInterval {
		return
	}
	dialerLoopReports.Store(proxyName, now)
	sendMessage(DialerLoopMessage, proxyName)
}
