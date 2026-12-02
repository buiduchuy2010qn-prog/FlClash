package core

import (
	"fmt"
	"io"
	"net/http"
	"strings"
	"testing"
)

func TestSanitizePacProxyHost(t *testing.T) {
	cases := []struct {
		in   string
		want string
	}{
		{"192.168.43.1", "192.168.43.1"},
		{"192.168.43.1:7892", "192.168.43.1"},
		{"[::1]:7892", "::1"},
		{"fd00::1", "fd00::1"},
		{"hotspot.local", "hotspot.local"},
		{"0.0.0.0:7892", "127.0.0.1"},
		{"[::]:7892", "127.0.0.1"},
		{"evil.com\";alert(1)//", "127.0.0.1"},
		{"192.168.1.1\nreturn DIRECT", "127.0.0.1"},
		{"", "127.0.0.1"},
	}
	for _, tc := range cases {
		if got := sanitizePacProxyHost(tc.in); got != tc.want {
			t.Errorf("sanitizePacProxyHost(%q) = %q, want %q", tc.in, got, tc.want)
		}
	}
}

func TestBuildPacScriptIncludesBankBypassAndEndpoint(t *testing.T) {
	script := buildPacScript("192.168.43.1:7892", 7890)
	for _, want := range []string{
		"function FindProxyForURL(url, host)",
		"vietcombank.com.vn",
		"mbbank.com.vn",
		"vneid.gov.vn",
		"isInNet(h, \"192.168.0.0\", \"255.255.0.0\")",
		"PROXY 192.168.43.1:7890; DIRECT",
	} {
		if !strings.Contains(script, want) {
			t.Errorf("PAC script missing %q:\n%s", want, script)
		}
	}

	ipv6Script := buildPacScript("[fd00::1]:7892", 7890)
	if !strings.Contains(ipv6Script, "PROXY [fd00::1]:7890; DIRECT") {
		t.Errorf("IPv6 PAC script missing bracketed endpoint:\n%s", ipv6Script)
	}
}

func TestReconcilePacServerServesAndStopsCleanly(t *testing.T) {
	t.Cleanup(stopPacServer)

	reconcilePacServer(true, 17890)
	port := handleGetPacPort()
	if port <= 0 {
		t.Fatalf("handleGetPacPort() = %d, want > 0", port)
	}

	pacURL := fmt.Sprintf("http://127.0.0.1:%d/proxy.pac", port)
	resp, err := http.Get(pacURL)
	if err != nil {
		t.Fatalf("GET %s failed: %v", pacURL, err)
	}
	defer func() { _ = resp.Body.Close() }()
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("GET %s status = %d, want 200", pacURL, resp.StatusCode)
	}
	if ct := resp.Header.Get("Content-Type"); !strings.Contains(ct, "application/x-ns-proxy-autoconfig") {
		t.Errorf("Content-Type = %q, want x-ns-proxy-autoconfig", ct)
	}
	bodyBytes, err := io.ReadAll(resp.Body)
	if err != nil {
		t.Fatalf("read body failed: %v", err)
	}
	body := string(bodyBytes)
	if !strings.Contains(body, "PROXY 127.0.0.1:17890; DIRECT") {
		t.Errorf("PAC body missing expected endpoint:\n%s", body)
	}

	otherResp, err := http.Get(fmt.Sprintf("http://127.0.0.1:%d/other", port))
	if err != nil {
		t.Fatalf("GET /other failed: %v", err)
	}
	_ = otherResp.Body.Close()
	if otherResp.StatusCode != http.StatusNotFound {
		t.Errorf("GET /other status = %d, want 404", otherResp.StatusCode)
	}

	reconcilePacServer(false, 17890)
	if stoppedPort := handleGetPacPort(); stoppedPort != 0 {
		t.Fatalf("after stop, handleGetPacPort() = %d, want 0", stoppedPort)
	}
	if closedResp, err := http.Get(pacURL); err == nil {
		_ = closedResp.Body.Close()
		t.Fatalf("expected stopped PAC server to refuse connections, got %d", closedResp.StatusCode)
	}
}
