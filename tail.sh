#!/bin/bash
echo "Starting Tailscale auto script..."
#check if mullvad is running
if ! mullvad status | grep -q "Connected"; then
  echo "Connect Mullvad first you idiot!"
  exit 1
fi
#creating the tailscale namespace
sudo ip netns add tailscale-ns
#creating the veth pair or pseudo eth cable idk
sudo ip link add veth-host type veth peer name veth-ns
#moving one end to the pseudo eth cable
sudo ip link set veth-ns netns tailscale-ns
#assigning ips and bring up both ends
sudo ip addr add 10.200.200.1/24 dev veth-host
sudo ip link set veth-host up
sudo ip netns exec tailscale-ns ip addr add 10.200.200.2/24 dev veth-ns
sudo ip netns exec tailscale-ns ip link set veth-ns up
sudo ip netns exec tailscale-ns ip link set lo up
#setting up default route inside namespace
sudo ip netns exec tailscale-ns ip route add default via 10.200.200.1
#enabling ip forwarding and NAT
sudo sysctl -w net.ipv4.ip_forward=1
sudo iptables -t nat -A POSTROUTING -s 10.200.200.0/24 -o wg0-mullvad -j MASQUERADE
#giving it dns or sth
sudo mkdir -p /etc/netns/tailscale-ns
echo "nameserver 100.64.0.15" | sudo tee /etc/netns/tailscale-ns/resolv.conf
#this is end test to get visual confirmation it actually works
sudo ip netns exec tailscale-ns curl https://am.i.mullvad.net/json && echo ""
#running it now in the namespace
#Added socks5 localhost to use tailscales ssh function directly instead of normal ssh
sudo ip netns exec tailscale-ns tailscaled --tun=userspace-networking --socket=/run/tailscale-ns.sock --socks5-server=localhost:1055 &
# Forward SOCKS5 proxy out of namespace
sudo ip netns exec tailscale-ns socat TCP-LISTEN:1055,fork,bind=10.200.200.2 TCP:127.0.0.1:1055 &

echo "If shit isnt working, type the command 'sudo ip netns exec tailscale-ns ping -c 3 10.200.200.1'"
