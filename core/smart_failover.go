package core

import (
	"context"
	"io"
	"slices"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/metacubex/http"
	"github.com/metacubex/mihomo/adapter"
	"github.com/metacubex/mihomo/adapter/outboundgroup"
	"github.com/metacubex/mihomo/component/ca"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/log"
	"github.com/metacubex/mihomo/tunnel"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

const (
	smartFailoverTickInterval          = 15 * time.Second
	smartFailoverPeriodicProbeInterval = 180 * time.Second
	smartFailoverSuspectProbeInterval  = 60 * time.Second
	smartFailoverFastCandidateMs       = 350
	smartFailoverSlowDelayMs           = 1200
	smartFailoverFastEnoughMs          = 650
	smartFailoverDegradedImproveMs     = 300
	smartFailoverSwitchCooldown        = 20 * time.Second
	smartFailoverQuarantineTTL         = 3 * time.Minute
	smartFailoverQuarantinePenaltyMs   = 1500
	smartFailoverConfirmWait           = 500 * time.Millisecond
	smartFailoverProbeTimeout          = 4 * time.Second
	smartFailoverProbeBatchSize        = 4

	startupDeadNodeCheckDelay = 800 * time.Millisecond
	dialFailureWindow         = 12 * time.Second
	dialFailureThreshold      = 2
	reactiveProbeCooldown     = 10 * time.Second

	stalledZeroDownAge        = 8 * time.Second
	stalledZeroDownMinUpload  = 256
	stalledThrottledAge       = 12 * time.Second
	stalledThrottledMinUpload = 1024
	stalledMaxTotalDownload   = 2048
	stalledUploadMaxBytes     = 64 * 1024
	stalledHealthyDownBytes   = 8 * 1024
)

var (
	autoFailoverEnabled atomic.Bool

	smartFailoverMu     sync.Mutex
	smartFailoverCancel context.Context
	smartFailoverStop   context.CancelFunc
	startupCheckTimer   *time.Timer
	rescueInFlight      bool
	lastPeriodicProbeAt time.Time
	lastAutoSwitchAt    time.Time
	lastReactiveProbeAt time.Time
	dialFailLeaf        string
	dialFailCount       int
	dialFailSince       time.Time
	quarantinedNodes    = map[string]time.Time{}
)

func init() {
	autoFailoverEnabled.Store(false)
}

func SetAutoFailover(enabled bool) {
	autoFailoverEnabled.Store(enabled)
}

func IsAutoFailoverEnabled() bool {
	return autoFailoverEnabled.Load()
}

func handleSetAutoFailover(params AutoFailoverParams) error {
	SetAutoFailover(params.Enabled)
	return nil
}

func startSmartFailoverMonitor() {
	smartFailoverMu.Lock()
	defer smartFailoverMu.Unlock()
	if smartFailoverStop != nil {
		return
	}
	ctx, cancel := context.WithCancel(context.Background())
	smartFailoverCancel = ctx
	smartFailoverStop = cancel
	go runSmartFailoverLoop(ctx)
}

func stopSmartFailoverMonitor() {
	smartFailoverMu.Lock()
	cancel := smartFailoverStop
	smartFailoverStop = nil
	smartFailoverCancel = nil
	if startupCheckTimer != nil {
		startupCheckTimer.Stop()
		startupCheckTimer = nil
	}
	dialFailLeaf = ""
	dialFailCount = 0
	dialFailSince = time.Time{}
	smartFailoverMu.Unlock()
	if cancel != nil {
		cancel()
	}
}

func scheduleStartupDeadNodeCheck(delay time.Duration) {
	smartFailoverMu.Lock()
	if startupCheckTimer != nil {
		startupCheckTimer.Stop()
		startupCheckTimer = nil
	}
	if !isRunning.Load() {
		smartFailoverMu.Unlock()
		return
	}
	startupCheckTimer = time.AfterFunc(delay, func() {
		safeGo("startupDeadNodeCheck", func() {
			runSmartFailoverCheck(!IsAutoFailoverEnabled(), true)
		})
	})
	smartFailoverMu.Unlock()
}

func recordLeafDialFailure(leaf string, now time.Time) bool {
	smartFailoverMu.Lock()
	defer smartFailoverMu.Unlock()
	if rescueInFlight || leaf == "" {
		return false
	}
	if !lastAutoSwitchAt.IsZero() && now.Sub(lastAutoSwitchAt) < smartFailoverSwitchCooldown {
		return false
	}
	if !lastReactiveProbeAt.IsZero() && now.Sub(lastReactiveProbeAt) < reactiveProbeCooldown {
		return false
	}
	if dialFailLeaf != leaf || dialFailSince.IsZero() || now.Sub(dialFailSince) > dialFailureWindow {
		dialFailLeaf = leaf
		dialFailCount = 1
		dialFailSince = now
		return false
	}
	dialFailCount++
	if dialFailCount < dialFailureThreshold {
		return false
	}
	dialFailCount = 0
	lastReactiveProbeAt = now
	return true
}

func noteDialFailureForFailover(metadata *constant.Metadata, proxy constant.Proxy, err error) {
	if !isRunning.Load() || proxy == nil || err == nil || failureKindOf(err) == FailureDns {
		return
	}
	chains := chainsOf(proxy, metadata)
	if len(chains) == 0 {
		return
	}
	leaf := chains[0]
	if !isLeafSwitchTarget(leaf) || isDummyInfoProxyName(leaf) {
		return
	}
	_, _, activePick, ok := findPrimarySelectorGroup()
	if !ok || activePick != leaf {
		return
	}
	if recordLeafDialFailure(leaf, time.Now()) {
		safeGo("reactiveDeadNodeRescue", func() {
			runSmartFailoverCheck(!IsAutoFailoverEnabled(), true)
		})
	}
}

func runSmartFailoverLoop(ctx context.Context) {
	ticker := time.NewTicker(smartFailoverTickInterval)
	defer ticker.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
			evaluateSmartFailover(ctx)
		}
	}
}

func isSmartFailoverBuiltinName(name string) bool {
	switch name {
	case "DIRECT", "REJECT", "REJECT-DROP", "PASS":
		return true
	default:
		return false
	}
}

func isPushNotificationPort(port uint16) bool {
	switch port {
	case 2197, 5222, 5223, 5228, 5229, 5230:
		return true
	default:
		return false
	}
}

func isPushNotificationHost(host string) bool {
	h := strings.ToLower(strings.TrimSuffix(strings.TrimSpace(host), "."))
	if h == "" {
		return false
	}
	switch h {
	case "mtalk.google.com",
		"mtalk4.google.com",
		"mtalk-staging.google.com",
		"mtalk-dev.google.com",
		"fcm.googleapis.com",
		"push.apple.com",
		"courier-push-apple.com.akadns.net",
		"push.samsungosp.com",
		"spp.samsung.com",
		"edge-mqtt.facebook.com",
		"mqtt.c10r.facebook.com",
		"push.zaloapp.com",
		"onesignal.com":
		return true
	}
	for _, suffix := range []string{
		".mtalk.google.com",
		"-mtalk.google.com",
		".push.apple.com",
		".push-apple.com.akadns.net",
		".push.samsungosp.com",
		".spp.samsung.com",
		".mqtt-mini.facebook.com",
		".mqtt.facebook.com",
		".push.zaloapp.com",
		".onesignal.com",
	} {
		if strings.HasSuffix(h, suffix) {
			return true
		}
	}
	return false
}

func isPushNotificationMetadata(meta *constant.Metadata) bool {
	if meta == nil {
		return false
	}
	if isPushNotificationPort(meta.DstPort) {
		return true
	}
	return isPushNotificationHost(meta.Host) || isPushNotificationHost(meta.SniffHost)
}

type leafStreamStats struct {
	zeroDownConns    int
	throttledConns   int
	healthyDownConns int
	totalDown        int64
}

func detectStalledProxyInStats(activeLeaf string, now time.Time) (string, bool) {
	statsByLeaf := map[string]*leafStreamStats{}
	statistic.DefaultManager.Range(func(c statistic.Tracker) bool {
		info := c.Info()
		if info == nil || len(info.Chain) == 0 || info.Metadata == nil {
			return true
		}
		if isPushNotificationMetadata(info.Metadata) {
			return true
		}
		leaf := info.Chain[0]
		if leaf == "" || isSmartFailoverBuiltinName(leaf) {
			return true
		}
		if activeLeaf != "" && leaf != activeLeaf {
			return true
		}
		entry := statsByLeaf[leaf]
		if entry == nil {
			entry = &leafStreamStats{}
			statsByLeaf[leaf] = entry
		}
		age := now.Sub(info.Start)
		up := info.UploadTotal.Load()
		down := info.DownloadTotal.Load()
		if down >= stalledHealthyDownBytes {
			entry.healthyDownConns++
		}
		if up < stalledUploadMaxBytes {
			if age >= stalledZeroDownAge && up >= stalledZeroDownMinUpload && down == 0 {
				entry.zeroDownConns++
			}
			if age >= stalledThrottledAge && up >= stalledThrottledMinUpload {
				entry.throttledConns++
				entry.totalDown += down
			}
		}
		return true
	})

	isStalled := func(entry *leafStreamStats) bool {
		if entry == nil || entry.healthyDownConns > 0 {
			return false
		}
		return entry.zeroDownConns >= 2 || (entry.throttledConns >= 3 && entry.totalDown < stalledMaxTotalDownload)
	}

	if activeLeaf != "" {
		if isStalled(statsByLeaf[activeLeaf]) {
			return activeLeaf, true
		}
		return "", false
	}

	leaves := make([]string, 0, len(statsByLeaf))
	for leaf := range statsByLeaf {
		leaves = append(leaves, leaf)
	}
	slices.Sort(leaves)
	for _, leaf := range leaves {
		if isStalled(statsByLeaf[leaf]) {
			return leaf, true
		}
	}
	return "", false
}

func detectStalledActiveProxy(now time.Time) (proxyName string, stalled bool) {
	if _, _, activeLeaf, ok := findPrimarySelectorGroup(); ok {
		return detectStalledProxyInStats(activeLeaf, now)
	}
	return detectStalledProxyInStats("", now)
}

func quarantineNode(name string, now time.Time) {
	if name == "" {
		return
	}
	smartFailoverMu.Lock()
	defer smartFailoverMu.Unlock()
	for k, until := range quarantinedNodes {
		if !now.Before(until) {
			delete(quarantinedNodes, k)
		}
	}
	quarantinedNodes[name] = now.Add(smartFailoverQuarantineTTL)
}

func clearQuarantinesLocked(now time.Time) {
	for k, until := range quarantinedNodes {
		if !now.Before(until) {
			delete(quarantinedNodes, k)
		}
	}
}

func isNodeQuarantined(name string, now time.Time) bool {
	smartFailoverMu.Lock()
	defer smartFailoverMu.Unlock()
	clearQuarantinesLocked(now)
	until, ok := quarantinedNodes[name]
	return ok && now.Before(until)
}

func effectiveCandidateScore(name string, rawDelayMs int, now time.Time) int {
	if isNodeQuarantined(name, now) {
		return rawDelayMs + smartFailoverQuarantinePenaltyMs
	}
	return rawDelayMs
}

func selectBestCandidateFromDelays(delays map[string]int, orderedCandidates []string, now time.Time) (bestName string, bestRawDelay int) {
	bestScore := int(^uint(0) >> 1)
	for _, name := range orderedCandidates {
		rawDelay := delays[name]
		if rawDelay <= 0 {
			continue
		}
		score := effectiveCandidateScore(name, rawDelay, now)
		if score < bestScore || (score == bestScore && rawDelay < bestRawDelay) {
			bestScore = score
			bestRawDelay = rawDelay
			bestName = name
		}
	}
	return bestName, bestRawDelay
}

func findPrimarySelectorGroup() (groupName string, group outboundgroup.ProxyGroup, currentPick string, ok bool) {
	proxies := tunnel.AllProxies()
	if len(proxies) == 0 {
		return "", nil, "", false
	}

	inspect := func(name string, requireVisible bool) (string, outboundgroup.ProxyGroup, string, bool) {
		p := proxies[name]
		if p == nil || p.Type() != constant.Selector {
			return "", nil, "", false
		}
		pg, ok := adapterAs[outboundgroup.ProxyGroup](p)
		if !ok {
			return "", nil, "", false
		}
		if _, ok := adapterAs[outboundgroup.SelectAble](p); !ok {
			return "", nil, "", false
		}
		if requireVisible && pg.Hidden() {
			return "", nil, "", false
		}
		nowPick, ok := currentGroupPick(name)
		if !ok {
			nowPick = pg.Now()
		}
		return name, pg, nowPick, true
	}

	if tunnel.Mode() == tunnel.Global {
		if name, pg, now, matched := inspect(globalProxyName, false); matched {
			return resolveSelectorLeafGroup(name, pg, now, inspect)
		}
	}

	for _, name := range config.GetProxyNameList() {
		if gName, pg, now, matched := inspect(name, true); matched {
			return resolveSelectorLeafGroup(gName, pg, now, inspect)
		}
	}
	return "", nil, "", false
}

func resolveSelectorLeafGroup(
	groupName string,
	group outboundgroup.ProxyGroup,
	currentPick string,
	inspect func(string, bool) (string, outboundgroup.ProxyGroup, string, bool),
) (string, outboundgroup.ProxyGroup, string, bool) {
	visited := map[string]bool{groupName: true}
	for range 8 {
		if currentPick == "" || visited[currentPick] {
			break
		}
		visited[currentPick] = true
		nextName, nextPg, nextPick, matched := inspect(currentPick, false)
		if !matched {
			break
		}
		groupName, group, currentPick = nextName, nextPg, nextPick
	}
	return groupName, group, currentPick, true
}

func isLeafSwitchTarget(name string) bool {
	if name == "" || isSmartFailoverBuiltinName(name) {
		return false
	}
	p := lookupProxy(name)
	if p == nil {
		return false
	}
	return !isProxyGroupType(p.Type())
}

func probeLeafDelayMs(ctx context.Context, proxyName, probeURL string, timeout time.Duration) int {
	proxy := lookupProxy(proxyName)
	if proxy == nil {
		return int(delayFailed)
	}
	delay, timedOut := probeProxyDelay(ctx, proxy, probeURL, timeout)
	return int(delayValue(delay, timedOut))
}

// probeLeafDelayNonMutating tests a candidate node through probeDialer without
// invoking proxy.URLTest, so cancelling parallel wave siblings never marks
// healthy nodes as dead in mihomo or Timeout (-1) in the UI. It mirrors
// mihomo's UnifiedDelay (second HEAD on keep-alive) and fallbackProbeURL retry
// budget so failover thresholds stay calibrated on mobile 4G/5G networks.
func probeLeafDelayNonMutating(ctx context.Context, proxyName, probeURL string, timeout time.Duration) int {
	proxy := lookupProxy(proxyName)
	if proxy == nil {
		return int(delayFailed)
	}
	totalCtx, totalCancel := context.WithTimeout(ctx, timeout)
	defer totalCancel()

	tlsConfig, err := ca.GetTLSConfig(ca.Option{})
	if err != nil {
		return int(delayFailed)
	}
	unified := adapter.UnifiedDelay.Load()

	runAttempt := func(attemptCtx context.Context, targetURL string) (uint16, bool) {
		d := &probeDialer{proxy: proxy}
		transport := &http.Transport{
			DialContext:         d.dial,
			TLSClientConfig:     tlsConfig,
			TLSHandshakeTimeout: timeout,
			DisableKeepAlives:   false,
			MaxIdleConns:        1,
			MaxIdleConnsPerHost: 1,
		}
		defer transport.CloseIdleConnections()

		client := &http.Client{
			Transport: transport,
			CheckRedirect: func(*http.Request, []*http.Request) error {
				return http.ErrUseLastResponse
			},
		}

		doHead := func() (time.Duration, bool) {
			req, reqErr := http.NewRequestWithContext(attemptCtx, http.MethodHead, targetURL, nil)
			if reqErr != nil {
				return 0, false
			}
			start := time.Now()
			resp, doErr := client.Do(req)
			if doErr != nil {
				return 0, false
			}
			_, _ = io.Copy(io.Discard, io.LimitReader(resp.Body, 1024))
			_ = resp.Body.Close()
			if resp.StatusCode < 200 || resp.StatusCode >= 300 {
				return 0, false
			}
			return time.Since(start), true
		}

		firstElapsed, ok := doHead()
		if !ok {
			return 0, attemptCtx.Err() != nil
		}
		elapsed := firstElapsed
		if unified {
			if secondElapsed, secondOK := doHead(); secondOK {
				elapsed = secondElapsed
			}
		}
		ms := max(int64(1), elapsed.Milliseconds())
		if ms > 0xffff {
			ms = 0xffff
		}
		return uint16(ms), false
	}

	firstTimeout, canRetry := firstDelayAttemptTimeout(timeout)
	if !canRetry {
		delay, timedOut := runAttempt(totalCtx, probeURL)
		return int(delayValue(delay, timedOut))
	}

	firstCtx, firstCancel := context.WithTimeout(totalCtx, firstTimeout)
	delay, firstTimedOut := runAttempt(firstCtx, probeURL)
	firstCancel()
	if delay > 0 {
		return int(delay)
	}
	if ctx.Err() != nil {
		return int(delayValue(0, totalCtx.Err() != nil))
	}
	if deadline, ok := totalCtx.Deadline(); ok && time.Until(deadline) >= delayRetryMinRemaining {
		retryURL := fallbackProbeURL(probeURL)
		if retryURL != probeURL {
			delay, retryTimedOut := runAttempt(totalCtx, retryURL)
			if delay > 0 {
				return int(delay)
			}
			return int(delayValue(0, firstTimedOut || retryTimedOut || totalCtx.Err() != nil))
		}
	}
	return int(delayValue(0, firstTimedOut || totalCtx.Err() != nil))
}

var carrierPlanTagRules = []struct {
	tag      string
	keywords []string
}{
	{"tiktok", []string{"tiktok", "bytedance", "byteoversea"}},
	{"lienquan", []string{"lien quan", "lienquan", "liên quân", "kgvn", "garena", "garenanow"}},
	{"youtube", []string{"youtube", "youtu.be", "googlevideo"}},
	{"facebook", []string{"facebook", "fb.com", "fbcdn", "instagram"}},
	{"zalo", []string{"zalo", "zadn"}},
	{"tv360", []string{"tv360"}},
	{"mytv", []string{"mytv"}},
	{"vieon", []string{"vieon", "cliptv"}},
	{"fptplay", []string{"fptplay", "fpt play"}},
	{"spotify", []string{"spotify", "scdn.co"}},
	{"netflix", []string{"netflix", "fast.com", "nflx"}},
	{"zero_dong", []string{
		"0đ", "0d", "nền", "nen ", "klvtlt", "kll", "khong luu luong",
		"viettel", "vtl", "vina", "vnpt", "vnp", "mobi", "mbf",
		"wintel", "reddi", "itel", "itelecom", "saymee", "mylocal",
		"vnsky", "vietnamobile", "gmobile", "bug host",
	}},
}

func classifyCarrierPlanTag(name string) string {
	lower := strings.ToLower(strings.TrimSpace(name))
	if lower == "" {
		return ""
	}
	for _, rule := range carrierPlanTagRules {
		for _, kw := range rule.keywords {
			if strings.Contains(lower, kw) {
				return rule.tag
			}
		}
	}
	return ""
}

func orderFailoverCandidatesByAffinity(candidates []string, currentPick string) [][]string {
	currentTag := classifyCarrierPlanTag(currentPick)
	if currentTag == "" {
		return [][]string{candidates}
	}
	var samePlan, otherZeroRated, standard []string
	for _, name := range candidates {
		tag := classifyCarrierPlanTag(name)
		switch {
		case tag == currentTag:
			samePlan = append(samePlan, name)
		case tag != "":
			otherZeroRated = append(otherZeroRated, name)
		default:
			standard = append(standard, name)
		}
	}
	return [][]string{samePlan, otherZeroRated, standard}
}

func selectFailoverCandidateBatched(
	ctx context.Context,
	candidates []string,
	currentPick string,
	now time.Time,
	batchSize int,
	probe func(ctx context.Context, name string) int,
) (string, int) {
	if len(candidates) == 0 || probe == nil {
		return "", 0
	}
	if batchSize < 1 {
		batchSize = 1
	}

	probePass := func(pool []string) (string, int) {
		bestName := ""
		bestDelay := 0
		if batchSize == 1 {
			for _, name := range pool {
				if ctx.Err() != nil {
					break
				}
				delay := probe(ctx, name)
				if delay <= 0 {
					continue
				}
				if delay < smartFailoverFastCandidateMs {
					return name, delay
				}
				if bestName == "" || delay < bestDelay {
					bestName = name
					bestDelay = delay
				}
			}
			return bestName, bestDelay
		}

		for start := 0; start < len(pool); start += batchSize {
			if ctx.Err() != nil {
				break
			}
			end := start + batchSize
			if end > len(pool) {
				end = len(pool)
			}
			wave := pool[start:end]
			waveCtx, waveCancel := context.WithCancel(ctx)
			delays := make([]int, len(wave))
			var wg sync.WaitGroup
			for idx, name := range wave {
				wg.Add(1)
				go func(i int, target string) {
					defer wg.Done()
					d := probe(waveCtx, target)
					delays[i] = d
					if d > 0 && d < smartFailoverFastCandidateMs {
						waveCancel()
					}
				}(idx, name)
			}
			wg.Wait()
			waveCancel()

			waveFastName := ""
			waveFastDelay := 0
			for i, name := range wave {
				delay := delays[i]
				if delay <= 0 {
					continue
				}
				if delay < smartFailoverFastCandidateMs &&
					(waveFastName == "" || delay < waveFastDelay) {
					waveFastName = name
					waveFastDelay = delay
				}
				if bestName == "" || delay < bestDelay {
					bestName = name
					bestDelay = delay
				}
			}
			if waveFastName != "" {
				return waveFastName, waveFastDelay
			}
		}
		return bestName, bestDelay
	}

	tiers := orderFailoverCandidatesByAffinity(candidates, currentPick)
	quarantinedByTier := make([][]string, len(tiers))
	for i, tier := range tiers {
		var clean []string
		for _, name := range tier {
			if name == "" || name == currentPick {
				continue
			}
			if isNodeQuarantined(name, now) {
				quarantinedByTier[i] = append(quarantinedByTier[i], name)
			} else {
				clean = append(clean, name)
			}
		}
		if name, delay := probePass(clean); name != "" {
			return name, delay
		}
	}
	for _, quarantined := range quarantinedByTier {
		if name, delay := probePass(quarantined); name != "" {
			return name, delay
		}
	}
	return "", 0
}

func selectFailoverCandidateSequential(
	ctx context.Context,
	candidates []string,
	currentPick string,
	now time.Time,
	probe func(ctx context.Context, name string) int,
) (string, int) {
	return selectFailoverCandidateBatched(ctx, candidates, currentPick, now, 1, probe)
}

func closeConnectionsForLeaf(leafName string) {
	closeConnectionsForGroupLeaf("", leafName)
}

func closeConnectionsForGroupLeaf(groupName, leafName string) {
	if leafName == "" || isSmartFailoverBuiltinName(leafName) {
		return
	}
	filterGroup := groupName != "" && groupName != globalProxyName
	statistic.DefaultManager.Range(func(c statistic.Tracker) bool {
		info := c.Info()
		if info == nil || len(info.Chain) == 0 {
			return true
		}
		if !slices.Contains(info.Chain, leafName) {
			return true
		}
		if filterGroup && !slices.Contains(info.Chain, groupName) {
			return true
		}
		_ = c.Close()
		return true
	})
}

func shouldSwitchForDegradedPing(confirmedDelay, bestRawDelay int, stalledSuspected bool) bool {
	if stalledSuspected || confirmedDelay <= 0 {
		return true
	}
	if confirmedDelay < smartFailoverSlowDelayMs {
		return false
	}
	return bestRawDelay > 0 &&
		bestRawDelay < smartFailoverFastEnoughMs &&
		bestRawDelay+smartFailoverDegradedImproveMs <= confirmedDelay
}

func evaluateSmartFailover(ctx context.Context) {
	if ctx.Err() != nil || !isRunning.Load() || !IsAutoFailoverEnabled() {
		return
	}
	runSmartFailoverCheck(false, false)
}

func groupContainsProxy(pg outboundgroup.ProxyGroup, target string) bool {
	if pg == nil || target == "" {
		return false
	}
	for _, p := range pg.Proxies() {
		if p != nil && p.Name() == target {
			return true
		}
	}
	return false
}

func alignMirroredSelectorGroups(
	ctx context.Context,
	switchedGroupName string,
	deadLeaf string,
	nextLeaf string,
	probeURL string,
	expectedEpoch uint64,
	expectedManualSeq uint64,
	requireAutoFailover bool,
) {
	if nextLeaf == "" || ctx.Err() != nil || !isRunning.Load() {
		return
	}
	shouldReplace := func(otherNow string) bool {
		if otherNow == nextLeaf || otherNow == "DIRECT" || otherNow == "COMPATIBLE" {
			return false
		}
		if otherNow == "" || otherNow == deadLeaf || isNodeQuarantined(otherNow, time.Now()) {
			return true
		}
		if !isLeafSwitchTarget(otherNow) {
			return false
		}
		delay := probeLeafDelayNonMutating(ctx, otherNow, probeURL, 2500*time.Millisecond)
		if delay <= 0 {
			if ctx.Err() == nil && isRunning.Load() {
				quarantineNode(otherNow, time.Now())
			}
			return ctx.Err() == nil && isRunning.Load()
		}
		return false
	}

	if switchedGroupName == globalProxyName {
		for _, otherName := range config.GetProxyNameList() {
			if ctx.Err() != nil || !isRunning.Load() {
				return
			}
			if otherName == "" || otherName == switchedGroupName {
				continue
			}
			p := lookupProxy(otherName)
			if p == nil || p.Type() != constant.Selector {
				continue
			}
			pg, ok := adapterAs[outboundgroup.ProxyGroup](p)
			if !ok || pg.Hidden() || !groupContainsProxy(pg, nextLeaf) {
				continue
			}
			otherNow, picked := currentGroupPick(otherName)
			if !picked {
				continue
			}
			if shouldReplace(otherNow) {
				_ = handleChangeProxyIfUnchanged(
					&ChangeProxyParams{GroupName: otherName, ProxyName: nextLeaf},
					otherNow,
					expectedEpoch,
					expectedManualSeq,
					requireAutoFailover,
				)
			}
		}
		return
	}

	globalProxy := lookupProxy(globalProxyName)
	if globalProxy == nil || globalProxy.Type() != constant.Selector {
		return
	}
	globalPg, ok := adapterAs[outboundgroup.ProxyGroup](globalProxy)
	if !ok || !groupContainsProxy(globalPg, nextLeaf) {
		return
	}
	globalNow, picked := currentGroupPick(globalProxyName)
	if !picked {
		return
	}
	if isLeafSwitchTarget(globalNow) && shouldReplace(globalNow) {
		_ = handleChangeProxyIfUnchanged(
			&ChangeProxyParams{GroupName: globalProxyName, ProxyName: nextLeaf},
			globalNow,
			expectedEpoch,
			expectedManualSeq,
			requireAutoFailover,
		)
	}
}

func runSmartFailoverCheck(deadOnly bool, forceProbe bool) {
	now := time.Now()
	smartFailoverMu.Lock()
	ctx := smartFailoverCancel
	if ctx == nil {
		ctx = context.Background()
	}
	if rescueInFlight || ctx.Err() != nil || !isRunning.Load() {
		smartFailoverMu.Unlock()
		return
	}
	if !forceProbe && !lastAutoSwitchAt.IsZero() && now.Sub(lastAutoSwitchAt) < smartFailoverSwitchCooldown {
		smartFailoverMu.Unlock()
		return
	}
	periodicDue := lastPeriodicProbeAt.IsZero() || now.Sub(lastPeriodicProbeAt) >= smartFailoverPeriodicProbeInterval
	suspectDue := lastPeriodicProbeAt.IsZero() || now.Sub(lastPeriodicProbeAt) >= smartFailoverSuspectProbeInterval
	rescueInFlight = true
	smartFailoverMu.Unlock()

	defer func() {
		smartFailoverMu.Lock()
		rescueInFlight = false
		smartFailoverMu.Unlock()
	}()

	groupName, group, currentPick, ok := findPrimarySelectorGroup()
	if !ok || !isLeafSwitchTarget(currentPick) {
		return
	}
	startEpoch, _ := routeStamp()
	startManualSeq := manualSelectionSeq.Load()
	requireAutoFailover := !deadOnly

	stalledLeaf, stalled := detectStalledProxyInStats(currentPick, now)
	stalledSuspected := !deadOnly && stalled && stalledLeaf == currentPick && suspectDue
	if !forceProbe && !periodicDue && !stalledSuspected {
		return
	}

	smartFailoverMu.Lock()
	if forceProbe {
		lastReactiveProbeAt = now
	} else {
		lastPeriodicProbeAt = now
	}
	smartFailoverMu.Unlock()

	probeURL := normalizeProbeURL(currentTestURL())
	firstDelay := probeLeafDelayMs(ctx, currentPick, probeURL, smartFailoverProbeTimeout)
	if deadOnly {
		if firstDelay > 0 {
			return
		}
	} else if firstDelay > 0 && firstDelay < smartFailoverSlowDelayMs && !stalledSuspected {
		return
	}

	timer := time.NewTimer(smartFailoverConfirmWait)
	select {
	case <-ctx.Done():
		timer.Stop()
		return
	case <-timer.C:
	}

	if ctx.Err() != nil || !isRunning.Load() {
		return
	}
	if curEpoch, _ := routeStamp(); curEpoch != startEpoch || manualSelectionSeq.Load() != startManualSeq {
		return
	}
	if requireAutoFailover && !IsAutoFailoverEnabled() {
		return
	}
	if latestPick, picked := currentGroupPick(groupName); !picked || latestPick != currentPick {
		return
	}
	confirmedDelay := probeLeafDelayMs(ctx, currentPick, probeURL, smartFailoverProbeTimeout)
	if ctx.Err() != nil || !isRunning.Load() {
		return
	}
	if deadOnly {
		if confirmedDelay > 0 {
			return
		}
	} else if confirmedDelay > 0 && confirmedDelay < smartFailoverSlowDelayMs && !stalledSuspected {
		return
	}
	if confirmedDelay <= 0 || stalledSuspected {
		quarantineNode(currentPick, time.Now())
	}

	rawProxies := group.Proxies()
	candidates := make([]string, 0, len(rawProxies))
	for _, p := range rawProxies {
		if p == nil {
			continue
		}
		name := p.Name()
		if !isLeafSwitchTarget(name) || isDummyInfoProxyName(name) {
			continue
		}
		candidates = append(candidates, name)
	}
	if len(candidates) <= 1 {
		return
	}

	checkNow := time.Now()
	probeBatchSize := 1
	if !deadOnly {
		probeBatchSize = smartFailoverProbeBatchSize
	}
	bestName, bestRawDelay := selectFailoverCandidateBatched(
		ctx,
		candidates,
		currentPick,
		checkNow,
		probeBatchSize,
		func(probeCtx context.Context, name string) int {
			var delay int
			if probeBatchSize > 1 {
				delay = probeLeafDelayNonMutating(probeCtx, name, probeURL, smartFailoverProbeTimeout)
			} else {
				delay = probeLeafDelayMs(probeCtx, name, probeURL, smartFailoverProbeTimeout)
			}
			if delay <= 0 && probeCtx.Err() == nil && ctx.Err() == nil && isRunning.Load() {
				quarantineNode(name, time.Now())
			}
			return delay
		},
	)
	if bestName == "" || bestName == currentPick {
		return
	}
	if !deadOnly && !shouldSwitchForDegradedPing(confirmedDelay, bestRawDelay, stalledSuspected) {
		return
	}

	if ctx.Err() != nil || !isRunning.Load() {
		return
	}
	res := handleChangeProxyIfUnchanged(
		&ChangeProxyParams{GroupName: groupName, ProxyName: bestName},
		currentPick,
		startEpoch,
		startManualSeq,
		requireAutoFailover,
	)
	if res == nil || !res.Changed {
		return
	}
	alignMirroredSelectorGroups(ctx, groupName, currentPick, bestName, probeURL, startEpoch, startManualSeq, requireAutoFailover)

	smartFailoverMu.Lock()
	lastAutoSwitchAt = time.Now()
	dialFailCount = 0
	smartFailoverMu.Unlock()

	closeConnectionsForGroupLeaf(groupName, currentPick)
	log.Infoln("[SmartFailover] switched %s: %s -> %s (%dms)", groupName, currentPick, bestName, bestRawDelay)
}
