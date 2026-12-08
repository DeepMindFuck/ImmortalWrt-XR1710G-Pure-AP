#!/bin/sh
# Keep CPU0 dedicated to mt7996e PCIe MSI (hardware fixed) while napi/phy0
# threads stay balanced across CPU0-3. Offload active airoha_eth.0 (QDMA0) to
# CPU2 (0x4) and airoha_eth.4 (QDMA1) to CPU1 (0x2) so Ethernet hard-IRQs do
# not contend with mt7996e on CPU0, and spread wan/lan2/cpu RX softirq across
# all 4 cores without RFS overhead.
ETH0_IRQ=$(awk -F: '/airoha_eth\.0$/{gsub(/ /,"",$1); print $1}' /proc/interrupts)
[ -n "$ETH0_IRQ" ] && [ -w "/proc/irq/$ETH0_IRQ/smp_affinity" ] && echo 4 > "/proc/irq/$ETH0_IRQ/smp_affinity"
ETH4_IRQ=$(awk -F: '/airoha_eth\.4$/{gsub(/ /,"",$1); print $1}' /proc/interrupts)
[ -n "$ETH4_IRQ" ] && [ -w "/proc/irq/$ETH4_IRQ/smp_affinity" ] && echo 2 > "/proc/irq/$ETH4_IRQ/smp_affinity"
for dev in wan lan2 cpu; do
  for f in /sys/class/net/"$dev"/queues/rx-*/rps_cpus; do
    [ -w "$f" ] && echo f > "$f"
  done
  for f in /sys/class/net/"$dev"/queues/rx-*/rps_flow_cnt; do
    [ -w "$f" ] && echo 0 > "$f"
  done
done
exit 0
