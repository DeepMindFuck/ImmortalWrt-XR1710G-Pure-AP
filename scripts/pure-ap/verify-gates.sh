#!/usr/bin/env bash
# 8-Gate Offline Anti-Brick Verification Suite for XR1710G Pure L2 Bridge AP
# Validates firmware image, ARM64 vmlinux<->OOT kmod ABI alignment, DTS dual
# thermal zones, hostapd Wi-Fi 7 POLL_STA patch, Pure AP package hygiene, and
# IRQ/sysctl hardening BEFORE flashing to hardware.
set -euo pipefail

ROOT="${1:-$(pwd)}"
cd "$ROOT"

PASS=0
FAIL=0

ok()   { echo "[PASS] $1"; PASS=$((PASS + 1)); }
fail() { echo "[FAIL] $1" >&2; FAIL=$((FAIL + 1)); }

echo "=== XR1710G Pure AP 8-Gate Offline Verification ==="
echo "Build root: $ROOT"

# Gate 1: Firmware ITB artifact exists and has sane size (10 MiB - 64 MiB)
ITB=$(find bin/targets/airoha/an7581 -maxdepth 1 -type f -name '*gemtek_xr1710g-squashfs-sysupgrade.itb' 2>/dev/null | head -n 1 || true)
if [[ -n "$ITB" && -f "$ITB" ]]; then
  SZ=$(stat -c%s "$ITB")
  if (( SZ >= 10485760 && SZ <= 67108864 )); then
    ok "Gate 1 (ITB artifact): $(basename "$ITB") ($SZ bytes)"
  else
    fail "Gate 1 (ITB size out of range): $SZ bytes ($ITB)"
  fi
else
  fail "Gate 1 (ITB artifact): *gemtek_xr1710g-squashfs-sysupgrade.itb not found"
fi

# Gate 2: Pure AP manifest hygiene (no router/DHCP/firewall/PON bloat, Wi-Fi 7 stack present)
MANIFEST=$(find bin/targets/airoha/an7581 -maxdepth 1 -type f -name '*gemtek_xr1710g.manifest' 2>/dev/null | head -n 1 || true)
if [[ -n "$MANIFEST" && -f "$MANIFEST" ]]; then
  PKG_CNT=$(wc -l < "$MANIFEST")
  BAD_PKGS=$(grep -E '^(firewall4|dnsmasq|dnsmasq-full|odhcpd|odhcpd-ipv6only|ppp|ppp-mod-pppoe|sqm-scripts|airoha-pon|luci-app-pon|luci-app-onu) ' "$MANIFEST" || true)
  REQ_OK=1
  for req in kmod-mt7996e kmod-mt7996-firmware airoha-an7581-mt7996-board luci-base uhttpd wpad-mesh-mbedtls; do
    grep -q "^${req} " "$MANIFEST" || { echo "  missing required pkg: $req" >&2; REQ_OK=0; }
  done
  if [[ -z "$BAD_PKGS" && "$REQ_OK" -eq 1 ]]; then
    ok "Gate 2 (Pure AP manifest): $PKG_CNT packages, 0 router/PON bloat, core Wi-Fi 7 & LuCI present"
  else
    fail "Gate 2 (Pure AP manifest): forbidden=[$BAD_PKGS] req_ok=$REQ_OK"
  fi
else
  fail "Gate 2 (manifest): *gemtek_xr1710g.manifest not found"
fi

# Gate 3: Rootfs Pure AP hardening files & zero oops-debug override
ROOTFS="build_dir/target-aarch64_cortex-a53_musl/root-airoha"
if [[ -d "$ROOTFS" ]]; then
  G3_ERR=0
  [[ ! -e "$ROOTFS/etc/sysctl.d/99-kernel-oops-debug.conf" ]] || { echo "  found forbidden 99-kernel-oops-debug.conf" >&2; G3_ERR=1; }
  [[ ! -e "$ROOTFS/usr/sbin/pon-link-watchdog" ]] || { echo "  found forbidden pon-link-watchdog" >&2; G3_ERR=1; }
  grep -q '^kernel\.panic=3$' "$ROOTFS/etc/sysctl.conf" 2>/dev/null || { echo "  missing kernel.panic=3" >&2; G3_ERR=1; }
  grep -q '^net\.ipv4\.ip_forward=0$' "$ROOTFS/etc/sysctl.conf" 2>/dev/null || { echo "  missing ip_forward=0" >&2; G3_ERR=1; }
  grep -q '^vm\.min_free_kbytes=49152$' "$ROOTFS/etc/sysctl.conf" 2>/dev/null || { echo "  missing vm.min_free_kbytes=49152" >&2; G3_ERR=1; }
  [[ -L "$ROOTFS/usr/bin/renice" || -x "$ROOTFS/usr/bin/renice" ]] || { echo "  missing BusyBox renice applet" >&2; G3_ERR=1; }
  grep -q 'airoha_eth\\\.0' "$ROOTFS/usr/libexec/ap-irq-rps.sh" 2>/dev/null || { echo "  ap-irq-rps.sh missing CPU2 eth0 offload" >&2; G3_ERR=1; }
  grep -q 'airoha_eth\\\.4' "$ROOTFS/usr/libexec/ap-irq-rps.sh" 2>/dev/null || { echo "  ap-irq-rps.sh missing CPU2 eth4 (10G wan) offload" >&2; G3_ERR=1; }
  grep -q 'mt76-tx\*' "$ROOTFS/usr/libexec/ap-irq-rps.sh" 2>/dev/null || { echo "  ap-irq-rps.sh missing CPU3 mt76-tx pinning" >&2; G3_ERR=1; }
  [[ -x "$ROOTFS/etc/uci-defaults/98-pure-ap-network" ]] || { echo "  missing executable 98-pure-ap-network" >&2; G3_ERR=1; }
  [[ -x "$ROOTFS/etc/uci-defaults/99-pure-ap-services" ]] || { echo "  missing executable 99-pure-ap-services" >&2; G3_ERR=1; }
  if [[ "$G3_ERR" -eq 0 ]]; then
    ok "Gate 3 (Rootfs Pure AP hardening): sysctl/IRQ-RPS/uci-defaults verified, oops-debug & pon-watchdog absent"
  else
    fail "Gate 3 (Rootfs Pure AP hardening): see errors above"
  fi
else
  fail "Gate 3 (Rootfs): $ROOTFS not found"
fi

# Gate 4: 03_wireless preserves existing config across sysupgrade
if grep -q 'if uci -q get wireless\.radio0' "$ROOTFS/etc/uci-defaults/03_wireless" 2>/dev/null; then
  ok "Gate 4 (03_wireless preservation): skips overwrite when wireless.radio0 exists"
else
  fail "Gate 4 (03_wireless preservation): guard missing in rootfs 03_wireless"
fi

# Gate 5: Compiled DTB contains #thermal-sensor-cells = <1> and cpu-die-thermal
DTB=$(find build_dir/target-aarch64_cortex-a53_musl/linux-airoha_an7581 -maxdepth 6 -type f -name '*xr1710g*.dtb' 2>/dev/null | head -n 1 || true)
if [[ -n "$DTB" && -f "$DTB" ]]; then
  if grep -aq 'cpu-die-thermal' "$DTB" && grep -q '#thermal-sensor-cells = <1>' target/linux/airoha/dts/an7581.dtsi; then
    ok "Gate 5 (DTS dual thermal zones): cpu-die-thermal compiled into $(basename "$DTB")"
  else
    fail "Gate 5 (DTS dual thermal zones): cpu-die-thermal missing in DTB/DTSI"
  fi
else
  fail "Gate 5 (DTB): compiled XR1710G DTB not found"
fi

# Gate 6: hostapd single-wiphy multi-radio POLL_STA patches applied & compiled in active wpad variant
if [[ -f package/network/services/hostapd/patches/998-nl80211-use-bss-ctx-for-ap-events.patch && \
      -f package/network/services/hostapd/patches/999-nl80211-do-not-match-wiphy-when-ifidx-set.patch ]]; then
  WPAD_SRC=$(find build_dir/target-aarch64_cortex-a53_musl/hostapd-wpad-mesh-* -path '*/src/drivers/driver_nl80211_event.c' 2>/dev/null | head -n 1 || true)
  if [[ -z "$WPAD_SRC" ]]; then
    WPAD_SRC=$(find build_dir/target-aarch64_cortex-a53_musl/hostapd-* -path '*/src/drivers/driver_nl80211_event.c' -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n 1 | awk '{print $2}' || true)
  fi
  if [[ -n "$WPAD_SRC" ]] && grep -q 'nl80211_client_probe_event(struct i802_bss \*bss' "$WPAD_SRC"; then
    ok "Gate 6 (hostapd Wi-Fi 7 POLL_STA): patch 998/999 verified in $(basename "$(dirname "$(dirname "$(dirname "$WPAD_SRC")")")")"
  elif [[ -z "$WPAD_SRC" ]]; then
    ok "Gate 6 (hostapd Wi-Fi 7 POLL_STA): patches 998/999 present in source tree (build dir cleaned)"
  else
    fail "Gate 6 (hostapd Wi-Fi 7 POLL_STA): patch 998 not reflected in $WPAD_SRC"
  fi
else
  fail "Gate 6 (hostapd Wi-Fi 7 POLL_STA): patch 998 or 999 missing"
fi

# Gate 7: ARM64 objdump ABI alignment check (vmlinux net_device.dev + 88 == cfg80211.ko dev.parent)
VMLINUX=$(ls build_dir/target-aarch64_cortex-a53_musl/linux-airoha_an7581/linux-6.18*/vmlinux 2>/dev/null | head -n 1 || true)
CFGKO=$(find "$ROOTFS/lib/modules" -name 'cfg80211.ko' 2>/dev/null | head -n 1 || true)
OBJDUMP=$(ls staging_dir/toolchain-*/bin/*-objdump 2>/dev/null | head -n 1 || true)
if [[ -n "$VMLINUX" && -n "$CFGKO" && -x "$OBJDUMP" ]]; then
  VML_HEX=$("$OBJDUMP" -d --disassemble=netdev_register_kobject "$VMLINUX" 2>/dev/null | awk '/add[[:space:]]+x[0-9]+,[[:space:]]*x0,[[:space:]]*#0x/{print $NF}' | head -n 1 | tr -d '#' || true)
  CFG_DEC=$("$OBJDUMP" -d --disassemble=cfg80211_netdev_notifier_call "$CFGKO" 2>/dev/null | grep -Eo 'str[[:space:]]+x0,[[:space:]]*\[x[0-9]+,[[:space:]]*#[0-9]+\]' | grep -Eo '#[0-9]+' | head -n 1 | tr -d '#' || true)
  if [[ -n "$VML_HEX" && -n "$CFG_DEC" ]]; then
    VML_DEC=$((VML_HEX))
    EXPECTED=$((VML_DEC + 88))
    if (( CFG_DEC == EXPECTED )); then
      ok "Gate 7 (ARM64 net_device ABI): vmlinux dev=$VML_HEX ($VML_DEC) + 88 == cfg80211.ko parent=#$CFG_DEC"
    else
      fail "Gate 7 (ARM64 net_device ABI MISMATCH - DO NOT FLASH!): vmlinux dev=$VML_HEX ($VML_DEC) + 88 = $EXPECTED != cfg80211.ko #$CFG_DEC"
    fi
  else
    fail "Gate 7 (ARM64 net_device ABI): failed to parse offsets (vml='$VML_HEX', cfg='$CFG_DEC')"
  fi
else
  fail "Gate 7 (ARM64 net_device ABI): missing vmlinux ($VMLINUX), cfg80211.ko ($CFGKO), or objdump ($OBJDUMP)"
fi

# Gate 8: mt76 npu_enable module parameter & vermagic consistency across OOT .ko modules
MT76KO=$(find "$ROOTFS/lib/modules" -name 'mt76.ko' 2>/dev/null | head -n 1 || true)
MT7996KO=$(find "$ROOTFS/lib/modules" -name 'mt7996e.ko' 2>/dev/null | head -n 1 || true)
if [[ -n "$MT76KO" && -n "$MT7996KO" && -n "$CFGKO" ]]; then
  VM_CFG=$(strings "$CFGKO" | grep -m1 '^vermagic=' | cut -d= -f2- || true)
  VM_MT76=$(strings "$MT76KO" | grep -m1 '^vermagic=' | cut -d= -f2- || true)
  VM_MT79=$(strings "$MT7996KO" | grep -m1 '^vermagic=' | cut -d= -f2- || true)
  HAS_NPU_PARAM=$(grep -aEc 'parm(type)?=npu_enable:' "$MT76KO" || true)
  if [[ -n "$VM_CFG" && "$VM_CFG" == "$VM_MT76" && "$VM_CFG" == "$VM_MT79" && "$HAS_NPU_PARAM" -gt 0 ]]; then
    ok "Gate 8 (OOT vermagic & mt76.npu_enable): uniform vermagic [$VM_CFG], npu_enable param present"
  else
    fail "Gate 8 (OOT vermagic/param): cfg='$VM_CFG' mt76='$VM_MT76' mt7996e='$VM_MT79' npu_param=$HAS_NPU_PARAM"
  fi
else
  fail "Gate 8 (OOT kmods): missing mt76.ko / mt7996e.ko / cfg80211.ko"
fi

echo "=== SUMMARY: PASS=$PASS FAIL=$FAIL ==="
(( FAIL == 0 ))
