package core

import (
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"net"
	"runtime"
	"strings"
	"time"

	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/hub/route"
	"github.com/metacubex/mihomo/log"
)

const defaultSafeControllerOrigin = "http://127.0.0.1"

func init() {
	// Embedded core must never allow external controller HTTP endpoints to
	// rewrite configs, restart, or self-upgrade the host binary.
	route.SetEmbedMode(true)
}

func sanitizeControllerAddress(addr string, forceLoopback bool) string {
	trimmed := strings.TrimSpace(addr)
	if trimmed == "" {
		return ""
	}
	host, port, err := net.SplitHostPort(trimmed)
	if err != nil || port == "" {
		return trimmed
	}
	if !forceLoopback {
		return trimmed
	}
	if strings.EqualFold(host, "localhost") {
		return trimmed
	}
	ip := net.ParseIP(host)
	if ip != nil && ip.IsLoopback() {
		return trimmed
	}
	return net.JoinHostPort("127.0.0.1", port)
}

func generateControllerSecret() string {
	var buf [16]byte
	if _, err := rand.Read(buf[:]); err == nil {
		return hex.EncodeToString(buf[:])
	}
	return fmt.Sprintf("%032x", time.Now().UnixNano())
}

func ensureControllerSecret(secret string, hasController bool) string {
	if !hasController {
		return secret
	}
	if strings.TrimSpace(secret) != "" {
		return secret
	}
	return generateControllerSecret()
}

func sanitizeControllerOrigins(origins []string, allowPrivate bool, hasController bool) ([]string, bool) {
	if !hasController {
		return origins, allowPrivate
	}
	filtered := make([]string, 0, len(origins))
	hadWildcardOrEmpty := len(origins) == 0
	for _, origin := range origins {
		trimmed := strings.TrimSpace(origin)
		if trimmed == "" || strings.Contains(trimmed, "*") {
			hadWildcardOrEmpty = true
			continue
		}
		filtered = append(filtered, trimmed)
	}
	if hadWildcardOrEmpty {
		allowPrivate = false
	}
	// chi/cors treats an empty AllowedOrigins slice (with AllowOriginFunc == nil)
	// as allowedOriginsAll = true ("*"). Always install a strict loopback origin
	// when no explicit safe origins remain.
	if len(filtered) == 0 {
		filtered = []string{defaultSafeControllerOrigin}
		allowPrivate = false
	}
	return filtered, allowPrivate
}

// sanitizeConfigSecurity hardens untrusted subscription controller settings
// before applying them to the running Core.
func sanitizeConfigSecurity(cfg *config.Config) *config.Config {
	if cfg == nil || cfg.Controller == nil {
		return cfg
	}
	controller := cfg.Controller
	forceLoopback := runtime.GOOS == "android" || (cfg.General != nil && !cfg.General.AllowLan)

	if controller.ExternalControllerUnix != "" || controller.ExternalControllerPipe != "" {
		controller.ExternalControllerUnix = ""
		controller.ExternalControllerPipe = ""
		log.Warnln("security guard: stripped unauthenticated external-controller-unix/pipe binding")
	}

	origAddr := controller.ExternalController
	origTLS := controller.ExternalControllerTLS
	controller.ExternalController = sanitizeControllerAddress(origAddr, forceLoopback)
	controller.ExternalControllerTLS = sanitizeControllerAddress(origTLS, forceLoopback)
	if controller.ExternalController != origAddr || controller.ExternalControllerTLS != origTLS {
		log.Warnln("security guard: restricted external-controller binding to loopback")
	}

	hasController := controller.ExternalController != "" ||
		controller.ExternalControllerTLS != ""

	origSecret := controller.Secret
	controller.Secret = ensureControllerSecret(origSecret, hasController)
	if controller.Secret != origSecret {
		log.Warnln("security guard: generated random secret for active external-controller")
	}

	origOrigins := append([]string(nil), controller.Cors.AllowOrigins...)
	origPrivate := controller.Cors.AllowPrivateNetwork
	controller.Cors.AllowOrigins, controller.Cors.AllowPrivateNetwork = sanitizeControllerOrigins(
		controller.Cors.AllowOrigins,
		controller.Cors.AllowPrivateNetwork,
		hasController,
	)
	if origPrivate != controller.Cors.AllowPrivateNetwork || len(controller.Cors.AllowOrigins) != len(origOrigins) {
		log.Warnln("security guard: hardened external-controller CORS policy")
	}
	return cfg
}
