//go:build android

// (0.98.2) Android 11 and later refuse the usual way of listing the network interfaces to apps;
// Tailscale then sees no network at all. anet lists them the way Android still allows.
package main

import (
	"net"

	"github.com/wlynxg/anet"
	"tailscale.com/net/netmon"
)

func init() {
	netmon.RegisterInterfaceGetter(func() ([]netmon.Interface, error) {
		ifs, err := anet.Interfaces()
		if err != nil {
			return nil, err
		}
		out := make([]netmon.Interface, 0, len(ifs))
		for i := range ifs {
			ifc := ifs[i]
			addrs, _ := anet.InterfaceAddrsByInterface(&ifc)
			out = append(out, netmon.Interface{Interface: &ifc, AltAddrs: addrs})
		}
		return out, nil
	})
	_ = net.IPv4len
}
