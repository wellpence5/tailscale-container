#!/bin/bash
echo "Stopping Tailscale namespace..."
#Kill tailscaled running in namespace
sudo pkill -f "tailscaled.*tailscale-ns"
#Remove iptables NAT rule
sudo iptables -t nat -D POSTROUTING -s 10.200.200.0/24 -o wg0-mullvad -j MASQUERADE
#Delete the namespace
sudo ip netns del tailscale-ns
#Delete veth-host
sudo ip link del veth-host 2>/dev/null
sudo pkill -f "socat.*10.200.200.2"

echo "Done."
