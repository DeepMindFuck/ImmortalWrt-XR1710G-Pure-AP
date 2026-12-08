# Security Policy

## Pure L2 Bridge AP Security Model

This branch is intentionally designed as a **pure Layer-2 Bridge Wireless AP** placed behind a trusted primary router or firewall:

- L3 IP forwarding (`ip_forward`, `ipv6.conf.all.forwarding`) is disabled by default.
- No DHCP server (`dnsmasq`), DNS server, UPnP, or WAN-facing routing services are installed.
- Only SSH (`dropbear`) and LuCI (`uhttpd`) listen on the management bridge (`br-lan`).
- **Recommendations for deployment**:
  1. Set a strong root password immediately on first boot and switch Dropbear to SSH key-only authentication.
  2. Never expose the AP directly to the public internet (WAN).
  3. If you host untrusted guest/IoT devices on the same AP, either isolate them via VLANs on your upstream switch/router or apply optional bridge `nftables` rules (see `docs/flashing-and-failsafe.md`).

## Reporting a Vulnerability

Please open a GitHub Security Advisory or contact the repository maintainer via GitHub instead of posting sensitive exploit details publicly.
