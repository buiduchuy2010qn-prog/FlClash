package core

import (
	"io"
	"net"
	"testing"
	"time"

	"github.com/metacubex/mihomo/adapter"
	"github.com/metacubex/mihomo/adapter/outbound"
	"github.com/metacubex/mihomo/adapter/provider"
	"github.com/metacubex/mihomo/constant"
	cp "github.com/metacubex/mihomo/constant/provider"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

func TestProxyOnlyTrafficLeavesOutADirectProxyOfAnyName(t *testing.T) {
	direct := outbound.NewDirectWithOption(outbound.DirectOption{Name: "直连"})
	reject := outbound.NewRejectWithOption(outbound.RejectOption{Name: "HK"})
	tunnel.UpdateProxies(map[string]constant.Proxy{
		"直连": adapter.NewProxy(direct),
		"HK": adapter.NewProxy(reject),
	}, nil)
	t.Cleanup(func() { tunnel.UpdateProxies(nil, nil) })

	for _, test := range []struct {
		outbound constant.ProxyAdapter
		proxied  int64
	}{
		{direct, 0},
		{reject, 5},
	} {
		statistic.DefaultManager.ResetStatistic()
		local, remote := net.Pipe()
		go func() { _, _ = io.Copy(io.Discard, remote) }()
		tracker := statistic.NewTCPTracker(
			outbound.NewConn(local, test.outbound),
			statistic.DefaultManager,
			&constant.Metadata{},
			nil,
			0,
			0,
			true,
		)

		if _, err := tracker.Write([]byte("hello")); err != nil {
			t.Fatalf("write through %s: %v", test.outbound.Name(), err)
		}
		_ = tracker.Close()
		_ = remote.Close()

		all, _ := statistic.DefaultManager.TotalTraffic(false)
		proxied, _ := statistic.DefaultManager.TotalTraffic(true)
		if all != 5 || proxied != test.proxied {
			t.Errorf("%s: total %d, proxied %d; want 5 and %d", test.outbound.Name(), all, proxied, test.proxied)
		}
	}
	statistic.DefaultManager.ResetStatistic()
}

type resettableOutbound struct {
	constant.ProxyAdapter
	resets int
}

func (o *resettableOutbound) ResetNetwork() { o.resets++ }

func TestResetNetworkResetsOutboundsThatShareAConnection(t *testing.T) {
	shared := &resettableOutbound{ProxyAdapter: outbound.NewRejectWithOption(outbound.RejectOption{Name: "WG"})}
	tunnel.UpdateProxies(map[string]constant.Proxy{
		"WG":     adapter.NewProxy(shared),
		"DIRECT": adapter.NewProxy(outbound.NewDirect()),
	}, nil)
	t.Cleanup(func() { tunnel.UpdateProxies(nil, nil) })

	handleResetNetwork()

	if shared.resets != 1 {
		t.Fatalf("ResetNetwork ran %d times, want 1", shared.resets)
	}
}

func TestResetNetworkResetsEveryProvidersNodeOfOneName(t *testing.T) {
	first := &resettableOutbound{ProxyAdapter: outbound.NewRejectWithOption(outbound.RejectOption{Name: "WG"})}
	second := &resettableOutbound{ProxyAdapter: outbound.NewRejectWithOption(outbound.RejectOption{Name: "WG"})}
	providerOf := func(name string, outbound *resettableOutbound) cp.ProxyProvider {
		proxies := []constant.Proxy{adapter.NewProxy(outbound)}
		pd, err := provider.NewCompatibleProvider(name, proxies, provider.NewHealthCheck(proxies, "", 0, 0, true, nil))
		if err != nil {
			t.Fatal(err)
		}
		return pd
	}
	tunnel.UpdateProxies(map[string]constant.Proxy{}, map[string]cp.ProxyProvider{
		"A": providerOf("A", first),
		"B": providerOf("B", second),
	})
	t.Cleanup(func() { tunnel.UpdateProxies(nil, nil) })

	handleResetNetwork()

	if first.resets != 1 || second.resets != 1 {
		t.Fatalf("ResetNetwork ran %d and %d times, want 1 each", first.resets, second.resets)
	}
}

func addConnectionTrackerForWakeTest(
	t *testing.T,
	meta *constant.Metadata,
	start time.Time,
) statistic.Tracker {
	t.Helper()
	local, remote := net.Pipe()
	t.Cleanup(func() {
		_ = local.Close()
		_ = remote.Close()
	})
	direct := outbound.NewDirectWithOption(outbound.DirectOption{Name: "DirectPush"})
	tracker := statistic.NewTCPTracker(
		outbound.NewConn(local, direct),
		statistic.DefaultManager,
		meta,
		nil,
		0,
		0,
		false,
	)
	tracker.Info().Start = start
	t.Cleanup(func() {
		_ = tracker.Close()
	})
	return tracker
}

func TestRefreshAgedPushConnectionsClosesOnlyStalePushSockets(t *testing.T) {
	now := time.Now()
	staleStart := now.Add(-2 * time.Minute)
	freshStart := now.Add(-15 * time.Second)
	mediaStart := now.Add(-5 * time.Minute)

	staleFCM := addConnectionTrackerForWakeTest(t, &constant.Metadata{
		NetWork: constant.TCP,
		DstPort: 5228,
		Host:    "mtalk.google.com",
	}, staleStart)
	staleAPNs := addConnectionTrackerForWakeTest(t, &constant.Metadata{
		NetWork: constant.TCP,
		DstPort: 5223,
		Host:    "push.apple.com",
	}, staleStart)
	staleMQTT := addConnectionTrackerForWakeTest(t, &constant.Metadata{
		NetWork:   constant.TCP,
		DstPort:   443,
		SniffHost: "edge-mqtt.facebook.com",
	}, staleStart)
	freshFCM := addConnectionTrackerForWakeTest(t, &constant.Metadata{
		NetWork: constant.TCP,
		DstPort: 5228,
		Host:    "mtalk.google.com",
	}, freshStart)
	staleYouTube := addConnectionTrackerForWakeTest(t, &constant.Metadata{
		NetWork: constant.TCP,
		DstPort: 443,
		Host:    "www.youtube.com",
	}, mediaStart)

	closed := refreshAgedPushConnections(now, wakeFromSleepMinPushAge)
	if closed != 3 {
		t.Fatalf("refreshAgedPushConnections closed %d sockets, want 3", closed)
	}
	if statistic.DefaultManager.Get(staleFCM.ID()) != nil ||
		statistic.DefaultManager.Get(staleAPNs.ID()) != nil ||
		statistic.DefaultManager.Get(staleMQTT.ID()) != nil {
		t.Fatal("expected all aged push sockets (FCM, APNs, MQTT) to be closed")
	}
	if statistic.DefaultManager.Get(freshFCM.ID()) == nil {
		t.Fatal("expected fresh push socket (<60s) to remain open")
	}
	if statistic.DefaultManager.Get(staleYouTube.ID()) == nil {
		t.Fatal("expected aged non-push socket (youtube.com:443) to remain open")
	}
}

func TestHandleWakeFromSleepRespectsRunningStateAndCooldown(t *testing.T) {
	prevRunning := isRunning.Load()
	t.Cleanup(func() {
		isRunning.Store(prevRunning)
		smartFailoverMu.Lock()
		if startupCheckTimer != nil {
			startupCheckTimer.Stop()
			startupCheckTimer = nil
		}
		smartFailoverMu.Unlock()
		wakeFromSleepMu.Lock()
		lastWakeResetAt = time.Time{}
		wakeFromSleepMu.Unlock()
	})

	wakeFromSleepMu.Lock()
	lastWakeResetAt = time.Time{}
	wakeFromSleepMu.Unlock()

	staleTime := time.Now().Add(-2 * time.Minute)
	stoppedPush := addConnectionTrackerForWakeTest(t, &constant.Metadata{
		NetWork: constant.TCP,
		DstPort: 5228,
		Host:    "mtalk.google.com",
	}, staleTime)

	isRunning.Store(false)
	if closed := handleWakeFromSleep(); closed != 0 || statistic.DefaultManager.Get(stoppedPush.ID()) == nil {
		t.Fatalf("handleWakeFromSleep acted while stopped: closed=%d", closed)
	}

	isRunning.Store(true)
	if closed := handleWakeFromSleep(); closed != 1 || statistic.DefaultManager.Get(stoppedPush.ID()) != nil {
		t.Fatalf("first handleWakeFromSleep closed=%d, want 1", closed)
	}

	secondPush := addConnectionTrackerForWakeTest(t, &constant.Metadata{
		NetWork: constant.TCP,
		DstPort: 5223,
		Host:    "push.apple.com",
	}, staleTime)
	if closed := handleWakeFromSleep(); closed != 0 || statistic.DefaultManager.Get(secondPush.ID()) == nil {
		t.Fatalf("handleWakeFromSleep ignored cooldown: closed=%d", closed)
	}
}
