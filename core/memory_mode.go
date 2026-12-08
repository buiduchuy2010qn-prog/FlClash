package core

import (
	"math"
	"runtime/debug"
	"strings"
	"sync"
	"sync/atomic"

	"github.com/metacubex/mihomo/constant/features"
)

const (
	MemoryModeLow      = "low"
	MemoryModeBalanced = "balanced"
	MemoryModeMaximum  = "maximum"

	memoryLimitLowBytes      int64 = 96 << 20
	memoryLimitBalancedBytes int64 = 160 << 20
	memoryLimitMaxBytes      int64 = math.MaxInt64

	gcPercentLow      = 50
	gcPercentBalanced = 75
	gcPercentMaximum  = 100
)

var (
	memoryModeMu           sync.Mutex
	currentMemoryMode      = defaultMemoryMode()
	memoryModeGCPending    atomic.Bool
	triggerMemoryReleaseFn = triggerAsyncMemoryModeRelease
)

func init() {
	mode := defaultMemoryMode()
	limitBytes, gcPercent := budgetForMemoryMode(mode)
	debug.SetMemoryLimit(limitBytes)
	debug.SetGCPercent(gcPercent)
}

func defaultMemoryMode() string {
	if features.Android {
		return MemoryModeBalanced
	}
	return MemoryModeMaximum
}

// NormalizeMemoryMode canonicalizes arbitrary user/config values into one of
// the supported Go runtime memory budgets, falling back to the platform default.
func NormalizeMemoryMode(raw string) string {
	switch strings.ToLower(strings.TrimSpace(raw)) {
	case MemoryModeLow:
		return MemoryModeLow
	case MemoryModeBalanced:
		return MemoryModeBalanced
	case MemoryModeMaximum:
		return MemoryModeMaximum
	default:
		return defaultMemoryMode()
	}
}

func budgetForMemoryMode(mode string) (limitBytes int64, gcPercent int) {
	switch NormalizeMemoryMode(mode) {
	case MemoryModeLow:
		return memoryLimitLowBytes, gcPercentLow
	case MemoryModeMaximum:
		return memoryLimitMaxBytes, gcPercentMaximum
	default:
		return memoryLimitBalancedBytes, gcPercentBalanced
	}
}

func triggerAsyncMemoryModeRelease() {
	if !memoryModeGCPending.CompareAndSwap(false, true) {
		return
	}
	safeGo("memoryModeGC", func() {
		defer memoryModeGCPending.Store(false)
		handleForceGC()
	})
}

// SetMemoryMode updates Go's soft memory limit and GC target percentage, then
// triggers an asynchronous OS memory release when tightening or using a capped mode.
func SetMemoryMode(mode string) string {
	normalized := NormalizeMemoryMode(mode)
	limitBytes, gcPercent := budgetForMemoryMode(normalized)

	memoryModeMu.Lock()
	previous := currentMemoryMode
	currentMemoryMode = normalized
	debug.SetMemoryLimit(limitBytes)
	debug.SetGCPercent(gcPercent)
	shouldRelease := normalized == MemoryModeLow ||
		(normalized == MemoryModeBalanced && previous != MemoryModeBalanced)
	memoryModeMu.Unlock()

	if shouldRelease && triggerMemoryReleaseFn != nil {
		triggerMemoryReleaseFn()
	}
	return normalized
}

// CurrentMemoryMode returns the currently configured memory budget name.
func CurrentMemoryMode() string {
	memoryModeMu.Lock()
	defer memoryModeMu.Unlock()
	if currentMemoryMode == "" {
		return defaultMemoryMode()
	}
	return currentMemoryMode
}

func handleSetMemoryMode(params MemoryModeParams) error {
	SetMemoryMode(params.Mode)
	return nil
}
