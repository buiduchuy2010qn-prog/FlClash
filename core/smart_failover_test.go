package core

import (
	"context"
	"net"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/metacubex/mihomo/adapter/outbound"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

func addSyntheticStreamTracker(
	t *testing.T,
	leafName string,
	dstPort uint16,
	start time.Time,
	upload int64,
	download int64,
) statistic.Tracker {
	t.Helper()
	local, remote := net.Pipe()
	t.Cleanup(func() {
		_ = local.Close()
		_ = remote.Close()
	})
	direct := outbound.NewDirectWithOption(outbound.DirectOption{Name: leafName})
	meta := &constant.Metadata{
		NetWork: constant.TCP,
		DstPort: dstPort,
	}
	tracker := statistic.NewTCPTracker(
		outbound.NewConn(local, direct),
		statistic.DefaultManager,
		meta,
		nil,
		upload,
		download,
		false,
	)
	info := tracker.Info()
	info.Start = start
	info.Chain = constant.Chain{leafName, "Proxy"}
	t.Cleanup(func() {
		_ = tracker.Close()
	})
	return tracker
}

func TestDetectStalledActiveProxyBlackholedStreams(t *testing.T) {
	now := time.Now()
	addSyntheticStreamTracker(t, "node-a", 443, now.Add(-10*time.Second), 512, 0)
	addSyntheticStreamTracker(t, "node-a", 443, now.Add(-9*time.Second), 1024, 0)

	leaf, stalled := detectStalledActiveProxy(now)
	if !stalled || leaf != "node-a" {
		t.Fatalf("detectStalledActiveProxy = (%q, %t), want (%q, true)", leaf, stalled, "node-a")
	}
}

func TestDetectStalledActiveProxyThrottledStreams(t *testing.T) {
	now := time.Now()
	addSyntheticStreamTracker(t, "node-b", 443, now.Add(-14*time.Second), 2048, 500)
	addSyntheticStreamTracker(t, "node-b", 443, now.Add(-13*time.Second), 4096, 500)
	addSyntheticStreamTracker(t, "node-b", 443, now.Add(-12*time.Second), 2048, 500)

	leaf, stalled := detectStalledActiveProxy(now)
	if !stalled || leaf != "node-b" {
		t.Fatalf("detectStalledActiveProxy throttled = (%q, %t), want (%q, true)", leaf, stalled, "node-b")
	}
}

func TestDetectStalledActiveProxyIgnoresPushPorts(t *testing.T) {
	now := time.Now()
	addSyntheticStreamTracker(t, "node-push", 5228, now.Add(-30*time.Second), 2048, 0)
	addSyntheticStreamTracker(t, "node-push", 5229, now.Add(-25*time.Second), 2048, 0)

	if leaf, stalled := detectStalledActiveProxy(now); stalled {
		t.Fatalf("detectStalledActiveProxy flagged push notification streams (%q, true)", leaf)
	}
}

func TestDetectStalledActiveProxyIgnoresApnsAndMqttPushStreams(t *testing.T) {
	now := time.Now()
	for _, port := range []uint16{2197, 5222, 5223, 5230} {
		addSyntheticStreamTracker(t, "node-apns", port, now.Add(-30*time.Second), 2048, 0)
	}

	mqtt := addSyntheticStreamTracker(t, "node-apns", 443, now.Add(-30*time.Second), 2048, 0)
	mqtt.Info().Metadata.Host = "edge-mqtt.facebook.com"
	apns443 := addSyntheticStreamTracker(t, "node-apns", 443, now.Add(-30*time.Second), 2048, 0)
	apns443.Info().Metadata.SniffHost = "push.apple.com"

	if leaf, stalled := detectStalledActiveProxy(now); stalled {
		t.Fatalf("detectStalledActiveProxy flagged APNs/XMPP/MQTT push streams (%q, true)", leaf)
	}
}

func TestQuarantineScoringPrefersCleanOverQuarantinedAndFallsBackToSoleSurvivor(t *testing.T) {
	now := time.Now()
	t.Cleanup(func() {
		smartFailoverMu.Lock()
		quarantinedNodes = map[string]time.Time{}
		smartFailoverMu.Unlock()
	})

	quarantineNode("node-flaky", now)
	if !isNodeQuarantined("node-flaky", now.Add(30*time.Second)) {
		t.Fatal("expected node-flaky to stay quarantined within TTL")
	}
	if score := effectiveCandidateScore("node-flaky", 80, now); score != 80+smartFailoverQuarantinePenaltyMs {
		t.Fatalf("effectiveCandidateScore(node-flaky) = %d, want %d", score, 80+smartFailoverQuarantinePenaltyMs)
	}

	delays := map[string]int{
		"node-flaky": 80,
		"node-clean": 220,
	}
	best, raw := selectBestCandidateFromDelays(delays, []string{"node-flaky", "node-clean"}, now)
	if best != "node-clean" || raw != 220 {
		t.Fatalf("selectBestCandidateFromDelays = (%q, %d), want (%q, 220)", best, raw, "node-clean")
	}

	soleBest, soleRaw := selectBestCandidateFromDelays(
		map[string]int{"node-flaky": 80},
		[]string{"node-flaky"},
		now,
	)
	if soleBest != "node-flaky" || soleRaw != 80 {
		t.Fatalf("sole survivor fallback = (%q, %d), want (%q, 80)", soleBest, soleRaw, "node-flaky")
	}
}

func TestSetAutoFailoverToggle(t *testing.T) {
	previous := IsAutoFailoverEnabled()
	t.Cleanup(func() { SetAutoFailover(previous) })

	if previous {
		t.Fatal("expected autoFailoverEnabled to default to false")
	}
	SetAutoFailover(true)
	if !IsAutoFailoverEnabled() {
		t.Fatal("expected IsAutoFailoverEnabled() == true after SetAutoFailover(true)")
	}
	SetAutoFailover(false)
	if IsAutoFailoverEnabled() {
		t.Fatal("expected IsAutoFailoverEnabled() == false after SetAutoFailover(false)")
	}
}

func TestSelectFailoverCandidateSequentialEarlyExitsOnFirstFastNode(t *testing.T) {
	now := time.Now()
	t.Cleanup(func() {
		smartFailoverMu.Lock()
		quarantinedNodes = map[string]time.Time{}
		smartFailoverMu.Unlock()
	})

	quarantineNode("node-quarantined", now)
	candidates := []string{
		"node-current",
		"node-dead",
		"node-fast-1",
		"node-fast-2",
		"node-fast-3",
		"node-quarantined",
	}
	probed := []string{}
	best, delay := selectFailoverCandidateSequential(
		t.Context(),
		candidates,
		"node-current",
		now,
		func(_ context.Context, name string) int {
			probed = append(probed, name)
			switch name {
			case "node-dead":
				return -1
			case "node-fast-1":
				return 120
			default:
				return 80
			}
		},
	)
	if best != "node-fast-1" || delay != 120 {
		t.Fatalf("selectFailoverCandidateSequential = (%q, %d), want (%q, 120)", best, delay, "node-fast-1")
	}
	wantProbed := []string{"node-dead", "node-fast-1"}
	if len(probed) != len(wantProbed) || probed[0] != wantProbed[0] || probed[1] != wantProbed[1] {
		t.Fatalf("probed = %v, want %v (must stop on first healthy fast node)", probed, wantProbed)
	}

	slowProbed := []string{}
	slowBest, slowDelay := selectFailoverCandidateSequential(
		t.Context(),
		[]string{"node-current", "node-quarantined", "node-slow-a", "node-slow-b"},
		"node-current",
		now,
		func(_ context.Context, name string) int {
			slowProbed = append(slowProbed, name)
			if name == "node-slow-a" {
				return 1400
			}
			if name == "node-slow-b" {
				return 1100
			}
			return 90
		},
	)
	if slowBest != "node-slow-b" || slowDelay != 1100 {
		t.Fatalf("slow clean fallback = (%q, %d), want (%q, 1100)", slowBest, slowDelay, "node-slow-b")
	}
	if len(slowProbed) != 2 {
		t.Fatalf("expected quarantined node to be skipped when clean node responds, probed=%v", slowProbed)
	}
}

func TestShouldSwitchForDegradedPing(t *testing.T) {
	if shouldSwitchForDegradedPing(350, 90, false) {
		t.Fatal("should not switch when current delay is healthy (<1200ms)")
	}
	if shouldSwitchForDegradedPing(1450, 900, false) {
		t.Fatal("should not switch when best candidate is also slow (>=650ms)")
	}
	if shouldSwitchForDegradedPing(1300, 1050, false) {
		t.Fatal("should not switch when improvement is below threshold")
	}
	if !shouldSwitchForDegradedPing(1400, 180, false) {
		t.Fatal("expected switch when current ping is >=1200ms and fast node <650ms exists")
	}
	if !shouldSwitchForDegradedPing(0, 0, false) {
		t.Fatal("expected switch on dead node")
	}
}

func TestDegradedFailoverDoesNotStopInDeadZone(t *testing.T) {
	now := time.Now()
	probed := []string{}
	best, delay := selectFailoverCandidateSequential(
		t.Context(),
		[]string{"active-slow", "med-slow", "fast-sg"},
		"active-slow",
		now,
		func(_ context.Context, name string) int {
			probed = append(probed, name)
			if name == "med-slow" {
				return 720
			}
			return 85
		},
	)
	if len(probed) != 2 || probed[0] != "med-slow" || probed[1] != "fast-sg" {
		t.Fatalf("probed = %v, want [med-slow fast-sg]", probed)
	}
	if best != "fast-sg" || delay != 85 {
		t.Fatalf("best = (%q, %d), want (fast-sg, 85)", best, delay)
	}
	if !shouldSwitchForDegradedPing(1350, delay, false) {
		t.Fatal("expected switch from 1350ms to 85ms")
	}
}

func TestRecordLeafDialFailureTriggersOnThresholdAndRespectsCooldowns(t *testing.T) {
	previousRunning := isRunning.Load()
	previousEnabled := IsAutoFailoverEnabled()
	t.Cleanup(func() {
		isRunning.Store(previousRunning)
		SetAutoFailover(previousEnabled)
		smartFailoverMu.Lock()
		rescueInFlight = false
		lastAutoSwitchAt = time.Time{}
		lastReactiveProbeAt = time.Time{}
		dialFailLeaf = ""
		dialFailCount = 0
		dialFailSince = time.Time{}
		smartFailoverMu.Unlock()
	})

	if err := handleSetAutoFailover(AutoFailoverParams{Enabled: true}); err != nil {
		t.Fatalf("handleSetAutoFailover(true) = %v", err)
	}
	if !IsAutoFailoverEnabled() {
		t.Fatal("expected handleSetAutoFailover(true) to enable auto failover")
	}

	smartFailoverMu.Lock()
	rescueInFlight = false
	lastAutoSwitchAt = time.Time{}
	lastReactiveProbeAt = time.Time{}
	dialFailLeaf = ""
	dialFailCount = 0
	dialFailSince = time.Time{}
	smartFailoverMu.Unlock()

	t0 := time.Date(2026, 11, 29, 12, 0, 0, 0, time.UTC)
	if recordLeafDialFailure("node-a", t0) {
		t.Fatal("single failure should not trigger reactive probe")
	}
	if !recordLeafDialFailure("node-a", t0.Add(2*time.Second)) {
		t.Fatal("second failure within window should trigger reactive probe")
	}
	if recordLeafDialFailure("node-a", t0.Add(3*time.Second)) || recordLeafDialFailure("node-a", t0.Add(4*time.Second)) {
		t.Fatal("reactive probe cooldown should suppress immediate re-triggers")
	}

	t1 := t0.Add(reactiveProbeCooldown + time.Second)
	if recordLeafDialFailure("node-a", t1) {
		t.Fatal("first failure after cooldown should start a fresh window")
	}
	if recordLeafDialFailure("node-a", t1.Add(dialFailureWindow+time.Second)) {
		t.Fatal("expired failure window should reset counter instead of triggering")
	}
	if !recordLeafDialFailure("node-a", t1.Add(dialFailureWindow+2*time.Second)) {
		t.Fatal("second failure in reset window should trigger reactive probe")
	}

	smartFailoverMu.Lock()
	rescueInFlight = true
	lastReactiveProbeAt = time.Time{}
	smartFailoverMu.Unlock()
	if recordLeafDialFailure("node-b", t1.Add(time.Minute)) || recordLeafDialFailure("node-b", t1.Add(time.Minute+time.Second)) {
		t.Fatal("rescueInFlight must suppress concurrent dial failure probes")
	}
}

func TestClassifyCarrierPlanTag(t *testing.T) {
	cases := []struct {
		name string
		want string
	}{
		{"VN TikTok 0đ #1", "tiktok"},
		{"Liên Quân KLL VIP", "lienquan"},
		{"VTL Nền TV360", "tv360"},
		{"Vina 0d Chung", "zero_dong"},
		{"SG Premium 1", ""},
	}
	for _, tc := range cases {
		if got := classifyCarrierPlanTag(tc.name); got != tc.want {
			t.Fatalf("classifyCarrierPlanTag(%q) = %q, want %q", tc.name, got, tc.want)
		}
	}
}

func TestSelectFailoverCandidatePrefersSameCarrierPlanOverStandard(t *testing.T) {
	now := time.Now()
	candidates := []string{
		"VN TikTok 0đ #1",
		"SG Standard Fast",
		"Viettel 0đ #1",
		"VN TikTok 0đ #2",
	}
	probed := []string{}
	best, delay := selectFailoverCandidateSequential(
		t.Context(),
		candidates,
		"VN TikTok 0đ #1",
		now,
		func(_ context.Context, name string) int {
			probed = append(probed, name)
			switch name {
			case "SG Standard Fast":
				return 40
			case "Viettel 0đ #1":
				return 180
			case "VN TikTok 0đ #2":
				return 220
			default:
				return -1
			}
		},
	)
	if best != "VN TikTok 0đ #2" || delay != 220 {
		t.Fatalf("selectFailoverCandidateSequential = (%q, %d), want (%q, 220)", best, delay, "VN TikTok 0đ #2")
	}
	if len(probed) != 1 || probed[0] != "VN TikTok 0đ #2" {
		t.Fatalf("expected same-plan TikTok node to be probed first alone, probed=%v", probed)
	}
}

func TestDetectStalledActiveProxyIgnoresBulkUploads(t *testing.T) {
	now := time.Now()
	addSyntheticStreamTracker(t, "node-upload", 443, now.Add(-15*time.Second), 256*1024, 0)
	addSyntheticStreamTracker(t, "node-upload", 443, now.Add(-14*time.Second), 256*1024, 0)
	addSyntheticStreamTracker(t, "node-upload", 443, now.Add(-13*time.Second), 128*1024, 500)
	addSyntheticStreamTracker(t, "node-upload", 443, now.Add(-13*time.Second), 128*1024, 500)
	addSyntheticStreamTracker(t, "node-upload", 443, now.Add(-13*time.Second), 128*1024, 500)

	if leaf, stalled := detectStalledActiveProxy(now); stalled {
		t.Fatalf("detectStalledActiveProxy flagged bulk upload streams (%q, true)", leaf)
	}
}

func TestDetectStalledActiveProxyIgnoresWhenHealthyDownloadActive(t *testing.T) {
	now := time.Now()
	addSyntheticStreamTracker(t, "node-mixed", 443, now.Add(-10*time.Second), 512, 0)
	addSyntheticStreamTracker(t, "node-mixed", 443, now.Add(-9*time.Second), 1024, 0)
	addSyntheticStreamTracker(t, "node-mixed", 443, now.Add(-12*time.Second), 1024, 16*1024)

	if leaf, stalled := detectStalledActiveProxy(now); stalled {
		t.Fatalf("detectStalledActiveProxy flagged node with healthy download stream (%q, true)", leaf)
	}
}

func TestSelectFailoverCandidateBatchedProbesConcurrentlyAndEarlyExits(t *testing.T) {
	now := time.Now()
	candidates := []string{
		"node-current",
		"node-dead",
		"node-slow-sibling",
		"node-fast-wave1",
		"node-medium-wave1",
		"node-wave2-never",
	}

	var mu sync.Mutex
	probed := map[string]bool{}
	var waveStarted sync.WaitGroup
	waveStarted.Add(3)
	var siblingCancelled atomic.Bool

	best, delay := selectFailoverCandidateBatched(
		t.Context(),
		candidates,
		"node-current",
		now,
		4,
		func(probeCtx context.Context, name string) int {
			mu.Lock()
			probed[name] = true
			mu.Unlock()
			switch name {
			case "node-dead":
				waveStarted.Done()
				return -1
			case "node-slow-sibling":
				waveStarted.Done()
				<-probeCtx.Done()
				siblingCancelled.Store(true)
				return -1
			case "node-fast-wave1":
				waveStarted.Done()
				waveStarted.Wait()
				return 140
			case "node-medium-wave1":
				return 420
			default:
				return 90
			}
		},
	)

	if best != "node-fast-wave1" || delay != 140 {
		t.Fatalf("selectFailoverCandidateBatched = (%q, %d), want (%q, 140)", best, delay, "node-fast-wave1")
	}
	if !siblingCancelled.Load() {
		t.Fatal("expected slow wave sibling context to be cancelled when fast node completes")
	}
	if probed["node-wave2-never"] {
		t.Fatal("expected wave 2 candidate never to be probed after wave 1 fast hit")
	}
}

func TestSelectFailoverCandidateBatchedRespectsAffinityTiers(t *testing.T) {
	now := time.Now()
	candidates := []string{
		"Vina 0đ #1",
		"SG Standard Ultra",
		"Viettel 0đ #1",
		"Mobi 0đ #2",
	}
	var mu sync.Mutex
	probed := []string{}
	best, delay := selectFailoverCandidateBatched(
		t.Context(),
		candidates,
		"Vina 0đ #1",
		now,
		4,
		func(_ context.Context, name string) int {
			mu.Lock()
			probed = append(probed, name)
			mu.Unlock()
			switch name {
			case "SG Standard Ultra":
				return 40
			case "Viettel 0đ #1":
				return 210
			case "Mobi 0đ #2":
				return 160
			default:
				return -1
			}
		},
	)
	if best != "Mobi 0đ #2" || delay != 160 {
		t.Fatalf("selectFailoverCandidateBatched affinity = (%q, %d), want (%q, 160)", best, delay, "Mobi 0đ #2")
	}
	for _, name := range probed {
		if name == "SG Standard Ultra" {
			t.Fatalf("expected same zero_dong tier to win before probing standard tier, probed=%v", probed)
		}
	}
}

func TestHandleChangeProxyIfUnchangedGuardsStaleFailoverProbe(t *testing.T) {
	prevRunning := isRunning.Load()
	prevAuto := IsAutoFailoverEnabled()
	t.Cleanup(func() {
		isRunning.Store(prevRunning)
		SetAutoFailover(prevAuto)
		tunnel.UpdateProxies(nil, nil)
	})

	group := selectorGroup(t, "Proxy", "node-a", "node-b", "node-user")
	tunnel.UpdateProxies(map[string]constant.Proxy{"Proxy": group}, nil)
	isRunning.Store(true)
	SetAutoFailover(true)

	startEpoch, _ := routeStamp()
	startManualSeq := manualSelectionSeq.Load()

	// 1. User manually picks node-user during an in-flight probe of node-a.
	userRes := handleChangeProxy(&ChangeProxyParams{GroupName: "Proxy", ProxyName: "node-user"})
	if !userRes.Changed {
		t.Fatalf("user switch failed: %+v", userRes)
	}
	staleRes := handleChangeProxyIfUnchanged(
		&ChangeProxyParams{GroupName: "Proxy", ProxyName: "node-b"},
		"node-a",
		startEpoch,
		startManualSeq,
		true,
	)
	if staleRes.Changed {
		t.Fatal("stale probe overwrote user selection")
	}
	if got := currentPicks()["Proxy"]; got != "node-user" {
		t.Fatalf("pick = %q, want node-user", got)
	}

	// 2. Even if user switches back to node-a (ABA), old manualSeq must still block stale probe.
	_ = handleChangeProxy(&ChangeProxyParams{GroupName: "Proxy", ProxyName: "node-a"})
	abaRes := handleChangeProxyIfUnchanged(
		&ChangeProxyParams{GroupName: "Proxy", ProxyName: "node-b"},
		"node-a",
		startEpoch,
		startManualSeq,
		true,
	)
	if abaRes.Changed {
		t.Fatal("stale probe overwrote after ABA user switch")
	}

	// 3. Config reload (epoch bump) blocks stale probe.
	freshEpoch, _ := routeStamp()
	freshSeq := manualSelectionSeq.Load()
	bumpRouteEpoch()
	epochRes := handleChangeProxyIfUnchanged(
		&ChangeProxyParams{GroupName: "Proxy", ProxyName: "node-b"},
		"node-a",
		freshEpoch,
		freshSeq,
		true,
	)
	if epochRes.Changed {
		t.Fatal("stale probe switched across config epoch change")
	}

	// 4. Stopped VPN blocks switch.
	freshEpoch, _ = routeStamp()
	isRunning.Store(false)
	stoppedRes := handleChangeProxyIfUnchanged(
		&ChangeProxyParams{GroupName: "Proxy", ProxyName: "node-b"},
		"node-a",
		freshEpoch,
		freshSeq,
		true,
	)
	if stoppedRes.Changed {
		t.Fatal("stale probe switched after VPN stopped")
	}

	// 5. Auto-failover toggled off blocks periodic switch, while matching active state succeeds.
	isRunning.Store(true)
	SetAutoFailover(false)
	disabledRes := handleChangeProxyIfUnchanged(
		&ChangeProxyParams{GroupName: "Proxy", ProxyName: "node-b"},
		"node-a",
		freshEpoch,
		freshSeq,
		true,
	)
	if disabledRes.Changed {
		t.Fatal("probe switched while auto-failover was disabled")
	}

	SetAutoFailover(true)
	okRes := handleChangeProxyIfUnchanged(
		&ChangeProxyParams{GroupName: "Proxy", ProxyName: "node-b"},
		"node-a",
		freshEpoch,
		freshSeq,
		true,
	)
	if !okRes.Changed || currentPicks()["Proxy"] != "node-b" {
		t.Fatalf("expected valid switch to node-b, got res=%+v pick=%q", okRes, currentPicks()["Proxy"])
	}
}

func TestCloseConnectionsForGroupLeafPreservesDirectAndOtherGroups(t *testing.T) {
	now := time.Now()
	directConn := addSyntheticStreamTracker(t, "DIRECT", 443, now, 100, 100)
	directConn.Info().Chain = constant.Chain{"DIRECT"}

	primaryConn := addSyntheticStreamTracker(t, "node-shared", 443, now, 100, 100)
	primaryConn.Info().Chain = constant.Chain{"node-shared", "Proxy"}

	streamingConn := addSyntheticStreamTracker(t, "node-shared", 443, now, 100, 100)
	streamingConn.Info().Chain = constant.Chain{"node-shared", "Streaming"}

	closeConnectionsForGroupLeaf("Streaming", "DIRECT")
	if statistic.DefaultManager.Get(directConn.ID()) == nil {
		t.Fatal("closeConnectionsForGroupLeaf killed unrelated DIRECT connection")
	}

	closeConnectionsForGroupLeaf("Streaming", "node-shared")
	if statistic.DefaultManager.Get(primaryConn.ID()) == nil {
		t.Fatal("closeConnectionsForGroupLeaf killed connection belonging to Proxy group")
	}
	if statistic.DefaultManager.Get(streamingConn.ID()) != nil {
		t.Fatal("closeConnectionsForGroupLeaf failed to close Streaming group's connection")
	}
}
