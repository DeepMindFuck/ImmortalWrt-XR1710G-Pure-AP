# ImmortalWrt for Gemtek XR1710G — Pure AP Edition

[简体中文](README.md) · **English**

[![Build Pure AP](https://img.shields.io/github/actions/workflow/status/DeepMindFuck/ImmortalWrt-XR1710G-Pure-AP/build-pure-ap.yml?branch=pure-ap&label=Build%20Pure%20AP)](https://github.com/DeepMindFuck/ImmortalWrt-XR1710G-Pure-AP/actions/workflows/build-pure-ap.yml)
[![Base Fork](https://img.shields.io/badge/base-naoki66%2FImmortalWrt--for--Gemtek--brightspeed-blue)](https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed)
[![Kernel](https://img.shields.io/badge/Linux-6.18.66-red)](https://www.kernel.org/)
[![Wi-Fi 7](https://img.shields.io/badge/MT7996-Wi--Fi%207%20%2B%2010G-orange)]()
[![License](https://img.shields.io/badge/License-GPL--2.0--only-green)](https://spdx.org/licenses/GPL-2.0-only.html)

> Long-term maintained **`pure-ap`** branch forked from [naoki66/ImmortalWrt-for-Gemtek-brightspeed](https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed), built specifically for **Brightspeed / Gemtek XR1710G** (Airoha AN7581 + MT7996 BE19000 Wi-Fi 7 + dual 10GbE) running as a **rock-solid, ultra-lean Pure Layer-2 Bridge Wireless AP**.

---

## Why Pure AP Edition?

If you already run a dedicated main router / x86 soft-router (OpenWrt, OPNsense, RouterOS, etc.), turning the XR1710G into a **pure L2 Bridge AP** unlocks its full 10G + Wi-Fi 7 potential with zero routing baggage:

1. **Zero DHCP / NAT / Firewall conflicts**: Strips `firewall4`, `dnsmasq-full`, `odhcpd`, `ppp/pppoe`, `sqm`, and PON watchdogs; disables `ip_forward` and `bridge-nf-call-*`; disables `multicast_snooping` for seamless AirPlay/HomeKit/mDNS. All 4 Ethernet ports (`wan`, `lan2`, `lan3`, `lan4`) are bridged into `br-lan` with **DHCP management IP** out of the box—plug your uplink into any port.
2. **Ultra-lean 152-package baseline**: Leaves **~1.68 GB / 1.85 GB RAM free** under load (`Slab ~45 MB`, `/overlay` usage `64 KB`), eliminating memory bloat and OOM crashes.
3. **Dedicated CPU & IRQ headroom for 10G + Wi-Fi 7**: `ap-irq-rps.sh` isolates `mt7996e` PCIe MSI on CPU0 while offloading Ethernet QDMA IRQs to CPU2/CPU1 with 4-core RPS, eliminating `sched: RT throttling activated` under multi-stream high throughput.
4. **Cooler, quieter, self-healing 24/7 operation**: Typical CPU temps stay around `51–54°C` with silent fan control (`~930–940 RPM`), `kernel.panic=3` + `panic_on_oops=1` + 24s hardware watchdog auto-recovery, and clean ~35s warm reboots.

---

## Upstream Fixes & Verified Results

Built on `naoki66` commit `475b6b67` + `openwrt/openwrt@7f31e2bf` (`Linux 6.18.66`, `mac80211 7.2-r20`, `mt76 2026-11-27`, `hostapd 2026-08-07`, `busybox 1.38.0-r7`):

| Area | Fix Applied | Verified Impact |
| :--- | :--- | :--- |
| **Wi-Fi 7 `hostapd` `POLL_STA`** | Patches `998` & `999` route `NL80211_CMD_PROBE_CLIENT`, `STA_OPMODE_CHANGED`, and `CONN_FAILED` via `bss->ctx` instead of `drv->ctx` on single-wiphy multi-radio drivers (`MT7996`) | 5 GHz + 2.4 GHz `POLL_STA` jumps from **`0/5` silent drops to `10/10` sub-ms `AP-STA-POLL-OK`** |
| **AN7581 Dual Thermal Zones** | Synced upstream 6.18 regmap thermal patches + fixed `an7581.dtsi` (`#thermal-sensor-cells = <1>` + `cpu_die_thermal`) | Resolves `airoha-thermal` probe `-2`; both `cpu-thermal` and `cpu-die-thermal` active |
| **5 GHz PA Linearity Calibration** | Documented gradient sweep showing PA saturation at `23–30 dBm` (MCS 1–2 / ~284 Mbps) and sweet spot at **`19 dBm`** | Restores **2401.9 Mbps (EHT-MCS 11)** and **2882.3 Mbps (EHT-MCS 13 / 4096-QAM)** with ~1–1.7% TX PER and zero interface drops over 100+ GB |
| **IRQ / RT Throttling** | `ap-irq-rps.sh` pins `airoha_eth.0 -> CPU2`, `airoha_eth.4 -> CPU1`, dedicating CPU0 to `mt7996e` | Zero `RT throttling` events; 100% of active Ethernet IRQs offloaded off CPU0 |
| **`mt76` / Kernel Stability** | Added `mt76.npu_enable` runtime param (`9997`, default `0`), fixed `twt_stats`/`rdd_monitor` Oops (`9996`), `clk-en7523` atomic sleep (`915`), `reg_lock` irqsave (`127`), warm-reboot DMA quiesce (`133`), PPE `n/a` flow stats (`9999-15`), `mac80211` EHT GI bounds (`999`), and `03_wireless` sysupgrade preservation | Zero Oops / Panic / SER resets (`WM 0, WA 0`), clean ~35s warm reboots |
| **8-Gate Offline Anti-Brick CI** | `scripts/pure-ap/verify-gates.sh` checks ITB, manifest hygiene, rootfs hardening, DTB thermal zones, `hostapd` patches, vermagic, and **ARM64 `objdump` `vmlinux` vs `cfg80211.ko` `struct net_device` offset alignment** | Blocks broken ABI builds before flashing |

---

## Hardware Warning

> [!WARNING]
> **For Gemtek XR1710G with stock U-Boot + [naoki66/Gemtek-brightspeed-chainloader](https://github.com/naoki66/Gemtek-brightspeed-chainloader) ONLY.** Do NOT flash onto XG2010G or unfinished `gemtek_xr1710g-ubi` layouts.

---

## Quick Start & Tuning

1. Flash `*-gemtek_xr1710g-squashfs-sysupgrade.itb` via LuCI or `sysupgrade`.
2. Connect any rear port (`wan` / `lan2` / `lan3` / `lan4`) to your upstream router/switch. On a clean flash, `br-lan` acquires a management IP via **DHCP** (hostname `XR1710G-AP`).
3. Configure 5 GHz with `EHT160`, **`txpower 19 dBm`** (sweet spot to avoid PA compression), `chanlist=36-64`, `background_radar=1`, `sae-mixed`, and `disassoc_low_ack=0` (full guide: [docs/wifi7-tuning-guide.md](docs/wifi7-tuning-guide.md)).
4. Verify live health via SSH: `/usr/libexec/ap-health-check.sh`.

---

## Turn This Pure AP Repo into a Full Router Edition with AI (Copy-Paste Prompt)

Want all our `Linux 6.18.66` + `mt76` + `hostapd` `POLL_STA` + DTS + 8-Gate ABI fixes, but in a **Full Router** firmware? Fork this repo and hand it to Claude Code / Codex / Cursor with this prompt (more prompts in [docs/ai-customization-prompts.md](docs/ai-customization-prompts.md)):

```text
Convert this ImmortalWrt XR1710G Pure AP repository (branch: pure-ap) into a Full Router Edition config
while strictly preserving 100% of all kernel, mt76, hostapd, DTS, and anti-brick ABI gate fixes:
1. Keep ALL patches untouched: Linux 6.18.66, an7581.dtsi dual thermal zones, clk-en7523 (915),
   PPE flow_stats (9999-15), hostapd Wi-Fi 7 POLL_STA (998/999), mt76 (126/127/128/133/134/9995/9996/9997),
   mac80211 EHT GI check (999), 03_wireless preservation, and kernel.panic=3 / panic_on_oops=1.
2. Create `1710-full-router.config` (referencing `1710.config` and `1710-pure-ap.config`) that restores
   firewall4, dnsmasq-full, odhcpd-ipv6only, odhcp6c, ppp/pppoe, luci-app-firewall, and hardware flow offload,
   while keeping PON packages excluded (passing `scripts/check-gemtek-profile-isolation.sh`).
3. Update `files/` for router mode: remove `98-pure-ap-network`, remove `ip_forward=0` from `files/etc/sysctl.conf`,
   restore `99-ppe-reload` when firewall4 is enabled, and keep `ap-irq-rps.sh` CPU2/CPU1 IRQ offloading.
4. Keep Gates 1, 4, 5, 6, 7 (ARM64 objdump net_device ABI), and 8 active in `scripts/pure-ap/verify-gates.sh`,
   and add `1710-full-router.config` to `.github/workflows/build-pure-ap.yml`.
```

---

## Build Locally or via GitHub Actions

- **Cloud build (no Linux box required)**: Fork → **Actions** → **Build XR1710G Pure AP Firmware** → **Run workflow**.
- **Local Ubuntu 22.04/24.04 build**:
  ```bash
  git clone -b pure-ap https://github.com/DeepMindFuck/ImmortalWrt-XR1710G-Pure-AP.git
  cd ImmortalWrt-XR1710G-Pure-AP
  bash scripts/pure-ap/build-local.sh
  ```

---

## Acknowledgments & License

Deep thanks to [naoki66/ImmortalWrt-for-Gemtek-brightspeed](https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed), [naoki66/Gemtek-brightspeed-chainloader](https://github.com/naoki66/Gemtek-brightspeed-chainloader), [naoki66/luci-app-airoha](https://github.com/naoki66/luci-app-airoha), [ImmortalWrt](https://github.com/immortalwrt/immortalwrt), [OpenWrt](https://github.com/openwrt/openwrt), [openwrt/mt76](https://github.com/openwrt/mt76), [iscle/openwrt](https://github.com/iscle/openwrt), [YYH2913/openwrt](https://github.com/YYH2913/openwrt), [hurrian/openwrt-w1700k](https://github.com/hurrian/openwrt-w1700k), [lvcdy/openwrt_xr1710g](https://github.com/lvcdy/openwrt_xr1710g), [Gilly1970/Gemtek-W1700K](https://github.com/Gilly1970/Gemtek-W1700K), and all upstream kernel/wireless patch authors (John Crispin, Shayne Chen, liujixings, Lorenzo Bianconi, Zhao Li).

Licensed under **[GPL-2.0-only](https://spdx.org/licenses/GPL-2.0-only.html)**.
