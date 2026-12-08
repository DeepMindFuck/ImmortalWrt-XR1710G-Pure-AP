# Contributing to XR1710G Pure AP

Contributions, bug fixes, upstream patch rebases, and Wi-Fi 7 tuning reports are warmly welcome!

## Principles

1. **Keep the Pure AP baseline pure**: Do not add DHCP servers, NAT/firewall stacks, VPN/proxy clients, or PON daemons to `1710-pure-ap.config`. Users who want a full router can follow the AI Customization Prompts in `README.md` or use `1710.config`.
2. **Respect upstream attribution & GPL-2.0-only**: Always keep original `From:` / `Signed-off-by:` / `Origin:` headers when porting or rebasing patches from `openwrt`, `immortalwrt`, `naoki66`, `iscle`, or MediaTek `mt76`.
3. **Never ship untested ABI changes**: Whenever you touch kernel configs, kernel patches, or DTS, run a clean rebuild of `target/linux` + `mac80211` + `mt76` and pass `bash scripts/pure-ap/verify-gates.sh`.
4. **Zero privacy leakage**: Always run `bash scripts/pure-ap/privacy-audit.sh` before opening a PR.
