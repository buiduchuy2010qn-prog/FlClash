package core

import (
	"bytes"
	"context"
	"net/http"
	"testing"
	"time"
)

func TestRunSpeedtestRequestCapsBytesAndMeasuresSpeed(t *testing.T) {
	payload := bytes.Repeat([]byte("A"), 512*1024)
	server := probeServer(t, func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write(payload)
	})

	delayMs, bytesRead, durationMs, err := runSpeedtestRequest(
		context.Background(),
		nil,
		server.URL+"/1mb",
		262144,
	)
	if err != nil {
		t.Fatalf("runSpeedtestRequest unexpected error: %v", err)
	}
	if delayMs < 1 {
		t.Errorf("delayMs = %d, want >= 1", delayMs)
	}
	if bytesRead != 262144 {
		t.Errorf("bytesRead = %d, want 262144", bytesRead)
	}
	if durationMs < 1 {
		t.Errorf("durationMs = %d, want >= 1", durationMs)
	}
}

func TestRunSpeedtestRequestReturnsErrorOnHttpFailure(t *testing.T) {
	server := probeServer(t, func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusBadGateway)
	})

	_, _, _, err := runSpeedtestRequest(
		context.Background(),
		nil,
		server.URL,
		131072,
	)
	if err == nil {
		t.Fatal("expected error on 502 status, got nil")
	}
}

func TestHandleSpeedtestProxyUsesNamedProxyAndCapsDownload(t *testing.T) {
	payload := bytes.Repeat([]byte("B"), 512*1024)
	server := probeServer(t, func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write(payload)
	})
	withProbeProxies(t, "node-fast")

	res := handleSpeedtestProxy(SpeedtestParams{
		ProxyName: "node-fast",
		Url:       server.URL,
		MaxBytes:  131072,
		Timeout:   int64((5 * time.Second) / time.Millisecond),
	})
	if res.Error != "" {
		t.Fatalf("handleSpeedtestProxy error = %q, want empty", res.Error)
	}
	if res.Name != "node-fast" {
		t.Errorf("Name = %q, want node-fast", res.Name)
	}
	if res.Bytes != 131072 {
		t.Errorf("Bytes = %d, want 131072", res.Bytes)
	}
	if res.DelayMs < 1 || res.DurationMs < 1 || res.SpeedBps <= 0 {
		t.Errorf("unexpected timing/speed metrics: %+v", res)
	}
	if res.Quarantined {
		t.Errorf("Quarantined = true, want false")
	}
}

func TestDefaultSpeedtestSizeAndURL(t *testing.T) {
	if got := clampSpeedtestMaxBytes(0); got != 2*1024*1024 {
		t.Fatalf("clampSpeedtestMaxBytes(0) = %d, want %d", got, 2*1024*1024)
	}
	if got := clampSpeedtestMaxBytes(10 * 1024 * 1024); got != 4*1024*1024 {
		t.Fatalf("clampSpeedtestMaxBytes(10MB) = %d, want %d", got, 4*1024*1024)
	}
	if got := defaultSpeedtestURLForBytes(2 * 1024 * 1024); got != "https://speed.cloudflare.com/__down?bytes=2097152" {
		t.Fatalf("defaultSpeedtestURLForBytes(2MB) = %q, want 2097152 bytes URL", got)
	}
}
