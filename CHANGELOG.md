# Changelog

All notable changes to the **XR1710G Pure AP** branch are documented here.

## v6.18.66-ap-r3 (2026-12-11) — 4-Core Lock-Free Pipeline (+40% Throughput), 10G WAN IRQ Isolation & NPU/PPE Field Findings

### 4-Core Lock-Free Forwarding Pipeline (`files/usr/libexec/ap-irq-rps.sh`)
- Replaced 4-core broadcast RPS (`rps_cpus=f`) with a dedicated 4-stage lock-free CPU pipeline eliminating multi-core TXQ spinlock contention, packet reordering, and `CPU1` saturation (`92.9%` / `sched: RT throttling activated`) under gigabit+ Wi-Fi 7 load:
  - **`CPU0 (0x1)`**: `mt7996e` PCIe MSI hard-IRQ + `napi/phy0*` Wi-Fi RX/TXFREE kthreads.
  - **`CPU1 (0x2)`**: `wan`/`lan2`/`cpu` single-consumer RPS (`rps_cpus=2`, `rps_flow_cnt=0`) for `br-lan` bridge forwarding and `mac80211` TX enqueue.
  - **`CPU2 (0x4)`**: Both `airoha_eth.0` (QDMA0, `lan2`) **and `airoha_eth.4` (QDMA1, 10G `wan`)** hard-IRQs + `napi/qdma*` Ethernet DMA kthreads — fixes a 10G `wan`-port collision where `airoha_eth.4` previously competed with `CPU1` RPS (`91.4%` CPU1 load).
  - **`CPU3 (0x8)`**: Dedicated core for `mt76-tx phy0` (`SCHED_FIFO` real-time wireless TX worker).
- Updated `files/usr/libexec/ap-health-check.sh` to report live 4-core pipeline RPS masks and `mt76-tx` CPU affinity, and extended Gate 3 in `scripts/pure-ap/verify-gates.sh` to verify `airoha_eth.4` and `mt76-tx` pinning.

### Measured Hardware Benchmarks (Zero Kernel/mac80211 ABI Change)
- **Wi-Fi 7 2×2 160 MHz (`EHT-MCS 11`, `2401.9 Mbps` PHY)**:
  - LAN 4-stream downlink: **`1,010–1,036 Mbps → 1,404–1,432 Mbps` (`+40%`)**; single-stream downlink: **`961.6 → 1,263–1,299 Mbps` (`+31–35%`)**; 4-stream uplink: **`1,337 Mbps`**.
  - 1000 Mbps+ FTTH WAN (local ISP low-RTT test): **`1,344.44 Mbps` down / `3 ms` ping**, **`0.51%` TX retries**, **`0` `mac80211` AQM drops/overlimits**, **`0` `RT throttling`**, dual thermal zones `50.1 / 51.0 °C`, fan `885 RPM`.
  - Cross-region multi-stream WAN: **`894 Mbps → 1,181–1,193 Mbps` (`+33%`)**, matching the 2.5G wired baseline; balanced 4-core AP load (`49–59% / 69–74% / 69–74% / 48–51%`).
- **Wi-Fi 6 2×2 160 MHz (`HE-MCS 11`, `2401.9 Mbps` PHY)**:
  - LAN 4-stream downlink: **`828 Mbps → 1,150–1,162 Mbps` (`+39%`)**.

### Field Verification Findings: Why `mt76.npu_enable=0` Remains Default in Pure AP Mode
- Evaluated full Airoha 8-core NPU + PPE L2B hardware bridge offload (`mt76.npu_enable=1` + `bridger`, NPU fw `0.1111`) on real XR1710G hardware and documented two verified blockers in `docs/wifi7-tuning-guide.md` and `docs/patches-explained.md`:
  1. **L2 bridge `nftables` bypass (`9990` kernel patch)**: Upstream `9990-net-airoha-bind-WLAN-bound-flows-on-PPE-driver-L2-cache-miss.patch` binds 30 pps+ bridged WLAN flows in the RX driver stage *before* `table bridge` netfilter hooks, bypassing L2 MAC-isolation / bridge firewall policies even when `bridger` is stopped.
  2. **Long-RTT WAN regression & 5 GHz TX PER spike**: While NPU+PPE drops AP CPU to `2.3%–2.9%` (peaking at `1,563 Mbps` on ultra-low-RTT LAN), bypassing Linux `mac80211` AQL/FQ-CoDel pacing raises 5 GHz TX PER from `~1.2%` to **`5.2%–12.2%`**, degrading multi-stream WAN throughput sharply (`979 Mbps` on Wi-Fi 7, collapsing to `281 Mbps` on Wi-Fi 6 vs `790–935 Mbps` in software pipeline mode).
- Also documented why single-switch `mt76.npu_enable=1` without `bridger`/`tc` cannot initialize PPE L2B (`ppe0_flow_cfg: 00000000`) and adds `skb_linearize()` overhead, and why keeping primary 5 GHz on non-DFS `ch 36` + `background_radar=1` outperforms moving primary to DFS `ch 52–64`.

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
