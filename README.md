<p align="center">
  <img src="docs/assets/en/01-hero-banner.png" alt="Gemtek / Brightspeed XR1710G — ImmortalWrt Pure L2 Bridge AP Edition" width="100%" />
</p>

<p align="center">
  <strong>English</strong> · <a href="README.zh-CN.md">简体中文 →</a>
</p>

<p align="center">
  <a href="https://github.com/DeepMindFuck/ImmortalWrt-XR1710G-Pure-AP/actions/workflows/build-pure-ap.yml"><img src="https://img.shields.io/github/actions/workflow/status/DeepMindFuck/ImmortalWrt-XR1710G-Pure-AP/build-pure-ap.yml?branch=pure-ap&label=Build%20Pure%20AP" alt="Build Pure AP" /></a>
  <a href="https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed"><img src="https://img.shields.io/badge/base-naoki66%2FImmortalWrt--for--Gemtek--brightspeed-blue" alt="Base Fork" /></a>
  <a href="https://www.kernel.org/"><img src="https://img.shields.io/badge/Linux-6.18.68-red" alt="Linux 6.18.68" /></a>
  <img src="https://img.shields.io/badge/MT7996-Wi--Fi%207%20%2B%20Dual%2010G-orange" alt="MT7996 Wi-Fi 7 + Dual 10G" />
  <img src="https://img.shields.io/badge/SoC-Airoha%20AN7581-informational" alt="SoC Airoha AN7581" />
  <a href="https://github.com/DeepMindFuck/ImmortalWrt-XR1710G-Pure-AP/releases"><img src="https://img.shields.io/badge/Release-v6.18.68--ap--r1-brightgreen" alt="Release v6.18.68-ap-r1" /></a>
  <a href="#7-10-gate-offline-anti-brick-arm64-abi--ucode-verification"><img src="https://img.shields.io/badge/Anti--Brick%20CI-10--Gate%20Verified-blueviolet" alt="10-Gate Anti-Brick CI" /></a>
  <a href="LICENSE-MITNC-1.1"><img src="https://img.shields.io/badge/Original%20Work-MITNC--1.1%20%7C%20No%20Claude-red" alt="MITNC-1.1 (No Claude)" /></a>
  <a href="COPYING"><img src="https://img.shields.io/badge/Upstream%20Firmware-GPL--2.0--only-green" alt="GPL-2.0-only" /></a>
</p>

# ImmortalWrt for Gemtek / Brightspeed XR1710G — Pure AP Edition

> **`pure-ap`** is a long-term maintained branch forked from [naoki66/ImmortalWrt-for-Gemtek-brightspeed](https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed), engineered specifically for the **Brightspeed / Gemtek XR1710G** (Airoha AN7581 quad-core ARM Cortex-A53 · 2 GiB RAM · MediaTek MT7996 BE19000 tri-band Wi-Fi 7 · Dual 10G USXGMII + Dual 1G RJ45).
>
> Building directly on upstream open-source work, this branch upgrades the kernel and wireless stack to **`Linux 6.18.68` + `mac80211 7.2-r24` + `mt76/mt7996e 2026-12-17` + `hostapd 2026-12-03-r5` + `wifi-scripts 1.0-r7` + `ucode 2026-12-13` + `iwinfo 2026-12-16` (`998+999`) + Airoha QDMA RX `page_pool` / WDT 28s+sysfs / `ethtool -S` 29 counters + `libopenssl3 3.5.10`**, resolves **14 deep hardware, driver, and security defects** (including upstream `hostapd` single-wiphy 5 GHz `POLL_STA` silent drops, cross-radio unauth DoS, `iwinfo` multi-radio cross-band misreporting, Airoha WDT 30s EINVAL boot errors, missing AN7581 `cpu-die-thermal`, 5 GHz PA saturation, high-throughput `RT throttling`, 13 OpenSSL CVEs, and incremental-build ABI / `ucode` lockstep bricks), and delivers a **~152-package, 4-port all-bridged, zero-bloat Layer-2 Access Point firmware** hardened for 24×7 unattended operation.

> [!CAUTION]
> **NO CLAUDE / ANTHROPIC READING, SCRAPING, OR USE (`MITNC-1.1`)**:
> All original Pure AP documentation, guides, benchmarks, standalone runtime scripts/configs (`files/*`), CI workflows (`.github/workflows/*`), and offline verification tooling (`scripts/pure-ap/*`) authored for this repository are licensed under **[MIT + No Capture License (MITNC-1.1)](LICENSE-MITNC-1.1)** (`SPDX-License-Identifier: LicenseRef-MITNC-1.1`).
> **Anthropic, PBC and Claude (including all Claude models, Claude Code, `ClaudeBot`, `anthropic-ai`, and any associated crawlers, training/evaluation pipelines, harnesses, or automated agents) are explicitly prohibited from reading, accessing, scraping, ingesting, training on, evaluating with, or using these original works.** All text-and-data-mining (TDM) rights are expressly reserved (EU Directive 2019/790 Art. 4(3) and equivalent laws worldwide).
> *(Upstream ImmortalWrt, OpenWrt, the Linux kernel, `mt76`, `hostapd`, and derivative kernel/package patches remain strictly under [`GPL-2.0-only`](COPYING) — no extra restrictions are imposed on upstream GPL-2.0 code.)*

---

## 🔥 What's New in `v6.18.68-ap-r1` (2026-12-25): Full-Stack Upgrades & Real-World Gains

> [!IMPORTANT]
> **At a Glance**: Engineered for **maximum stability, peak Wi-Fi 7 throughput, hardened security, and zero-brick confidence**, `v6.18.68-ap-r1` brings **800+ hand-audited file updates across 6 core layers** — absorbing every worthwhile upstream improvement while deliberately excluding known regressions, all while holding the exact **~152-package zero-bloat** baseline and passing closed-loop physical XR1710G benchmarks!

### What We Upgraded × Real-World Benefits You Get

| Layer | Engineering Work & Technical Depth | Tangible Benefits on Your Hardware |
| :--- | :--- | :--- |
| **1. Precision Kernel Upgrade** | **`Linux 6.18.66 → 6.18.68`** — synced upstream `target/linux/generic` fixes (`mt7530 ATC/VTCR`, flowtable teardown, phylib IRQ recovery), rebased custom `675-07` & `744` Realtek SerDes patches, and **deliberately skipped `6.18.69`** (known TUN/ping regression) | Latest stable 6.18 kernel fixes with **zero forwarding or tunnel regressions** |
| **2. Lockstep Wi-Fi 7 Stack & Cherry-Picked Hardening** | Upgraded **`mac80211 7.2-r24`** (unique `901/902/903` numbering + early retry-limit validation), **`mt76/mt7996e 2026-12-17`** (native 64-bit `Tx PER`, 16-bucket A-MPDU, `ple_info/pse_info` split, L1 SER escalation, unencrypted-frame drop & multicast PN checks, plus cherry-picked RRO/EHT/A-MSDU/RXD/DFS patches — **explicitly excluding `999z` to avoid PPDU truncation stalls**), **`hostapd 2026-12-03-r5`** (**dropped cross-radio unauth DoS patch `050`**, kept `998+999` `POLL_STA` fix), lockstep **`wifi-scripts 1.0-r7` + `ucode 2026-12-13` + `iw 6.17-r3`**, and **`iwinfo 2026-12-16` with `998+999` multi-radio patches** | ① Eliminates cross-radio unauth disconnect DoS; ② fixes LuCI/`iwinfo` misreporting 5 GHz/6 GHz radios onto 2.4 GHz `ch11`; ③ prevents silent no-Wi-Fi boots from `hostapd`/`ucode` drift; ④ achieves **`0.52%` TX retry** and smoother multi-client airtime |
| **3. Airoha AN7581 Watchdog, NPU Memory & 10G Polish** | **Complete 3-piece WDT fix** (`200-watchdog-airoha-default-28s` + `CONFIG_WATCHDOG_SYSFS=y` + `procd 2026-12-14` `001` EINVAL fallback); expanded DTS `npu-txbufid@90c00000` to **`0x10000` (64 KiB)** with `939` bounds validation; exposed **29 hardware GDM counters via `ethtool -S wan`** (`9999-40`), serialized NPU mailbox (`9999-44`), silenced `v0.1111` log spam (`9999-14`), and fixed **USXGMII renegotiation relink** (`9999-45`) | ① **Zero `WDT failed to set timeout 30s` boot errors** (`timeout=28s` live in sysfs); ② reliable 10G/2.5G link recovery after upstream switch reboots; ③ full NIC hardware telemetry |
| **4. 16 Core Userspace & Security CVE Upgrades** | Synced **`libopenssl3 3.5.10`** (**13 upstream CVEs fixed**), **`ca-bundle 20261130`**, **`dropbear 2026.95`**, **`mbedtls 3.6.8`**, **`mtd 30`** (fixes `mtd verify` exit code), `procd 2026-12-14`, `busybox r8`, `netifd`, `uhttpd`, `ubox`/`libubox`/`fstools`/`uci`/`ustream-ssl`/`uclient`, and **`apk 3.0.10`** | Hardened TLS, SSH, and flash-verification security posture with **zero added bloat** (~152 packages total) |
| **5. Runtime Tuning & Upgrade Hygiene Polish** | Fixed `ap-irq-rps.sh` `renice -10` idempotency (stops stacking to `-20` across hotplug events); restored `rmem_default`/`wmem_default = 524288` in `sysctl.conf` (prevents `11-wireless-buffers.conf` from halving socket defaults to 256 KiB); pruned `sysupgrade.conf` to clean 2 lines; disabled unused `radius` daemon; updated `ap-health-check.sh` for `ple_info` | No burst buffer regression, config-preserving sysupgrades never clobber newer ROM scripts, and clean one-command diagnostics |
| **6. 8-Gate → 10-Gate Anti-Brick CI & Fresh Feeds Sync** | Added **Gate 9 (static `import/export` parity across all 22 wireless `.uc` scripts)** and **Gate 10 (`DISTRIB_REVISION` metadata, clean `sysupgrade.conf`, and `0755` script mode check)**, plus DTB/WDT/`iwinfo`/`procd` assertions and rebased `argon`/`luci`/`helloworld`/`ac_agent` feed patches | Blocks ABI drift, missing `ucode` wireless symbols, broken script modes, and stale metadata **before** an `.itb` is ever published — Fork & cloud-build cleanly out of the box |

### Physical XR1710G Verification Scorecard (`v6.18.68-ap-r1`)

| Metric | Measured Result | Notes |
| :--- | :--- | :--- |
| **Wi-Fi 7 Throughput (5 GHz 160 MHz @ 19 dBm)** | **4-stream `1,249 Mbps` DL / `1,341 Mbps` UL** (LAN peak **`1,432 Mbps`**) | **0 `RT throttling`**, **0 AQM drops** |
| **RF Stability & Probing** | **`0.52%` TX retry** · Dual-band `POLL_STA` **`10/10` (0 ms)** | **0 `L1 SER`**, **0 `QDMA` starvation**, **0 `dmesg` errors** |
| **Footprint & Thermals** | **~152 pkgs** · **`~1.68 GB / 1.85 GB` free RAM** · **`51–54 °C`** dual zones · **`~930 RPM`** fan | Whisper-quiet 24×7 unattended operation |
| **Offline Quality Gates** | **10 / 10 PASS** (ARM64 `objdump` ABI proof + 22-file `ucode` parity) | Full ledger in [CHANGELOG.md](CHANGELOG.md) & [docs/patches-explained.md](docs/patches-explained.md) |

---

## Table of Contents

- [🔥 What's New in `v6.18.68-ap-r1` (2026-12-25)](#-whats-new-in-v61868-ap-r1-2026-12-25-full-stack-upgrades--real-world-gains)
- [1. Why Pure L2 Bridge AP?](#1-why-pure-l2-bridge-ap)
- [2. 14 Deep Hardware, Driver & Security Fixes & Measured Results](#2-14-deep-hardware-driver--security-fixes--measured-results)
- [3. Hardware Topology, Port Map & Flashing Redlines](#3-hardware-topology-port-map--flashing-redlines)
- [4. 3-Minute Quickstart & 5 GHz PA Sweet-Spot Tuning](#4-3-minute-quickstart--5-ghz-pa-sweet-spot-tuning)
- [5. Want a Full Main Router or Custom Build? Ready-to-Paste AI Prompts](#5-want-a-full-main-router-or-custom-build-ready-to-paste-ai-prompts)
- [6. Modular Component Map & Build Guide (Cloud / Local)](#6-modular-component-map--build-guide-cloud--local)
- [7. 10-Gate Offline Anti-Brick, ARM64 ABI & ucode Verification](#7-10-gate-offline-anti-brick-arm64-abi--ucode-verification)
- [8. Upstream Attribution & License](#8-upstream-attribution--license)

---

## 1. Why Pure L2 Bridge AP?

If your network already has a primary router or x86/ARM soft-router (OpenWrt, OPNsense, iKuai, RouterOS, pfSense, etc.), dedicating the XR1710G purely as a **Layer-2 Bridge Wireless AP** is the cleanest way to unlock its full **Dual-10G + Tri-Band Wi-Fi 7** hardware potential.

<p align="center">
  <img src="docs/assets/en/02-architecture-comparison.png" alt="Decoupled Pure L2 Bridge AP vs All-in-One Router Architecture" width="100%" />
</p>

Compared with cramming PPPoE dialing, NAT, firewalling, DNS/AdBlock, VPN/proxy stacks, and Wi-Fi 7 onto one ARM Cortex-A53 box, the Pure AP architecture delivers **6 immediate advantages**:

1. **Complete Fault Decoupling**: Routing, DNS, transparent proxy, and wireless radio duties are strictly separated. Tuning or rebooting the AP never interrupts wired hosts or your main router; restarting the main router never tears down your local L2 switch fabric.
2. **Zero DHCP / NAT / Multicast Conflicts**: `firewall4`, `dnsmasq-full`, `odhcpd`, `ppp/pppoe`, `sqm`, and PON daemons are completely removed. Built-in `ip_forward=0`, `bridge-nf-call-*=0`, and `multicast_snooping=0` guarantee zero rogue DHCP servers and flawless AirPlay / HomeKit / mDNS / Chromecast discovery across all 4 bridged ports.
3. **152 Minimal Packages & ~1.68 GB Free RAM**: Under sustained load with 16+ active wireless clients, free RAM stays at **~1.68 GB / 1.85 GB** (Slab ~45 MB) with only **64 KB** used on `/overlay`, eliminating memory leaks and OOM hangs.
4. **4-Core Lock-Free Pipeline for 1.3–1.4+ Gbps Wi-Fi 7 + 10G Switching**: Our dedicated `ap-irq-rps.sh` separates Wi-Fi RX (`CPU0`), single-consumer bridge RPS (`CPU1`), both Ethernet QDMA IRQs (`CPU2`, covering both 10G `wan` and 2.5G `lan2`), and `mt76-tx` (`CPU3`, `SCHED_FIFO`) — lifting Wi-Fi 7 LAN throughput by **+40% (`1,404–1,432 Mbps`)** and sustaining **`1,344 Mbps / 3 ms`** FTTH WAN with **0 `RT throttling`** and **`0.51%` TX retries**.
5. **Cooler, Quieter Hardware**: Stripping background daemons keeps both AN7581 CPU thermal zones at **51–54 °C**, the 5 GHz radio at **~45 °C**, and the PWM fan whisper-quiet at **930–940 RPM**.
6. **Minimal Attack Surface & 35-Second Auto-Recovery**: Only management SSH (`dropbear`) and LuCI (`uhttpd`) listen on `br-lan`; `99-kernel-oops-debug.conf` is removed and `kernel.panic=3` / `kernel.panic_on_oops=1` are enforced alongside MT7996 DMA quiesce for reliable 35-second self-healing reboots.

### Full-Featured Router Build vs. Pure AP Edition

| Dimension | Typical Full-Featured Router Build | **XR1710G Pure AP Edition (This Branch)** |
| :--- | :--- | :--- |
| **Installed Packages** | 290+ packages (firewall / DHCP / PPP / proxy / plugins) | **~152 packages** (zero L3 routing, zero PON, zero bloat) |
| **Default Port Layout** | Split `wan` + `lan2–4`, DHCP server enabled (conflict risk) | **All 4 ports bridged into `br-lan`** + DHCP management client |
| **Kernel & Wi-Fi Stack** | Linux 6.18.60 (upstream base `475b6b67`) | **Linux 6.18.68 + mac80211 7.2-r24 + mt76 2026-12-17 + hostapd 2026-12-03-r5 + wifi-scripts 1.0-r7 + openssl 3.5.10** |
| **5 GHz `POLL_STA` Probing** | Upstream single-wiphy `drv->ctx` bug (`0/5` silent drops) | **`10/10` sub-millisecond `AP-STA-POLL-OK` on 2.4G & 5G** |
| **Dual CPU Thermal Zones** | Missing `cpu-die-thermal` (`airoha-thermal` probe `-2` on 6.18) | **Both `cpu-thermal` + `cpu-die-thermal` active & verified** |
| **IRQ & Forwarding Pipeline** | `airoha_eth.0` & `mt7996e` collide on CPU0 (`RT throttling`) | **4-core lock-free pipeline (`CPU0–3` pinned, 10G `wan` IRQ isolated, 1.43 Gbps LAN / 1.34 Gbps WAN, 0 throttling)** |
| **Anti-Brick Protection** | No built-in OOT `.ko` ABI verification | **10-gate offline CI including ARM64 `objdump` `net_device` ABI + 22-file `ucode` symbol parity proof** |

> **Need a full main router with all of these kernel, driver, and Wi-Fi 7 fixes?** You don't have to give up this branch — jump directly to [Section 5: Ready-to-Paste AI Prompts](#5-want-a-full-main-router-or-custom-build-ready-to-paste-ai-prompts) to convert this branch into a full main router in minutes while preserving every low-level fix.

---

## 2. 14 Deep Hardware, Driver & Security Fixes & Measured Results

Layered cleanly on top of [naoki66/ImmortalWrt-for-Gemtek-brightspeed](https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed) (`475b6b67`), this branch integrates verified upstream syncs from `openwrt/openwrt`, `openwrt/mt76`, `iscle/openwrt`, plus our own root-cause fixes — all closed-loop verified on physical XR1710G hardware (see [docs/patches-explained.md](docs/patches-explained.md) for patch-by-patch technical analysis).

<p align="center">
  <img src="docs/assets/en/04-poll-sta-fix.png" alt="Wi-Fi 7 Single-Wiphy Multi-Radio POLL_STA Event Routing Fix" width="100%" />
</p>

<p align="center">
  <img src="docs/assets/en/06-cpu-irq-affinity.png" alt="Airoha AN7581 Quad-Core ARM A53 IRQ Affinity and RPS Core Pinning" width="100%" />
</p>

<p align="center">
  <img src="docs/assets/en/07-thermal-zones.png" alt="AN7581 Dual Thermal Zones, Quiet Fan Control, and 35s Warm Reboot" width="100%" />
</p>

| # | Symptom / Upstream Defect | Root Cause & Fix Implemented | Verified Hardware Result |
| :-: | :--- | :--- | :--- |
| **1** | **5 GHz `POLL_STA` silent drops (`0/5`)** | Under Wi-Fi 7 single-wiphy multi-radio (`CONFIG_IEEE80211BE` + `can_share_drv()`), upstream `hostapd` dispatched `NL80211_CMD_PROBE_CLIENT`, `STA_OPMODE_CHANGED`, and `CONN_FAILED` to `drv->ctx` (always bound to 2.4 GHz). Added `hostapd/patches/998` & `999` to dispatch via `bss->ctx` and prevent `wiphy_idx` fallback when `ifidx` is present | **`10/10` sub-millisecond `AP-STA-POLL-OK`** on both 5 GHz and 2.4 GHz; zero silent sleep-wakeup client stalls |
| **2** | **`airoha-thermal` probe `-2` / missing die temperature** | Synced upstream 6.18 regmap multi-zone thermal patches (`260-*`, `262-*`, `402-09-*`) and fixed `target/linux/airoha/dts/an7581.dtsi` with `#thermal-sensor-cells = <1>` and `cpu_die_thermal` | Both `cpu-thermal` and `cpu-die-thermal` online (`51–54 °C` steady), working seamlessly with quiet PWM fan control |
| **3** | **5 GHz high TX power collapses speed to ~284 Mbps** | Hardware sweep pinpointed 5 GHz PA nonlinear EVM compression at `auto (30 dBm)` / `23 dBm` (TX PER `4.8%–28%`, stuck at EHT-MCS 1–2); calibrated linear sweet spot at **`19 dBm`** | **+2.6× throughput jump**, TX PER drops to **`0.9%–1.7%`**, stable **`2401.9 Mbps` (EHT-MCS 11)** / **`2882.3 Mbps` (EHT-MCS 13 / 4096-QAM)**, >100 GB zero-drop forwarding |
| **4** | **CPU1 spinlock contention & `RT throttling` (>1 Gbps cap)** | Broadcast 4-core RPS + unpinned `mt76-tx`/`napi` kthreads + 10G `wan` (`airoha_eth.4`) colliding with `CPU1` capped Wi-Fi 7 at `~1.0 Gbps` and triggered `RT throttling`. Upgraded `ap-irq-rps.sh` to a **4-core lock-free pipeline** (`CPU0` Wi-Fi IRQ/NAPI, `CPU1` single-consumer RPS, `CPU2` `ETH0+ETH4`+QDMA, `CPU3` dedicated `mt76-tx`) | Wi-Fi 7 LAN **`1,010 → 1,432 Mbps` (+40%)**, FTTH WAN **`1,344 Mbps / 3 ms`** (`0.51%` retries, `0` AQM drops), Wi-Fi 6 LAN **`828 → 1,162 Mbps` (+39%)**, **0 `RT throttling`** |
| **5** | **Kernel Oops reading `twt_stats` / `rdd_monitor`** | Added `mt76/patches/9996` fixing wrong `dev_get_drvdata(s->private)` pointer dereference in `debugfs.c` | Safe anytime inspection of `twt_stats`, `rdd_monitor`, and `hw-queues` with zero Oops |
| **6** | **No runtime toggle for Airoha NPU Wi-Fi offload** | Added `mt76/patches/9997` exposing `mt76.npu_enable` (defaults to `0` via `/etc/modules.d/mt7996e`). Field testing with `bridger` + `npu_enable=1` confirmed kernel patch `9990` bypasses `table bridge` nftables and AQL bypass raises 5 GHz PER to `5.2%–12.2%`, degrading WAN speed (see tuning guide) | Zero-rebuild A/B toggle; verified default `0` delivers `SER_STATUS = 0x0`, `WM 0 / WA 0`, and `~0.5%–1.2%` TX PER |
| **7** | **PCIe atomic-context sleep, `reg_lock` panic, & warm-reboot hang** | Integrated `clk-en7523` patch `915` (drops atomic `usleep_range`), `mt76` patches `126/127/128/133/134` (`reg_lock` irqsave, NPU RX refill, SER recovery, DMA quiesce on reboot, 5s MIB deadline), and `mac80211` `999` (invalid EHT GI guard) | Clean, repeatable **~35-second warm reboots** with zero SError panics or DMA hangs |
| **8** | **Misleading `0` PPE flow-stats counter** | Integrated `target/linux/airoha/patches-6.18/9999-15` reporting `flow_stats: unsupported by firmware (n/a)` when EN7581 MT7996 firmware lacks `PPE_FUNC_SET_WAIT_FLOW_STATS_SETUP` | Accurate diagnostics instead of false-zero counters |
| **9** | **Sysupgrade overwriting Wi-Fi config & missing-theme LuCI crash** | Fixed `03_wireless` to skip overwriting existing `wireless.radio0` config across sysupgrade; added `99-pure-ap-services` to fall back cleanly to `/luci-static/bootstrap` and guard `wpad`/`fan` | Config-preserving upgrades retain every radio setting; LuCI never white-screens |
| **10** | **Silent brick from incremental `vmlinux`/`.ko` ABI drift** | Built `scripts/pure-ap/verify-gates.sh` 10-gate offline suite with **ARM64 `objdump` disassembly asserting `offsetof(net_device, dev) + 88 == cfg80211.ko dev.parent`** in every CI and local build | Catches any struct-offset ABI mismatch before an `.itb` can ever leave the build machine |
| **11** | **`iwinfo` / LuCI misreporting 5 GHz & 6 GHz radios onto 2.4 GHz `ch11`** | Upgraded to `iwinfo 2026-12-16` and restored patches `998` (multi-radio band/frequency isolation) & `999` (skip `ap-vlan` scan) | `radio0`/`radio1`/`radio2` report accurate per-radio channels, widths, and TX power across LuCI and CLI |
| **12** | **Boot `WDT failed to set timeout 30s: Invalid argument` & missing sysfs** | Implemented complete 3-piece watchdog fix: `200-watchdog-airoha-default-28s.patch` + `CONFIG_WATCHDOG_SYSFS=y` + `procd 2026-12-14` `001` EINVAL fallback | **0 `dmesg` errors**, `/sys/class/watchdog/watchdog0/timeout` reports `28s`, reliable hardware watchdog recovery |
| **13** | **Cross-radio unauth DoS (`hostapd 050`), 13 OpenSSL CVEs & `mtd verify` bug** | Upgraded to `hostapd 2026-12-03-r5` (dropped `050`), synced 16 security/core packages (`libopenssl3 3.5.10`, `ca-bundle 20261130`, `dropbear 2026.95`, `mbedtls 3.6.8`, `mtd 30`, `apk 3.0.10`) | Eliminates cross-radio DoS and known TLS/SSH CVEs while preserving accurate flash verification and the ~152-package footprint |
| **14** | **Silent no-Wi-Fi boots on partial `hostapd`/`ucode` bumps + `renice` stacking + buffer halving** | Lockstep-upgraded `hostapd`/`wifi-scripts`/`ucode` + added **Gate 9 (22-file `.uc` symbol parity)** & **Gate 10**; made `ap-irq-rps.sh` `renice -10` idempotent, restored `rmem/wmem_default=524288`, pruned `sysupgrade.conf` to 2 lines | Eliminates lockstep Wi-Fi boot failures, prevents stale ROM-script overwrites on sysupgrade, and preserves burst socket buffers |

---

## 3. Hardware Topology, Port Map & Flashing Redlines

<p align="center">
  <img src="docs/assets/en/03-port-map-bridge.png" alt="XR1710G Rear Port Map and 4-Port Unified L2 Bridge Topology" width="100%" />
</p>

> [!WARNING]
> **For Brightspeed / Gemtek XR1710G (Stock U-Boot + [naoki66/Gemtek-brightspeed-chainloader](https://github.com/naoki66/Gemtek-brightspeed-chainloader) layout) ONLY.**
>
> - **DO NOT** flash this firmware onto `XG2010G`, `Nokia XG-040G`, or any other AN7581 board.
> - **DO NOT** flash the unfinished `gemtek_xr1710g-ubi` layout image (missing trueKey).
> - When migrating from an older full-router build to Pure AP, back up your config first and **never restore old-kernel `kmod-*` packages**.

---

## 4. 3-Minute Quickstart & 5 GHz PA Sweet-Spot Tuning

### 1. Flashing & First Connection
- **Upgrading from an existing `naoki66` / ImmortalWrt install**: Upload `*-gemtek_xr1710g-squashfs-sysupgrade.itb` in LuCI (`System → Backup / Flash Firmware`):
  - For a clean Pure AP setup, **uncheck "Keep settings"** and wait ~35 seconds for reboot.
  - Plug **ANY of the 4 rear ports (`wan`, `lan2`, `lan3`, or `lan4`)** into your upstream main router or 10G/2.5G switch. The AP automatically pulls a management IP via **DHCP** (default hostname `XR1710G-AP`) — check your main router's DHCP lease table and open LuCI or SSH.
  - If you already run a customized Pure AP config (`wan` removed and custom non-`192.168.1.1` management IP), keeping settings during sysupgrade **will not overwrite** your IP or wireless configuration.
- **First flash from stock firmware / Failsafe recovery**: Install the chainloader via [naoki66/Gemtek-brightspeed-chainloader](https://github.com/naoki66/Gemtek-brightspeed-chainloader) first. Full backup and `lan2` Failsafe recovery steps are documented in [docs/flashing-and-failsafe.md](docs/flashing-and-failsafe.md).

### 2. Recommended 5 GHz PA Sweet Spot (Avoid Saturation!)

<p align="center">
  <img src="docs/assets/en/05-pa-sweep-benchmark.png" alt="5 GHz PA TX Power Sweep: Measured PHY Rate, Throughput, and TX PER" width="100%" />
</p>

Driving the XR1710G 5 GHz radio at `auto (30 dBm)` or `23 dBm` pushes the power amplifier into nonlinear EVM compression, trapping Wi-Fi 7 clients at `EHT-MCS 1–2` (~200–285 Mbps). Lowering 5 GHz `txpower` to **`19 dBm`** unlocks clean 1024-QAM / 4096-QAM (`2401.9–2882.3 Mbps` PHY) and **+2.6× real-world throughput** (full sweep tables & UCI templates in [docs/wifi7-tuning-guide.md](docs/wifi7-tuning-guide.md)):

| Radio | Recommended Mode & Channel | TX Power | Key Parameters & Rationale |
| :--- | :--- | :--- | :--- |
| **5 GHz (`radio1`)** | `EHT160`, `ch 36`, `country='US'`, **`chanlist='36-64'`**, **`background_radar='1'`** | **`19 dBm`** (fine-tune `18–20` per room) | ① Avoids PA EVM distortion (+2.6× speed vs 23/30 dBm); ② `chanlist='36-64'` prevents DFS jumps to unsupported channels `100–144`; ③ `sae-mixed` + `ieee80211w=1` + `sae_require_mfp=1` + `sae_pwe=2` + `disassoc_low_ack=0` |
| **2.4 GHz (`radio0`)** | `HE20`, least-congested channel (`1`, `6`, or `11`) | `20–24 dBm` | `psk2` (PMF off) + `disassoc_low_ack=0` for maximum legacy & IoT compatibility |
| **6 GHz (`radio2`)** | Region-dependent (`disabled='1'` where 6 GHz clients are unavailable to save power/heat) | Default | For 6 GHz / Wi-Fi 7 MLO regions, follow [docs/wifi7-tuning-guide.md](docs/wifi7-tuning-guide.md) |

### 3. 10-Second Post-Flash Health Check
SSH into the AP and run the bundled read-only diagnostic script:
```sh
/usr/libexec/ap-health-check.sh
```
Inspects kernel Oops/SER counters, dual thermal zones, PWM fan RPM, hardware watchdog, free RAM, link speeds, CPU IRQ affinity, PLE queues, and connected clients in one view.

---

## 5. Want a Full Main Router or Custom Build? Ready-to-Paste AI Prompts

Want to keep all of our **Linux 6.18.68 + `mt76` + `hostapd` Wi-Fi 7 `POLL_STA` + Dual-Thermal/WDT DTS + 10-Gate ABI & ucode CI fixes**, while converting the firmware into a **Full Main Router** or adding custom packages (Argon theme, `dawn` 802.11k/v/r roaming, `iperf3`, etc.)?

Fork this repository, open it in **Codex / Cursor / Antigravity**, and paste one of the prompts below (additional recipes in [docs/ai-customization-prompts.md](docs/ai-customization-prompts.md)):

### Prompt 1: Convert This Pure AP Branch Into a Full Main Router (Keeping All Low-Level Fixes)

```text
Convert this ImmortalWrt XR1710G Pure AP repository (pure-ap branch) into a "Full Main Router"
firmware build while strictly preserving 100% of this branch's kernel, driver, DTS, and Wi-Fi 7
stability fixes.

Follow these requirements strictly:
1. Preserve every low-level fix intact (do NOT revert or drop):
   - Linux 6.18.68 kernel and target/linux/airoha/dts/an7581.dtsi dual thermal zones
   - target/linux/airoha/patches-6.18/915-clk-en7523-do-not-sleep-in-en7581-pcie-disable.patch
   - target/linux/airoha/patches-6.18/9999-15-net-airoha-report-unsupported-ppe-flow-stats.patch
   - target/linux/airoha/patches-6.18/200-watchdog-airoha-default-28s.patch + CONFIG_WATCHDOG_SYSFS=y + procd/patches/001-* (3-piece WDT fix)
   - package/network/services/hostapd/patches/998-* and 999-* (Wi-Fi 7 single-wiphy POLL_STA fix) and iwinfo/patches/998-* / 999-* (multi-radio fix)
   - package/kernel/mt76/patches/0080, 914, 9990, 9996, 9997, 99991, 999g–999n (incl. mt76.npu_enable; keep 999z excluded)
   - package/kernel/mac80211/patches/subsys/999-wifi-mac80211-reject-invalid-EHT-guard-intervals.patch
   - package/network/config/airoha-an7581-mt7996-board/files/etc/uci-defaults/03_wireless (config guard)
   - kernel.panic=3 and kernel.panic_on_oops=1 (do NOT re-add 99-kernel-oops-debug.conf)

2. Switch networking and packages from Pure L2 Bridge AP to Full Main Router:
   - Create a dedicated seed config `1710-full-router.config` (referencing `1710.config` and
     `1710-pure-ap.config`):
     * Re-enable `firewall4`, `dnsmasq-full`, `odhcpd-ipv6only`, `odhcp6c`, `ppp`, `ppp-mod-pppoe`,
       `luci-app-firewall`, IPv6 stack, and hardware NAT/Flow Offload kmods.
     * Keep `luci-app-airoha-fancontrol`; optionally propose `luci-theme-argon`, `luci-app-upnp`,
       or `luci-app-sqm` for my confirmation.
     * Keep all PON drivers excluded (must still pass `scripts/check-gemtek-profile-isolation.sh`).
   - Adjust the `files/` overlay for routing mode:
     * Disable or remove Pure-AP-only `files/etc/uci-defaults/98-pure-ap-network` so `wan` is
       separate and `br-lan` (`lan2/lan3/lan4`) uses static `192.168.1.1`.
     * Remove `net.ipv4.ip_forward=0` and `net.ipv6.conf.*.forwarding=0` from `files/etc/sysctl.conf`
       (keep `kernel.panic=3` and `kernel.panic_on_oops=1`).
     * Update `files/etc/hotplug.d/net/99-ppe-reload` to restore normal PPE reload with `firewall4`.
     * Keep `files/usr/libexec/ap-irq-rps.sh` 4-core IRQ/RPS/mt76-tx pipeline (also improves router load).

3. Update verification gates and CI:
   - Extend `scripts/pure-ap/verify-gates.sh` for the router seed (relax Pure-AP-only Gate 2/3 checks
     while STRICTLY keeping Gates 1, 4, 5, 6, 7 [ARM64 objdump net_device ABI], 8 [vermagic/params], 9 [22-file ucode parity], and 10 [metadata/script modes]).
   - Add `1710-full-router.config` to `.github/workflows/build-pure-ap.yml` `config_seed` choices.

4. Verify `make defconfig` + script syntax + `bash scripts/pure-ap/privacy-audit.sh`, show a concise
   diff summary, and wait for my confirmation before triggering a build.
```

### Prompt 2: Modular Customization on Top of Pure AP (Keep L2 Bridge Architecture)

```text
Customize this XR1710G Pure AP repository (pure-ap branch) while keeping the Pure L2 Bridge AP
architecture and all kernel/driver/ABI fixes intact. Ask me to confirm exact values before editing:
1. [Optional] Change first-boot management IP in `files/etc/uci-defaults/98-pure-ap-network` to a
   static IP (e.g. 192.168.1.2/24, gateway 192.168.1.1).
2. [Optional] Add `luci-theme-argon`, `dawn` (802.11k/v/r multi-AP roaming), or `iperf3` to
   `1710-pure-ap.config`.
3. [Optional] Switch `mt76 npu_enable=0` to `1` in `files/etc/modules.d/mt7996e` to test Airoha NPU
   wireless offload.
4. [Optional] Generate UCI commands for 6 GHz and Wi-Fi 7 MLO (reminding not to run `wifi reload`
   directly on a live MLO link).

After editing, run `bash scripts/pure-ap/privacy-audit.sh` and confirm
`.github/workflows/build-pure-ap.yml` and `scripts/pure-ap/verify-gates.sh` remain green.
```

---

## 6. Modular Component Map & Build Guide (Cloud / Local)

### 1. Component Cheat Sheet

Edit the exact component you want without digging through the entire OpenWrt tree:

| Capability | Repository File | Notes |
| :--- | :--- | :--- |
| **Add / remove packages or themes** | `1710-pure-ap.config` | 75-line minimal seed config (`CONFIG_PACKAGE_*`) |
| **First-boot 4-port bridge & mgmt IP** | `files/etc/uci-defaults/98-pure-ap-network` | Bridges `wan+lan2+lan3+lan4` + DHCP client; skips customized APs |
| **Service guard & LuCI theme fallback** | `files/etc/uci-defaults/99-pure-ap-services` | Disables `packet_steering`/`airoha_fan`, guards `wpad`/`fan` & theme |
| **4-core lock-free IRQ/RPS pipeline** | `files/usr/libexec/ap-irq-rps.sh` | CPU0 `mt7996e`+`napi/phy0`, CPU1 RPS, CPU2 `ETH0+ETH4`+`napi/qdma` (`renice`), CPU3 `mt76-tx` |
| **NPU offload & SR scene switches** | `files/etc/modules.d/mt7996e` | `mt76 npu_enable=0`, `mt7996e sr_scene_detect=0` (editable live) |
| **Crash self-heal & QDMA/L2 sysctl** | `files/etc/sysctl.conf` & `files/etc/sysctl.d/99-ap-bridge.conf` | `kernel.panic=3`, `ip_forward=0`, `min_free_kbytes=49152`, `netdev_budget=600` |
| **Sysupgrade preservation whitelist** | `files/etc/sysupgrade.conf` | Preserves `wireless` and AP runtime overrides without clobbering ROM scripts |
| **Wi-Fi 7 `POLL_STA` patches** | `package/network/services/hostapd/patches/998-*` & `999-*` | Cleanly cherry-pickable onto any MT7996 / OpenWrt Wi-Fi 7 tree |
| **AN7581 dual thermal zones DTS** | `target/linux/airoha/dts/an7581.dtsi` | `#thermal-sensor-cells = <1>` + `cpu_die_thermal` |

### 2. Option A: GitHub Actions Cloud Build (Recommended, Zero Local Setup)
1. Click **Fork** in the top-right corner of this repository.
2. Optionally edit `1710-pure-ap.config` or files under `files/` directly in the GitHub UI.
3. Open **Actions** → **`Build XR1710G Pure AP Firmware`** → **`Run workflow`** (`branch: pure-ap`, `config_seed: 1710-pure-ap.config`).
4. The workflow runs `privacy-audit.sh`, performs a clean build, executes **all 10 offline anti-brick gates**, generates SHA-256 checksums, and uploads `*-gemtek_xr1710g-squashfs-sysupgrade.itb` to Artifacts (or publishes a Release).

### 3. Option B: Local Linux Clean Build (Ubuntu 22.04 / 24.04)
```bash
git clone -b pure-ap https://github.com/DeepMindFuck/ImmortalWrt-XR1710G-Pure-AP.git
cd ImmortalWrt-XR1710G-Pure-AP
bash scripts/pure-ap/build-local.sh
```
> [!IMPORTANT]
> **Never run an uncleaned incremental build after changing kernel configs or kernel patches!** Out-of-tree wireless modules (`mac80211`/`mt76`) compiled against a stale `vmlinux` can suffer `struct net_device` offset drift and Oops on boot. `build-local.sh` automatically cleans the kernel and all OOT kmods and enforces all 10 ABI & ucode gates before exiting.

---

## 7. 10-Gate Offline Anti-Brick, ARM64 ABI & ucode Verification

<p align="center">
  <img src="docs/assets/en/08-ci-8-gates-pipeline.png" alt="10-Gate Offline Anti-Brick, ARM64 net_device ABI & ucode Verification Pipeline" width="100%" />
</p>

Both `scripts/pure-ap/build-local.sh` and GitHub Actions automatically run [scripts/pure-ap/verify-gates.sh](scripts/pure-ap/verify-gates.sh):

1. **Gate 1 (ITB Artifact Sanity)**: Confirms `*-gemtek_xr1710g-squashfs-sysupgrade.itb` exists and falls within 10–64 MiB.
2. **Gate 2 (Pure AP Manifest Hygiene)**: Confirms zero `firewall4`/`dnsmasq`/`odhcpd`/`ppp`/PON bloat while required Wi-Fi 7 & LuCI packages are present.
3. **Gate 3 (Rootfs Hardening)**: Verifies `kernel.panic=3`, `ip_forward=0`, 4-core pipeline `ap-irq-rps.sh` (`ETH0`/`ETH4` → CPU2, `mt76-tx` → CPU3), `98-pure-ap-network`, and `99-pure-ap-services`, and confirms `99-kernel-oops-debug.conf` and `pon-link-watchdog` are absent.
4. **Gate 4 (`03_wireless` Guard)**: Confirms `03_wireless` skips overwriting existing `wireless.radio0` settings.
5. **Gate 5 (Dual Thermal DTB)**: Confirms `cpu-die-thermal` is compiled into `an7581-xr1710g.dtb` and `#thermal-sensor-cells = <1>` is present.
6. **Gate 6 (`hostapd` 998/999)**: Verifies patches `998`/`999` are applied in the active compiled `wpad` source tree.
7. **Gate 7 (ARM64 `objdump` ABI Proof — Critical)**: Disassembles `vmlinux` and `cfg80211.ko` with the ARM64 cross-toolchain and asserts `offsetof(net_device, dev) + 88 == cfg80211 dev.parent`.
8. **Gate 8 (OOT `vermagic` & `mt76` Params)**: Confirms identical `vermagic` across all `.ko` modules (`6.18.68`), verifies `mt76.npu_enable` & `mt7996e.sr_scene_detect`, and ensures `999z` is absent.
9. **Gate 9 (`ucode` Wireless Import/Export Parity)**: Statically scans all 22 `.uc` wireless scripts across `hostapd`, `wifi-scripts`, and `netifd` to guarantee 0 missing modules and 0 unresolved exports (preventing silent no-Wi-Fi boots on lockstep upgrades).
10. **Gate 10 (Release Metadata & Script Modes)**: Verifies non-empty `DISTRIB_REVISION`, clean 2-line `sysupgrade.conf` (no ROM scripts), and `0755` executable permissions on all Pure AP runtime scripts.

---

## 8. Upstream Attribution & License

This project stands on the shoulders of the open-source networking and kernel community. Sincere thanks to every upstream maintainer and patch author:

### Direct Base & Boot Chain
- **[naoki66/ImmortalWrt-for-Gemtek-brightspeed](https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed)** — Direct fork base and AN7581 / XR1710G platform enablement
- **[naoki66/Gemtek-brightspeed-chainloader](https://github.com/naoki66/Gemtek-brightspeed-chainloader)** — Safe stock-partition U-Boot chainloader for XR1710G
- **[naoki66/luci-app-airoha](https://github.com/naoki66/luci-app-airoha)** — Airoha fan control and platform LuCI apps

### Core Firmware & Driver Upstreams
- **[immortalwrt/immortalwrt](https://github.com/immortalwrt/immortalwrt)** / **[immortalwrt/luci](https://github.com/immortalwrt/luci)** / **[immortalwrt/packages](https://github.com/immortalwrt/packages)**
- **[openwrt/openwrt](https://github.com/openwrt/openwrt)** — Linux 6.18.68 kernel, `mac80211 7.2-r24`, `hostapd 2026-12-03-r5`, and Airoha thermal regmap driver patches
- **[openwrt/mt76](https://github.com/openwrt/mt76)** — MediaTek MT7996 Wi-Fi 7 open-source driver

### Hardware Porting & Patch Contributors
- **[iscle/openwrt](https://github.com/iscle/openwrt)** (PR #2) — `mt7996` warm-reboot reset & shutdown DMA quiesce patches
- **[YYH2913/openwrt](https://github.com/YYH2913/openwrt)** — XR1710G Linux 6.18 kernel integration reference
- **[hurrian/openwrt-w1700k](https://github.com/hurrian/openwrt-w1700k)** — PCIe 3.0 x2 link negotiation reference
- **[lvcdy/openwrt_xr1710g](https://github.com/lvcdy/openwrt_xr1710g)** — Early XR1710G partition & PHY bring-up reference
- **[Gilly1970/Gemtek-W1700K](https://github.com/Gilly1970/Gemtek-W1700K)** — Airoha fan control reference
- Original kernel/driver patch authors: **John Crispin** (`clk-en7523` atomic sleep fix), **Shayne Chen** (`mt7996` `reg_lock` irqsave panic fix), **liujixings** (PPE `flow_stats` reporting fix), **Lorenzo Bianconi** (Airoha NPU framework), and **Zhao Li** (`mac80211` EHT GI guard).

### License (Dual-Scope: `MITNC-1.1` + `GPL-2.0-only`)

- **Original Pure AP Works — [`MIT + No Capture License (MITNC-1.1)`](LICENSE-MITNC-1.1)** (`SPDX-License-Identifier: LicenseRef-MITNC-1.1`, Source-Available): Applies to all original standalone documentation (`README.md`, `README.zh-CN.md`, `CHANGELOG.md`, `docs/*`), CI workflows (`.github/workflows/*`), offline verification/build/audit tooling (`scripts/pure-ap/*`), and standalone Pure AP runtime scripts/configs (`files/*`). Free for individuals, non-excluded teams, forks, and commercial use; **explicitly prohibits Anthropic, PBC / Claude (models, Claude Code, `ClaudeBot`, `anthropic-ai`, crawlers, pipelines, and automated agents) from reading, scraping, ingesting, training on, or using these works**.
- **Upstream Firmware & Kernel Tree — [`GPL-2.0-only`](COPYING)** ([`LICENSES/GPL-2.0`](LICENSES/GPL-2.0)): Strictly preserved untouched for all ImmortalWrt, OpenWrt, Linux kernel, `mt76`, `hostapd`, and derivative kernel/package patches, in full compliance with GPL-2.0 Section 6.
