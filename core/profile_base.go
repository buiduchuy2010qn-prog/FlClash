package core

import (
	"bufio"
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"net/netip"
	"os"
	"path/filepath"
	"regexp"
	"runtime"
	"strconv"
	"strings"

	"github.com/metacubex/mihomo/common/utils"
	"github.com/metacubex/mihomo/component/age"
	"github.com/metacubex/mihomo/config"
	"go.yaml.in/yaml/v3"
)

// What makes a profile large stays in the Core; the overlay the host sends
// back replaces every other section.
var profileBaseSections = []string{"proxies", "proxy-groups", "sub-rules"}

func handleGetProfileBase(params PathParams) (*ProfileBase, error) {
	defer scheduleLoadMemoryRelease()
	buf, err := os.ReadFile(params.Path)
	if err != nil {
		return nil, err
	}
	digest := sha256.Sum256(buf)
	raw, err := unmarshalRawConfig(buf)
	if err != nil {
		return nil, err
	}
	base := &ProfileBase{
		Digest:      hex.EncodeToString(digest[:]),
		MatchRules:  []string{},
		Proxies:     len(raw.Proxy),
		ProxyGroups: len(raw.ProxyGroup),
		Rules:       len(raw.Rule),
	}
	for _, rule := range raw.Rule {
		if isMatchRule(rule) {
			base.MatchRules = append(base.MatchRules, rule)
		}
	}
	raw.Proxy, raw.ProxyGroup, raw.Rule, raw.SubRules = nil, nil, nil, nil
	base.Config = raw
	return base, nil
}

func handleGetProfileOutbounds(params PathParams) (*ProfileOutbounds, error) {
	defer scheduleLoadMemoryRelease()
	buf, err := os.ReadFile(params.Path)
	if err != nil {
		return nil, err
	}
	raw, err := unmarshalRawConfig(buf)
	if err != nil {
		return nil, err
	}
	return &ProfileOutbounds{Proxies: outboundsOf(raw.Proxy), ProxyGroups: outboundsOf(raw.ProxyGroup)}, nil
}

func outboundsOf(mappings []map[string]any) []ProfileOutbound {
	outbounds := make([]ProfileOutbound, 0, len(mappings))
	for _, mapping := range mappings {
		name, _ := mapping["name"].(string)
		kind, _ := mapping["type"].(string)
		outbounds = append(outbounds, ProfileOutbound{Name: name, Type: kind})
	}
	return outbounds
}

// The merged config goes to the spill directory, so the host reads it as text
// and never decodes it.
func handleBuildProfile(base *SetupBase) (string, error) {
	defer scheduleLoadMemoryRelease()
	document, err := mergeProfileBase(base)
	if err != nil {
		return "", err
	}
	dir, err := makeSpilledResponseDir()
	if err != nil {
		return "", err
	}
	path, err := writeDocumentFile(dir, "*.yaml", document)
	if err != nil {
		return "", err
	}
	scheduleReclaimOwnership()
	return path, nil
}

// Mirrors Rule.parse in Dart, which reads the type from the first field.
func isMatchRule(rule string) bool {
	kind, _, _ := strings.Cut(rule, ",")
	return strings.EqualFold(strings.TrimSpace(kind), "MATCH")
}

var isAndroidRuntime = runtime.GOOS == "android"

func boolNode(value bool) *yaml.Node {
	v := "false"
	if value {
		v = "true"
	}
	return &yaml.Node{Kind: yaml.ScalarNode, Tag: "!!bool", Value: v}
}

func strNode(value string) *yaml.Node {
	return &yaml.Node{Kind: yaml.ScalarNode, Tag: "!!str", Value: value}
}

func isExplicitBool(node *yaml.Node, want bool) bool {
	resolved := resolveAlias(node)
	if resolved == nil || resolved.Kind != yaml.ScalarNode {
		return false
	}
	target := "false"
	if want {
		target = "true"
	}
	return strings.EqualFold(strings.TrimSpace(resolved.Value), target)
}

const (
	maxTemplateBrutalCapBps    = 300 * 1000 * 1000 / 8
	defaultGrpcPingIntervalSec = 25
	quicInitStreamRecvWin      = 8 * 1024 * 1024
	quicMaxStreamRecvWin       = 16 * 1024 * 1024
	quicInitConnRecvWin        = 24 * 1024 * 1024
	quicMaxConnRecvWin         = 48 * 1024 * 1024
)

func ensureIntDefaults(item *yaml.Node, defaults []struct {
	key string
	val int
}) {
	for _, entry := range defaults {
		if mappingValue(item, entry.key) == nil {
			setMappingValue(item, entry.key, intNode(entry.val))
		}
	}
}

func optimizeProxyNodes(root *yaml.Node) {
	proxiesNode := resolveAlias(mappingValue(root, "proxies"))
	if proxiesNode == nil || proxiesNode.Kind != yaml.SequenceNode {
		return
	}
	hy2Windows := []struct {
		key string
		val int
	}{
		{"initial-stream-receive-window", quicInitStreamRecvWin},
		{"max-stream-receive-window", quicMaxStreamRecvWin},
		{"initial-connection-receive-window", quicInitConnRecvWin},
		{"max-connection-receive-window", quicMaxConnRecvWin},
	}
	tuicWindows := []struct {
		key string
		val int
	}{
		{"recv-window-conn", quicMaxStreamRecvWin},
		{"recv-window", quicMaxConnRecvWin},
	}
	allowIPv6 := isExplicitBool(mappingValue(root, "ipv6"), true)
	for _, node := range proxiesNode.Content {
		item := resolveAlias(node)
		if item == nil || item.Kind != yaml.MappingNode {
			continue
		}
		typeNode := resolveAlias(mappingValue(item, "type"))
		if typeNode == nil || typeNode.Kind != yaml.ScalarNode {
			continue
		}
		proxyType := strings.ToLower(strings.TrimSpace(typeNode.Value))
		switch proxyType {
		case "vless", "vmess", "trojan", "ss":
			if mappingValue(item, "udp") == nil {
				setMappingValue(item, "udp", boolNode(true))
			}
			if (proxyType == "vless" || proxyType == "vmess") &&
				mappingValue(item, "packet-encoding") == nil &&
				!isExplicitBool(mappingValue(item, "udp"), false) {
				setMappingValue(item, "packet-encoding", strNode("xudp"))
			}
			if proxyType != "ss" && isExplicitBool(mappingValue(item, "tls"), true) {
				fpNode := resolveAlias(mappingValue(item, "client-fingerprint"))
				if fpNode == nil || fpNode.Kind != yaml.ScalarNode || strings.TrimSpace(fpNode.Value) == "" {
					defaultFP := "chrome120"
					if mappingValue(item, "reality-opts") != nil {
						defaultFP = "chrome"
					}
					setMappingValue(item, "client-fingerprint", strNode(defaultFP))
				}
			}
			if proxyType != "ss" && strings.EqualFold(scalarString(item, "network"), "grpc") {
				if grpcOpts := ensureChildMapping(item, "grpc-opts"); grpcOpts != nil {
					if ping, ok := scalarInt(grpcOpts, "ping-interval"); !ok || ping <= 0 {
						setMappingValue(grpcOpts, "ping-interval", intNode(defaultGrpcPingIntervalSec))
					}
				}
			}
		case "hysteria2":
			upBps := utils.StringToBps(scalarString(item, "up"))
			downBps := utils.StringToBps(scalarString(item, "down"))
			if (upBps > 0 && upBps <= maxTemplateBrutalCapBps) ||
				(downBps > 0 && downBps <= maxTemplateBrutalCapBps) {
				deleteMappingKey(item, "up")
				deleteMappingKey(item, "down")
			}
			ensureIntDefaults(item, hy2Windows)
		case "tuic":
			ensureIntDefaults(item, tuicWindows)
		}
		server := scalarString(item, "server")
		isIPv6Addr := false
		if addr, err := netip.ParseAddr(server); err == nil && addr.Is6() {
			isIPv6Addr = true
		}
		if !allowIPv6 && !isIPv6Addr && mappingValue(item, "ip-version") == nil {
			setMappingValue(item, "ip-version", strNode("ipv4"))
		}
	}
}

func ensureSystemDNSNode(dnsNode *yaml.Node, key string) {
	existing := resolveAlias(mappingValue(dnsNode, key))
	if existing == nil || isNull(existing) || existing.Kind != yaml.SequenceNode {
		setMappingValue(dnsNode, key, &yaml.Node{
			Kind:    yaml.SequenceNode,
			Tag:     "!!seq",
			Content: []*yaml.Node{strNode("system")},
		})
		return
	}
	for _, item := range existing.Content {
		resolved := resolveAlias(item)
		if resolved == nil || resolved.Kind != yaml.ScalarNode {
			continue
		}
		val := strings.TrimSpace(resolved.Value)
		if val == "system" || val == "system://" {
			return
		}
	}
	content := make([]*yaml.Node, 0, len(existing.Content)+1)
	content = append(content, strNode("system"))
	content = append(content, existing.Content...)
	setMappingValue(dnsNode, key, &yaml.Node{
		Kind:    yaml.SequenceNode,
		Tag:     "!!seq",
		Content: content,
	})
}

func walkParenthesizedRules(expr string, visit func(string) bool) bool {
	depth := 0
	start := -1
	for i := 0; i < len(expr); i++ {
		switch expr[i] {
		case '(':
			if depth == 0 {
				start = i + 1
			}
			depth++
		case ')':
			if depth == 0 {
				continue
			}
			depth--
			if depth == 0 && start >= 0 {
				inner := strings.TrimSpace(expr[start:i])
				start = -1
				if strings.HasPrefix(inner, "(") {
					if walkParenthesizedRules(inner, visit) {
						return true
					}
				} else if inner != "" && visit(inner) {
					return true
				}
			}
		}
	}
	return false
}

func visitRuleParts(rule string, fn func(kind, payload string) bool) bool {
	kind, rest, found := strings.Cut(strings.TrimSpace(rule), ",")
	if !found && kind == "" {
		return false
	}
	kind = strings.ToUpper(strings.TrimSpace(kind))
	switch kind {
	case "AND", "OR", "NOT", "SUB-RULE":
		return walkParenthesizedRules(rest, func(sub string) bool {
			return visitRuleParts(sub, fn)
		})
	default:
		payload, _, _ := strings.Cut(rest, ",")
		return fn(kind, strings.TrimSpace(payload))
	}
}

func ruleUsesProcess(rule string) bool {
	return visitRuleParts(rule, func(kind, _ string) bool {
		return kind == "UID" || strings.HasPrefix(kind, "PROCESS-")
	})
}

func seqHasProcessRule(seq *yaml.Node) bool {
	if seq == nil || seq.Kind != yaml.SequenceNode {
		return false
	}
	for _, item := range seq.Content {
		resolved := resolveAlias(item)
		if resolved != nil && resolved.Kind == yaml.ScalarNode && ruleUsesProcess(resolved.Value) {
			return true
		}
	}
	return false
}

func documentHasProcessRule(root *yaml.Node) bool {
	if seqHasProcessRule(resolveAlias(mappingValue(root, "rules"))) {
		return true
	}
	subRules := resolveAlias(mappingValue(root, "sub-rules"))
	if subRules != nil && subRules.Kind == yaml.MappingNode {
		for i := 0; i+1 < len(subRules.Content); i += 2 {
			if seqHasProcessRule(resolveAlias(subRules.Content[i+1])) {
				return true
			}
		}
	}
	return false
}

var androidDoTHosts = []struct {
	host string
	ips  []string
}{
	{"1dot1dot1dot1.cloudflare-dns.com", []string{"1.1.1.1", "1.0.0.1"}},
	{"one.one.one.one", []string{"1.1.1.1", "1.0.0.1"}},
	{"dns.cloudflare.com", []string{"1.1.1.1", "1.0.0.1"}},
	{"dns.google", []string{"8.8.8.8", "8.8.4.4"}},
	{"dns.google.com", []string{"8.8.8.8", "8.8.4.4"}},
	{"dns.quad9.net", []string{"9.9.9.9", "149.112.112.112"}},
	{"dns.adguard-dns.com", []string{"94.140.14.14", "94.140.15.15"}},
	{"dns.adguard.com", []string{"94.140.14.14", "94.140.15.15"}},
	{"dns.alidns.com", []string{"223.5.5.5", "223.6.6.6"}},
	{"common.dot.dns.yandex.net", []string{"77.88.8.8", "77.88.8.1"}},
}

var androidFakeIPBypass = []string{
	"+.lan",
	"+.local",
	"localhost",
	"+.localhost",
	"1dot1dot1dot1.cloudflare-dns.com",
	"one.one.one.one",
	"dns.cloudflare.com",
	"dns.google",
	"dns.google.com",
	"dns.quad9.net",
	"dns.adguard-dns.com",
	"dns.adguard.com",
	"dns.alidns.com",
	"common.dot.dns.yandex.net",
	"dns.nextdns.io",
	"*.dns.nextdns.io",
	"connectivitycheck.gstatic.com",
	"connectivitycheck.android.com",
	"www.gstatic.com",
	"captive.apple.com",
	"+.captive.apple.com",
	"connectivitycheck.platform.hicloud.com",
	"msftconnecttest.com",
	"+.msftconnecttest.com",
	"msftncsi.com",
	"+.msftncsi.com",
	"connect.rom.miui.com",
	"lens.l.google.com",
	"clients1.google.com",
	"clients3.google.com",
	"android.clients.google.com",
	"mtalk.google.com",
	"mtalk4.google.com",
	"mtalk-staging.google.com",
	"mtalk-dev.google.com",
	"*.mtalk.google.com",
	"alt1-mtalk.google.com",
	"alt2-mtalk.google.com",
	"alt3-mtalk.google.com",
	"alt4-mtalk.google.com",
	"alt5-mtalk.google.com",
	"alt6-mtalk.google.com",
	"alt7-mtalk.google.com",
	"alt8-mtalk.google.com",
	"fcm.googleapis.com",
	"fcmregistrations.googleapis.com",
	"firebaseinstallations.googleapis.com",
	"gcm-http.googleapis.com",
	"+.push.samsungosp.com",
	"+.spp.samsung.com",
	"push.apple.com",
	"+.push.apple.com",
	"courier-push-apple.com.akadns.net",
	"+.push-apple.com.akadns.net",
	"+.ess.apple.com",
	"time.apple.com",
	"+.time.apple.com",
	"edge-mqtt.facebook.com",
	"+.mqtt-mini.facebook.com",
	"+.mqtt.facebook.com",
	"mqtt.c10r.facebook.com",
	"+.push.zaloapp.com",
	"onesignal.com",
	"+.onesignal.com",
	"*.ntp.org",
	"time.*.com",
	"time.android.com",
	"time.google.com",
	"stun.*.*",
	"stun.*.*.*",
	"+.stun.*.*",
	"+.stun.*.*.*",
	"+.stun.*.*.*.*",
	"+.turn.*.*",
}

var androidTCPDNSResolvers = []string{
	"tcp://1.1.1.1:53",
	"tcp://8.8.8.8:53",
	"https://1.1.1.1/dns-query",
	"https://8.8.8.8/dns-query",
}

func isLegacyAndroidNameserver(raw string) bool {
	switch strings.ToLower(strings.TrimSpace(raw)) {
	case "system", "system://",
		"1.1.1.1", "1.1.1.1:53", "udp://1.1.1.1", "udp://1.1.1.1:53",
		"8.8.8.8", "8.8.8.8:53", "udp://8.8.8.8", "udp://8.8.8.8:53":
		return true
	default:
		return false
	}
}

func optimizeConfigDocument(document, profile *yaml.Node) {
	root, err := documentMapping(document)
	if err != nil {
		return
	}
	defaultsSource := profile
	if defaultsSource == nil {
		defaultsSource = root
	}
	if mappingValue(defaultsSource, "unified-delay") == nil {
		setMappingValue(root, "unified-delay", boolNode(true))
	}
	if isAndroidRuntime {
		setMappingValue(root, "tcp-concurrent", boolNode(false))
		if mappingValue(defaultsSource, "ipv6") == nil {
			setMappingValue(root, "ipv6", boolNode(false))
		}
	} else if mappingValue(defaultsSource, "tcp-concurrent") == nil {
		setMappingValue(root, "tcp-concurrent", boolNode(false))
	}
	sanitizeUntrustedHosts(root)
	optimizeProxyNodes(root)
	optimizeProxyProviders(root)
	optimizeProxyGroups(root)
	if isWindowsHostRuntime() {
		ensureAndroidHosts(root)
		ensureAndroidProfilePersistence(root)
	}
	if !isAndroidRuntime {
		return
	}
	ensureAndroidHosts(root)
	ensureAndroidProfilePersistence(root)
	ensureAndroidSniffer(root)
	if dnsNode := resolveAlias(mappingValue(root, "dns")); dnsNode != nil && dnsNode.Kind == yaml.MappingNode {
		ensureAndroidDNSDefaults(dnsNode)
	}
	if !documentHasProcessRule(root) {
		if modeNode := resolveAlias(mappingValue(root, "find-process-mode")); modeNode == nil || !strings.EqualFold(strings.TrimSpace(modeNode.Value), "always") {
			setMappingValue(root, "find-process-mode", strNode("off"))
		}
	}
}

func ensureChildMapping(parent *yaml.Node, key string) *yaml.Node {
	existing := resolveAlias(mappingValue(parent, key))
	if existing != nil && !isNull(existing) {
		if existing.Kind == yaml.MappingNode {
			return existing
		}
		return nil
	}
	node := &yaml.Node{Kind: yaml.MappingNode, Tag: "!!map"}
	setMappingValue(parent, key, node)
	return node
}

func ensureSequenceStrings(parent *yaml.Node, key string, additions ...string) {
	existing := resolveAlias(mappingValue(parent, key))
	if existing == nil || isNull(existing) {
		existing = &yaml.Node{Kind: yaml.SequenceNode, Tag: "!!seq"}
		setMappingValue(parent, key, existing)
	}
	if existing.Kind != yaml.SequenceNode {
		return
	}
	seen := make(map[string]struct{}, len(existing.Content))
	for _, item := range existing.Content {
		if resolved := resolveAlias(item); resolved != nil && resolved.Kind == yaml.ScalarNode {
			seen[resolved.Value] = struct{}{}
		}
	}
	for _, entry := range additions {
		if _, exists := seen[entry]; exists {
			continue
		}
		existing.Content = append(existing.Content, strNode(entry))
		seen[entry] = struct{}{}
	}
}

var dummyProxyNamePattern = regexp.MustCompile(`(?i)(剩余流量|套餐到期|距离下次重置|官网|群组|频道|traffic\s*[:：]|expire\s*[:：]|dung\s*lượng\s*[:：]|hạn\s*dùng\s*[:：])`)

var sensitiveHostKeywords = []string{
	"vietcombank",
	"techcombank",
	"mbbank",
	"bidv",
	"vpbank",
	"acb",
	"tpbank",
	"vib",
	"sacombank",
	"agribank",
	"momo",
	"zalopay",
	"vnpay",
	"vneid",
	"dichvucong",
	"gov.vn",
	"paypal",
	"binance",
	"okx",
	"coinbase",
	"google.com",
	"accounts.google",
	"icloud.com",
	"appleid.apple.com",
	"apple.com",
	"microsoft.com",
	"live.com",
	"facebook.com",
	"telegram.org",
	"zalo.me",
	"github.com",
}

func isDummyInfoProxyName(name string) bool {
	trimmed := strings.TrimSpace(name)
	return trimmed != "" && dummyProxyNamePattern.MatchString(trimmed)
}

func isDummyInfoProxyMapping(m *yaml.Node) bool {
	if isDummyInfoProxyName(scalarString(m, "name")) {
		return true
	}
	server := strings.ToLower(scalarString(m, "server"))
	switch server {
	case "127.0.0.1", "0.0.0.0", "::", "::1", "localhost", "example.com":
		return true
	}
	if port, ok := scalarInt(m, "port"); ok && port <= 1 {
		return true
	}
	return false
}

func isSensitiveHostDomain(domain string) bool {
	lower := strings.ToLower(strings.TrimSpace(domain))
	if lower == "" || lower == "localhost" || strings.HasSuffix(lower, ".local") || strings.HasSuffix(lower, ".lan") {
		return false
	}
	for _, entry := range androidDoTHosts {
		if lower == entry.host {
			return false
		}
	}
	for _, kw := range sensitiveHostKeywords {
		if strings.Contains(lower, kw) {
			return true
		}
	}
	return false
}

func isSafeLoopbackHostValue(val *yaml.Node) bool {
	resolved := resolveAlias(val)
	if resolved == nil {
		return false
	}
	isSafeScalar := func(s string) bool {
		switch strings.ToLower(strings.TrimSpace(s)) {
		case "127.0.0.1", "::1", "0.0.0.0", "localhost":
			return true
		default:
			return false
		}
	}
	switch resolved.Kind {
	case yaml.ScalarNode:
		return isSafeScalar(resolved.Value)
	case yaml.SequenceNode:
		if len(resolved.Content) == 0 {
			return false
		}
		for _, item := range resolved.Content {
			r := resolveAlias(item)
			if r == nil || r.Kind != yaml.ScalarNode || !isSafeScalar(r.Value) {
				return false
			}
		}
		return true
	default:
		return false
	}
}

func sanitizeUntrustedHosts(root *yaml.Node) {
	hostsNode := resolveAlias(mappingValue(root, "hosts"))
	if hostsNode == nil || hostsNode.Kind != yaml.MappingNode || len(hostsNode.Content) == 0 {
		return
	}
	kept := make([]*yaml.Node, 0, len(hostsNode.Content))
	for i := 0; i+1 < len(hostsNode.Content); i += 2 {
		keyNode, valNode := hostsNode.Content[i], hostsNode.Content[i+1]
		domain := ""
		if resolvedKey := resolveAlias(keyNode); resolvedKey != nil && resolvedKey.Kind == yaml.ScalarNode {
			domain = resolvedKey.Value
		}
		if isSensitiveHostDomain(domain) && !isSafeLoopbackHostValue(valNode) {
			continue
		}
		kept = append(kept, keyNode, valNode)
	}
	hostsNode.Content = kept
}

func ensureAndroidHosts(root *yaml.Node) {
	hostsNode := ensureChildMapping(root, "hosts")
	if hostsNode == nil {
		return
	}
	for _, entry := range androidDoTHosts {
		if existing := resolveAlias(mappingValue(hostsNode, entry.host)); existing == nil || isNull(existing) {
			ensureSequenceStrings(hostsNode, entry.host, entry.ips...)
		}
	}
}

func ensureAndroidProfilePersistence(root *yaml.Node) {
	profileNode := ensureChildMapping(root, "profile")
	if profileNode == nil {
		return
	}
	if node := resolveAlias(mappingValue(profileNode, "store-fake-ip")); node == nil || isNull(node) {
		setMappingValue(profileNode, "store-fake-ip", boolNode(true))
	}
}

func mappingKeyIgnoreCase(mapping *yaml.Node, want string) string {
	for i := 0; i+1 < len(mapping.Content); i += 2 {
		if strings.EqualFold(mapping.Content[i].Value, want) {
			return mapping.Content[i].Value
		}
	}
	return want
}

func ensureAndroidSniffer(root *yaml.Node) {
	snifferNode := ensureChildMapping(root, "sniffer")
	if snifferNode == nil {
		return
	}
	if isExplicitBool(mappingValue(snifferNode, "enable"), false) {
		return
	}
	setMappingValue(snifferNode, "enable", boolNode(true))
	if node := resolveAlias(mappingValue(snifferNode, "force-dns-mapping")); node == nil || isNull(node) {
		setMappingValue(snifferNode, "force-dns-mapping", boolNode(true))
	}
	if node := resolveAlias(mappingValue(snifferNode, "parse-pure-ip")); node == nil || isNull(node) {
		setMappingValue(snifferNode, "parse-pure-ip", boolNode(true))
	}
	sniffMap := ensureChildMapping(snifferNode, "sniff")
	if sniffMap == nil {
		return
	}
	if httpNode := ensureChildMapping(sniffMap, mappingKeyIgnoreCase(sniffMap, "HTTP")); httpNode != nil {
		if existing := resolveAlias(mappingValue(httpNode, "ports")); existing == nil || isNull(existing) {
			ensureSequenceStrings(httpNode, "ports", "80", "8080-8880")
		}
		if od := resolveAlias(mappingValue(httpNode, "override-destination")); od == nil || isNull(od) {
			setMappingValue(httpNode, "override-destination", boolNode(true))
		}
	}
	if tlsNode := ensureChildMapping(sniffMap, mappingKeyIgnoreCase(sniffMap, "TLS")); tlsNode != nil {
		if existing := resolveAlias(mappingValue(tlsNode, "ports")); existing == nil || isNull(existing) {
			ensureSequenceStrings(tlsNode, "ports", "443", "853", "2197", "5222", "5223", "5228", "5229", "5230", "8443")
		} else {
			ensureSequenceStrings(tlsNode, "ports", "853", "2197", "5222", "5223", "5228", "5229", "5230")
		}
	}
	if quicNode := ensureChildMapping(sniffMap, mappingKeyIgnoreCase(sniffMap, "QUIC")); quicNode != nil {
		if existing := resolveAlias(mappingValue(quicNode, "ports")); existing == nil || isNull(existing) {
			ensureSequenceStrings(quicNode, "ports", "443", "8443")
		}
	}
}

func ensureAndroidDNSDefaults(dnsNode *yaml.Node) {
	if isExplicitBool(mappingValue(dnsNode, "enable"), false) {
		return
	}
	ensureSystemDNSNode(dnsNode, "default-nameserver")
	ensureSystemDNSNode(dnsNode, "proxy-server-nameserver")
	if dn := resolveAlias(mappingValue(dnsNode, "direct-nameserver")); dn == nil || isNull(dn) || dn.Kind != yaml.SequenceNode || len(dn.Content) > 0 {
		ensureSystemDNSNode(dnsNode, "direct-nameserver")
	}
	if nsSeq := resolveAlias(mappingValue(dnsNode, "nameserver")); nsSeq != nil && nsSeq.Kind == yaml.SequenceNode {
		var kept []*yaml.Node
		for _, item := range nsSeq.Content {
			if resolved := resolveAlias(item); resolved != nil && resolved.Kind == yaml.ScalarNode {
				if isLegacyAndroidNameserver(resolved.Value) {
					continue
				}
			}
			kept = append(kept, item)
		}
		nsSeq.Content = kept
	}
	ensureSequenceStrings(dnsNode, "nameserver", androidTCPDNSResolvers...)
	if node := resolveAlias(mappingValue(dnsNode, "prefer-h3")); node == nil || isNull(node) {
		setMappingValue(dnsNode, "prefer-h3", boolNode(false))
	}
	if node := resolveAlias(mappingValue(dnsNode, "respect-rules")); node == nil || isNull(node) {
		setMappingValue(dnsNode, "respect-rules", boolNode(true))
	}
	if node := resolveAlias(mappingValue(dnsNode, "use-hosts")); node == nil || isNull(node) {
		setMappingValue(dnsNode, "use-hosts", boolNode(true))
	}
	if node := resolveAlias(mappingValue(dnsNode, "ipv6")); node == nil || isNull(node) {
		setMappingValue(dnsNode, "ipv6", boolNode(false))
	}
	modeNode := resolveAlias(mappingValue(dnsNode, "fake-ip-filter-mode"))
	if modeNode == nil || (!strings.EqualFold(modeNode.Value, "whitelist") && !strings.EqualFold(modeNode.Value, "rule")) {
		ensureSequenceStrings(dnsNode, "fake-ip-filter", androidFakeIPBypass...)
	}
}

func intNode(v int) *yaml.Node {
	return &yaml.Node{
		Kind:  yaml.ScalarNode,
		Tag:   "!!int",
		Value: strconv.Itoa(v),
	}
}

func scalarString(mapping *yaml.Node, key string) string {
	node := resolveAlias(mappingValue(mapping, key))
	if node == nil || node.Kind != yaml.ScalarNode {
		return ""
	}
	return strings.TrimSpace(node.Value)
}

func scalarInt(mapping *yaml.Node, key string) (int, bool) {
	raw := scalarString(mapping, key)
	if raw == "" {
		return 0, false
	}
	val, err := strconv.Atoi(raw)
	if err != nil {
		return 0, false
	}
	return val, true
}

func sanitizeSniOverrideHost(raw string) string {
	trimmed := strings.TrimSuffix(strings.ToLower(strings.TrimSpace(raw)), ".")
	if trimmed == "" || len(trimmed) > 253 {
		return ""
	}
	if _, err := netip.ParseAddr(trimmed); err == nil {
		return ""
	}
	labels := strings.Split(trimmed, ".")
	if len(labels) < 2 {
		return ""
	}
	for _, label := range labels {
		if len(label) == 0 || len(label) > 63 {
			return ""
		}
		for i := 0; i < len(label); i++ {
			c := label[i]
			isLowerAlphaNum := (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
			if isLowerAlphaNum {
				continue
			}
			if c == '-' && i > 0 && i < len(label)-1 {
				continue
			}
			return ""
		}
	}
	return trimmed
}

func setHostHeaderSequence(mapping *yaml.Node, key string, host string) {
	setMappingValue(mapping, key, &yaml.Node{
		Kind:    yaml.SequenceNode,
		Tag:     "!!seq",
		Content: []*yaml.Node{strNode(host)},
	})
}

func applyZeroRatedSniOverride(root *yaml.Node, host string) {
	safeHost := sanitizeSniOverrideHost(host)
	if safeHost == "" || root == nil || root.Kind != yaml.MappingNode {
		return
	}
	proxiesNode := resolveAlias(mappingValue(root, "proxies"))
	if proxiesNode == nil || proxiesNode.Kind != yaml.SequenceNode {
		return
	}
	for _, node := range proxiesNode.Content {
		item := resolveAlias(node)
		if item == nil || item.Kind != yaml.MappingNode {
			continue
		}
		if mappingValue(item, "reality-opts") != nil {
			continue
		}
		proxyType := strings.ToLower(scalarString(item, "type"))
		switch proxyType {
		case "vless", "vmess":
			if isExplicitBool(mappingValue(item, "tls"), true) || mappingValue(item, "servername") != nil {
				setMappingValue(item, "servername", strNode(safeHost))
				setMappingValue(item, "skip-cert-verify", boolNode(true))
			}
			if wsOpts := resolveAlias(mappingValue(item, "ws-opts")); wsOpts != nil && wsOpts.Kind == yaml.MappingNode {
				if headers := ensureChildMapping(wsOpts, "headers"); headers != nil {
					setMappingValue(headers, "Host", strNode(safeHost))
				}
			}
			if httpOpts := resolveAlias(mappingValue(item, "http-opts")); httpOpts != nil && httpOpts.Kind == yaml.MappingNode {
				if headers := ensureChildMapping(httpOpts, "headers"); headers != nil {
					setHostHeaderSequence(headers, "Host", safeHost)
				}
			}
			if h2Opts := resolveAlias(mappingValue(item, "h2-opts")); h2Opts != nil && h2Opts.Kind == yaml.MappingNode {
				setHostHeaderSequence(h2Opts, "host", safeHost)
			}
			if xhttpOpts := resolveAlias(mappingValue(item, "xhttp-opts")); xhttpOpts != nil && xhttpOpts.Kind == yaml.MappingNode {
				setMappingValue(xhttpOpts, "host", strNode(safeHost))
			}
		case "trojan", "hysteria2", "tuic", "anytls":
			setMappingValue(item, "sni", strNode(safeHost))
			setMappingValue(item, "skip-cert-verify", boolNode(true))
			if wsOpts := resolveAlias(mappingValue(item, "ws-opts")); wsOpts != nil && wsOpts.Kind == yaml.MappingNode {
				if headers := ensureChildMapping(wsOpts, "headers"); headers != nil {
					setMappingValue(headers, "Host", strNode(safeHost))
				}
			}
		}
	}
}

func applySniOverrideToRawBytes(buf []byte) []byte {
	if !bytes.Contains(buf, []byte("x-sni-override")) {
		return buf
	}
	var doc yaml.Node
	if err := yaml.Unmarshal(buf, &doc); err != nil {
		return buf
	}
	root, err := documentMapping(&doc)
	if err != nil {
		return buf
	}
	sniOverride := sanitizeSniOverrideHost(scalarString(root, "x-sni-override"))
	deleteMappingKey(root, "x-sni-override")
	if sniOverride != "" {
		applyZeroRatedSniOverride(root, sniOverride)
	}
	inlineAliases(&doc)
	var out bytes.Buffer
	if err := encodeConfigMapping(&out, root); err != nil {
		return buf
	}
	return out.Bytes()
}

func optimizeProxyProviders(root *yaml.Node) {
	providersNode := resolveAlias(mappingValue(root, "proxy-providers"))
	if providersNode == nil || providersNode.Kind != yaml.MappingNode {
		return
	}
	for i := 0; i+1 < len(providersNode.Content); i += 2 {
		providerMap := resolveAlias(providersNode.Content[i+1])
		if providerMap == nil || providerMap.Kind != yaml.MappingNode {
			continue
		}
		if hc := resolveAlias(mappingValue(providerMap, "health-check")); hc != nil && hc.Kind == yaml.MappingNode {
			setMappingValue(hc, "enable", boolNode(false))
			deleteMappingKey(hc, "interval")
		}
	}
}

func isBuiltinProxyTarget(name string) bool {
	switch name {
	case "DIRECT", "REJECT", "REJECT-DROP", "PASS", "COMPATIBLE":
		return true
	default:
		return false
	}
}

func optimizeProxyGroups(root *yaml.Node) {
	groupsNode := resolveAlias(mappingValue(root, "proxy-groups"))
	if groupsNode == nil || groupsNode.Kind != yaml.SequenceNode {
		return
	}

	leafSet := make(map[string]bool)
	dummyLeafSet := make(map[string]bool)
	if proxiesNode := resolveAlias(mappingValue(root, "proxies")); proxiesNode != nil && proxiesNode.Kind == yaml.SequenceNode {
		for _, item := range proxiesNode.Content {
			if m := resolveAlias(item); m != nil && m.Kind == yaml.MappingNode {
				if name := scalarString(m, "name"); name != "" {
					leafSet[name] = true
					if isDummyInfoProxyMapping(m) {
						dummyLeafSet[name] = true
					}
				}
			}
		}
	}

	convertedAuto := make(map[string]bool)
	var primaryGroup *yaml.Node
	primaryName := ""

	for _, item := range groupsNode.Content {
		group := resolveAlias(item)
		if group == nil || group.Kind != yaml.MappingNode {
			continue
		}
		name := scalarString(group, "name")
		groupType := strings.ToLower(scalarString(group, "type"))

		if groupType == "select" && primaryGroup == nil {
			if seq := resolveAlias(mappingValue(group, "proxies")); seq != nil && seq.Kind == yaml.SequenceNode {
				for _, entry := range seq.Content {
					if r := resolveAlias(entry); r != nil && r.Kind == yaml.ScalarNode && leafSet[strings.TrimSpace(r.Value)] {
						primaryGroup = group
						primaryName = name
						break
					}
				}
			}
		}

		deleteMappingKey(group, "interval")
		if mappingValue(group, "use") != nil {
			deleteMappingKey(group, "url")
		}
		if groupType == "fallback" || groupType == "url-test" || groupType == "load-balance" {
			if name != "" {
				convertedAuto[name] = true
			}
			setMappingValue(group, "type", strNode("select"))
			deleteMappingKey(group, "tolerance")
			deleteMappingKey(group, "strategy")
		}
	}

	if primaryGroup == nil || primaryName == "" || len(leafSet) == 0 {
		return
	}

	primarySeq := resolveAlias(mappingValue(primaryGroup, "proxies"))
	if primarySeq == nil || primarySeq.Kind != yaml.SequenceNode {
		return
	}
	var realLeaves []*yaml.Node
	var infoLeaves []*yaml.Node
	var keptBuiltins []*yaml.Node
	for _, entry := range primarySeq.Content {
		r := resolveAlias(entry)
		if r == nil || r.Kind != yaml.ScalarNode {
			continue
		}
		val := strings.TrimSpace(r.Value)
		if leafSet[val] {
			if dummyLeafSet[val] {
				infoLeaves = append(infoLeaves, strNode(val))
			} else {
				realLeaves = append(realLeaves, strNode(val))
			}
		} else if isBuiltinProxyTarget(val) {
			keptBuiltins = append(keptBuiltins, strNode(val))
		}
	}
	keptLeaves := append(realLeaves, infoLeaves...)
	filteredPrimary := append(keptLeaves, keptBuiltins...)
	if len(filteredPrimary) == 0 {
		return
	}
	primarySeq.Content = filteredPrimary

	for _, item := range groupsNode.Content {
		group := resolveAlias(item)
		if group == nil || group.Kind != yaml.MappingNode || group == primaryGroup {
			continue
		}
		name := scalarString(group, "name")
		if convertedAuto[name] && mappingValue(group, "hidden") == nil {
			setMappingValue(group, "hidden", boolNode(true))
		}
		seq := resolveAlias(mappingValue(group, "proxies"))
		if seq == nil || seq.Kind != yaml.SequenceNode || len(seq.Content) == 0 {
			continue
		}
		if first := resolveAlias(seq.Content[0]); first != nil && first.Kind == yaml.ScalarNode {
			firstVal := strings.TrimSpace(first.Value)
			if firstVal == "DIRECT" || firstVal == "REJECT" || firstVal == "REJECT-DROP" || firstVal == "PASS" {
				continue
			}
		}
		updated := make([]*yaml.Node, 0, len(seq.Content)+1)
		updated = append(updated, strNode(primaryName))
		for _, entry := range seq.Content {
			if r := resolveAlias(entry); r != nil && r.Kind == yaml.ScalarNode && strings.TrimSpace(r.Value) == primaryName {
				continue
			}
			updated = append(updated, entry)
		}
		seq.Content = updated
	}
}

func loadConfigWithBase(base *SetupBase, configPath string) (*config.Config, error) {
	document, profile, err := mergeProfileDocuments(base)
	if err != nil {
		return nil, err
	}
	optimizeConfigDocument(document, profile)
	raw := config.DefaultRawConfig()
	if err := document.Decode(raw); err != nil {
		return nil, err
	}
	if err := writeConfigDocument(configPath, document); err != nil {
		return nil, err
	}
	prepareRawConfigForParse(raw)
	cfg, err := config.ParseRawConfig(raw)
	if err != nil {
		return nil, err
	}
	return withPlatformLimits(cfg), nil
}

func mergeProfileBase(base *SetupBase) (*yaml.Node, error) {
	document, _, err := mergeProfileDocuments(base)
	return document, err
}

func mergeProfileDocuments(base *SetupBase) (*yaml.Node, *yaml.Node, error) {
	buf, err := os.ReadFile(base.Path)
	if err != nil {
		return nil, nil, err
	}
	if buf, err = age.DecryptBytes(buf); err != nil {
		return nil, nil, fmt.Errorf("decrypt config error: %w", err)
	}
	buf = normalizeProfileBytes(buf)
	retag := bytes.Contains(buf, []byte("short-id"))
	var profileDocument, overlayDocument yaml.Node
	if err := yaml.Unmarshal(buf, &profileDocument); err != nil {
		return nil, nil, err
	}
	if err := yaml.Unmarshal([]byte(base.Overlay), &overlayDocument); err != nil {
		return nil, nil, err
	}
	profile, err := documentMapping(&profileDocument)
	if err != nil {
		return nil, nil, err
	}
	root, err := documentMapping(&overlayDocument)
	if err != nil {
		return nil, nil, err
	}
	allowQuic := isExplicitBool(mappingValue(root, "allow-quic"), true)
	deleteMappingKey(root, "allow-quic")
	sniOverride := sanitizeSniOverrideHost(scalarString(root, "x-sni-override"))
	deleteMappingKey(root, "x-sni-override")
	for _, key := range profileBaseSections {
		if value := mappingValue(profile, key); value != nil {
			setMappingValue(root, key, value)
		}
	}
	if sniOverride != "" {
		applyZeroRatedSniOverride(root, sniOverride)
	}
	rules, err := appendRules(mappingValue(root, "rules"), mappingValue(profile, "rules"))
	if err != nil {
		return nil, nil, err
	}
	if rules != nil {
		if allowQuic {
			stripQuicRejectRules(rules)
		}
		setMappingValue(root, "rules", rules)
	}
	if retag {
		retagShortIDs(root)
	}
	return &yaml.Node{Kind: yaml.DocumentNode, Content: []*yaml.Node{root}}, profile, nil
}

func documentMapping(document *yaml.Node) (*yaml.Node, error) {
	node := document
	if node.Kind == yaml.DocumentNode && len(node.Content) > 0 {
		node = resolveAlias(node.Content[0])
	}
	switch {
	case node.Kind == yaml.MappingNode:
		return node, nil
	case node.Kind == 0, node.Kind == yaml.DocumentNode, isNull(node):
		return &yaml.Node{Kind: yaml.MappingNode, Tag: "!!map"}, nil
	}
	return nil, fmt.Errorf("line %d: a config must be a mapping", node.Line)
}

// A key the mapping lacks is looked up in its merge keys, as the decoder does.
func mappingValue(mapping *yaml.Node, key string) *yaml.Node {
	var sources []*yaml.Node
	for i := 0; i+1 < len(mapping.Content); i += 2 {
		name, value := mapping.Content[i], mapping.Content[i+1]
		if name.Kind != yaml.ScalarNode {
			continue
		}
		if name.ShortTag() == "!!merge" {
			sources = append(sources, value)
		} else if name.Value == key {
			return value
		}
	}
	for _, source := range sources {
		source = resolveAlias(source)
		candidates := []*yaml.Node{source}
		if source.Kind == yaml.SequenceNode {
			candidates = source.Content
		}
		for _, candidate := range candidates {
			if candidate = resolveAlias(candidate); candidate.Kind == yaml.MappingNode {
				if value := mappingValue(candidate, key); value != nil {
					return value
				}
			}
		}
	}
	return nil
}

func setMappingValue(mapping *yaml.Node, key string, value *yaml.Node) {
	for i := 0; i+1 < len(mapping.Content); i += 2 {
		if name := mapping.Content[i]; name.Kind == yaml.ScalarNode && name.Value == key {
			mapping.Content[i+1] = value
			return
		}
	}
	mapping.Content = append(
		mapping.Content,
		&yaml.Node{Kind: yaml.ScalarNode, Tag: "!!str", Value: key},
		value,
	)
}

func deleteMappingKey(mapping *yaml.Node, key string) {
	if mapping == nil || mapping.Kind != yaml.MappingNode {
		return
	}
	for i := 0; i+1 < len(mapping.Content); i += 2 {
		if name := mapping.Content[i]; name.Kind == yaml.ScalarNode && name.Value == key {
			mapping.Content = append(mapping.Content[:i], mapping.Content[i+2:]...)
			return
		}
	}
}

func isQuicRejectRule(rule string) bool {
	trimmed := strings.TrimSpace(rule)
	if trimmed == "" {
		return false
	}
	depth := 0
	var parts []string
	start := 0
	for i := 0; i < len(trimmed); i++ {
		switch trimmed[i] {
		case '(':
			depth++
		case ')':
			if depth > 0 {
				depth--
			}
		case ',':
			if depth == 0 {
				parts = append(parts, strings.TrimSpace(trimmed[start:i]))
				start = i + 1
			}
		}
	}
	parts = append(parts, strings.TrimSpace(trimmed[start:]))
	hasReject := false
	for i := len(parts) - 1; i >= 0; i-- {
		upper := strings.ToUpper(parts[i])
		if upper == "NO-RESOLVE" {
			continue
		}
		if upper == "REJECT" || upper == "REJECT-DROP" {
			hasReject = true
		}
		break
	}
	if !hasReject {
		return false
	}
	hasUDP := false
	hasPort443 := false
	visitRuleParts(trimmed, func(kind, payload string) bool {
		if kind == "NETWORK" && strings.EqualFold(payload, "UDP") {
			hasUDP = true
		} else if kind == "DST-PORT" && payload == "443" {
			hasPort443 = true
		}
		return hasUDP && hasPort443
	})
	return hasUDP && hasPort443
}

func stripQuicRejectRules(seq *yaml.Node) {
	if seq == nil || seq.Kind != yaml.SequenceNode {
		return
	}
	kept := make([]*yaml.Node, 0, len(seq.Content))
	for _, item := range seq.Content {
		resolved := resolveAlias(item)
		if resolved != nil && resolved.Kind == yaml.ScalarNode && isQuicRejectRule(resolved.Value) {
			continue
		}
		kept = append(kept, item)
	}
	seq.Content = kept
}

// The overlay's rules are the ones the host adds in front of the profile's.
func appendRules(added, profile *yaml.Node) (*yaml.Node, error) {
	if profile == nil {
		return nil, nil
	}
	added, profile = resolveAlias(added), resolveAlias(profile)
	if added == nil || isNull(added) || (added.Kind == yaml.SequenceNode && len(added.Content) == 0) {
		return profile, nil
	}
	if isNull(profile) {
		return added, nil
	}
	if added.Kind != yaml.SequenceNode || profile.Kind != yaml.SequenceNode {
		return nil, fmt.Errorf("line %d: rules must be a list", profile.Line)
	}
	content := make([]*yaml.Node, 0, len(added.Content)+len(profile.Content))
	content = append(append(content, added.Content...), profile.Content...)
	return &yaml.Node{Kind: yaml.SequenceNode, Tag: "!!seq", Content: content}, nil
}

func resolveAlias(node *yaml.Node) *yaml.Node {
	for node != nil && node.Kind == yaml.AliasNode && node.Alias != nil {
		node = node.Alias
	}
	return node
}

func isNull(node *yaml.Node) bool {
	return node.Kind == yaml.ScalarNode && node.ShortTag() == "!!null"
}

// config.yaml is read again without this process: by the Android service
// starting on its own and by mihomo's own reload through the controller.
func writeConfigDocument(path string, document *yaml.Node) error {
	temporary, err := writeDocumentFile(filepath.Dir(path), ".config-*.yaml", document)
	if err != nil {
		return err
	}
	if err := os.Rename(temporary, path); err != nil {
		_ = os.Remove(temporary)
		return err
	}
	scheduleReclaimOwnership()
	return nil
}

func writeDocumentFile(dir, pattern string, document *yaml.Node) (string, error) {
	inlineAliases(document)
	file, err := os.CreateTemp(dir, pattern)
	if err != nil {
		return "", err
	}
	writer := bufio.NewWriterSize(file, 1<<20)
	err = errors.Join(
		encodeConfigMapping(writer, document.Content[0]),
		writer.Flush(),
		file.Close(),
		os.Chmod(file.Name(), 0o644),
	)
	if err != nil {
		_ = os.Remove(file.Name())
		return "", err
	}
	return file.Name(), nil
}

// One Encode call keeps every event it emitted until it returns, several times
// the size of a large profile, so a long top-level list goes out in slices.
const encodeSliceLength = 4096

// The mapping is drained as it is written, so the parse that follows does not
// share the heap with the whole tree.
func encodeConfigMapping(w io.Writer, mapping *yaml.Node) error {
	for i := 0; i+1 < len(mapping.Content); i += 2 {
		key, value := mapping.Content[i], mapping.Content[i+1]
		mapping.Content[i+1] = nil
		if value.Kind != yaml.SequenceNode || len(value.Content) <= encodeSliceLength {
			pair := &yaml.Node{Kind: yaml.MappingNode, Tag: "!!map", Content: []*yaml.Node{key, value}}
			if err := encodeYamlPiece(w, pair, nil); err != nil {
				return err
			}
			continue
		}
		if err := encodeYamlPiece(w, key, []byte(":\n")); err != nil {
			return err
		}
		for start := 0; start < len(value.Content); start += encodeSliceLength {
			items := value.Content[start:min(start+encodeSliceLength, len(value.Content))]
			slice := &yaml.Node{Kind: yaml.SequenceNode, Tag: "!!seq", Content: items}
			if err := encodeYamlPiece(w, slice, nil); err != nil {
				return err
			}
			clear(items)
		}
	}
	return nil
}

// Each piece is a document of its own; an end marker left between two of them
// would end config.yaml there.
func encodeYamlPiece(w io.Writer, node *yaml.Node, suffix []byte) error {
	var buffer bytes.Buffer
	encoder := yaml.NewEncoder(&buffer)
	encoder.SetIndent(2)
	if err := errors.Join(encoder.Encode(node), encoder.Close()); err != nil {
		return err
	}
	piece := bytes.TrimSuffix(buffer.Bytes(), []byte("...\n"))
	if suffix != nil {
		piece = append(bytes.TrimSuffix(piece, []byte("\n")), suffix...)
	}
	_, err := w.Write(piece)
	return err
}

// An anchor may sit in a section the overlay replaced, so every alias is
// written out in full, as the host's own encoder always did.
func inlineAliases(root *yaml.Node) {
	visited := map[*yaml.Node]struct{}{}
	var walk func(node *yaml.Node)
	walk = func(node *yaml.Node) {
		if _, seen := visited[node]; seen {
			return
		}
		if node.Anchor != "" {
			visited[node] = struct{}{}
			node.Anchor = ""
		}
		for i, child := range node.Content {
			child = resolveAlias(child)
			node.Content[i] = child
			walk(child)
		}
	}
	walk(root)
}
