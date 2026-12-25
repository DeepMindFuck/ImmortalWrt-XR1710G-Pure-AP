# Changelog

All notable changes to the **XR1710G Pure AP** branch are documented here.

## v6.18.68-ap-r1 (2026-12-25) — Linux 6.18.68, Full Wi-Fi 7 Stack Sync, WDT 28s/sysfs, `iwinfo` Multi-Radio Fix & 10-Gate CI

### Kernel, Airoha Platform & DTSI
- **Linux `6.18.66 → 6.18.68`** (deliberately skipping `6.18.69` to avoid TUN/ping regression): synced upstream `target/linux/generic` fixes (`mt7530 ATC/VTCR`, flowtable teardown, phylib IRQ recovery) while preserving and rebasing `675-07` and `744` Realtek SerDes re-apply.
- **Airoha hardware & NPU hardening**:
  - `200-watchdog-airoha-default-28s.patch` + `CONFIG_WATCHDOG_SYSFS=y` in `an7581/config-6.18` + `procd 001-watchdog-fallback-to-driver-timeout.patch`: eliminates both boot-time `WDT failed to set timeout 30s: Invalid argument` errors and exposes `/sys/class/watchdog/watchdog0/{identity,timeout,max_timeout,state}` (`28s / active`).
  - `939-net-airoha-npu-validate-wlan-tx-bufid-reservation.patch` + `an7581-npu-wlan.dtsi`: expanded `npu-txbufid@90c00000` from `0x6800` to `0x10000` (`64 KiB`) and shifted `npu-ba` to `0x90c10000` (`2 MiB`) for zero-overlap consistency with `939`.
  - `9999-14` (updated flow-stats tolerance), `9999-40` (`ethtool -S wan` 29 hardware GDM counters), `9999-44` (NPU mailbox serialization), `9999-45` (USXGMII renegotiation relink); retained `9999-16` (1024-entry QDMA RX `page_pool`).

### Wi-Fi 7 Wireless Stack (`mac80211`, `mt76`, `hostapd`, `wifi-scripts`, `ucode`, `iw`, `iwinfo`)
- **`mac80211 7.2-r20 → 7.2-r24`**: renamed custom subsys patches to unique `901/902/903` (zero prefix collision) alongside `999` EHT GI guard (`901` link STA capability limits, `902` retry-limit validation, `903` 2G VHT).
- **`mt76/mt7996e 2026-11-27-r16 → 2026-12-17~8ff5a5a1`**: absorbs upstream native fixes (including 64-bit `Tx PER`, 16-bucket A-MPDU histogram, `npu_enable=0` DMA savings, L1 SER escalation, nokey drop & multicast PN checks, `ple_info`/`pse_info` split) plus curated `0080`/`914`/`9990`/`99991`/`999g`/`999h`/`999l`/`999m`/`999n` while retaining `127`/`128`/`133`/`134`/`9993`/`9995`/`9996`/`9997(npu_enable)`. Explicitly excludes `999z` (PPDU 650µs cap) and drops dead `110-mt7915`.
- **`hostapd 2026-08-07 → 2026-12-03~96e58eab-r5`** lockstep-synced with **`wifi-scripts 1.0-r7` + `ucode 2026-12-13` + `iw 6.17-r3` + `iwinfo 2026-12-16`**:
  - Removes `050-Fix-OpenWrt-13156` (cross-radio unauthenticated deauth/disassoc DoS); rebases `998` + `999` (`POLL_STA 10/10` sub-millisecond across 5 GHz & 2.4 GHz).
  - Ports `iwinfo` `998-fix-multi-radio-scan.patch` & `999-fix-txpower-list.patch` so `ubus call iwinfo info` on `radio1`/`radio2` never falls back to 2.4 GHz `ch11`.

### Security, Core Userspace & Runtime Hygiene
- Upgraded 16 core/security packages cleanly from `immortalwrt/master`: **`libopenssl3 3.5.10-r1`** (13 CVEs), **`ca-bundle 20261130-r1`**, **`mtd 30`**, **`procd 2026-12-14`**, **`dropbear 2026.95-r2`**, **`mbedtls 3.6.8-r2`**, **`busybox 1.38.0-r8`** (keeping `renice`), **`netifd 2026-12-12`**, **`uhttpd 2026-11-05-r2`**, **`ubox 2026-12-12`**, **`libubox 2026-11-27`**, **`fstools 2026-11-28`**, **`uci 2026-03-12`**, **`libustream-openssl 2026-12-16`**, **`libuclient 2026-12-14`**, and **`apk-openssl 3.0.10`**.
- **Runtime hardening**: fixed `files/usr/libexec/ap-irq-rps.sh` BusyBox `renice -n -10` → idempotent **`renice -10`**; updated `ap-health-check.sh` for `ple_info` with `hw-queues` fallback; restored `net.core.rmem_default=524288` & `wmem_default=524288` in `files/etc/sysctl.conf`; converged `files/etc/sysupgrade.conf` to pure config paths only (`/etc/crontabs/`, `/etc/config/wireless`) so ROM scripts are never shadowed on upgrade; disabled unused `radius` in `99-pure-ap-services`.
- **Upgraded CI to 10-Gate Offline Anti-Brick Verification (`scripts/pure-ap/verify-gates.sh`)**: added **Gate 9** (22-file static `ucode` `import`/`export` cross-package parity preventing `hostapd.uc`/`common.uc` desync) and **Gate 10** (`DISTRIB_REVISION` & `0755` executable-bit integrity), plus DTB `npu-txbufid 0x10000`, `CONFIG_WATCHDOG_SYSFS=y`, `iwinfo 998+999`, and `procd` WDT fallback assertions.
- **Hardware verification**: `152` packages, `44/44` `.ko` uniform `6.18.68` vermagic, ARM64 `net_device` ABI `0x558+88==#1456`, `UC_MISSING=0`, dual-band `POLL_STA 10/10 (0ms)`, 4-stream LAN `1,249–1,389 Mbps DL / 1,218–1,341 Mbps UL` at `0.52%–0.73%` TX retry rate, `0` QDMA starvation / `0` L1 SER / `0` Oops / `0` boot WDT errors.

## v6.18.66-ap-r4 (2026-12-14) — Airoha QDMA RX `page_pool` Starvation Fix, 64-Bit `Tx PER` Overflow Fix & BusyBox `renice`

### Kernel & `mt76`/`mt7996` Root-Cause Fixes
- **Airoha Ethernet QDMA RX `page_pool` sizing (`9999-16-net-airoha-size-qdma-rx-page-pool-to-ring.patch`)**:
  - `airoha_qdma_init_rx_queue()` previously hardcoded `pp_params.pool_size = 256` even for RX Queue 0 (`RX_DSCP_NUM(0) = 1024`), causing `QDMA RX ring out of host descriptors` starvation during multi-TB sustained 2.5G-to-Wi-Fi-7 bursts.
  - Changed `.pool_size = max_t(unsigned int, 256, ndesc)` so Queue 0 allocates a full `1024`-entry `page_pool` (4× increase) while keeping `256` for smaller rings.
- **MT7996 debugfs 32-bit `Tx PER` & `AMSDU %` overflow fix (`9998-wifi-mt76-mt7996-fix-u32-overflow-in-tx-stats-per.patch`)**:
  - Replaced 32-bit `success * 100 / attempts` and `mib->tx_amsdu[i] * 100 / mib->tx_amsdu_cnt` with 64-bit `div_u64((u64)... * 100, ...)` in `mt7996/debugfs.c`, preventing bogus `Tx PER: 98%` wraparound once counters exceed `42.9M` MPDUs.
- **3 clean non-MLO `openwrt/mt76` upstream fixes (`PKG_RELEASE` bumped `15 -> 16`)**:
  - `044` (`e267055`) + `045` (`245f890`): move RX channel frequency decode to `mt76_connac` and report the actual RX channel for `mt7996` frames.
  - `046` (`3a31dd8`): create `led_active_low` debugfs entry on the primary phy only.
  - *(Intentionally skipped MLO-dependent `link_sta_statistics` / `NL80211_EXT_FEATURE_CSA_BEACON_UPDATE` pending commits to preserve 100% compatibility with the stable Linux 6.18.66 + mac80211 7.2-r20 base.)*

### Runtime Hardening, BusyBox `renice` & Upgrade Hygiene
- **BusyBox `renice` (`1710-pure-ap.config`, 0 extra packages)**: Enabled `CONFIG_BUSYBOX_CONFIG_RENICE=y` so `ap-irq-rps.sh` boosts `napi/qdma*` threads on `CPU2` alongside the enlarged QDMA `page_pool`.
- **Kernel memory & netdev backlog tuning (`files/etc/sysctl.conf`)**: Added `vm.min_free_kbytes=49152`, `net.core.netdev_budget=600`, and `net.core.netdev_max_backlog=4096` to cushion 2.5G→5G bursts.
- **Observability & defaults**:
  - Extended `files/usr/libexec/ap-health-check.sh` to report `l1_ser`, `qdma_starve`, and `SER_PLE_ERR` counters directly.
  - Updated `files/etc/uci-defaults/99-pure-ap-services` to default `log_size=1024` KiB (multi-day Wi-Fi history) and `fan.settings.curve_preset=balanced` (`40 °C` ramp) when unset.
  - Removed `ap-irq-rps.sh` from `files/etc/sysupgrade.conf` so future `sysupgrade` upgrades cleanly adopt updated ROM scripts instead of preserving stale copies.
  - Extended Gate 3 in `scripts/pure-ap/verify-gates.sh` to assert `vm.min_free_kbytes=49152` and `/usr/bin/renice`.
- **Hardware verification**: Full clean build passed all 8 offline gates (`152` packages, `44` `.ko` with `0` bad vermagic, ARM64 `net_device` ABI `0x558(1368)+88==1456`, verified 64-bit `umull/udiv` disassembly) and live `sysupgrade` validation (`0` disconnects, `0` QDMA/L1 SER/Oops, `5 GHz` `Tx PER 6%`).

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
