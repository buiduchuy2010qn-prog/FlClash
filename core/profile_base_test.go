package core

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"testing"

	"github.com/metacubex/mihomo/adapter/provider"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/constant"
	cp "github.com/metacubex/mihomo/constant/provider"
	"go.yaml.in/yaml/v3"
)

const baseProfile = `x-defaults: &socks {type: socks5, server: 127.0.0.1, port: 1080}
mixed-port: 7000
dns:
  enable: true
  nameserver: [223.5.5.5]
proxies:
  - {<<: *socks, name: a}
  - name: b
    type: vless
    server: 127.0.0.1
    port: 443
    uuid: 2a70e3a9-b4ce-4f20-908d-e99950a0a611
    network: tcp
    tls: true
    reality-opts: {public-key: SbVKOEMjK0sIlbwg4akyBg5mL5KZwwB-ed4eEE7YnRc, short-id: 0123}
proxy-groups:
  - {name: g, type: select, proxies: [a, b]}
sub-rules:
  sub: ["MATCH,g"]
rules:
  - DOMAIN-SUFFIX,example.com,g
  - match,DIRECT
  - MATCH,g
`

func writeBaseProfile(t *testing.T, profile string) string {
	t.Helper()
	path := filepath.Join(t.TempDir(), "profile.yaml")
	if err := os.WriteFile(path, []byte(profile), 0o600); err != nil {
		t.Fatalf("write profile: %v", err)
	}
	return path
}

// The overlay is the host's patch of what getProfileBase returned.
func overlayOf(t *testing.T, base *ProfileBase, rules []string, patch map[string]any) string {
	t.Helper()
	data, err := json.Marshal(base.Config)
	if err != nil {
		t.Fatalf("marshal base: %v", err)
	}
	var overlay map[string]any
	if err := json.Unmarshal(data, &overlay); err != nil {
		t.Fatalf("unmarshal base: %v", err)
	}
	delete(overlay, "rule")
	overlay["rules"] = rules
	for key, value := range patch {
		overlay[key] = value
	}
	data, err = json.Marshal(overlay)
	if err != nil {
		t.Fatalf("marshal overlay: %v", err)
	}
	return string(data)
}

func ruleStrings(cfg *config.Config) []string {
	rules := make([]string, 0, len(cfg.Rules))
	for _, rule := range cfg.Rules {
		rules = append(rules, rule.RuleType().String()+","+rule.Payload()+","+rule.Adapter())
	}
	return rules
}

func TestHandleGetProfileBaseLeavesTheBulkSectionsInTheCore(t *testing.T) {
	path := writeBaseProfile(t, baseProfile)

	base, err := handleGetProfileBase(PathParams{Path: path})

	if err != nil {
		t.Fatalf("handleGetProfileBase = %v", err)
	}
	raw := base.Config
	if raw.Proxy != nil || raw.ProxyGroup != nil || raw.Rule != nil || raw.SubRules != nil {
		t.Errorf("config kept a bulk section: %+v", raw)
	}
	if raw.MixedPort != 7000 || !raw.DNS.Enable {
		t.Errorf("config dropped a section the host patches: mixed-port %d, dns %t", raw.MixedPort, raw.DNS.Enable)
	}
	if base.Proxies != 2 || base.ProxyGroups != 1 || base.Rules != 3 {
		t.Errorf("counts = %d/%d/%d, want 2/1/3", base.Proxies, base.ProxyGroups, base.Rules)
	}
	if want := []string{"match,DIRECT", "MATCH,g"}; !reflect.DeepEqual(base.MatchRules, want) {
		t.Errorf("match rules = %v, want %v", base.MatchRules, want)
	}
	digest := sha256.Sum256([]byte(baseProfile))
	if base.Digest != hex.EncodeToString(digest[:]) {
		t.Errorf("digest = %s, want the sha256 of the file", base.Digest)
	}
}

func TestHandleGetProfileOutboundsListsOnlyNamesAndTypes(t *testing.T) {
	path := writeBaseProfile(t, baseProfile)

	outbounds, err := handleGetProfileOutbounds(PathParams{Path: path})

	if err != nil {
		t.Fatalf("handleGetProfileOutbounds = %v", err)
	}
	want := &ProfileOutbounds{
		Proxies:     []ProfileOutbound{{Name: "a", Type: "socks5"}, {Name: "b", Type: "vless"}},
		ProxyGroups: []ProfileOutbound{{Name: "g", Type: "select"}},
	}
	if !reflect.DeepEqual(outbounds, want) {
		t.Errorf("outbounds = %+v, want %+v", outbounds, want)
	}
}

func TestHandleBuildProfileWritesTheMergedConfigWhereTheHostReadsSpills(t *testing.T) {
	withSpillHome(t, responseSpillThreshold)
	path := writeBaseProfile(t, baseProfile)
	base, err := handleGetProfileBase(PathParams{Path: path})
	if err != nil {
		t.Fatalf("handleGetProfileBase = %v", err)
	}
	overlay := overlayOf(t, base, []string{"DOMAIN,added.test,DIRECT"}, nil)

	built, err := handleBuildProfile(&SetupBase{Path: path, Overlay: overlay})

	if err != nil {
		t.Fatalf("handleBuildProfile = %v", err)
	}
	if filepath.Dir(built) != spilledResponseDir() {
		t.Errorf("built %s, want it in %s", built, spilledResponseDir())
	}
	cfg, err := loadConfig(built)
	if err != nil {
		t.Fatalf("loadConfig(built) = %v", err)
	}
	if got := ruleStrings(cfg); len(got) != 4 || got[0] != "Domain,added.test,DIRECT" {
		t.Errorf("rules = %v, want the added rule before the profile's three", got)
	}
}

func TestLoadConfigWithBasePutsTheAddedRulesFirstAndTheOverlayOverTheRest(t *testing.T) {
	path := writeBaseProfile(t, baseProfile)
	base, err := handleGetProfileBase(PathParams{Path: path})
	if err != nil {
		t.Fatalf("handleGetProfileBase = %v", err)
	}
	overlay := overlayOf(t, base, []string{"DOMAIN,added.test,DIRECT"}, map[string]any{
		"mixed-port": 7890,
		"dns":        map[string]any{"enable": true, "nameserver": []string{"1.1.1.1"}},
	})
	configPath := filepath.Join(t.TempDir(), "config.yaml")

	cfg, err := loadConfigWithBase(&SetupBase{Path: path, Overlay: overlay}, configPath)

	if err != nil {
		t.Fatalf("loadConfigWithBase = %v", err)
	}
	want := []string{
		"Domain,added.test,DIRECT",
		"DomainSuffix,example.com,g",
		"Match,,DIRECT",
		"Match,,g",
	}
	if got := ruleStrings(cfg); !reflect.DeepEqual(got, want) {
		t.Errorf("rules = %v, want %v", got, want)
	}
	if cfg.General.MixedPort != 7890 {
		t.Errorf("mixed-port = %d, want the overlay's", cfg.General.MixedPort)
	}
	if len(cfg.DNS.NameServer) != 1 || !strings.Contains(cfg.DNS.NameServer[0].Addr, "1.1.1.1") {
		t.Errorf("nameservers = %+v, want only the overlay's", cfg.DNS.NameServer)
	}
	for _, name := range []string{"a", "b", "g"} {
		if cfg.Proxies[name] == nil {
			t.Errorf("proxy %s is missing", name)
		}
	}
	if len(cfg.SubRules["sub"]) != 1 {
		t.Errorf("sub-rules = %v, want the profile's", cfg.SubRules)
	}
}

// The Android service and mihomo's controller reload config.yaml without the
// profile, and the anchor it was written with sits in a section the overlay drops.
func TestLoadConfigWithBaseWritesAConfigThatLoadsAlone(t *testing.T) {
	path := writeBaseProfile(t, baseProfile)
	base, err := handleGetProfileBase(PathParams{Path: path})
	if err != nil {
		t.Fatalf("handleGetProfileBase = %v", err)
	}
	configPath := filepath.Join(t.TempDir(), "config.yaml")
	cfg, err := loadConfigWithBase(
		&SetupBase{Path: path, Overlay: overlayOf(t, base, []string{"DOMAIN,added.test,DIRECT"}, nil)},
		configPath,
	)
	if err != nil {
		t.Fatalf("loadConfigWithBase = %v", err)
	}

	reloaded, err := loadConfig(configPath)

	if err != nil {
		t.Fatalf("loadConfig(config.yaml) = %v", err)
	}
	if got, want := ruleStrings(reloaded), ruleStrings(cfg); !reflect.DeepEqual(got, want) {
		t.Errorf("reloaded rules = %v, want %v", got, want)
	}
	if len(reloaded.Proxies) != len(cfg.Proxies) {
		t.Errorf("reloaded %d proxies, want %d", len(reloaded.Proxies), len(cfg.Proxies))
	}
	raw, err := readRawConfig(configPath)
	if err != nil {
		t.Fatalf("readRawConfig(config.yaml) = %v", err)
	}
	for _, proxy := range raw.Proxy {
		if proxy["name"] != "b" {
			continue
		}
		if got := proxy["reality-opts"].(map[string]any)["short-id"]; got != "0123" {
			t.Errorf("short-id = %#v, want the literal 0123", got)
		}
	}
}

func TestLoadConfigWithBaseKeepsAnEmptyProfileOnTheDefaults(t *testing.T) {
	path := writeBaseProfile(t, "")

	cfg, err := loadConfigWithBase(
		&SetupBase{Path: path, Overlay: `{"rules": ["MATCH,DIRECT"]}`},
		filepath.Join(t.TempDir(), "config.yaml"),
	)

	if err != nil {
		t.Fatalf("loadConfigWithBase = %v", err)
	}
	if got := ruleStrings(cfg); !reflect.DeepEqual(got, []string{"Match,,DIRECT"}) {
		t.Errorf("rules = %v, want the added rule alone", got)
	}
}

func TestLoadConfigWithBaseRejectsAProfileThatIsNotAMapping(t *testing.T) {
	path := writeBaseProfile(t, "- a\n- b\n")
	configPath := filepath.Join(t.TempDir(), "config.yaml")

	if _, err := loadConfigWithBase(&SetupBase{Path: path, Overlay: "{}"}, configPath); err == nil {
		t.Fatal("loadConfigWithBase accepted a list as a config")
	}
	if _, err := os.Stat(configPath); !os.IsNotExist(err) {
		t.Errorf("stat config.yaml = %v, want the failed apply to leave it alone", err)
	}
}

func TestLoadSetupConfigReadsConfigYamlWithoutABase(t *testing.T) {
	home := t.TempDir()
	previous := constant.Path.HomeDir()
	constant.SetHomeDir(home)
	t.Cleanup(func() { constant.SetHomeDir(previous) })
	profile := "rules:\n  - MATCH,REJECT\n"
	if err := os.WriteFile(filepath.Join(home, "config.yaml"), []byte(profile), 0o600); err != nil {
		t.Fatalf("write config: %v", err)
	}

	cfg, err := loadSetupConfig(&SetupParams{})

	if err != nil {
		t.Fatalf("loadSetupConfig = %v", err)
	}
	if got := ruleStrings(cfg); !reflect.DeepEqual(got, []string{"Match,,REJECT"}) {
		t.Errorf("rules = %v, want config.yaml's", got)
	}
}

func TestHandleGetProxyDefinitionReadsTheRunningConfig(t *testing.T) {
	home := t.TempDir()
	previous := constant.Path.HomeDir()
	constant.SetHomeDir(home)
	t.Cleanup(func() { constant.SetHomeDir(previous) })
	if err := os.WriteFile(filepath.Join(home, "config.yaml"), []byte(baseProfile), 0o600); err != nil {
		t.Fatalf("write config: %v", err)
	}

	merged, err := handleGetProxyDefinition(NameParams{Name: "a"})
	if err != nil {
		t.Fatalf("handleGetProxyDefinition(a) = %v", err)
	}
	reality, err := handleGetProxyDefinition(NameParams{Name: "b"})
	if err != nil {
		t.Fatalf("handleGetProxyDefinition(b) = %v", err)
	}
	group, err := handleGetProxyDefinition(NameParams{Name: "g"})
	if err != nil {
		t.Fatalf("handleGetProxyDefinition(g) = %v", err)
	}

	want := map[string]any{"name": "a", "type": "socks5", "server": "127.0.0.1", "port": 1080}
	if !reflect.DeepEqual(merged, want) {
		t.Errorf("definition of a = %v, want %v", merged, want)
	}
	if opts, _ := reality["reality-opts"].(map[string]any); opts["short-id"] != "0123" {
		t.Errorf("reality-opts of b = %v, want short-id kept as the string 0123", reality["reality-opts"])
	}
	if group != nil {
		t.Errorf("definition of group g = %v, want none", group)
	}
}

func TestHandleGetProxyDefinitionReadsAProviderProxyAsItsProviderBuildsIt(t *testing.T) {
	home := t.TempDir()
	previous := constant.Path.HomeDir()
	constant.SetHomeDir(home)
	t.Cleanup(func() { constant.SetHomeDir(previous) })
	const subscription = `proxies:
  - {name: a, type: socks5, server: 127.0.0.1, port: 1080}
  - {name: b, type: socks5, server: 127.0.0.2, port: 1080}
`
	const running = `proxy-providers:
  sub:
    type: file
    path: ./sub.yaml
    exclude-filter: ^a$
    override: {additional-prefix: "S-", udp: false}
  inline:
    type: inline
    payload:
      - {name: c, type: socks5, server: 127.0.0.3, port: 1080}
`
	for path, content := range map[string]string{"sub.yaml": subscription, "config.yaml": running} {
		if err := os.WriteFile(filepath.Join(home, path), []byte(content), 0o600); err != nil {
			t.Fatalf("write %s: %v", path, err)
		}
	}
	raw, err := readRawConfig(runningConfigPath())
	if err != nil {
		t.Fatalf("read running config: %v", err)
	}
	providers := map[string]cp.ProxyProvider{}
	for name, mapping := range raw.ProxyProvider {
		pd, err := provider.ParseProxyProvider(name, mapping, nil)
		if err != nil {
			t.Fatalf("parse provider %s: %v", name, err)
		}
		if err := pd.Initial(); err != nil {
			t.Fatalf("load provider %s: %v", name, err)
		}
		t.Cleanup(func() { _ = pd.(interface{ Close() error }).Close() })
		providers[name] = pd
	}
	withTunnelProviders(t, providers, nil)

	for name, want := range map[string]map[string]any{
		"S-b": {"name": "S-b", "type": "socks5", "server": "127.0.0.2", "port": 1080, "udp": false},
		"c":   {"name": "c", "type": "socks5", "server": "127.0.0.3", "port": 1080},
		"a":   nil,
	} {
		got, err := handleGetProxyDefinition(NameParams{Name: name})
		if err != nil {
			t.Fatalf("handleGetProxyDefinition(%s) = %v", name, err)
		}
		if want == nil && got != nil || want != nil && !reflect.DeepEqual(got, want) {
			t.Errorf("definition of %s = %v, want %v", name, got, want)
		}
	}
}

func TestEncodeConfigMappingKeepsEveryKeyAfterAnOpenEndedScalar(t *testing.T) {
	rules := make([]string, encodeSliceLength*2+1)
	for i := range rules {
		rules[i] = fmt.Sprintf("DOMAIN,%d.test,DIRECT", i)
	}
	var mapping yaml.Node
	if err := mapping.Encode(map[string]any{"rules": rules}); err != nil {
		t.Fatalf("encode rules: %v", err)
	}
	note := []*yaml.Node{
		{Kind: yaml.ScalarNode, Tag: "!!str", Value: "a-note"},
		{Kind: yaml.ScalarNode, Tag: "!!str", Value: "kept\n\n", Style: yaml.LiteralStyle},
	}
	mapping.Content = append(note, mapping.Content...)
	var out bytes.Buffer

	if err := encodeConfigMapping(&out, &mapping); err != nil {
		t.Fatalf("encodeConfigMapping = %v", err)
	}

	var decoded struct {
		Note  string   `yaml:"a-note"`
		Rules []string `yaml:"rules"`
	}
	if err := yaml.Unmarshal(out.Bytes(), &decoded); err != nil {
		t.Fatalf("decode = %v", err)
	}
	if decoded.Note != "kept\n\n" {
		t.Errorf("note = %q, want its trailing lines kept", decoded.Note)
	}
	if !reflect.DeepEqual(decoded.Rules, rules) {
		t.Errorf("decoded %d rules, want all %d in order", len(decoded.Rules), len(rules))
	}
}

func TestOptimizeConfigDocumentPersistsToConfigYaml(t *testing.T) {
	previousAndroid := isAndroidRuntime
	isAndroidRuntime = true
	t.Cleanup(func() { isAndroidRuntime = previousAndroid })

	previousHome := constant.Path.HomeDir()
	home := t.TempDir()
	constant.SetHomeDir(home)
	t.Cleanup(func() {
		constant.SetHomeDir(previousHome)
		setDeferredGeoResources(nil)
	})

	path := writeBaseProfile(t, baseProfile)
	base, err := handleGetProfileBase(PathParams{Path: path})
	if err != nil {
		t.Fatalf("handleGetProfileBase = %v", err)
	}
	overlay := overlayOf(t, base, []string{"MATCH,g"}, map[string]any{
		"find-process-mode": "strict",
		"dns": map[string]any{
			"enable":             true,
			"nameserver":         []string{"https://cloudflare-dns.com/dns-query"},
			"default-nameserver": []string{"1.1.1.1"},
		},
	})
	configPath := filepath.Join(home, "config.yaml")

	cfg, err := loadConfigWithBase(&SetupBase{Path: path, Overlay: overlay}, configPath)
	if err != nil {
		t.Fatalf("loadConfigWithBase = %v", err)
	}
	if !cfg.General.UnifiedDelay || cfg.General.TCPConcurrent {
		t.Errorf("UnifiedDelay=%t TCPConcurrent=%t, want true/false", cfg.General.UnifiedDelay, cfg.General.TCPConcurrent)
	}
	if !strings.EqualFold(cfg.General.FindProcessMode.String(), "off") {
		t.Errorf("FindProcessMode = %s, want off when no process rules exist", cfg.General.FindProcessMode)
	}

	raw, err := readRawConfig(configPath)
	if err != nil {
		t.Fatalf("readRawConfig = %v", err)
	}
	if !raw.UnifiedDelay || raw.TCPConcurrent {
		t.Errorf("disk config UnifiedDelay=%t TCPConcurrent=%t, want true/false persisted", raw.UnifiedDelay, raw.TCPConcurrent)
	}
	if !strings.EqualFold(raw.FindProcessMode.String(), "off") {
		t.Errorf("disk FindProcessMode = %s, want off", raw.FindProcessMode)
	}
	if len(raw.DNS.DefaultNameserver) == 0 || raw.DNS.DefaultNameserver[0] != "system" {
		t.Errorf("DefaultNameserver = %v, want system prepended", raw.DNS.DefaultNameserver)
	}
	if len(raw.DNS.ProxyServerNameserver) == 0 || raw.DNS.ProxyServerNameserver[0] != "system" {
		t.Errorf("ProxyServerNameserver = %v, want system prepended", raw.DNS.ProxyServerNameserver)
	}
	var vlessProxy map[string]any
	for _, item := range raw.Proxy {
		if item["name"] == "b" {
			vlessProxy = item
			break
		}
	}
	if vlessProxy == nil {
		t.Fatal("proxy b missing from persisted config.yaml")
	}
	if vlessProxy["udp"] != true {
		t.Errorf("proxy b udp = %#v, want true", vlessProxy["udp"])
	}
	if vlessProxy["client-fingerprint"] != "chrome" {
		t.Errorf("proxy b client-fingerprint = %#v, want chrome", vlessProxy["client-fingerprint"])
	}
	if vlessProxy["ip-version"] != "ipv4" {
		t.Errorf("proxy b ip-version = %#v, want ipv4", vlessProxy["ip-version"])
	}

	reloaded, err := loadConfig(configPath)
	if err != nil {
		t.Fatalf("loadConfig = %v", err)
	}
	if !reloaded.General.UnifiedDelay || reloaded.General.TCPConcurrent || !strings.EqualFold(reloaded.General.FindProcessMode.String(), "off") {
		t.Errorf("reloaded flags not preserved: unified=%t concurrent=%t proc=%s", reloaded.General.UnifiedDelay, reloaded.General.TCPConcurrent, reloaded.General.FindProcessMode)
	}

	processOverlay := overlayOf(t, base, []string{"PROCESS-NAME,curl,DIRECT", "MATCH,g"}, map[string]any{
		"find-process-mode": "strict",
	})
	procConfigPath := filepath.Join(home, "config-proc.yaml")
	procCfg, err := loadConfigWithBase(&SetupBase{Path: path, Overlay: processOverlay}, procConfigPath)
	if err != nil {
		t.Fatalf("loadConfigWithBase(process rule) = %v", err)
	}
	if !strings.EqualFold(procCfg.General.FindProcessMode.String(), "strict") {
		t.Errorf("FindProcessMode = %s, want strict preserved when PROCESS-NAME rule is present", procCfg.General.FindProcessMode)
	}

	alwaysOverlay := overlayOf(t, base, []string{"MATCH,g"}, map[string]any{
		"find-process-mode": "always",
	})
	alwaysConfigPath := filepath.Join(home, "config-always.yaml")
	alwaysCfg, err := loadConfigWithBase(&SetupBase{Path: path, Overlay: alwaysOverlay}, alwaysConfigPath)
	if err != nil {
		t.Fatalf("loadConfigWithBase(always) = %v", err)
	}
	if !strings.EqualFold(alwaysCfg.General.FindProcessMode.String(), "always") {
		t.Errorf("FindProcessMode = %s, want always preserved without process rules", alwaysCfg.General.FindProcessMode)
	}
	alwaysRaw, err := readRawConfig(alwaysConfigPath)
	if err != nil {
		t.Fatalf("readRawConfig(always) = %v", err)
	}
	if !strings.EqualFold(alwaysRaw.FindProcessMode.String(), "always") {
		t.Errorf("disk FindProcessMode = %s, want always preserved", alwaysRaw.FindProcessMode)
	}
}

func TestFilterUnavailableGeoRulesPreventsOfflineDeadlock(t *testing.T) {
	previousHome := constant.Path.HomeDir()
	home := t.TempDir()
	constant.SetHomeDir(home)
	t.Cleanup(func() {
		constant.SetHomeDir(previousHome)
		setDeferredGeoResources(nil)
	})

	profile := `proxies:
  - {name: a, type: socks5, server: 127.0.0.1, port: 1080}
proxy-groups:
  - {name: g, type: select, proxies: [a]}
rules:
  - GEOIP,LAN,DIRECT
  - GEOIP,CN,DIRECT
  - GEOSITE,category-ads,REJECT
  - IP-ASN,13335,DIRECT
  - MATCH,g
`
	path := writeBaseProfile(t, profile)
	base, err := handleGetProfileBase(PathParams{Path: path})
	if err != nil {
		t.Fatalf("handleGetProfileBase = %v", err)
	}
	overlay := overlayOf(t, base, nil, nil)
	configPath := filepath.Join(home, "config.yaml")

	cfg, err := loadConfigWithBase(&SetupBase{Path: path, Overlay: overlay}, configPath)
	if err != nil {
		t.Fatalf("loadConfigWithBase without geo databases failed: %v", err)
	}
	if got, want := ruleStrings(cfg), []string{"GeoIP,lan,DIRECT", "Match,,g"}; !reflect.DeepEqual(got, want) {
		t.Errorf("active rules = %v, want %v", got, want)
	}
	if got, want := deferredGeoSnapshot(), []string{"MMDB", "GEOSITE", "ASN"}; !reflect.DeepEqual(got, want) {
		t.Errorf("deferredGeoTypes = %v, want %v", got, want)
	}

	rawDisk, err := readRawConfig(configPath)
	if err != nil {
		t.Fatalf("readRawConfig = %v", err)
	}
	if len(rawDisk.Rule) != 5 {
		t.Errorf("persisted disk rules = %d, want all 5 original rules preserved", len(rawDisk.Rule))
	}
}

func TestPruneUnusedGeoFilesReclaimsDiskSpace(t *testing.T) {
	previousAndroid := isAndroidRuntime
	isAndroidRuntime = true
	t.Cleanup(func() { isAndroidRuntime = previousAndroid })

	previousHome := constant.Path.HomeDir()
	home := t.TempDir()
	constant.SetHomeDir(home)
	t.Cleanup(func() { constant.SetHomeDir(previousHome) })

	for _, name := range []string{"GEOIP.dat", "ASN.mmdb", "GEOSITE.dat", "GEOIP.metadb"} {
		if err := os.WriteFile(filepath.Join(home, name), []byte("dummy-geo"), 0o644); err != nil {
			t.Fatalf("write %s: %v", name, err)
		}
	}

	raw := &config.RawConfig{
		Proxy: []map[string]any{{"name": "node", "type": "socks5"}},
		Rule:  []string{"GEOIP,CN,DIRECT", "MATCH,node"},
	}
	pruneUnusedGeoFiles(raw)

	for _, removed := range []string{"GEOIP.dat", "ASN.mmdb", "GEOSITE.dat"} {
		if _, err := os.Stat(filepath.Join(home, removed)); !os.IsNotExist(err) {
			t.Errorf("%s still exists after pruning unused geo files", removed)
		}
	}
	if _, err := os.Stat(filepath.Join(home, "GEOIP.metadb")); err != nil {
		t.Errorf("GEOIP.metadb stat error = %v, want used MMDB file preserved", err)
	}
}

func TestOptimizeProxyNodesDefaultsNonRealityTlsToChrome120(t *testing.T) {
	const docYAML = `proxies:
  - name: plain-tls
    type: vless
    server: 1.2.3.4
    port: 443
    uuid: 2a70e3a9-b4ce-4f20-908d-e99950a0a611
    tls: true
  - name: reality-tls
    type: vless
    server: 1.2.3.4
    port: 443
    uuid: 2a70e3a9-b4ce-4f20-908d-e99950a0a611
    tls: true
    reality-opts: {public-key: SbVKOEMjK0sIlbwg4akyBg5mL5KZwwB-ed4eEE7YnRc, short-id: 0123}
  - name: explicit-fp
    type: trojan
    server: 1.2.3.4
    port: 443
    password: secret
    tls: true
    client-fingerprint: firefox
`
	var doc yaml.Node
	if err := yaml.Unmarshal([]byte(docYAML), &doc); err != nil {
		t.Fatalf("yaml.Unmarshal = %v", err)
	}
	root, err := documentMapping(&doc)
	if err != nil {
		t.Fatalf("documentMapping = %v", err)
	}
	optimizeProxyNodes(root)

	var decoded struct {
		Proxies []map[string]any `yaml:"proxies"`
	}
	if err := doc.Decode(&decoded); err != nil {
		t.Fatalf("doc.Decode = %v", err)
	}
	got := map[string]any{}
	for _, p := range decoded.Proxies {
		got[fmt.Sprint(p["name"])] = p["client-fingerprint"]
	}
	if got["plain-tls"] != "chrome120" {
		t.Errorf("plain-tls client-fingerprint = %#v, want chrome120", got["plain-tls"])
	}
	if got["reality-tls"] != "chrome" {
		t.Errorf("reality-tls client-fingerprint = %#v, want chrome", got["reality-tls"])
	}
	if got["explicit-fp"] != "firefox" {
		t.Errorf("explicit-fp client-fingerprint = %#v, want firefox", got["explicit-fp"])
	}
}

func TestApplyZeroRatedSniOverrideUpdatesTlsAndWsAndSkipsReality(t *testing.T) {
	for _, invalid := range []string{"", "1.1.1.1", "localhost", "https://m.tiktok.com", "bad host.vn", "-bad.com", "bad-.com"} {
		if got := sanitizeSniOverrideHost(invalid); got != "" {
			t.Errorf("sanitizeSniOverrideHost(%q) = %q, want empty", invalid, got)
		}
	}
	if got := sanitizeSniOverrideHost(" M.TikTok.COM. "); got != "m.tiktok.com" {
		t.Errorf("sanitizeSniOverrideHost normalization = %q, want m.tiktok.com", got)
	}

	const profileYAML = `mixed-port: 7890
proxies:
  - name: vless-ws
    type: vless
    server: 1.2.3.4
    port: 443
    uuid: 2a70e3a9-b4ce-4f20-908d-e99950a0a611
    tls: true
    servername: old.example.com
    network: ws
    ws-opts:
      path: /ws
      headers:
        Host: old.example.com
  - name: reality-node
    type: vless
    server: 1.2.3.4
    port: 443
    uuid: 2a70e3a9-b4ce-4f20-908d-e99950a0a611
    tls: true
    servername: yahoo.com
    reality-opts: {public-key: SbVKOEMjK0sIlbwg4akyBg5mL5KZwwB-ed4eEE7YnRc, short-id: 0123}
  - name: trojan-node
    type: trojan
    server: 1.2.3.4
    port: 443
    password: secret
    sni: old-trojan.example.com
  - name: hy2-node
    type: hysteria2
    server: 1.2.3.4
    port: 443
    password: secret
    sni: old-hy2.example.com
  - name: ss-node
    type: ss
    server: 1.2.3.4
    port: 8388
    cipher: aes-128-gcm
    password: secret
proxy-groups:
  - {name: g, type: select, proxies: [vless-ws, reality-node, trojan-node, hy2-node, ss-node]}
rules:
  - MATCH,g
`
	path := writeBaseProfile(t, profileYAML)
	base, err := handleGetProfileBase(PathParams{Path: path})
	if err != nil {
		t.Fatalf("handleGetProfileBase = %v", err)
	}
	overlay := overlayOf(t, base, []string{"MATCH,g"}, map[string]any{
		"x-sni-override": "M.TikTok.com",
	})
	configPath := filepath.Join(t.TempDir(), "config.yaml")
	if _, err := loadConfigWithBase(&SetupBase{Path: path, Overlay: overlay}, configPath); err != nil {
		t.Fatalf("loadConfigWithBase = %v", err)
	}

	rawBytes, err := os.ReadFile(configPath)
	if err != nil {
		t.Fatalf("ReadFile(config.yaml) = %v", err)
	}
	if bytes.Contains(rawBytes, []byte("x-sni-override")) {
		t.Errorf("expected x-sni-override key to be stripped from output config.yaml")
	}

	raw, err := readRawConfig(configPath)
	if err != nil {
		t.Fatalf("readRawConfig = %v", err)
	}
	byName := map[string]map[string]any{}
	for _, p := range raw.Proxy {
		byName[fmt.Sprint(p["name"])] = p
	}
	if byName["vless-ws"]["servername"] != "m.tiktok.com" || byName["vless-ws"]["skip-cert-verify"] != true {
		t.Errorf("vless-ws = %#v, want servername=m.tiktok.com and skip-cert-verify=true", byName["vless-ws"])
	}
	wsHeaders := byName["vless-ws"]["ws-opts"].(map[string]any)["headers"].(map[string]any)
	if wsHeaders["Host"] != "m.tiktok.com" {
		t.Errorf("vless-ws ws-opts.headers.Host = %#v, want m.tiktok.com", wsHeaders["Host"])
	}
	if byName["reality-node"]["servername"] != "yahoo.com" || byName["reality-node"]["skip-cert-verify"] == true {
		t.Errorf("reality-node = %#v, want yahoo.com and no forced skip-cert-verify", byName["reality-node"])
	}
	if byName["trojan-node"]["sni"] != "m.tiktok.com" || byName["trojan-node"]["skip-cert-verify"] != true {
		t.Errorf("trojan-node = %#v, want sni=m.tiktok.com and skip-cert-verify=true", byName["trojan-node"])
	}
	if byName["hy2-node"]["sni"] != "m.tiktok.com" || byName["hy2-node"]["skip-cert-verify"] != true {
		t.Errorf("hy2-node = %#v, want sni=m.tiktok.com and skip-cert-verify=true", byName["hy2-node"])
	}
	if _, exists := byName["ss-node"]["sni"]; exists {
		t.Errorf("ss-node unexpectedly got sni field: %#v", byName["ss-node"])
	}

	customYAML := "x-sni-override: dl.kgvn.garenanow.com\n" + profileYAML
	customPath := writeBaseProfile(t, customYAML)
	customCfg, err := loadConfig(customPath)
	if err != nil {
		t.Fatalf("loadConfig(custom with x-sni-override) = %v", err)
	}
	if customCfg.Proxies["trojan-node"] == nil {
		t.Fatalf("trojan-node missing from parsed customCfg")
	}
}
