package core

import (
	"runtime/debug"
	"sync/atomic"
	"testing"
)

func restoreRuntimeMemorySettings(t *testing.T) {
	t.Helper()
	prevLimit := debug.SetMemoryLimit(-1)
	prevGC := debug.SetGCPercent(-1)
	prevMode := CurrentMemoryMode()
	prevRelease := triggerMemoryReleaseFn
	t.Cleanup(func() {
		memoryModeMu.Lock()
		currentMemoryMode = prevMode
		memoryModeMu.Unlock()
		triggerMemoryReleaseFn = prevRelease
		debug.SetMemoryLimit(prevLimit)
		debug.SetGCPercent(prevGC)
	})
}

func TestNormalizeMemoryMode(t *testing.T) {
	cases := []struct {
		raw  string
		want string
	}{
		{"low", MemoryModeLow},
		{" LOW ", MemoryModeLow},
		{"balanced", MemoryModeBalanced},
		{"Balanced", MemoryModeBalanced},
		{"maximum", MemoryModeMaximum},
		{"MAXiMuM", MemoryModeMaximum},
		{"", defaultMemoryMode()},
		{"unknown", defaultMemoryMode()},
	}
	for _, tc := range cases {
		if got := NormalizeMemoryMode(tc.raw); got != tc.want {
			t.Fatalf("NormalizeMemoryMode(%q) = %q, want %q", tc.raw, got, tc.want)
		}
	}
}

func TestSetMemoryModeAppliesRuntimeBudgets(t *testing.T) {
	restoreRuntimeMemorySettings(t)

	var gcTriggers atomic.Int32
	triggerMemoryReleaseFn = func() {
		gcTriggers.Add(1)
	}

	if got := SetMemoryMode("low"); got != MemoryModeLow {
		t.Fatalf("SetMemoryMode(low) = %q, want %q", got, MemoryModeLow)
	}
	if limit := debug.SetMemoryLimit(-1); limit != memoryLimitLowBytes {
		t.Fatalf("low SetMemoryLimit = %d, want %d", limit, memoryLimitLowBytes)
	}
	if gc := debug.SetGCPercent(-1); gc != gcPercentLow {
		t.Fatalf("low SetGCPercent = %d, want %d", gc, gcPercentLow)
	}
	if CurrentMemoryMode() != MemoryModeLow {
		t.Fatalf("CurrentMemoryMode() = %q, want %q", CurrentMemoryMode(), MemoryModeLow)
	}
	if gcTriggers.Load() != 1 {
		t.Fatalf("gcTriggers after low = %d, want 1", gcTriggers.Load())
	}

	if got := SetMemoryMode("balanced"); got != MemoryModeBalanced {
		t.Fatalf("SetMemoryMode(balanced) = %q, want %q", got, MemoryModeBalanced)
	}
	if limit := debug.SetMemoryLimit(-1); limit != memoryLimitBalancedBytes {
		t.Fatalf("balanced SetMemoryLimit = %d, want %d", limit, memoryLimitBalancedBytes)
	}
	if gc := debug.SetGCPercent(-1); gc != gcPercentBalanced {
		t.Fatalf("balanced SetGCPercent = %d, want %d", gc, gcPercentBalanced)
	}
	if gcTriggers.Load() != 2 {
		t.Fatalf("gcTriggers after switching to balanced = %d, want 2", gcTriggers.Load())
	}

	if got := SetMemoryMode("maximum"); got != MemoryModeMaximum {
		t.Fatalf("SetMemoryMode(maximum) = %q, want %q", got, MemoryModeMaximum)
	}
	if limit := debug.SetMemoryLimit(-1); limit != memoryLimitMaxBytes {
		t.Fatalf("maximum SetMemoryLimit = %d, want %d", limit, memoryLimitMaxBytes)
	}
	if gc := debug.SetGCPercent(-1); gc != gcPercentMaximum {
		t.Fatalf("maximum SetGCPercent = %d, want %d", gc, gcPercentMaximum)
	}
	if gcTriggers.Load() != 2 {
		t.Fatalf("maximum must not trigger GC release, got %d triggers", gcTriggers.Load())
	}
}

func TestHandleSetMemoryMode(t *testing.T) {
	restoreRuntimeMemorySettings(t)
	triggerMemoryReleaseFn = func() {}

	if err := handleSetMemoryMode(MemoryModeParams{Mode: "LOW"}); err != nil {
		t.Fatalf("handleSetMemoryMode returned error: %v", err)
	}
	if CurrentMemoryMode() != MemoryModeLow {
		t.Fatalf("CurrentMemoryMode() = %q, want %q", CurrentMemoryMode(), MemoryModeLow)
	}
}
