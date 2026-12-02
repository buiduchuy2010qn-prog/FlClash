//go:build linux || android

package tun

import "golang.org/x/sys/unix"

func dupFdCloexec(fd int) (int, error) {
	return unix.FcntlInt(uintptr(fd), unix.F_DUPFD_CLOEXEC, 0)
}
