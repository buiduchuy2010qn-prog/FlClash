package core

import (
	"testing"

	"github.com/metacubex/chi"
	"github.com/metacubex/http"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/hub/route"
)

type testResponseRecorder struct {
	header http.Header
	status int
}

func (r *testResponseRecorder) Header() http.Header         { return r.header }
func (r *testResponseRecorder) Write(p []byte) (int, error) { return len(p), nil }
func (r *testResponseRecorder) WriteHeader(code int)        { r.status = code }

func TestSanitizeControllerAddress(t *testing.T) {
	if got := sanitizeControllerAddress("", true); got != "" {
		t.Fatalf("empty address mismatch: got %q", got)
	}
	for _, raw := range []string{"0.0.0.0:9090", ":9090", "[::]:9090", "192.168.1.10:9090"} {
		if got := sanitizeControllerAddress(raw, true); got != "127.0.0.1:9090" {
			t.Fatalf("expected loopback bind for %q, got %q", raw, got)
		}
	}
	for _, safe := range []string{"127.0.0.1:9090", "[::1]:9090", "localhost:9090"} {
		if got := sanitizeControllerAddress(safe, true); got != safe {
			t.Fatalf("expected loopback %q preserved, got %q", safe, got)
		}
	}
	if got := sanitizeControllerAddress("0.0.0.0:9090", false); got != "0.0.0.0:9090" {
		t.Fatalf("expected explicit allow-lan bind kept when forceLoopback=false, got %q", got)
	}
}

func TestSanitizeControllerSecretAndCors(t *testing.T) {
	cfg := &config.Config{
		General: &config.General{AllowLan: false},
		Controller: &config.Controller{
			ExternalController:     "0.0.0.0:9090",
			ExternalControllerUnix: "/tmp/untrusted.sock",
			ExternalControllerPipe: `\\.\pipe\untrusted`,
			Secret:                 "",
			Cors: config.Cors{
				AllowOrigins:        []string{"*", "https://*", "http://localhost:8080"},
				AllowPrivateNetwork: true,
			},
		},
	}
	sanitizeConfigSecurity(cfg)
	if cfg.Controller.ExternalController != "127.0.0.1:9090" {
		t.Fatalf("unexpected controller addr: %q", cfg.Controller.ExternalController)
	}
	if cfg.Controller.ExternalControllerUnix != "" || cfg.Controller.ExternalControllerPipe != "" {
		t.Fatalf("expected unix/pipe controller stripped, got unix=%q pipe=%q", cfg.Controller.ExternalControllerUnix, cfg.Controller.ExternalControllerPipe)
	}
	if len(cfg.Controller.Secret) != 32 {
		t.Fatalf("expected 32-char generated secret, got %q", cfg.Controller.Secret)
	}
	if len(cfg.Controller.Cors.AllowOrigins) != 1 || cfg.Controller.Cors.AllowOrigins[0] != "http://localhost:8080" {
		t.Fatalf("expected wildcards stripped, got %#v", cfg.Controller.Cors.AllowOrigins)
	}
	if cfg.Controller.Cors.AllowPrivateNetwork {
		t.Fatal("expected AllowPrivateNetwork reset when wildcard origin was stripped")
	}

	disabled := &config.Config{
		General:    &config.General{AllowLan: false},
		Controller: &config.Controller{Secret: ""},
	}
	sanitizeConfigSecurity(disabled)
	if disabled.Controller.Secret != "" {
		t.Fatalf("expected empty secret when controller disabled, got %q", disabled.Controller.Secret)
	}
}

func TestSanitizeControllerCorsRejectsEvilOriginThroughChiCors(t *testing.T) {
	for _, tc := range []struct {
		name    string
		origins []string
	}{
		{name: "wildcard_only", origins: []string{"*"}},
		{name: "empty_slice", origins: nil},
		{name: "glob_wildcard", origins: []string{"https://*", "http://*"}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			origins, allowPrivate := sanitizeControllerOrigins(tc.origins, true, true)
			if allowPrivate {
				t.Fatalf("expected allowPrivate=false for %s", tc.name)
			}
			if len(origins) == 0 {
				t.Fatalf("expected non-empty safe origin list so chi/cors does not enable allowedOriginsAll")
			}

			r := chi.NewRouter()
			(route.Cors{AllowOrigins: origins, AllowPrivateNetwork: allowPrivate}).Apply(r)
			r.Get("/version", func(w http.ResponseWriter, req *http.Request) {
				w.WriteHeader(http.StatusOK)
			})

			req, err := http.NewRequest(http.MethodGet, "/version", nil)
			if err != nil {
				t.Fatalf("NewRequest failed: %v", err)
			}
			req.Header.Set("Origin", "https://evil.example")
			rec := &testResponseRecorder{header: make(http.Header)}
			r.ServeHTTP(rec, req)
			if got := rec.Header().Get("Access-Control-Allow-Origin"); got != "" {
				t.Fatalf("expected evil origin rejected, got Access-Control-Allow-Origin=%q", got)
			}
		})
	}
}
