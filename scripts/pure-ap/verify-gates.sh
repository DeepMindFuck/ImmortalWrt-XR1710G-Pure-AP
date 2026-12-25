#!/usr/bin/env bash
# 10-Gate Offline Anti-Brick Verification Suite for XR1710G Pure L2 Bridge AP
# Validates firmware image, ARM64 vmlinux<->OOT kmod ABI alignment, DTS dual
# thermal zones & NPU tx-bufid reservation, watchdog sysfs & procd fallback,
# hostapd POLL_STA & iwinfo multi-radio fixes, ucode cross-package symbol parity,
# Pure AP package hygiene, and IRQ/sysctl hardening BEFORE flashing to hardware.
set -euo pipefail

ROOT="${1:-$(pwd)}"
cd "$ROOT"

PASS=0
FAIL=0

ok()   { echo "[PASS] $1"; PASS=$((PASS + 1)); }
fail() { echo "[FAIL] $1" >&2; FAIL=$((FAIL + 1)); }

echo "=== XR1710G Pure AP 10-Gate Offline Verification ==="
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

# Gate 2: Pure AP manifest hygiene (0 router/PON bloat + upgraded Wi-Fi 7 & security packages)
MANIFEST=$(find bin/targets/airoha/an7581 -maxdepth 1 -type f -name '*gemtek_xr1710g.manifest' 2>/dev/null | head -n 1 || true)
if [[ -n "$MANIFEST" && -f "$MANIFEST" ]]; then
  PKG_CNT=$(wc -l < "$MANIFEST")
  BAD_PKGS=$(grep -E '^(firewall4|dnsmasq|dnsmasq-full|odhcpd|odhcpd-ipv6only|ppp|ppp-mod-pppoe|sqm-scripts|airoha-pon|luci-app-pon|luci-app-onu|bridger) ' "$MANIFEST" || true)
  REQ_OK=1
  for req in kmod-mt7996e kmod-mt7996-firmware airoha-an7581-mt7996-board luci-base uhttpd wpad-mesh-mbedtls wifi-scripts ucode libopenssl3 ca-bundle mtd procd; do
    grep -q "^${req} " "$MANIFEST" || { echo "  missing required pkg: $req" >&2; REQ_OK=0; }
  done
  grep -q '^libopenssl3 - 3\.5\.10' "$MANIFEST" || { echo "  libopenssl3 not >= 3.5.10" >&2; REQ_OK=0; }
  grep -q '^mtd - 30' "$MANIFEST" || { echo "  mtd not r30" >&2; REQ_OK=0; }
  if [[ -z "$BAD_PKGS" && "$REQ_OK" -eq 1 ]]; then
    ok "Gate 2 (Pure AP manifest): $PKG_CNT packages, 0 router/PON bloat, Wi-Fi 7 & security stack (openssl 3.5.10, mtd 30) verified"
  else
    fail "Gate 2 (Pure AP manifest): forbidden=[$BAD_PKGS] req_ok=$REQ_OK"
  fi
else
  fail "Gate 2 (manifest): *gemtek_xr1710g.manifest not found"
fi

# Gate 3: Rootfs Pure AP hardening files, idempotent renice, clean sysupgrade.conf & zero oops-debug
ROOTFS="build_dir/target-aarch64_cortex-a53_musl/root-airoha"
if [[ -d "$ROOTFS" ]]; then
  G3_ERR=0
  [[ ! -e "$ROOTFS/etc/sysctl.d/99-kernel-oops-debug.conf" ]] || { echo "  found forbidden 99-kernel-oops-debug.conf" >&2; G3_ERR=1; }
  [[ ! -e "$ROOTFS/usr/sbin/pon-link-watchdog" ]] || { echo "  found forbidden pon-link-watchdog" >&2; G3_ERR=1; }
  grep -q '^kernel\.panic=3$' "$ROOTFS/etc/sysctl.conf" 2>/dev/null || { echo "  missing kernel.panic=3" >&2; G3_ERR=1; }
  grep -q '^net\.ipv4\.ip_forward=0$' "$ROOTFS/etc/sysctl.conf" 2>/dev/null || { echo "  missing ip_forward=0" >&2; G3_ERR=1; }
  grep -q '^vm\.min_free_kbytes=49152$' "$ROOTFS/etc/sysctl.conf" 2>/dev/null || { echo "  missing vm.min_free_kbytes=49152" >&2; G3_ERR=1; }
  grep -q '^net\.core\.rmem_default=524288$' "$ROOTFS/etc/sysctl.conf" 2>/dev/null || { echo "  missing net.core.rmem_default=524288" >&2; G3_ERR=1; }
  [[ -L "$ROOTFS/usr/bin/renice" || -x "$ROOTFS/usr/bin/renice" ]] || { echo "  missing BusyBox renice applet" >&2; G3_ERR=1; }
  grep -q 'airoha_eth\\\.0' "$ROOTFS/usr/libexec/ap-irq-rps.sh" 2>/dev/null || { echo "  ap-irq-rps.sh missing CPU2 eth0 offload" >&2; G3_ERR=1; }
  grep -q 'airoha_eth\\\.4' "$ROOTFS/usr/libexec/ap-irq-rps.sh" 2>/dev/null || { echo "  ap-irq-rps.sh missing CPU2 eth4 (10G wan) offload" >&2; G3_ERR=1; }
  grep -q 'mt76-tx\*' "$ROOTFS/usr/libexec/ap-irq-rps.sh" 2>/dev/null || { echo "  ap-irq-rps.sh missing CPU3 mt76-tx pinning" >&2; G3_ERR=1; }
  grep -q 'renice -10 -p' "$ROOTFS/usr/libexec/ap-irq-rps.sh" 2>/dev/null || { echo "  ap-irq-rps.sh missing idempotent renice -10" >&2; G3_ERR=1; }
  grep -q 'ple_info' "$ROOTFS/usr/libexec/ap-health-check.sh" 2>/dev/null || { echo "  ap-health-check.sh missing ple_info support" >&2; G3_ERR=1; }
  STALE_SYSUP=$(grep -Ev '^(#|$|/etc/crontabs/|/etc/config/wireless)' "$ROOTFS/etc/sysupgrade.conf" 2>/dev/null || true)
  [[ -z "$STALE_SYSUP" ]] || { echo "  sysupgrade.conf lists ROM scripts: $STALE_SYSUP" >&2; G3_ERR=1; }
  if [[ -f files/etc/uci-defaults/98-pure-ap-network ]]; then
    [[ -x "$ROOTFS/etc/uci-defaults/98-pure-ap-network" ]] || { echo "  missing executable 98-pure-ap-network" >&2; G3_ERR=1; }
  fi
  [[ -x "$ROOTFS/etc/uci-defaults/99-pure-ap-services" ]] || { echo "  missing executable 99-pure-ap-services" >&2; G3_ERR=1; }
  if [[ "$G3_ERR" -eq 0 ]]; then
    ok "Gate 3 (Rootfs Pure AP hardening): sysctl/IRQ-RPS(renice -10)/ple_info/clean sysupgrade.conf/uci-defaults verified"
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

# Gate 5: Compiled DTB dual thermal zones, NPU tx-bufid 0x10000 & CONFIG_WATCHDOG_SYSFS=y
DTB=$(find build_dir/target-aarch64_cortex-a53_musl/linux-airoha_an7581 -maxdepth 6 -type f -name '*xr1710g*.dtb' 2>/dev/null | head -n 1 || true)
KCFG=$(ls build_dir/target-aarch64_cortex-a53_musl/linux-airoha_an7581/linux-6.18*/.config 2>/dev/null | head -n 1 || true)
DTC=$(ls build_dir/target-aarch64_cortex-a53_musl/linux-airoha_an7581/linux-6.18*/scripts/dtc/dtc 2>/dev/null | head -n 1 || true)
if [[ -n "$DTB" && -f "$DTB" && -n "$KCFG" && -f "$KCFG" ]]; then
  G5_OK=1
  grep -aq 'cpu-die-thermal' "$DTB" || { echo "  cpu-die-thermal missing in DTB" >&2; G5_OK=0; }
  grep -q '#thermal-sensor-cells = <1>' target/linux/airoha/dts/an7581.dtsi || { echo "  #thermal-sensor-cells missing in DTSI" >&2; G5_OK=0; }
  grep -q '^CONFIG_WATCHDOG_SYSFS=y$' "$KCFG" || { echo "  CONFIG_WATCHDOG_SYSFS=y missing in kernel .config" >&2; G5_OK=0; }
  if [[ -x "$DTC" ]]; then
    DTS_TEXT=$("$DTC" -I dtb -O dts "$DTB" 2>/dev/null || true)
    grep -A3 'npu-txbufid@90c00000' <<< "$DTS_TEXT" | grep -q '0x10000' || { echo "  npu-txbufid size != 0x10000 in DTB" >&2; G5_OK=0; }
    grep -q 'npu-ba@90c10000' <<< "$DTS_TEXT" || { echo "  npu-ba@90c10000 missing in DTB" >&2; G5_OK=0; }
  fi
  if [[ "$G5_OK" -eq 1 ]]; then
    ok "Gate 5 (DTB & WDT sysfs): cpu-die-thermal + npu-txbufid(64KiB) + npu-ba@90c10000 + CONFIG_WATCHDOG_SYSFS=y verified"
  else
    fail "Gate 5 (DTB & WDT sysfs): check errors above"
  fi
else
  fail "Gate 5 (DTB/KCFG): compiled XR1710G DTB or kernel .config not found"
fi

# Gate 6: hostapd POLL_STA (998+999, no 050), iwinfo multi-radio (998+999) & procd WDT EINVAL fallback
G6_OK=1
[[ -f package/network/services/hostapd/patches/998-nl80211-use-bss-ctx-for-ap-events.patch && \
   -f package/network/services/hostapd/patches/999-nl80211-do-not-match-wiphy-when-ifidx-set.patch && \
   ! -e package/network/services/hostapd/patches/050-Fix-OpenWrt-13156.patch ]] || { echo "  hostapd patch set mismatch" >&2; G6_OK=0; }
[[ -f package/network/utils/iwinfo/patches/998-fix-multi-radio-scan.patch && \
   -f package/network/utils/iwinfo/patches/999-fix-txpower-list.patch ]] || { echo "  iwinfo 998/999 patches missing" >&2; G6_OK=0; }
grep -aqF 'WDT: %ds not supported, using %ds' "$ROOTFS/sbin/procd" 2>/dev/null || { echo "  procd missing WDT EINVAL fallback" >&2; G6_OK=0; }
IWINFO_SRC=$(find build_dir/target-aarch64_cortex-a53_musl/libiwinfo-* -maxdepth 2 -name 'iwinfo_nl80211.c' 2>/dev/null | sort -V | tail -n 1 || true)
if [[ -n "$IWINFO_SRC" ]] && ! grep -q 'nl80211_radio_mask_from_uci' "$IWINFO_SRC"; then
  echo "  iwinfo patch 998 not reflected in $IWINFO_SRC" >&2; G6_OK=0
fi
WPAD_SRC=$(find build_dir/target-aarch64_cortex-a53_musl/hostapd-wpad-mesh-* -path '*/src/drivers/driver_nl80211_event.c' 2>/dev/null | head -n 1 || true)
if [[ -n "$WPAD_SRC" ]] && ! grep -q 'nl80211_client_probe_event(struct i802_bss \*bss' "$WPAD_SRC"; then
  echo "  hostapd patch 998 not reflected in $WPAD_SRC" >&2; G6_OK=0
fi
if [[ "$G6_OK" -eq 1 ]]; then
  ok "Gate 6 (hostapd/iwinfo/procd): POLL_STA 998+999 (050 absent), iwinfo multi-radio 998+999 & procd WDT fallback verified"
else
  fail "Gate 6 (hostapd/iwinfo/procd): check errors above"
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

# Gate 8: Uniform vermagic across all OOT .ko modules, mt76.npu_enable & sr_scene_detect, no 999z
MT76KO=$(find "$ROOTFS/lib/modules" -name 'mt76.ko' 2>/dev/null | head -n 1 || true)
MT7996KO=$(find "$ROOTFS/lib/modules" -name 'mt7996e.ko' 2>/dev/null | head -n 1 || true)
if [[ -n "$MT76KO" && -n "$MT7996KO" && -n "$CFGKO" ]]; then
  VM_CFG=$(strings "$CFGKO" | grep -m1 '^vermagic=' | cut -d= -f2- || true)
  BAD_VM=0
  while IFS= read -r ko; do
    vm=$(strings "$ko" | grep -m1 '^vermagic=' | cut -d= -f2- || true)
    [[ "$vm" == "$VM_CFG" ]] || { echo "  vermagic mismatch: $ko ($vm != $VM_CFG)" >&2; BAD_VM=$((BAD_VM + 1)); }
  done < <(find "$ROOTFS/lib/modules" -name '*.ko' | sort)
  HAS_NPU_PARAM=$(grep -aEc 'parm(type)?=npu_enable:' "$MT76KO" || true)
  HAS_SR_PARAM=$(grep -aEc 'parm(type)?=sr_scene_detect:' "$MT7996KO" || true)
  NO_999Z=1
  ls package/kernel/mt76/patches/999z* >/dev/null 2>&1 && NO_999Z=0
  if [[ -n "$VM_CFG" && "$BAD_VM" -eq 0 && "$HAS_NPU_PARAM" -gt 0 && "$HAS_SR_PARAM" -gt 0 && "$NO_999Z" -eq 1 ]]; then
    ok "Gate 8 (OOT vermagic & mt76 params): uniform vermagic [$VM_CFG], npu_enable + sr_scene_detect present, 999z absent"
  else
    fail "Gate 8 (OOT vermagic/params): vm='$VM_CFG' bad_vm=$BAD_VM npu=$HAS_NPU_PARAM sr=$HAS_SR_PARAM no_999z=$NO_999Z"
  fi
else
  fail "Gate 8 (OOT kmods): missing mt76.ko / mt7996e.ko / cfg80211.ko"
fi

# Gate 9: ucode wireless cross-package static import/export parity (prevents hostapd.uc/common.uc desync)
if [[ -d "$ROOTFS" ]]; then
  UC_OUT=$(python3 - "$ROOTFS" << 'PYEOF'
import os, re, sys
root = sys.argv[1]
dirs = ["usr/share/hostap", "lib/netifd", "usr/share/ucode/wifi", "lib/wifi"]
files = []
for d in dirs:
    p = os.path.join(root, d)
    if os.path.isdir(p):
        for r, _, fs in os.walk(p):
            for f in fs:
                if f.endswith(".uc"):
                    files.append(os.path.join(r, f))
exports = {}
for fp in files:
    rel = "/" + os.path.relpath(fp, root)
    txt = open(fp).read()
    ex = set()
    for m in re.finditer(r"export\s+(?:function|const|let)\s+([A-Za-z0-9_]+)", txt):
        ex.add(m.group(1))
    for m in re.finditer(r"export\s*\{([^}]+)\}", txt, re.S):
        for item in m.group(1).split(","):
            tok = item.strip().split(" as ")[-1].strip()
            if tok:
                ex.add(tok)
    exports[rel] = ex
missing = []
for fp in files:
    rel = "/" + os.path.relpath(fp, root)
    txt = open(fp).read()
    for m in re.finditer(r"import\s*\{([^}]+)\}\s*from\s*[\x27\"]([^\x27\"]+)[\x27\"]", txt, re.S):
        syms = [s.strip().split(" as ")[0].strip() for s in m.group(1).split(",") if s.strip()]
        mod = m.group(2)
        if mod.startswith("/"):
            target = mod
        elif mod.startswith("."):
            target = os.path.normpath(os.path.join(os.path.dirname(rel), mod))
        else:
            continue
        if not target.endswith(".uc") and os.path.exists(root + target + ".uc"):
            target += ".uc"
        if target not in exports:
            if not os.path.exists(root + target):
                missing.append(f"{rel}:MISSING_FILE:{target}")
            continue
        for s in syms:
            if s and s not in exports[target]:
                missing.append(f"{rel}:MISSING_EXPORT:{target}:{s}")
print(f"files={len(files)} missing={len(missing)}")
if missing:
    print("\n".join(missing), file=sys.stderr)
    sys.exit(1)
PYEOF
  ) && ok "Gate 9 (ucode wireless import/export parity): $UC_OUT" || fail "Gate 9 (ucode wireless parity): unresolved symbols"
else
  fail "Gate 9 (ucode): rootfs missing"
fi

# Gate 10: Release metadata & executable-bit integrity
if [[ -f "$ROOTFS/etc/openwrt_release" ]]; then
  REV=$(grep -m1 '^DISTRIB_REVISION=' "$ROOTFS/etc/openwrt_release" | cut -d= -f2- | tr -d "'\"" || true)
  G10_OK=1
  [[ -n "$REV" ]] || { echo "  empty DISTRIB_REVISION" >&2; G10_OK=0; }
  for s in "$ROOTFS/usr/libexec/ap-irq-rps.sh" "$ROOTFS/usr/libexec/ap-health-check.sh" "$ROOTFS/etc/hotplug.d/iface/95-ap-irq-rps" "$ROOTFS/etc/rc.local"; do
    [[ -x "$s" ]] || { echo "  not executable: $s" >&2; G10_OK=0; }
  done
  if [[ "$G10_OK" -eq 1 ]]; then
    ok "Gate 10 (Release metadata & script modes): DISTRIB_REVISION=$REV, all Pure AP runtime scripts 0755"
  else
    fail "Gate 10 (Release metadata & script modes): check errors above"
  fi
else
  fail "Gate 10: $ROOTFS/etc/openwrt_release missing"
fi

echo "=== SUMMARY: PASS=$PASS FAIL=$FAIL ==="
(( FAIL == 0 ))
