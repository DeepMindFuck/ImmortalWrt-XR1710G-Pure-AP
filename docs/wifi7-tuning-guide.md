# XR1710G Wi-Fi 7 5G PA 线性区定标与无线调优指南

## 一、最关键发现：为什么 5G 发射功率不是越大越快？

在 Gemtek XR1710G 上，很多用户把 5G `txpower` 设为 `auto`（最高 `30 dBm`）或 `23 dBm` 后，会遇到一个极其反直觉的现象：**信号格很满，但实际下行吞吐只有 200–300 Mbps，PHY 速率死锁在 EHT-MCS 1–2**。

原因是高发射功率把 5G 射频功放（PA）推入了非线性压缩区，导致 EVM（误差矢量幅度）恶化，高阶调制（1024-QAM / 4096-QAM）无法解码，硬件速率控制被迫狂降 MCS。

### 实机梯度扫频数据（同环境、160MHz EHT160、多流下行）

| 5G `txpower` 设置 | 实测吞吐表现 | TX PER（误包率） | 客户端协商 PHY / MCS | 评价 |
| :--- | :--- | :--- | :--- | :--- |
| `auto`（`30 dBm`） | ~196 Mbps | ~3.6% | 锁死 `EHT-MCS 2`（`432 Mbps`） | 严重 PA 饱和，不推荐 |
| `23 dBm` | ~285 Mbps | `4.8%–28%` | 跌至 `EHT-MCS 1–2`（`288–432 Mbps`） | 明显 PA 压缩，不推荐 |
| `20 dBm` | ~284 Mbps | ~1.4% | 仍处边缘区 | 临界点 |
| **`19 dBm`（推荐甜点）** | **千兆至 2G+ 满速（+2.6×）** | **~0.9%–1.7%** | **双向 `2401.9 Mbps`（EHT-MCS 11） / `2882.3 Mbps`（EHT-MCS 13 / 4096-QAM）** | **最佳线性区甜点** |

> 建议每台机器从 **`19 dBm`** 起步实测；若隔墙较多可尝试 `18 / 19 / 20 dBm` 微调，通过 `iw dev phy0.1-ap0 station dump` 观察近中距离终端是否稳定在 `MCS 10–13` 及 `tx retries` 比例。

---

## 二、推荐 UCI 无线配置参考（双频 `2G` + `5G`）

以下为经多终端实网长稳验证的纯双频参考模板（关闭国内终端无法使用的 6GHz 以省电降温；请自行替换 SSID 与密码）：

```sh
# 2.4GHz (radio0): 兼容老旧 IoT，优先选空口干扰最低的 1 / 6 / 11 信道
uci set wireless.radio0.channel='11'
uci set wireless.radio0.htmode='HE20'
uci set wireless.radio0.country='US'
uci set wireless.radio0.txpower='22'
uci set wireless.radio0.he_su_beamformer='1'
uci set wireless.radio0.he_mu_beamformer='0'
uci set wireless.radio0.disabled='0'

uci set wireless.default_radio0.ssid='Your-2G-SSID'
uci set wireless.default_radio0.encryption='psk2'
uci set wireless.default_radio0.ieee80211w='0'
uci set wireless.default_radio0.disassoc_low_ack='0'

# 5GHz (radio1): 160MHz Wi-Fi 7 满血主力 + chanlist 锁合规信道防雷达漂移
uci set wireless.radio1.channel='36'
uci set wireless.radio1.htmode='EHT160'
uci set wireless.radio1.country='US'
uci set wireless.radio1.txpower='19'
uci set wireless.radio1.chanlist='36-64'
uci set wireless.radio1.background_radar='1'
uci set wireless.radio1.he_bss_color='2'
uci set wireless.radio1.he_twt_responder='1'
uci set wireless.radio1.he_su_beamformer='1'
uci set wireless.radio1.he_mu_beamformer='0'
uci set wireless.radio1.eht_su_beamformer='1'
uci set wireless.radio1.eht_mu_beamformer='0'
uci set wireless.radio1.disabled='0'

uci set wireless.default_radio1.ssid='Your-5G-SSID'
uci set wireless.default_radio1.encryption='sae-mixed'
uci set wireless.default_radio1.ieee80211w='1'
uci set wireless.default_radio1.sae_require_mfp='1'
uci set wireless.default_radio1.sae_pwe='2'
uci set wireless.default_radio1.disassoc_low_ack='0'

# 6GHz (radio2): 如所在地区客户端不支持 6GHz，建议关闭以降低射频功耗与温升
uci set wireless.radio2.disabled='1'

uci commit wireless
wifi reload
```

### 关键参数说明
- **`chanlist='36-64'` + `background_radar='1'`**：在 `country='US'` 跑 `EHT160`（跨 36–64 信道）时，既允许后台雷达检测无缝维持 160MHz，又能防止一旦触发 DFS 雷达后自动跳到国行手机/电脑搜不到的 `100–144` 频段。
- **`disassoc_low_ack='0'`**：避免深度休眠的手机/手表/智能家居设备在省电窗口期被 AP 误判失联踢下线；配合本分支修复的 5G `POLL_STA`（补丁 998/999），空闲保活与唤醒体验极稳。
- **关闭 `he_mu_beamformer` / `eht_mu_beamformer`（设为 `0`）**：对家庭多品牌异构终端可避免部分客户端 MU-MIMO 反馈异常，单用户波束成形（`su_beamformer=1`）足以稳定跑满 `2401–2882 Mbps`。

---

## 三、如何启用 6GHz 与 Wi-Fi 7 MLO（海外/支持 6GHz 环境）

如果你的终端和所在地区支持 6GHz（`EHT320` / `MLO`）：
1. 启用 `radio2`（`uci set wireless.radio2.disabled='0'`，`htmode='EHT320'`，`channel='37'`）并打开各接口 `rnr='1'`（Reduced Neighbor Report，帮助手机快速发现 6GHz）。
2. 为 MLO 创建同时绑定 `radio1` + `radio2` 的 `wifi-iface`，设置 `option mlo '1'`、`encryption='sae'`、`ieee80211w='2'`、`sae_pwe='2'`、`ocv='0'`。
3. **重要上游注意点**：修改运行中 MLO 接口参数时，**不要直接热执行 `wifi reload`**（上游 `hostapd` 可能报 `Link ID 2 already in use`），请使用：
   ```sh
   wifi down && /etc/init.d/wpad restart && wifi up
   ```
   或直接整机 `reboot`。

---

## 四、四核无锁转发流水线（`ap-irq-rps.sh`）与 10G `wan` 口防撞核实测

在千兆及以上宽带或 2.5G/10G 内网满载场景下，Airoha AN7581 四核 Cortex-A53 在纯软桥接（`mt76.npu_enable=0`）下的主要瓶颈不在无线空口，而在 **多核 RPS 自旋锁竞争、线程迁移撞核与 `SCHED_FIFO` 实时限流**。

### 1. 为什么旧版全核 RPS（`rps_cpus=f`）会在 ~1 Gbps 处撞墙？
- 旧版脚本将 `wan`/`lan2`/`cpu` 的 RPS 设为全核 `f`，且未对 `napi/phy0*`、`napi/qdma*`、`mt76-tx phy0` 绑核，高吞吐下多个线程在 `CPU1` 碰撞（`CPU1` 冲至 `92.9%` 并触发 `sched: RT throttling activated`，而 `CPU3` 仅 `3.3%` 空转）；
- 此外，改用 **10G `wan` 口**上联后，以太网硬中断从 `airoha_eth.0`（QDMA0，IRQ 25）变为 **`airoha_eth.4`（QDMA1，IRQ 29）**，若沿用旧配置把 `ETH4_IRQ` 绑在 `CPU1`，会直接与 `wan` 单消费者 RPS 撞核（`CPU1` 飙升至 `91.4%`）。

### 2. 四核无锁流水线最终分工（已内置于 `files/usr/libexec/ap-irq-rps.sh`）

| CPU 核心 | 绑定掩码 | 专责转发阶段 | 设计目的 |
| :---: | :---: | :--- | :--- |
| **`CPU0`** | `0x1` | `mt7996e` PCIe MSI（硬件固定）+ `napi/phy0*` | 专责 Wi-Fi RX 与 TXFREE 回收，零以太网中断干扰 |
| **`CPU1`** | `0x2` | `wan` / `lan2` / `cpu` 单消费者 RPS（`rps_cpus=2`, `rps_flow_cnt=0`） | 单核串行处理 `br-lan` 桥接转发与 `mac80211` 入队，消除多核 TXQ 自旋锁竞争与包乱序 |
| **`CPU2`** | `0x4` | `airoha_eth.0`（QDMA0）+ **`airoha_eth.4`（QDMA1 / 10G `wan`）** + `napi/qdma*` | 无论上联插 `lan2` 还是 10G `wan` 口，以太网硬中断与 DMA 均独享 `CPU2` |
| **`CPU3`** | `0x8` | `mt76-tx phy0`（`SCHED_FIFO` 实时发包线程） | 独占单核消除抢占，彻底根治 `sched: RT throttling activated` |

### 3. 实机前后对比（同环境、零重启热切换实测）

| 测试场景 | 优化前（全核 RPS） | **四核无锁流水线定版** | 实测提升与状态 |
| :--- | :---: | :---: | :--- |
| **Wi-Fi 7 2×2 160MHz 内网 4 流下行** | `1,010–1,036 Mbps` | **`1,404–1,432 Mbps`** | **`+40%`**（单流 `962 → 1,263–1,299 Mbps` / `+35%`；4 流上行 `1,337 Mbps`） |
| **Wi-Fi 7 2×2 160MHz 本地千兆+宽带直连** | `894 Mbps`（跨区） | **`1,344.44 Mbps / 3 ms`**（跨区 `1,181–1,193 Mbps`） | 重传率 **`0.51%`**、`mac80211 aqm` **`0` 丢包 / `0` overlimit**、双温区 **`50.1 / 51.0 °C`**、风扇 `885 RPM` |
| **Wi-Fi 6 2×2 160MHz 内网 4 流下行** | `828 Mbps` | **`1,150–1,162 Mbps`** | **`+39%`** |
| **1.25 Gbps 满载时 AP 四核占用** | `CPU1 92.9%` / `CPU3 3.3%` | **`49–59% / 69–74% / 69–74% / 48–51%`** | 四核高度均衡，**`0` `RT throttling`** |

> 当前纯软桥接模式在四核流水线下的整机无线吞吐上限约 **`1.4–1.5 Gbps`**（超过 `1.41 Gbps` 时 `CPU1` 接近 `87%`），已可无压力吃满 1000M–1350M 级别宽带余量。

---

## 五、关于 `mt76.npu_enable=1` + `bridger` / Airoha PPE L2B 硬件卸载的实机验证结论（为何默认保持 `0`）

不少玩家关心开启 Airoha 8 核 NPU + PPE L2B 硬件桥接卸载能否突破 `1.5 Gbps` 软转发上限。我们在真实 XR1710G 硬件上完成了完整源码审计与实机 A/B 压测（NPU 固件 `0.1111` + `bridger` + `npu_enable=1`），结论如下：

1. **单改 `mt76.npu_enable=1` 无法开启 PPE L2B 桥接卸载**：
   - 内核 `airoha_ppe.c`（`airoha_ppe_offload_setup` / `airoha_ppe_setup_tc_block_cb`）仅在 `bridger` 或 `kmod-nft-offload` 注册 TC block 回调时才会初始化 PPE L2B 硬件流表；
   - 在未安装 `bridger` 的精简纯 AP 中，单开 `npu_enable=1` 仍保持 `ppe0_flow_cfg: 00000000`，反而会在 `mt76/dma.c` 软路径额外触发 `skb_linearize()` 拖慢性能。
2. **完整开启 `npu_enable=1` + `bridger` 的实机结果与两项硬伤**：
   - **优点**：AP 整机 CPU 占用可从 ~60% 骤降至 **`2.3%–2.9%`**，极低延迟内网 4 流峰值可达 **`1,553–1,563 Mbps`**（上行 `1,378 Mbps`）。
   - **硬伤 ① — 二层桥接防火墙绕过（内核补丁 `9990`）**：上游 `6.18.66` 内核补丁 `9990-net-airoha-bind-WLAN-bound-flows-on-PPE-driver-L2-cache-miss.patch` 会在 **RX 驱动阶段（早于 `nftables` `table bridge` 钩子）** 对达到 30 pps 的无线桥接流直接查 FDB 写入硬件 PPE 绑流表；即使停用 `bridger`，非白名单终端的流量仍会穿透 `table bridge` 二层隔离规则。
   - **硬伤 ② — 绕开 AQL 队列整形导致 5 GHz PER 暴涨、外网吞吐大幅倒退**：硬件 PPE+NPU 路径绕过 Linux `mac80211` 的 AQL/FQ-CoDel 整形后，5 GHz TX PER 从 `~1.2%` 飙升至 **`5.2%–12.2%`**；在带一定 RTT 的外网多流下载中触发 TCP 频繁降窗，Wi-Fi 7 外网从 `1,180+ Mbps` 退至 `979 Mbps`，Wi-Fi 6 外网更直接崩至 `281 Mbps`（回滚 `npu_enable=0` 后立刻恢复 2.8× 以上）。

> **工程结论**：在 1000M–1350M 宽带场景下，**`mt76.npu_enable=0` + 四核无锁流水线** 是吞吐、低 PER（`0.5%–1.2%`）、低延迟与二层安全隔离的综合最优解。若未来针对 2000M+ 宽带重新探索 NPU+PPE 桥接卸载，必须先解决：① 移除/门控内核补丁 `9990` 的 RX 自动绑流以保证二层策略不被绕过；② 定位并修复 NPU 旁路路径下的 5 GHz 高 PER 问题。

---

## 六、5GHz 信道与无线测速常见误区说明

1. **为什么不要把 5GHz 主信道从 `ch 36` 挪到 DFS `ch 52–64`？**
   - 即使 `ch 36–48` 附近邻居较多，**也不建议**为了避开邻网主信道而把主信道改设为 `ch 52 / 56 / 60 / 64`（DFS 雷达信道）：主信道落在 DFS 段会导致每次重启/重载必须静默等待 60 秒 CAC、偶发雷达误报时全屋 5G 瞬间掉线切换、部分终端因被动扫描导致重连变慢；
   - 保持主信道在非 DFS 的 `ch 36` + `chanlist='36-64'` + `background_radar='1'`，既能无缝跑满 `160 MHz`（实测 `1,344 Mbps / 0.51% 重传`），即便偶遇雷达也只会平滑降宽至 `80 MHz` 而不断线。
2. **不要强行收紧大 A-MSDU 或盲目拉大 `fq_limit`**：
   - `mt7996e` 在软桥接模式下依赖 7-MSDU A-MSDU 聚合降低 PPS 才能稳撑 `1.34–1.43 Gbps`，盲目关闭/收紧会成倍抬高 CPU 占用并拖慢 Wi-Fi 7 主力终端；`mac80211` 默认 `fq_limit=8192` 已足够充裕，继续拉大只会增加 Bufferbloat。
3. **区分终端自身物理上限**：
   - 仅支持 **80 MHz 2×2 Wi-Fi 6** 的终端协商速率上限为 **`1200.9 Mbps`**，扣除空口开销后实测极限为 **`780–860 Mbps`**，并非 AP 瓶颈；
   - 支持 **160 MHz 2×2 Wi-Fi 6 / Wi-Fi 7**（协商 `2401.9–2882.3 Mbps`）的终端，在信号 `-35 ~ -52 dBm`、低干扰位置即可稳破千兆并触及 `1.3–1.4+ Gbps`。
