package core

import (
	"context"
	"fmt"
	"io"
	"net"
	"time"

	"github.com/metacubex/http"
	"github.com/metacubex/mihomo/component/ca"
)

const (
	fallbackSpeedtestURL        = "https://cachefly.cachefly.net/10mb.test"
	defaultSpeedtestMaxBytes    = 2 * 1024 * 1024
	minSpeedtestMaxBytes        = 64 * 1024
	maxSpeedtestMaxBytes        = 4 * 1024 * 1024
	defaultSpeedtestTimeout     = 12 * time.Second
	minMeaningfulSpeedtestBytes = 4096
)

func defaultSpeedtestURLForBytes(maxBytes int64) string {
	return fmt.Sprintf("https://speed.cloudflare.com/__down?bytes=%d", maxBytes)
}

func clampSpeedtestMaxBytes(requested int64) int64 {
	if requested <= 0 {
		return defaultSpeedtestMaxBytes
	}
	if requested < minSpeedtestMaxBytes {
		return minSpeedtestMaxBytes
	}
	if requested > maxSpeedtestMaxBytes {
		return maxSpeedtestMaxBytes
	}
	return requested
}

type dialContextFn func(ctx context.Context, network, address string) (net.Conn, error)

func runSpeedtestRequest(
	ctx context.Context,
	dialCtx dialContextFn,
	targetURL string,
	maxBytes int64,
) (delayMs int64, bytesRead int64, durationMs int64, err error) {
	tlsConfig, err := ca.GetTLSConfig(ca.Option{})
	if err != nil {
		return 0, 0, 0, err
	}
	transport := &http.Transport{
		TLSClientConfig:       tlsConfig,
		DisableCompression:    true,
		TLSHandshakeTimeout:   defaultSpeedtestTimeout,
		ResponseHeaderTimeout: defaultSpeedtestTimeout,
		MaxIdleConns:          1,
	}
	if dialCtx != nil {
		transport.DialContext = dialCtx
	}
	defer transport.CloseIdleConnections()

	client := &http.Client{Transport: transport}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, targetURL, nil)
	if err != nil {
		return 0, 0, 0, err
	}
	req.Header.Set("User-Agent", "FlClash-Speedtest/1.0")
	req.Header.Set("Cache-Control", "no-store")

	ttfbStart := time.Now()
	resp, err := client.Do(req)
	if err != nil {
		return 0, 0, 0, err
	}
	delayMs = max(1, time.Since(ttfbStart).Milliseconds())
	defer func() {
		_ = resp.Body.Close()
	}()

	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return delayMs, 0, 0, fmt.Errorf("unexpected status %d", resp.StatusCode)
	}

	downloadStart := time.Now()
	bytesRead, copyErr := io.Copy(io.Discard, io.LimitReader(resp.Body, maxBytes))
	durationMs = max(1, time.Since(downloadStart).Milliseconds())
	if copyErr != nil && bytesRead < minMeaningfulSpeedtestBytes {
		return delayMs, bytesRead, durationMs, copyErr
	}
	return delayMs, bytesRead, durationMs, nil
}

func handleSpeedtestProxy(params SpeedtestParams) SpeedtestResult {
	quarantined := isNodeQuarantined(params.ProxyName, time.Now())
	res := SpeedtestResult{
		Name:        params.ProxyName,
		Quarantined: quarantined,
	}

	proxy := lookupProxy(params.ProxyName)
	if proxy == nil {
		res.Error = fmt.Sprintf("proxy %q is not part of the applied config", params.ProxyName)
		return res
	}

	maxBytes := clampSpeedtestMaxBytes(params.MaxBytes)
	timeout := timeoutFromMillis(params.Timeout, defaultSpeedtestTimeout)
	targetURL := params.Url
	if targetURL == "" {
		targetURL = defaultSpeedtestURLForBytes(maxBytes)
	}

	dialer := &probeDialer{proxy: proxy}
	ctx, cancel := context.WithTimeout(context.Background(), timeout)
	defer cancel()

	delayMs, bytesRead, durationMs, err := runSpeedtestRequest(ctx, dialer.dial, targetURL, maxBytes)
	if params.Url == "" && (err != nil || bytesRead < minMeaningfulSpeedtestBytes) {
		retryCtx, retryCancel := context.WithTimeout(context.Background(), timeout)
		defer retryCancel()
		retryDialer := &probeDialer{proxy: proxy}
		rDelay, rBytes, rDur, rErr := runSpeedtestRequest(retryCtx, retryDialer.dial, fallbackSpeedtestURL, maxBytes)
		if rErr == nil && rBytes >= minMeaningfulSpeedtestBytes {
			delayMs, bytesRead, durationMs, err = rDelay, rBytes, rDur, nil
		}
	}

	res.DelayMs = delayMs
	res.Bytes = bytesRead
	res.DurationMs = durationMs
	if err != nil {
		res.Error = err.Error()
		return res
	}
	if durationMs > 0 && bytesRead > 0 {
		res.SpeedBps = (bytesRead * 1000) / durationMs
	}
	return res
}
