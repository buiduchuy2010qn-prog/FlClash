package core

import (
	"io"
	"net"
	"sync"
	"syscall"
)

type TunCallbacks interface {
	Protect(fd int) bool
	ResolveUid(protocol int, source, target string) int
	ResolvePackage(uid int) string
}

type tunState struct {
	mu        sync.RWMutex
	listener  io.Closer
	callbacks TunCallbacks
}

func newTunState(callbacks TunCallbacks) *tunState {
	return &tunState{callbacks: callbacks}
}

func (s *tunState) setListener(listener io.Closer) {
	s.mu.Lock()
	s.listener = listener
	s.mu.Unlock()
}

func (s *tunState) clear(beforeLock func()) {
	if beforeLock != nil {
		beforeLock()
	}
	s.mu.Lock()
	listener := s.listener
	s.listener = nil
	s.callbacks = nil
	s.mu.Unlock()

	if listener != nil {
		_ = listener.Close()
	}
}

func (s *tunState) resolveProcess(
	useProcFs bool,
	procFsLookup func(source, target net.Addr) int,
	source, target net.Addr,
) (int, string) {
	s.mu.RLock()
	listener := s.listener
	callbacks := s.callbacks
	s.mu.RUnlock()

	if listener == nil || callbacks == nil {
		return -1, ""
	}
	var protocol int
	switch source.Network() {
	case "udp", "udp4", "udp6":
		protocol = syscall.IPPROTO_UDP
	case "tcp", "tcp4", "tcp6":
		protocol = syscall.IPPROTO_TCP
	}
	var uid int
	if useProcFs && procFsLookup != nil {
		uid = procFsLookup(source, target)
	} else {
		uid = callbacks.ResolveUid(protocol, source.String(), target.String())
	}
	if uid < 0 {
		return -1, ""
	}
	return uid, callbacks.ResolvePackage(uid)
}
