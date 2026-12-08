package core

import (
	"errors"
	"fmt"
	"net"
	"net/http"
	"net/netip"
	"strconv"
	"strings"
	"sync"
	"time"
)

const pacPortSearchSpan = 11

var (
	pacMu        sync.Mutex
	pacServer    *http.Server
	pacListener  net.Listener
	pacPort      int
	pacMixedPort int
)

var pacDirectDomains = []string{
	"vietcombank.com.vn",
	"mbbank.com.vn",
	"techcombank.com.vn",
	"bidv.com.vn",
	"vietinbank.vn",
	"acb.com.vn",
	"vpbank.com.vn",
	"tpb.vn",
	"sacombank.com.vn",
	"agribank.com.vn",
	"shb.com.vn",
	"hdbank.com.vn",
	"ocb.com.vn",
	"vib.com.vn",
	"msb.com.vn",
	"lpbank.com.vn",
	"seabank.com.vn",
	"momo.vn",
	"zalopay.vn",
	"vnpay.vn",
	"napas.com.vn",
	"gov.vn",
	"vneid.gov.vn",
}

func isValidPacHostname(host string) bool {
	if host == "" || len(host) > 253 {
		return false
	}
	labels := strings.Split(host, ".")
	for _, label := range labels {
		if len(label) == 0 || len(label) > 63 {
			return false
		}
		for i := 0; i < len(label); i++ {
			c := label[i]
			isAlphaNum := (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')
			if isAlphaNum {
				continue
			}
			if c == '-' && i > 0 && i < len(label)-1 {
				continue
			}
			return false
		}
	}
	return true
}

func sanitizePacProxyHost(rawHost string) string {
	trimmed := strings.TrimSpace(rawHost)
	if trimmed == "" {
		return "127.0.0.1"
	}
	if strings.ContainsAny(trimmed, " \t\r\n\"'`;/\\") {
		return "127.0.0.1"
	}
	host := trimmed
	if parsedHost, _, err := net.SplitHostPort(trimmed); err == nil {
		host = parsedHost
	} else {
		host = strings.TrimSuffix(strings.TrimPrefix(host, "["), "]")
	}
	if host == "" {
		return "127.0.0.1"
	}
	if addr, err := netip.ParseAddr(host); err == nil {
		unmapped := addr.Unmap()
		if unmapped.IsUnspecified() {
			return "127.0.0.1"
		}
		return unmapped.String()
	}
	host = strings.TrimSuffix(host, ".")
	if isValidPacHostname(host) {
		return host
	}
	return "127.0.0.1"
}

func buildPacScript(proxyHost string, mixedPort int) string {
	if mixedPort <= 0 || mixedPort > 65535 {
		return "function FindProxyForURL(url, host) {\n  return \"DIRECT\";\n}\n"
	}
	safeHost := sanitizePacProxyHost(proxyHost)
	proxyEndpoint := net.JoinHostPort(safeHost, strconv.Itoa(mixedPort))

	var b strings.Builder
	b.WriteString("function _endsWith(str, suffix) {\n")
	b.WriteString("  return str.length >= suffix.length && str.substring(str.length - suffix.length) === suffix;\n")
	b.WriteString("}\n\n")
	b.WriteString("function _matchDomain(host, domain) {\n")
	b.WriteString("  return host === domain || dnsDomainIs(host, \".\" + domain);\n")
	b.WriteString("}\n\n")
	b.WriteString("function FindProxyForURL(url, host) {\n")
	b.WriteString("  var h = (host || \"\").toLowerCase();\n")
	b.WriteString("  if (h.length > 0 && h.charAt(h.length - 1) === \".\") {\n")
	b.WriteString("    h = h.substring(0, h.length - 1);\n")
	b.WriteString("  }\n")
	b.WriteString("  if (h === \"\" || isPlainHostName(h) || h === \"localhost\" || _endsWith(h, \".local\") || _endsWith(h, \".lan\") || _endsWith(h, \".home.arpa\")) {\n")
	b.WriteString("    return \"DIRECT\";\n")
	b.WriteString("  }\n")
	b.WriteString("  if (/^\\d{1,3}(\\.\\d{1,3}){3}$/.test(h)) {\n")
	b.WriteString("    if (isInNet(h, \"10.0.0.0\", \"255.0.0.0\") ||\n")
	b.WriteString("        isInNet(h, \"172.16.0.0\", \"255.240.0.0\") ||\n")
	b.WriteString("        isInNet(h, \"192.168.0.0\", \"255.255.0.0\") ||\n")
	b.WriteString("        isInNet(h, \"127.0.0.0\", \"255.0.0.0\") ||\n")
	b.WriteString("        isInNet(h, \"169.254.0.0\", \"255.255.0.0\")) {\n")
	b.WriteString("      return \"DIRECT\";\n")
	b.WriteString("    }\n")
	b.WriteString("  }\n")
	b.WriteString("  var directDomains = [\n")
	for i, domain := range pacDirectDomains {
		if i > 0 {
			b.WriteString(",\n")
		}
		fmt.Fprintf(&b, "    %q", domain)
	}
	b.WriteString("\n  ];\n")
	b.WriteString("  for (var i = 0; i < directDomains.length; i++) {\n")
	b.WriteString("    if (_matchDomain(h, directDomains[i])) {\n")
	b.WriteString("      return \"DIRECT\";\n")
	b.WriteString("    }\n")
	b.WriteString("  }\n")
	fmt.Fprintf(&b, "  return \"PROXY %s; DIRECT\";\n", proxyEndpoint)
	b.WriteString("}\n")
	return b.String()
}

func stopPacServerLocked() {
	if pacServer != nil {
		_ = pacServer.Close()
		pacServer = nil
	}
	if pacListener != nil {
		_ = pacListener.Close()
		pacListener = nil
	}
	pacPort = 0
	pacMixedPort = 0
}

func stopPacServer() {
	pacMu.Lock()
	defer pacMu.Unlock()
	stopPacServerLocked()
}

func listenPacSocket(mixedPort int) (net.Listener, error) {
	for offset := 2; offset < 2+pacPortSearchSpan; offset++ {
		candidate := mixedPort + offset
		if candidate > 65535 {
			break
		}
		if ln, err := net.Listen("tcp", fmt.Sprintf(":%d", candidate)); err == nil {
			return ln, nil
		}
	}
	return net.Listen("tcp", ":0")
}

func reconcilePacServer(allowLan bool, mixedPort int) {
	pacMu.Lock()
	defer pacMu.Unlock()

	if !allowLan || mixedPort <= 0 {
		stopPacServerLocked()
		return
	}
	if pacListener != nil && pacServer != nil && pacMixedPort == mixedPort {
		return
	}
	stopPacServerLocked()

	ln, err := listenPacSocket(mixedPort)
	if err != nil {
		logError("pac server listen error: %v", err)
		return
	}
	tcpAddr, ok := ln.Addr().(*net.TCPAddr)
	if !ok || tcpAddr.Port <= 0 {
		_ = ln.Close()
		return
	}

	targetMixedPort := mixedPort
	mux := http.NewServeMux()
	handlePac := func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodGet && r.Method != http.MethodHead {
			http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
			return
		}
		script := buildPacScript(r.Host, targetMixedPort)
		w.Header().Set("Content-Type", "application/x-ns-proxy-autoconfig; charset=utf-8")
		w.Header().Set("Cache-Control", "no-store")
		w.Header().Set("X-Content-Type-Options", "nosniff")
		w.WriteHeader(http.StatusOK)
		if r.Method == http.MethodGet {
			_, _ = w.Write([]byte(script))
		}
	}
	mux.HandleFunc("/proxy.pac", handlePac)
	mux.HandleFunc("/wpad.dat", handlePac)

	srv := &http.Server{
		Handler:           mux,
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       10 * time.Second,
		WriteTimeout:      5 * time.Second,
		IdleTimeout:       30 * time.Second,
	}
	pacListener = ln
	pacServer = srv
	pacPort = tcpAddr.Port
	pacMixedPort = targetMixedPort

	go func() {
		if serveErr := srv.Serve(ln); serveErr != nil && !errors.Is(serveErr, http.ErrServerClosed) {
			logError("pac server error: %v", serveErr)
		}
		pacMu.Lock()
		if pacServer == srv {
			pacServer = nil
			pacListener = nil
			pacPort = 0
			pacMixedPort = 0
		}
		pacMu.Unlock()
	}()
}

func handleGetPacPort() int {
	pacMu.Lock()
	defer pacMu.Unlock()
	return pacPort
}
