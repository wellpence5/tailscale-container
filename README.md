## Important Notice
If your only concern is to route Tailscale traffic through Mullvad, it would be easier to just use Tailscale's paid addon.
This scripts is mainly useful if you're locked behind tight georestrictions like China's GFW and you need Tailscale's traffic to route through your PC's Mullvad tunnel.
This script would also be useful to you if you are really concerned about privacy and would not want Tailscale from knowing your Mullvad account. 

# tailscalebox

Run Tailscale through Mullvad VPN on Linux using a network namespace.

## The problem

If you run Mullvad and Tailscale simultaneously, Mullvad's firewall drops Tailscale 
traffic since it only allows packets going through its own `wg0-mullvad` interface. 
The naive fix — split tunneling Tailscale out of Mullvad — breaks things if you're 
behind the GFW, since Tailscale's control plane (`controlplane.tailscale.com`) is 
blocked and needs to route through Mullvad to work.

## The solution

Run Tailscale inside a Linux network namespace that routes all its traffic through 
Mullvad's tunnel. The two VPNs never touch the same network stack.
Tailscale(Namespace) -> Mullvad(wg0-mullvad) -> Physical NIC -> Internet

## Requirements

- Linux (tested on Ubuntu 24.04)
- Mullvad VPN installed and connected
- Tailscale installed
- `iptables`, `iproute2`,`socat` (standard on most distros)

## Usage

1. Stop the system Tailscale service if running:
```bash
   sudo systemctl stop tailscaled
   sudo systemctl disable tailscaled
```

2. Make the script executable:
```bash
   chmod +x tail.sh
   chmod +x tailstop.sh
```

3. Run it (Mullvad must be connected first):
```bash
   sudo ./tail.sh
```

4. On first run, Tailscale will print an authentication URL. Open it in your browser.
   Subsequent runs will reconnect automatically.

5. To close it, run tailsttop.sh:
```bash
   ./tailstop.sh
```

## Alias

Add to your `~/.bashrc` or `~/.zshrc`:
```bash
alias tailscalebox='sudo /path/to/tail.sh'
alias tailscaleboxstop='sudo /path/to/tailstop.sh'
alias tsstatus='sudo ip netns exec tailscale-ns tailscale --socket=/run/tailscale-ns.sock status'
alias tsssh='sudo ip netns exec tailscale-ns tailscale --socket=/run/tailscale-ns.sock ssh'
alias tsssh1='ssh -o ProxyCommand="nc -X 5 -x 10.200.200.2:1055 %h %p" -o StrictHostKeyChecking=accept-new'

```

## Notes

- The network namespace is lost on reboot — re-run the script after each reboot
- `wg0-mullvad` is Mullvad's default WireGuard interface name, this should be 
  consistent across installs
- `100.64.0.15` is Mullvad's internal DNS server, used inside the namespace
- Tested with Mullvad using WireGuard protocol and Shadowsocks obfuscation (recommended 
  in China)

## SSH

Two aliases are provided for SSH:

- `tsssh` — uses Tailscale's built-in SSH command routed through the namespace socket.
  Clean and simple but does not accept standard OpenSSH flags.

- `tsssh1` — uses regular OpenSSH routed through the SOCKS5 proxy. This was necessary
  because `tailscale ssh` threw a host key verification error that could not be bypassed
  without `-o StrictHostKeyChecking`, which `tailscale ssh` does not support. Use this
  as your primary SSH alias.

## Security Notes

- `StrictHostKeyChecking=no` is set in the `tsssh1` alias for the first connection.
  Once you have successfully connected to a device, change it to `accept-new` in your
  `~/.zshrc`: `alias tsssh1='ssh -o ProxyCommand="nc -X 5 -x 10.200.200.2:1055 %h %p" -o StrictHostKeyChecking=accept-new'`

  `accept-new` accepts unknown hosts on first connect but warns you if the key ever
   changes, protecting against MITM attacks on subsequent connections.
- The SOCKS5 proxy is exposed on `10.200.200.2:1055` (the veth interface). This is
  not reachable externally but other local processes on your machine can use it to
  route through Tailscale.
- `net.ipv4.ip_forward=1` is enabled at runtime by the script. It resets on reboot.
- Mullvad can see that you are generating Tailscale traffic, though not its contents.
  If this matters to you, consider self-hosting a Headscale coordination server.
## Teardown

To reset without rebooting:
```bash
sudo ./tailstop.sh
sudo ./tail.sh
```
## Commands

Since Tailscale is running in a namespace, we have to use commands that first enter the namespace to access it:

To check the status, use this command:
```bash
sudo ip netns exec tailscale-ns tailscale --socket=/run/tailscale-ns.sock status
```

To SSH into device connected:
```bash
sudo ip netns exec tailscale-ns tailscale --socket=/run/tailscale-ns.sock ssh user@<tailscale-ip>
```

Other subsequent Tailscale commands will follow the same format.

I recommend using aliases for these commands if they will be run frequently. Also check the Aliases tab for important aliases to add.
Add to your `~/.bashrc` or `~/.zshrc`:
```bash
alias tsstatus='sudo ip netns exec tailscale-ns tailscale --socket=/run/tailscale-ns.sock status'
alias tsssh='sudo ip netns exec tailscale-ns tailscale --socket=/run/tailscale-ns.sock ssh'
```
Hence the new commands in this case will be:

To check status:
```bash
tsstatus
```

To SSH:
```bash
tsssh user@<tailscale-ip>
```

Remember to run `source ~/.bashrc` or `source ~/.zshrc` to reset the terminal source after adding aliases.
