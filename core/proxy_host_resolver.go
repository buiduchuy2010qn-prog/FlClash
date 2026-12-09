package core

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net"
	"net/netip"
	"net/url"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/metacubex/http"
	"github.com/metacubex/mihomo/component/ca"
	"github.com/metacubex/mihomo/component/dialer"
	"github.com/metacubex/mihomo/component/resolver"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/log"
	"github.com/metacubex/mihomo/tunnel"
	D "github.com/miekg/dns"
)

const (
	proxyHostCacheFilename      = "proxy_host_cache.json"
	proxyHostLookupTimeout      = 2500 * time.Millisecond
	proxyHostDoHPrimaryTimeout  = 1500 * time.Millisecond
	proxyHostDoHTotalTimeout    = 3 * time.Second
	proxyHostRefreshMinSpacing  = 3 * time.Minute
	proxyHostPersistDelay       = 500 * time.Millisecond
	proxyHostPrewarmConcurrency = 4
	maxProxyHostCacheEntries    = 512
)

var (
	cgnatPrefix  = netip.MustParsePrefix("100.64.0.0/10")
	fakeIPPrefix = netip.MustParsePrefix("198.18.0.0/15")

	proxyHostResolverMu     sync.Mutex
	activeProxyHostResolver *resilientProxyHostResolver

	prewarmTimerMu sync.Mutex
	prewarmTimer   *time.Timer
	prewarmCancel  context.CancelFunc
)

type proxyResolverCtxKey struct{}

func withSkipDoHFallback(ctx context.Context) context.Context {
	return context.WithValue(ctx, proxyResolverCtxKey{}, true)
}

func shouldSkipDoHFallback(ctx context.Context) bool {
	skip, _ := ctx.Value(proxyResolverCtxKey{}).(bool)
	return skip
}

func normalizeHostKey(host string) string {
	return strings.TrimSuffix(strings.ToLower(strings.TrimSpace(host)), ".")
}

func isPublicDomainHost(host string) bool {
	key := normalizeHostKey(host)
	if key == "" {
		return false
	}
	if _, err := netip.ParseAddr(key); err == nil {
		return false
	}
	if !strings.Contains(key, ".") {
		return false
	}
	for _, suffix := range []string{".local", ".lan", ".localhost", ".test", ".invalid", ".internal", ".home", ".arpa"} {
		if strings.HasSuffix(key, suffix) {
			return false
		}
	}
	return true
}

func isUsablePublicIPv4(ip netip.Addr) bool {
	ip = ip.Unmap()
	if !ip.Is4() || !ip.IsGlobalUnicast() {
		return false
	}
	if ip.IsPrivate() || ip.IsLoopback() || ip.IsLinkLocalUnicast() || ip.IsLinkLocalMulticast() || ip.IsMulticast() || ip.IsUnspecified() {
		return false
	}
	if cgnatPrefix.Contains(ip) || fakeIPPrefix.Contains(ip) {
		return false
	}
	return true
}

func usableProxyIPv4s(host string, ips []netip.Addr) []netip.Addr {
	publicDomain := isPublicDomainHost(host)
	seen := make(map[netip.Addr]struct{}, len(ips))
	out := make([]netip.Addr, 0, len(ips))
	for _, raw := range ips {
		ip := raw.Unmap()
		if !ip.Is4() {
			continue
		}
		if publicDomain && !isUsablePublicIPv4(ip) {
			continue
		}
		if _, exists := seen[ip]; exists {
			continue
		}
		seen[ip] = struct{}{}
		out = append(out, ip)
	}
	return out
}

func isUsablePublicIPv6(ip netip.Addr) bool {
	ip = ip.Unmap()
	if ip.Is4() || !ip.Is6() || !ip.IsGlobalUnicast() {
		return false
	}
	if ip.IsPrivate() || ip.IsLoopback() || ip.IsLinkLocalUnicast() || ip.IsLinkLocalMulticast() || ip.IsMulticast() || ip.IsUnspecified() {
		return false
	}
	return true
}

func usableProxyIPv6s(host string, ips []netip.Addr) []netip.Addr {
	publicDomain := isPublicDomainHost(host)
	seen := make(map[netip.Addr]struct{}, len(ips))
	out := make([]netip.Addr, 0, len(ips))
	for _, raw := range ips {
		ip := raw.Unmap()
		if ip.Is4() || !ip.Is6() {
			continue
		}
		if publicDomain && !isUsablePublicIPv6(ip) {
			continue
		}
		if _, exists := seen[ip]; exists {
			continue
		}
		seen[ip] = struct{}{}
		out = append(out, ip)
	}
	return out
}

func filterPublicLookupIPs(host string, ips []netip.Addr) []netip.Addr {
	if !isPublicDomainHost(host) {
		out := make([]netip.Addr, len(ips))
		for i, ip := range ips {
			out[i] = ip.Unmap()
		}
		return out
	}
	v4 := usableProxyIPv4s(host, ips)
	v6 := usableProxyIPv6s(host, ips)
	return append(v4, v6...)
}

type resilientProxyHostResolver struct {
	base        resolver.Resolver
	cachePath   string
	mu          sync.RWMutex
	cache       map[string][]netip.Addr
	cacheAt     map[string]time.Time
	cacheV6     map[string][]netip.Addr
	cacheV6At   map[string]time.Time
	lastRefresh map[string]time.Time
	persistWait *time.Timer
	flushMu     sync.Mutex
	dohQuery    func(ctx context.Context, host string) ([]netip.Addr, error)
	dohQueryV6  func(ctx context.Context, host string) ([]netip.Addr, error)
}

func newResilientProxyHostResolver(base resolver.Resolver, cachePath string) *resilientProxyHostResolver {
	r := &resilientProxyHostResolver{
		base:        unwrapProxyHostResolver(base),
		cachePath:   cachePath,
		cache:       map[string][]netip.Addr{},
		cacheAt:     map[string]time.Time{},
		cacheV6:     map[string][]netip.Addr{},
		cacheV6At:   map[string]time.Time{},
		lastRefresh: map[string]time.Time{},
		dohQuery:    defaultDoHQueryIPv4,
		dohQueryV6:  defaultDoHQueryIPv6,
	}
	r.loadCacheFromDisk()
	return r
}

func unwrapProxyHostResolver(r resolver.Resolver) resolver.Resolver {
	for r != nil {
		wrapped, ok := r.(*resilientProxyHostResolver)
		if !ok {
			return r
		}
		wrapped.mu.RLock()
		next := wrapped.base
		wrapped.mu.RUnlock()
		r = next
	}
	return nil
}

func (r *resilientProxyHostResolver) upstream() resolver.Resolver {
	r.mu.RLock()
	base := r.base
	r.mu.RUnlock()
	if base != nil && base.Invalid() {
		return base
	}
	return resolver.SystemResolver
}

func (r *resilientProxyHostResolver) Invalid() bool {
	return true
}

func (r *resilientProxyHostResolver) ClearCache() {
	if upstream := r.upstream(); upstream != nil {
		upstream.ClearCache()
	}
}

func (r *resilientProxyHostResolver) ResetConnection() {
	if upstream := r.upstream(); upstream != nil {
		upstream.ResetConnection()
	}
}

func (r *resilientProxyHostResolver) ExchangeContext(ctx context.Context, m *D.Msg) (*D.Msg, error) {
	if upstream := r.upstream(); upstream != nil {
		return upstream.ExchangeContext(ctx, m)
	}
	return nil, resolver.ErrIPNotFound
}

func (r *resilientProxyHostResolver) ResolveECH(ctx context.Context, host string) ([]byte, error) {
	if upstream := r.upstream(); upstream != nil {
		return upstream.ResolveECH(ctx, host)
	}
	return nil, resolver.ErrIPNotFound
}

func (r *resilientProxyHostResolver) LookupIPv6(ctx context.Context, host string) ([]netip.Addr, error) {
	if ip, err := netip.ParseAddr(strings.TrimSpace(host)); err == nil {
		ip = ip.Unmap()
		if !ip.Is4() && ip.Is6() {
			return []netip.Addr{ip}, nil
		}
		return []netip.Addr{}, resolver.ErrIPVersion
	}

	key := normalizeHostKey(host)
	upstream := r.upstream()
	var upstreamErr error
	if upstream != nil {
		lookupCtx, cancel := context.WithTimeout(ctx, proxyHostLookupTimeout)
		ips, err := upstream.LookupIPv6(lookupCtx, host)
		cancel()
		if err == nil {
			if usable := usableProxyIPv6s(host, ips); len(usable) > 0 {
				r.storeCachedV6(key, usable)
				return usable, nil
			}
			upstreamErr = fmt.Errorf("%w: filtered non-public IPv6 for %s", resolver.ErrIPNotFound, host)
		} else {
			upstreamErr = err
		}
	}

	if cached := r.getCachedV6(key); len(cached) > 0 {
		if !shouldSkipDoHFallback(ctx) && isPublicDomainHost(key) {
			r.triggerAsyncRefresh(key, true)
		}
		return cached, nil
	}

	if !shouldSkipDoHFallback(ctx) && isPublicDomainHost(key) && r.dohQueryV6 != nil {
		dohCtx, cancel := context.WithTimeout(withSkipDoHFallback(ctx), proxyHostDoHTotalTimeout)
		ips, err := r.dohQueryV6(dohCtx, key)
		cancel()
		if err == nil {
			if usable := usableProxyIPv6s(key, ips); len(usable) > 0 {
				r.storeCachedV6(key, usable)
				return usable, nil
			}
		} else if upstreamErr == nil {
			upstreamErr = err
		}
	}

	if upstreamErr != nil {
		return nil, upstreamErr
	}
	return nil, fmt.Errorf("%w: %s", resolver.ErrIPNotFound, host)
}

func (r *resilientProxyHostResolver) LookupIPv4(ctx context.Context, host string) ([]netip.Addr, error) {
	if ip, err := netip.ParseAddr(strings.TrimSpace(host)); err == nil {
		ip = ip.Unmap()
		if ip.Is4() {
			return []netip.Addr{ip}, nil
		}
		return []netip.Addr{}, resolver.ErrIPVersion
	}

	key := normalizeHostKey(host)
	upstream := r.upstream()
	var upstreamErr error
	if upstream != nil {
		lookupCtx, cancel := context.WithTimeout(ctx, proxyHostLookupTimeout)
		ips, err := upstream.LookupIPv4(lookupCtx, host)
		cancel()
		if err == nil {
			if usable := usableProxyIPv4s(host, ips); len(usable) > 0 {
				r.storeCached(key, usable)
				return usable, nil
			}
			upstreamErr = fmt.Errorf("%w: filtered non-public IPv4 for %s", resolver.ErrIPNotFound, host)
		} else {
			upstreamErr = err
		}
	}

	if cached := r.getCached(key); len(cached) > 0 {
		if !shouldSkipDoHFallback(ctx) && isPublicDomainHost(key) {
			r.triggerAsyncRefresh(key, false)
		}
		return cached, nil
	}

	if !shouldSkipDoHFallback(ctx) && isPublicDomainHost(key) && r.dohQuery != nil {
		dohCtx, cancel := context.WithTimeout(withSkipDoHFallback(ctx), proxyHostDoHTotalTimeout)
		ips, err := r.dohQuery(dohCtx, key)
		cancel()
		if err == nil {
			if usable := usableProxyIPv4s(key, ips); len(usable) > 0 {
				r.storeCached(key, usable)
				return usable, nil
			}
		} else if upstreamErr == nil {
			upstreamErr = err
		}
	}

	if upstreamErr != nil {
		return nil, upstreamErr
	}
	return nil, fmt.Errorf("%w: %s", resolver.ErrIPNotFound, host)
}

func (r *resilientProxyHostResolver) LookupIP(ctx context.Context, host string) ([]netip.Addr, error) {
	if ip, err := netip.ParseAddr(strings.TrimSpace(host)); err == nil {
		return []netip.Addr{ip.Unmap()}, nil
	}
	if resolver.DisableIPv6 {
		return r.LookupIPv4(ctx, host)
	}
	key := normalizeHostKey(host)
	var upstreamErr error
	if upstream := r.upstream(); upstream != nil {
		lookupCtx, cancel := context.WithTimeout(ctx, proxyHostLookupTimeout)
		ips, err := upstream.LookupIP(lookupCtx, host)
		cancel()
		if err == nil {
			if v4 := usableProxyIPv4s(host, ips); len(v4) > 0 {
				r.storeCached(key, v4)
			}
			if v6 := usableProxyIPv6s(host, ips); len(v6) > 0 {
				r.storeCachedV6(key, v6)
			}
			if filtered := filterPublicLookupIPs(host, ips); len(filtered) > 0 {
				return filtered, nil
			}
			upstreamErr = fmt.Errorf("%w: filtered non-public IP for %s", resolver.ErrIPNotFound, host)
		} else {
			upstreamErr = err
		}
	}
	if cached := r.getCached(key); len(cached) > 0 {
		if !shouldSkipDoHFallback(ctx) && isPublicDomainHost(key) {
			r.triggerAsyncRefresh(key, false)
		}
		return cached, nil
	}
	if cachedV6 := r.getCachedV6(key); len(cachedV6) > 0 {
		if !shouldSkipDoHFallback(ctx) && isPublicDomainHost(key) {
			r.triggerAsyncRefresh(key, true)
		}
		return cachedV6, nil
	}
	if !shouldSkipDoHFallback(ctx) && isPublicDomainHost(key) {
		if r.dohQuery != nil {
			dohCtx, cancel := context.WithTimeout(withSkipDoHFallback(ctx), proxyHostDoHTotalTimeout)
			ips, err := r.dohQuery(dohCtx, key)
			cancel()
			if err == nil {
				if usable := usableProxyIPv4s(key, ips); len(usable) > 0 {
					r.storeCached(key, usable)
					return usable, nil
				}
			} else if upstreamErr == nil {
				upstreamErr = err
			}
		}
		if r.dohQueryV6 != nil {
			dohCtx, cancel := context.WithTimeout(withSkipDoHFallback(ctx), proxyHostDoHTotalTimeout)
			ips, err := r.dohQueryV6(dohCtx, key)
			cancel()
			if err == nil {
				if usable := usableProxyIPv6s(key, ips); len(usable) > 0 {
					r.storeCachedV6(key, usable)
					return usable, nil
				}
			} else if upstreamErr == nil {
				upstreamErr = err
			}
		}
	}
	if upstreamErr != nil {
		return nil, upstreamErr
	}
	return nil, fmt.Errorf("%w: %s", resolver.ErrIPNotFound, host)
}

func (r *resilientProxyHostResolver) getCached(key string) []netip.Addr {
	return getCachedAddrs(r, key, false)
}

func (r *resilientProxyHostResolver) getCachedV6(key string) []netip.Addr {
	return getCachedAddrs(r, key, true)
}

func getCachedAddrs(r *resilientProxyHostResolver, key string, ipv6 bool) []netip.Addr {
	if key == "" {
		return nil
	}
	r.mu.RLock()
	defer r.mu.RUnlock()
	stored := r.cache[key]
	if ipv6 {
		stored = r.cacheV6[key]
	}
	if len(stored) == 0 {
		return nil
	}
	out := make([]netip.Addr, len(stored))
	copy(out, stored)
	return out
}

func (r *resilientProxyHostResolver) storeCached(key string, ips []netip.Addr) {
	storeCachedAddrs(r, key, ips, false)
}

func (r *resilientProxyHostResolver) storeCachedV6(key string, ips []netip.Addr) {
	storeCachedAddrs(r, key, ips, true)
}

func evictOldestCacheEntry(entries map[string][]netip.Addr, timestamps map[string]time.Time) {
	var oldestKey string
	var oldestTime time.Time
	for k := range entries {
		ts := timestamps[k]
		if oldestKey == "" || ts.Before(oldestTime) {
			oldestKey = k
			oldestTime = ts
		}
	}
	if oldestKey != "" {
		delete(entries, oldestKey)
		delete(timestamps, oldestKey)
	}
}

func storeCachedAddrs(r *resilientProxyHostResolver, key string, ips []netip.Addr, ipv6 bool) {
	if !isPublicDomainHost(key) || len(ips) == 0 {
		return
	}
	copied := make([]netip.Addr, len(ips))
	copy(copied, ips)
	now := time.Now()

	r.mu.Lock()
	if ipv6 {
		if _, exists := r.cacheV6[key]; !exists && len(r.cacheV6) >= maxProxyHostCacheEntries {
			evictOldestCacheEntry(r.cacheV6, r.cacheV6At)
		}
		r.cacheV6[key] = copied
		r.cacheV6At[key] = now
	} else {
		if _, exists := r.cache[key]; !exists && len(r.cache) >= maxProxyHostCacheEntries {
			evictOldestCacheEntry(r.cache, r.cacheAt)
		}
		r.cache[key] = copied
		r.cacheAt[key] = now
	}
	if r.cachePath != "" {
		if r.persistWait != nil {
			r.persistWait.Stop()
		}
		r.persistWait = time.AfterFunc(proxyHostPersistDelay, r.flushCacheToDisk)
	}
	r.mu.Unlock()
}

func (r *resilientProxyHostResolver) triggerAsyncRefresh(key string, ipv6 bool) {
	queryFn := r.dohQuery
	refreshKey := key
	if ipv6 {
		queryFn = r.dohQueryV6
		refreshKey = "v6:" + key
	}
	if queryFn == nil || !isPublicDomainHost(key) {
		return
	}
	now := time.Now()
	r.mu.Lock()
	if prev, ok := r.lastRefresh[refreshKey]; ok && now.Sub(prev) < proxyHostRefreshMinSpacing {
		r.mu.Unlock()
		return
	}
	if len(r.lastRefresh) >= maxProxyHostCacheEntries*2 {
		clear(r.lastRefresh)
	}
	r.lastRefresh[refreshKey] = now
	r.mu.Unlock()

	safeGo("refreshProxyHostCache", func() {
		ctx, cancel := context.WithTimeout(withSkipDoHFallback(context.Background()), proxyHostDoHTotalTimeout)
		defer cancel()
		ips, err := queryFn(ctx, key)
		if err != nil {
			return
		}
		if ipv6 {
			if usable := usableProxyIPv6s(key, ips); len(usable) > 0 {
				r.storeCachedV6(key, usable)
			}
			return
		}
		if usable := usableProxyIPv4s(key, ips); len(usable) > 0 {
			r.storeCached(key, usable)
		}
	})
}

func (r *resilientProxyHostResolver) loadCacheFromDisk() {
	if r.cachePath == "" {
		return
	}
	buf, err := os.ReadFile(r.cachePath)
	if err != nil {
		return
	}
	var raw map[string][]string
	if err := json.Unmarshal(buf, &raw); err != nil {
		return
	}
	r.mu.Lock()
	defer r.mu.Unlock()
	now := time.Now()
	for host, values := range raw {
		key := normalizeHostKey(host)
		if !isPublicDomainHost(key) {
			continue
		}
		var parsed []netip.Addr
		for _, text := range values {
			if addr, parseErr := netip.ParseAddr(strings.TrimSpace(text)); parseErr == nil {
				parsed = append(parsed, addr)
			}
		}
		if usable := usableProxyIPv4s(key, parsed); len(usable) > 0 && len(r.cache) < maxProxyHostCacheEntries {
			r.cache[key] = usable
			r.cacheAt[key] = now
		}
		if usableV6 := usableProxyIPv6s(key, parsed); len(usableV6) > 0 && len(r.cacheV6) < maxProxyHostCacheEntries {
			r.cacheV6[key] = usableV6
			r.cacheV6At[key] = now
		}
	}
}

func (r *resilientProxyHostResolver) flushCacheToDisk() {
	if r.cachePath == "" {
		return
	}
	r.flushMu.Lock()
	defer r.flushMu.Unlock()
	r.mu.RLock()
	snapshot := make(map[string][]string, len(r.cache)+len(r.cacheV6))
	for host, addrs := range r.cache {
		list := make([]string, 0, len(addrs))
		for _, addr := range addrs {
			list = append(list, addr.String())
		}
		if len(list) > 0 {
			snapshot[host] = list
		}
	}
	for host, addrs := range r.cacheV6 {
		list := snapshot[host]
		for _, addr := range addrs {
			list = append(list, addr.String())
		}
		if len(list) > 0 {
			snapshot[host] = list
		}
	}
	r.mu.RUnlock()

	data, err := json.MarshalIndent(snapshot, "", "  ")
	if err != nil {
		return
	}
	_ = os.MkdirAll(filepath.Dir(r.cachePath), 0o700)
	tmp := r.cachePath + ".tmp"
	if err := os.WriteFile(tmp, data, 0o600); err != nil {
		return
	}
	if err := os.Rename(tmp, r.cachePath); err != nil {
		_ = os.WriteFile(r.cachePath, data, 0o600)
		_ = os.Remove(tmp)
	}
}

type dohJSONResponse struct {
	Answer []struct {
		Type int    `json:"type"`
		Data string `json:"data"`
	} `json:"Answer"`
}

type dohEndpointSpec struct {
	endpoint   string
	serverName string
}

func queryDoHOverDialer(ctx context.Context, host string, dialFn func(context.Context, string, string) (net.Conn, error)) ([]netip.Addr, error) {
	return queryDoHRecordOverDialer(ctx, "https://1.1.1.1/dns-query", "A", 1, host, dialFn)
}

func queryDoHRecordOverDialer(ctx context.Context, endpoint, qtype string, rrType int, host string, dialFn func(context.Context, string, string) (net.Conn, error)) ([]netip.Addr, error) {
	return queryDoHRecordWithServerName(ctx, endpoint, "cloudflare-dns.com", qtype, rrType, host, dialFn)
}

func queryDoHRecordWithServerName(ctx context.Context, endpoint, serverName, qtype string, rrType int, host string, dialFn func(context.Context, string, string) (net.Conn, error)) ([]netip.Addr, error) {
	tlsConfig, err := ca.GetTLSConfig(ca.Option{})
	if err != nil {
		return nil, err
	}
	tlsConfig.ServerName = serverName
	transport := &http.Transport{
		DialContext:         dialFn,
		TLSClientConfig:     tlsConfig,
		TLSHandshakeTimeout: proxyHostLookupTimeout,
		DisableKeepAlives:   true,
	}
	defer transport.CloseIdleConnections()

	target := endpoint + "?name=" + url.QueryEscape(host) + "&type=" + qtype
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, target, nil)
	if err != nil {
		return nil, err
	}
	if serverName != "" {
		req.Host = serverName
	}
	req.Header.Set("Accept", "application/dns-json")

	client := &http.Client{Transport: transport}
	resp, err := client.Do(req)
	if err != nil {
		return nil, err
	}
	defer func() {
		_ = resp.Body.Close()
	}()
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return nil, fmt.Errorf("doh http status %d", resp.StatusCode)
	}
	body, err := io.ReadAll(io.LimitReader(resp.Body, 64*1024))
	if err != nil {
		return nil, err
	}
	var payload dohJSONResponse
	if err := json.Unmarshal(body, &payload); err != nil {
		return nil, err
	}
	addrs := make([]netip.Addr, 0, len(payload.Answer))
	for _, ans := range payload.Answer {
		if ans.Type != rrType {
			continue
		}
		if ip, parseErr := netip.ParseAddr(strings.TrimSpace(ans.Data)); parseErr == nil {
			addrs = append(addrs, ip)
		}
	}
	if rrType == 28 {
		return usableProxyIPv6s(host, addrs), nil
	}
	return usableProxyIPv4s(host, addrs), nil
}

func queryDoHEndpoints(
	ctx context.Context,
	endpoints []dohEndpointSpec,
	qtype string,
	rrType int,
	host string,
	dialFn func(context.Context, string, string) (net.Conn, error),
) ([]netip.Addr, error) {
	var lastErr error
	for i, ep := range endpoints {
		if ctx.Err() != nil {
			break
		}
		attemptCtx := ctx
		var cancel context.CancelFunc
		if i == 0 && len(endpoints) > 1 {
			attemptCtx, cancel = context.WithTimeout(ctx, proxyHostDoHPrimaryTimeout)
		}
		ips, err := queryDoHRecordWithServerName(attemptCtx, ep.endpoint, ep.serverName, qtype, rrType, host, dialFn)
		if cancel != nil {
			cancel()
		}
		if err == nil && len(ips) > 0 {
			return ips, nil
		}
		if err != nil {
			lastErr = err
		}
	}
	if lastErr != nil {
		return nil, lastErr
	}
	return nil, fmt.Errorf("%w: %s", resolver.ErrIPNotFound, host)
}

func defaultDoHQueryIPv4(ctx context.Context, host string) ([]netip.Addr, error) {
	directCtx, cancel := context.WithTimeout(withSkipDoHFallback(ctx), proxyHostDoHTotalTimeout)
	defer cancel()
	return queryDoHEndpoints(
		directCtx,
		[]dohEndpointSpec{
			{endpoint: "https://1.1.1.1/dns-query", serverName: "cloudflare-dns.com"},
			{endpoint: "https://8.8.8.8/resolve", serverName: "dns.google"},
		},
		"A",
		1,
		host,
		func(dctx context.Context, network, address string) (net.Conn, error) {
			return dialer.DialContext(dctx, network, address)
		},
	)
}

func defaultDoHQueryIPv6(ctx context.Context, host string) ([]netip.Addr, error) {
	directCtx, cancel := context.WithTimeout(withSkipDoHFallback(ctx), proxyHostDoHTotalTimeout)
	defer cancel()
	return queryDoHEndpoints(
		directCtx,
		[]dohEndpointSpec{
			{endpoint: "https://[2606:4700:4700::1111]/dns-query", serverName: "cloudflare-dns.com"},
			{endpoint: "https://[2001:4860:4860::8888]/resolve", serverName: "dns.google"},
		},
		"AAAA",
		28,
		host,
		func(dctx context.Context, network, address string) (net.Conn, error) {
			return dialer.DialContext(dctx, network, address)
		},
	)
}

func ensureResilientProxyHostResolver() {
	proxyHostResolverMu.Lock()
	installed := activeProxyHostResolver != nil && resolver.ProxyServerHostResolver == activeProxyHostResolver
	proxyHostResolverMu.Unlock()
	if installed {
		return
	}
	installResilientProxyHostResolver()
}

func installResilientProxyHostResolver() {
	home := constant.Path.HomeDir()
	cachePath := ""
	if home != "" {
		cachePath = filepath.Join(home, proxyHostCacheFilename)
	}

	proxyHostResolverMu.Lock()
	defer proxyHostResolverMu.Unlock()
	base := unwrapProxyHostResolver(resolver.ProxyServerHostResolver)
	if activeProxyHostResolver == nil || activeProxyHostResolver.cachePath != cachePath {
		activeProxyHostResolver = newResilientProxyHostResolver(base, cachePath)
	} else {
		activeProxyHostResolver.mu.Lock()
		activeProxyHostResolver.base = base
		activeProxyHostResolver.mu.Unlock()
	}
	resolver.ProxyServerHostResolver = activeProxyHostResolver
}

func disableResilientProxyHostResolver() {
	proxyHostResolverMu.Lock()
	defer proxyHostResolverMu.Unlock()
	if activeProxyHostResolver != nil {
		activeProxyHostResolver.mu.Lock()
		if activeProxyHostResolver.persistWait != nil {
			activeProxyHostResolver.persistWait.Stop()
			activeProxyHostResolver.persistWait = nil
		}
		activeProxyHostResolver.base = nil
		activeProxyHostResolver.mu.Unlock()
		if resolver.ProxyServerHostResolver == activeProxyHostResolver {
			resolver.ProxyServerHostResolver = nil
		}
		activeProxyHostResolver = nil
	}
}

func extractProxyServerHosts() []string {
	seen := map[string]struct{}{}
	addHost := func(raw string) {
		trimmed := strings.TrimSpace(raw)
		if trimmed == "" {
			return
		}
		if host, port, err := net.SplitHostPort(trimmed); err == nil && port != "" {
			if _, portErr := strconv.Atoi(port); portErr == nil {
				trimmed = host
			}
		}
		key := normalizeHostKey(trimmed)
		if !isPublicDomainHost(key) {
			return
		}
		seen[key] = struct{}{}
	}

	for _, p := range tunnel.AllProxies() {
		addHost(p.Addr())
	}
	if raw, err := readRawConfig(runningConfigPath()); err == nil && raw != nil {
		for _, proxyMap := range raw.Proxy {
			if server, ok := proxyMap["server"].(string); ok {
				addHost(server)
			}
		}
	}

	hosts := make([]string, 0, len(seen))
	for host := range seen {
		hosts = append(hosts, host)
	}
	return hosts
}

func cancelPrewarmProxyServerHosts() {
	prewarmTimerMu.Lock()
	if prewarmTimer != nil {
		prewarmTimer.Stop()
		prewarmTimer = nil
	}
	cancel := prewarmCancel
	prewarmCancel = nil
	prewarmTimerMu.Unlock()
	if cancel != nil {
		cancel()
	}
}

func schedulePrewarmProxyServerHosts(delay time.Duration) {
	prewarmTimerMu.Lock()
	if prewarmTimer != nil {
		prewarmTimer.Stop()
	}
	if prewarmCancel != nil {
		prewarmCancel()
	}
	ctx, cancel := context.WithCancel(context.Background())
	prewarmCancel = cancel
	prewarmTimer = time.AfterFunc(delay, func() {
		prewarmProxyServerHosts(ctx)
	})
	prewarmTimerMu.Unlock()
}

func prewarmProxyServerHosts(parent context.Context) {
	if parent.Err() != nil || !isInit.Load() || !isRunning.Load() {
		return
	}
	hosts := extractProxyServerHosts()
	if len(hosts) == 0 {
		return
	}
	proxyHostResolverMu.Lock()
	r := activeProxyHostResolver
	proxyHostResolverMu.Unlock()
	if r == nil {
		return
	}

	jobs := make(chan string, len(hosts))
	for _, host := range hosts {
		jobs <- host
	}
	close(jobs)

	workers := min(proxyHostPrewarmConcurrency, len(hosts))
	var wg sync.WaitGroup
	for range workers {
		wg.Add(1)
		safeGo("prewarmProxyHost", func() {
			defer wg.Done()
			for host := range jobs {
				if parent.Err() != nil || !isRunning.Load() {
					return
				}
				ctx, cancel := context.WithTimeout(parent, 4*time.Second)
				_, err := r.LookupIPv4(ctx, host)
				cancel()
				if err != nil {
					log.Debugln("[DNS] proxy host prewarm %s: %v", host, err)
				}
			}
		})
	}
	wg.Wait()
}
