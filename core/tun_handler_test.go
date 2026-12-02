package core

import (
	"net"
	"sync"
	"sync/atomic"
	"testing"
	"time"
)

type fakeTunCloser struct {
	onClose func()
}

func (f *fakeTunCloser) Close() error {
	if f.onClose != nil {
		f.onClose()
	}
	return nil
}

type fakeTunCallbacks struct {
	resolveUid func(protocol int, source, target string) int
	resolvePkg func(uid int) string
}

func (f *fakeTunCallbacks) Protect(int) bool {
	return true
}

func (f *fakeTunCallbacks) ResolveUid(protocol int, source, target string) int {
	if f.resolveUid != nil {
		return f.resolveUid(protocol, source, target)
	}
	return -1
}

func (f *fakeTunCallbacks) ResolvePackage(uid int) string {
	if f.resolvePkg != nil {
		return f.resolvePkg(uid)
	}
	return ""
}

func TestTunStateClearDoesNotBlockOnSlowResolve(t *testing.T) {
	started := make(chan struct{})
	release := make(chan struct{})
	closed := make(chan struct{})
	var unhooked atomic.Bool

	cb := &fakeTunCallbacks{
		resolveUid: func(int, string, string) int {
			close(started)
			<-release
			return 1001
		},
		resolvePkg: func(int) string {
			return "com.example.app"
		},
	}

	state := newTunState(cb)
	state.setListener(&fakeTunCloser{
		onClose: func() {
			close(closed)
		},
	})

	addr := &net.TCPAddr{IP: net.ParseIP("127.0.0.1"), Port: 8080}
	var resolveDone sync.WaitGroup
	resolveDone.Add(1)
	go func() {
		defer resolveDone.Done()
		uid, pkg := state.resolveProcess(false, nil, addr, addr)
		if uid != 1001 || pkg != "com.example.app" {
			t.Errorf("unexpected result from in-flight resolve: uid=%d pkg=%q", uid, pkg)
		}
	}()

	<-started

	clearDone := make(chan struct{})
	go func() {
		state.clear(func() {
			unhooked.Store(true)
		})
		close(clearDone)
	}()

	select {
	case <-closed:
	case <-time.After(200 * time.Millisecond):
		close(release)
		t.Fatal("listener.Close blocked behind in-flight ResolveUid")
	}

	select {
	case <-clearDone:
	case <-time.After(200 * time.Millisecond):
		close(release)
		t.Fatal("clear blocked behind in-flight ResolveUid")
	}

	if !unhooked.Load() {
		t.Fatal("expected hook deactivation to run during clear")
	}

	close(release)
	resolveDone.Wait()
}

func TestTunStateClearReentrantResolveDoesNotDeadlock(t *testing.T) {
	addr := &net.TCPAddr{IP: net.ParseIP("127.0.0.1"), Port: 8080}
	state := newTunState(&fakeTunCallbacks{
		resolveUid: func(int, string, string) int { return 1000 },
		resolvePkg: func(int) string { return "pkg" },
	})
	state.setListener(&fakeTunCloser{
		onClose: func() {
			uid, pkg := state.resolveProcess(false, nil, addr, addr)
			if uid != -1 || pkg != "" {
				t.Errorf("expected empty lookup while closing, got uid=%d pkg=%q", uid, pkg)
			}
		},
	})

	done := make(chan struct{})
	go func() {
		state.clear(nil)
		close(done)
	}()

	select {
	case <-done:
	case <-time.After(200 * time.Millisecond):
		t.Fatal("reentrant resolveProcess during listener.Close deadlocked")
	}
}

func TestTunStateConcurrentResolveAndClear(t *testing.T) {
	addr := &net.TCPAddr{IP: net.ParseIP("127.0.0.1"), Port: 443}
	for range 50 {
		state := newTunState(&fakeTunCallbacks{
			resolveUid: func(int, string, string) int { return 42 },
			resolvePkg: func(int) string { return "com.example" },
		})
		state.setListener(&fakeTunCloser{})

		var wg sync.WaitGroup
		for range 4 {
			wg.Add(1)
			go func() {
				defer wg.Done()
				state.resolveProcess(false, nil, addr, addr)
			}()
		}
		state.clear(nil)
		wg.Wait()
	}
}
