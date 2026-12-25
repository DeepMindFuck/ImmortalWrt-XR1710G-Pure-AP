#!/bin/sh
# Read-only 10-second health inspection for XR1710G Pure L2 Bridge AP
set -u

echo "=== XR1710G Pure AP Health Check ==="
date
uname -a
printf "Uptime: %s | Load: %s | Packages: %s\n" \
  "$(awk '{printf "%.0fs (%.1fh)", $1, $1/3600}' /proc/uptime)" \
  "$(cut -d' ' -f1-3 /proc/loadavg)" \
  "$(apk list -I 2>/dev/null | wc -l)"

OOPS=$(dmesg | grep -iE 'oops|internal error|unable to handle|bug:|call trace|panic|cut here|sleeping function' | wc -l)
RT_THROT=$(dmesg | grep -c 'RT throttling activated' || true)
L1_SER=$(dmesg | grep -c 'L1 SER recovery start' || true)
QDMA_STARVE=$(dmesg | grep -c 'QDMA RX ring out of host descriptors' || true)
PSTORE=$(ls -A /sys/fs/pstore 2>/dev/null | wc -l)
echo "Kernel: oops/warn=$OOPS rt_throttling=$RT_THROT l1_ser=$L1_SER qdma_starve=$QDMA_STARVE pstore=$PSTORE tainted=$(cat /proc/sys/kernel/tainted)"

echo "--- Thermal & Fan ---"
for z in /sys/class/thermal/thermal_zone*; do
  [ -r "$z/temp" ] && printf "  %s (%s): %.1f C\n" "$(basename "$z")" "$(cat "$z/type")" "$(awk '{printf "%.1f", $1/1000}' "$z/temp")"
done
FAN=$(cat /sys/class/hwmon/hwmon*/fan1_input 2>/dev/null | head -n 1 || echo "n/a")
echo "  Fan RPM: $FAN"
ubus call system watchdog 2>/dev/null | tr '\n' ' '; echo ""

echo "--- Memory & Flash ---"
awk '/^(MemTotal|MemAvailable|Slab):/{printf "  %s %s kB\n", $1, $2}' /proc/meminfo
df -h /overlay 2>/dev/null | tail -n 1

echo "--- Ethernet, IRQ Affinity & Module Params ---"
for i in wan lan2 lan3 lan4; do
  spd=$(ethtool "$i" 2>/dev/null | awk '/Speed:/{print $2}')
  lnk=$(ethtool "$i" 2>/dev/null | awk '/Link detected:/{print $3}')
  echo "  $i: link=${lnk:-n/a} speed=${spd:-n/a}"
done
ETH0_IRQ=$(awk -F: '/airoha_eth\.0$/{gsub(/ /,"",$1); print $1}' /proc/interrupts)
ETH4_IRQ=$(awk -F: '/airoha_eth\.4$/{gsub(/ /,"",$1); print $1}' /proc/interrupts)
echo "  IRQ affinity: airoha_eth.0(${ETH0_IRQ:-?})=$(cat /proc/irq/${ETH0_IRQ:-0}/smp_affinity 2>/dev/null || echo n/a) airoha_eth.4(${ETH4_IRQ:-?})=$(cat /proc/irq/${ETH4_IRQ:-0}/smp_affinity 2>/dev/null || echo n/a)"
RPS_WAN=$(cat /sys/class/net/wan/queues/rx-0/rps_cpus 2>/dev/null || echo n/a)
RPS_LAN2=$(cat /sys/class/net/lan2/queues/rx-0/rps_cpus 2>/dev/null || echo n/a)
TX_PID=$(awk '/mt76-tx/{print FILENAME}' /proc/[0-9]*/comm 2>/dev/null | head -n 1 | cut -d/ -f3)
TX_CPU=$([ -n "$TX_PID" ] && awk '/Cpus_allowed_list/{print $2}' "/proc/$TX_PID/status" 2>/dev/null || echo n/a)
echo "  4-Core Pipeline: rps_cpus(wan/lan2)=${RPS_WAN}/${RPS_LAN2} mt76-tx(cpu)=${TX_CPU}"
echo "  mt76.npu_enable=$(cat /sys/module/mt76/parameters/npu_enable 2>/dev/null || echo n/a) sr_scene_detect=$(cat /sys/module/mt7996e/parameters/sr_scene_detect 2>/dev/null || echo n/a)"

echo "--- Wi-Fi Queues, SER & Stations ---"
grep -E 'free pages|BCN Q' /sys/kernel/debug/ieee80211/phy0/mt76/ple_info /sys/kernel/debug/ieee80211/phy0/mt76/hw-queues 2>/dev/null || true
grep -E 'SYS_RESET_COUNT|SER_STATUS|SER_PLE_ERR' /sys/kernel/debug/ieee80211/phy0/mt76/sys_recovery 2>/dev/null || true
for dev in $(iw dev 2>/dev/null | awk '/Interface/{print $2}'); do
  cnt=$(iw dev "$dev" station dump 2>/dev/null | grep -c '^Station ' || true)
  info=$(iw dev "$dev" info 2>/dev/null | awk '/ssid |channel |txpower /{printf "%s ", $0}')
  echo "  $dev: stations=$cnt | $info"
done
