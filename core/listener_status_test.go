package core

import (
	"net"
	"testing"

	"github.com/metacubex/mihomo/listener"
	"github.com/metacubex/mihomo/tunnel"
)

func TestListenerStatusDoesNotTrustRequestedPort(t *testing.T) {
	if isRunning.Load() {
		t.Fatal("unexpected running core")
	}
	blocker, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer blocker.Close()
	port := blocker.Addr().(*net.TCPAddr).Port
	defer listener.SetAllowLan(listener.AllowLan())
	listener.SetAllowLan(false)
	isRunning.Store(true)
	defer func() { listener.ReCreateMixed(0, tunnel.Tunnel); isRunning.Store(false) }()
	listener.ReCreateMixed(port, tunnel.Tunnel)
	if got := handleListenerStatus(); got.Port != 0 || got.Tun {
		t.Fatalf("occupied port reported ready: %+v", got)
	}
	blocker.Close()
	listener.ReCreateMixed(port, tunnel.Tunnel)
	if got := handleListenerStatus(); got.Port != port {
		t.Fatalf("live port missing: %+v", got)
	}
	isRunning.Store(false)
	if got := handleListenerStatus(); got.Port != 0 || got.Tun {
		t.Fatalf("stopped listener reported ready: %+v", got)
	}
}
