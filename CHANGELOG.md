# Changelog

All notable changes to the **XR1710G Pure AP** branch are documented here.

## v6.18.66-ap-r2 (2026-12-10) — Upstream `mt76`/`mt7996` 27-Patch Stability & Security Update

### Upstream `openwrt/mt76` Sync (`PKG_RELEASE 14 -> 15`, Zero Kernel/mac80211 ABI Change)
- **13 upstream `openwrt/mt76` master fixes (`10be182..ddead0a`, patches `010`–`022`)**:
  - RX/TX memory safety & crash prevention: drop RX frame with header gap past end (`a1b7ca9`), fix out-of-bounds read in `mt7996_mac_add_txs` (`2c24456`), fix possible NULL dereference in `mt76_tx` (`2ca4d42`), drop first fragment without Ethernet header (`025dd5b`).
  - Wi-Fi 7 & stability: hold `wiphy_lock` in L1 SER reset work (`e246c9c`), read station EHT capabilities as little-endian (`cfbd829`), report per-link TX statistics (`5d85015`), preserve negative MCU command IDs (`b8dadd9`), clean up NPU RX queue DMA / stop hardware on probe failure (`c876420`, `5379739`), reorder RX frames when WED does not handle RX (`eca8d9c`).
- **14 surgical `2026-12-08` AP security & stability fixes (patches `030`–`043`)**:
  - Management frame & key-install hardening: fix IGTK/BIP use-after-free (`5814171`, `b62349e`), allocate key command with `GFP_KERNEL` (`f53f363`), set `wcid` key index only after install (`fa2e4b5`), set pairwise key RX PN state under `rx_lock` (`cdb5300`), route disassoc packets to ALTX queue to prevent PS queue stalls (`77c0a0a`).
  - Driver robustness: fix 5 GHz basic rate initialization (`a1d564c`), clear stale control data in TX status (`fae026e`), release patch semaphore on timeout (`d602594`, `061fbf4`), guard negative firmware TX time step (`c2a2ca6`), report sub-zero temperatures (`523062e`), and fix MTD/OF reference leaks (`ad61d01`, `e23b39f`).
- **Makefile (`openwrt/openwrt@789ea1cb`)**: Define `-DCONFIG_MAC80211_DEBUGFS` when `CONFIG_PACKAGE_MAC80211_DEBUGFS=y` to enable per-station `mt7996` debugfs diagnostics.

### Hardware Verification Summary
- Preserves byte-identical `kernel-1` (`Linux 6.18.66`), `fdt-1`, `mac80211 7.2-r20`, `wpad`, and all Pure AP hardening (`mt76.npu_enable=0`, `ap-irq-rps.sh` CPU2/CPU1 IRQ offload, `hostapd` `998/999` `POLL_STA` fix).
- Built on top of 50h+ continuous zero-Oops soak validation on real XR1710G hardware and verified live after `sysupgrade` (0 Oops, 0 SER resets `WM 0 / WA 0`, 0 `RT throttling`, 5 GHz 160 MHz `EHT-MCS 11` `2401.9 Mbps` with ~1.15% TX PER, 2.4 GHz tuned to `ch1 + 19 dBm`).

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
