#!/bin/sh
# 4-core lock-free pipeline for XR1710G Pure L2 AP (Airoha AN7581 + MT7996):
#   CPU0 (0x1): mt7996e PCIe MSI IRQ (hw-fixed) + napi/phy0* Wi-Fi RX/TXFREE
#   CPU1 (0x2): wan/lan2/cpu single-consumer RPS (br-lan + L2 bridge + mac80211 enqueue)
#   CPU2 (0x4): airoha_eth.0 (QDMA0) + airoha_eth.4 (QDMA1, 10G wan) IRQs + napi/qdma*
#   CPU3 (0x8): mt76-tx phy0 (SCHED_FIFO) dedicated Wi-Fi TX worker
# Pinning all 4 pipeline stages eliminates multi-core TXQ spinlock contention
# and CFS thread migration collisions on CPU1, preventing RT throttling at 1.3-1.4+ Gbps.

ETH0_IRQ=$(awk -F: '/airoha_eth\.0$/{gsub(/ /,"",$1); print $1}' /proc/interrupts)
[ -n "$ETH0_IRQ" ] && [ -w "/proc/irq/$ETH0_IRQ/smp_affinity" ] && echo 4 > "/proc/irq/$ETH0_IRQ/smp_affinity"

ETH4_IRQ=$(awk -F: '/airoha_eth\.4$/{gsub(/ /,"",$1); print $1}' /proc/interrupts)
[ -n "$ETH4_IRQ" ] && [ -w "/proc/irq/$ETH4_IRQ/smp_affinity" ] && echo 4 > "/proc/irq/$ETH4_IRQ/smp_affinity"

for dev in wan lan2 cpu; do
  for f in /sys/class/net/"$dev"/queues/rx-*/rps_cpus; do
    [ -w "$f" ] && echo 2 > "$f"
  done
  for f in /sys/class/net/"$dev"/queues/rx-*/rps_flow_cnt; do
    [ -w "$f" ] && echo 0 > "$f"
  done
done

if command -v taskset >/dev/null 2>&1; then
  for p in /proc/[0-9]*; do
    [ -r "$p/comm" ] || continue
    c=$(cat "$p/comm" 2>/dev/null)
    pid=${p#/proc/}
    case "$c" in
      napi/phy0*) taskset -pc 0 "$pid" >/dev/null 2>&1 ;;
      napi/qdma*) taskset -pc 2 "$pid" >/dev/null 2>&1 ;;
      mt76-tx*)   taskset -pc 3 "$pid" >/dev/null 2>&1 ;;
    esac
  done
fi

exit 0
