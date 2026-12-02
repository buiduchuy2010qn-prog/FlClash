//go:build linux

package tun

import (
	"errors"
	"io"
	"net"
	"net/netip"
	"os/exec"
	"syscall"
	"testing"
	"time"
	"unsafe"

	_ "github.com/metacubex/mihomo/dns"
	LC "github.com/metacubex/mihomo/listener/config"
	"github.com/metacubex/mihomo/listener/sing_tun"
	"github.com/metacubex/mihomo/tunnel"
	"golang.org/x/sys/unix"
)

func TestDupFdCloexecSetsFlagAndStopsChildInheritance(t *testing.T) {
	var pipeFds [2]int
	if err := syscall.Pipe(pipeFds[:]); err != nil {
		t.Fatalf("pipe: %v", err)
	}
	readFd := pipeFds[0]
	writeFd := pipeFds[1]
	defer func() { _ = syscall.Close(readFd) }()

	dupWriteFd, err := dupFdCloexec(writeFd)
	_ = syscall.Close(writeFd)
	if err != nil {
		t.Fatalf("dupFdCloexec: %v", err)
	}

	flags, err := unix.FcntlInt(uintptr(dupWriteFd), unix.F_GETFD, 0)
	if err != nil {
		_ = syscall.Close(dupWriteFd)
		t.Fatalf("F_GETFD: %v", err)
	}
	if flags&unix.FD_CLOEXEC == 0 {
		_ = syscall.Close(dupWriteFd)
		t.Fatalf("expected FD_CLOEXEC to be set on dup fd, got %#x", flags)
	}

	cmd := exec.Command("sleep", "0.5")
	if err := cmd.Start(); err != nil {
		_ = syscall.Close(dupWriteFd)
		t.Fatalf("start child: %v", err)
	}
	defer func() { _ = cmd.Wait() }()

	_ = syscall.Close(dupWriteFd)

	done := make(chan error, 1)
	go func() {
		var buf [1]byte
		_, err := syscall.Read(readFd, buf[:])
		done <- err
	}()

	select {
	case err := <-done:
		if err != nil && !errors.Is(err, io.EOF) {
			t.Fatalf("expected clean EOF, got %v", err)
		}
	case <-time.After(150 * time.Millisecond):
		t.Fatal("child process kept duplicated fd open after parent closed it")
	}
}

func TestDupFdCloexecTunCloseDestroysInterfaceWithLiveChild(t *testing.T) {
	tunFile, err := syscall.Open("/dev/net/tun", syscall.O_RDWR|syscall.O_NONBLOCK, 0)
	if err != nil {
		t.Skipf("skipping kernel tun check without /dev/net/tun: %v", err)
	}

	ifName := "flclashtesttun0"
	var ifr [40]byte
	copy(ifr[:], ifName)
	*(*uint16)(unsafe.Pointer(&ifr[16])) = unix.IFF_TUN | unix.IFF_NO_PI
	if _, _, errno := syscall.Syscall(syscall.SYS_IOCTL, uintptr(tunFile), uintptr(unix.TUNSETIFF), uintptr(unsafe.Pointer(&ifr[0]))); errno != 0 {
		_ = syscall.Close(tunFile)
		t.Skipf("skipping kernel tun check without CAP_NET_ADMIN: %v", errno)
	}

	dupFd, err := dupFdCloexec(tunFile)
	_ = syscall.Close(tunFile)
	if err != nil {
		t.Fatalf("dupFdCloexec: %v", err)
	}

	options := LC.Tun{
		Enable:         true,
		Device:         ifName,
		Stack:          LC.Tun{}.Stack,
		Inet4Address:   []netip.Prefix{netip.MustParsePrefix("198.18.0.1/30")},
		MTU:            1400,
		UDPTimeout:     60,
		FileDescriptor: dupFd,
	}
	listener, err := sing_tun.New(options, tunnel.Tunnel)
	if err != nil {
		_ = syscall.Close(dupFd)
		t.Fatalf("sing_tun.New: %v", err)
	}

	cmd := exec.Command("sleep", "0.5")
	if err := cmd.Start(); err != nil {
		_ = listener.Close()
		t.Fatalf("start child: %v", err)
	}
	defer func() { _ = cmd.Wait() }()

	if err := listener.Close(); err != nil {
		t.Fatalf("listener.Close: %v", err)
	}

	if _, err := net.InterfaceByName(ifName); err == nil {
		t.Fatalf("interface %s still exists after listener.Close while child process is running", ifName)
	}
}
