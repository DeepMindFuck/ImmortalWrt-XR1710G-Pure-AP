# Changelog

All notable changes to the **XR1710G Pure AP** branch are documented here.

## v6.18.66-ap-r1 (2026-12-09) — Initial Open-Source Pure AP Release

### Upstream Sync
- Upgraded Linux kernel `6.18.60 -> 6.18.66` (synced from `openwrt/openwrt@7f31e2bf1ee9`).
- Upgraded `mac80211` backports to `7.2-r20`, `mt76` to `2026.11.27~10be1829-r14`, `hostapd` to `2026.08.07~831364bf-r10`, `busybox` to `1.38.0-r7`, and `netifd`/`ubus` to `2026-11-23`.
- Synced upstream Airoha `6.18` regmap/multi-zone thermal driver patches (`260-*`, `262-*`, `402-09-*`) and `mac80211` invalid EHT GI guard (`999`).

### Hardware, Kernel & Wi-Fi 7 Fixes
- **`hostapd` (patches `998` & `999`)**: Fixed Wi-Fi 7 single-wiphy multi-radio (`CONFIG_IEEE80211BE`) event routing in `driver_nl80211_event.c` so `NL80211_CMD_PROBE_CLIENT` (`POLL_STA`), `STA_OPMODE_CHANGED`, and `CONN_FAILED` dispatch through `bss->ctx` instead of `drv->ctx`. Restored 5GHz `POLL_STA` from `0/5` silent drops to `10/10` sub-millisecond `AP-STA-POLL-OK`.
- **DTS (`an7581.dtsi`)**: Fixed `#thermal-sensor-cells = <1>` and added `cpu_die_thermal` zone, resolving `airoha-thermal` probe `-2` and enabling dual CPU thermal monitoring (`cpu-thermal` + `cpu-die-thermal`).
- **`mt76` / `mt7996e`**:
  - Added runtime module parameter `mt76.npu_enable` (patch `9997`, default `0` in Pure AP mode) for zero-rebuild A/B fallback.
  - Fixed `twt_stats` and `rdd_monitor` debugfs Oops (patch `9996`).
  - Rebased `reg_lock` irqsave panic fix (`127`), NPU RX refill ownership (`126`), NPU SER recovery (`128`), warm-reboot DMA quiesce (`133`), and 5s MIB deadline (`134`).
- **Kernel clock & PPE**:
  - Dropped atomic-context `usleep_range` in `en7581_pci_disable` (patch `915`).
  - Reported unsupported EN7581 MT7996 PPE flow stats as `n/a` instead of misleading zeros (`9999-15`).
- **Board `03_wireless`**: Preserves existing wireless UCI configuration across sysupgrade instead of overwriting radio channels/disable states.

### Pure L2 Bridge AP Profile & Hardening
- Added minimal `1710-pure-ap.config` seed (~152 packages, removing `firewall4`, `dnsmasq-full`, `odhcpd`, `ppp`, `sqm`, and PON watchdogs).
- Added first-boot `98-pure-ap-network`: bridges all 4 ports (`wan`, `lan2`, `lan3`, `lan4`) into `br-lan` (`multicast_snooping=0`) with DHCP client management IP while preserving existing custom AP configs on sysupgrade.
- Added `ap-irq-rps.sh` + hotplug/rc.local hooks: dedicates CPU0 to `mt7996e` MSI and offloads `airoha_eth.0` to CPU2 / `airoha_eth.4` to CPU1 with 4-core RPS, eliminating high-throughput `sched: RT throttling activated`.
- Hardened `sysctl.conf` (`kernel.panic=3`, `kernel.panic_on_oops=1`, `ip_forward=0`), removed `99-kernel-oops-debug.conf`, added `99-pure-ap-services` (missing LuCI theme fallback to `bootstrap` + `wpad`/`fan` guard), and bundled `ap-health-check.sh`.

### Verification & CI
- Added 8-gate offline anti-brick verification suite (`scripts/pure-ap/verify-gates.sh`, including ARM64 `objdump` `vmlinux` vs `cfg80211.ko` `struct net_device` offset assertion).
- Added GitHub Actions cloud build & Release workflow (`.github/workflows/build-pure-ap.yml`) and privacy audit gate (`scripts/pure-ap/privacy-audit.sh`).
