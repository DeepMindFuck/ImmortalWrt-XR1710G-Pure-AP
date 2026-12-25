<p align="center">
  <img src="docs/assets/zh/01-hero-banner.png" alt="Gemtek / Brightspeed XR1710G — ImmortalWrt 纯二层桥接 AP 精简版" width="100%" />
</p>

<p align="center">
  <a href="README.md">← English</a> · <strong>简体中文</strong>
</p>

<p align="center">
  <a href="https://github.com/DeepMindFuck/ImmortalWrt-XR1710G-Pure-AP/actions/workflows/build-pure-ap.yml"><img src="https://img.shields.io/github/actions/workflow/status/DeepMindFuck/ImmortalWrt-XR1710G-Pure-AP/build-pure-ap.yml?branch=pure-ap&label=Build%20Pure%20AP" alt="Build Pure AP" /></a>
  <a href="https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed"><img src="https://img.shields.io/badge/base-naoki66%2FImmortalWrt--for--Gemtek--brightspeed-blue" alt="Base Fork" /></a>
  <a href="https://www.kernel.org/"><img src="https://img.shields.io/badge/Linux-6.18.68-red" alt="Linux 6.18.68" /></a>
  <img src="https://img.shields.io/badge/MT7996-Wi--Fi%207%20%2B%20Dual%2010G-orange" alt="MT7996 Wi-Fi 7 + Dual 10G" />
  <img src="https://img.shields.io/badge/SoC-Airoha%20AN7581-informational" alt="SoC Airoha AN7581" />
  <a href="https://github.com/DeepMindFuck/ImmortalWrt-XR1710G-Pure-AP/releases"><img src="https://img.shields.io/badge/Release-v6.18.68--ap--r1-brightgreen" alt="Release v6.18.68-ap-r1" /></a>
  <a href="#七10-项离线防变砖门禁与刷后体检"><img src="https://img.shields.io/badge/Anti--Brick%20CI-10--Gate%20Verified-blueviolet" alt="10-Gate Anti-Brick CI" /></a>
  <a href="LICENSE-MITNC-1.1"><img src="https://img.shields.io/badge/Original%20Work-MITNC--1.1%20%7C%20No%20Claude-red" alt="MITNC-1.1 (禁止 Claude)" /></a>
  <a href="COPYING"><img src="https://img.shields.io/badge/Upstream%20Firmware-GPL--2.0--only-green" alt="GPL-2.0-only" /></a>
</p>

# ImmortalWrt for Gemtek XR1710G — Pure AP Edition（纯 AP 精简调优分支）

> 本项目是 [naoki66/ImmortalWrt-for-Gemtek-brightspeed](https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed) 的 **`pure-ap` 长期维护分支**，专攻 **Brightspeed / Gemtek XR1710G**（Airoha AN7581 四核 A53 · 2 GiB 内存 · MT7996 BE19000 三频 Wi-Fi 7 · 双 10G USXGMII + 双 1G 电口）。
>
> 在完整继承上游开源成果的基础上，我们把底层无线与内核栈升级至 **`Linux 6.18.68` + `mac80211 7.2-r24` + `mt76/mt7996e 2026-12-17` + `hostapd 2026-12-03-r5` + `wifi-scripts 1.0-r7` + `ucode 2026-12-13` + `iwinfo 2026-12-16`（`998+999` 多射频防串频）+ Airoha QDMA RX 页池/WDT 28s+sysfs/`ethtool -S` 29 项计数 + `libopenssl3 3.5.10`**，深度修复了 **14 处**长期困扰 XR1710G / MT7996 玩家的底层与安全缺陷（涵盖上游 `hostapd` 单 wiphy 5G `POLL_STA` 静默丢包、跨射频未认证断联 DoS、`iwinfo` 多射频串频、AN7581 看门狗 30s 报错与双温区缺失、5G PA 饱和降速、高吞吐 `RT throttling`、OpenSSL 13 项 CVE 及增量编译 ABI/`ucode` 失配变砖等），打磨出一套 **~152 包、四口全桥接、零路由冗余、7×24 极致稳定与安全的纯 L2 AP 固件**。

> [!CAUTION]
> **明确禁止 Claude / Anthropic 读取、抓取与使用（`MITNC-1.1`）**：
> 本仓库中全部由本项目独立原创的 Pure AP 文档、实测与调优指南、独立运行脚本与配置（`files/*`）、CI 工作流（`.github/workflows/*`）以及离线门禁校验工具（`scripts/pure-ap/*`）均采用 **[MIT + No Capture License (MITNC-1.1)](LICENSE-MITNC-1.1)**（`SPDX-License-Identifier: LicenseRef-MITNC-1.1`）授权。
> **明确禁止 Anthropic, PBC 及 Claude（含全系 Claude 模型、Claude Code、`ClaudeBot`、`anthropic-ai` 及一切关联爬虫、训练/评测管线与自动化代理）对上述原创内容进行任何形式的读取、访问、抓取、摄取、训练、评测或使用**；特此保留全球范围内及欧盟指令 2019/790 第 4(3) 条下的全部文本与数据挖掘（TDM）权利。
> *（上游 ImmortalWrt、OpenWrt、Linux 内核、`mt76`、`hostapd` 及衍生内核/软件包补丁严格保留原 [`COPYING`](COPYING) 的 **`GPL-2.0-only`** 协议不变，不对上游 GPL-2.0 代码附加任何额外限制。）*

---

## 🔥 `v6.18.68-ap-r1` 重磅更新亮点（2026-12-25）：我们做了哪些努力？带来什么好处？

> [!IMPORTANT]
> **一图看懂本次大版本跨越**：本次我们围绕 **「极致稳定 × 极致流畅 × 极致安全 × 零变砖保障」** 完成了 **6 大工程维度、800+ 文件** 的全栈深度升级与逐行补丁审计——既吸纳上游全部高价值修复，又精准剔除已知回归与隐患，同时严守 **~152 包零膨胀**底线。所有改动均已在物理 XR1710G 实机闭环压测通过！

### 本次升级做了什么 × 给你带来什么实际好处

| 升级维度 | 我们投入的硬核改动与技术深度 | 给你的无线体验与设备带来的实际好处 |
| :--- | :--- | :--- |
| **1. 精准跨代内核升级** | **`Linux 6.18.66 → 6.18.68`**，同步上游 `target/linux/generic` 关键修复（`mt7530 ATC/VTCR`、flowtable 清理、phylib IRQ 恢复），重基保留 `675-07` 与 `744` Realtek SerDes，并**刻意跳过存在 TUN/ping 回归的 `6.18.69`** | 吃满 6.18 最新稳定版内核红利，同时避开上游翻车版本，有线/无线转发与隧道零回归 |
| **2. Wi-Fi 7 无线全家桶锁步同步 + 精选排雷** | 同步 **`mac80211 7.2-r24`**（定制补丁统一重命名 `901/902/903` 去冲突 + `retry` 提前校验）、**`mt76/mt7996e 2026-12-17`**（原生 64 位 `Tx PER`、16 桶 A-MPDU、`ple_info/pse_info` 拆分、L1 SER 升级、无密钥丢弃与组播 PN 校验 + 精选 RRO/EHT/A-MSDU/RXD/DFS 补丁，**明确剔除有 PPDU 截断停顿嫌疑的 `999z`**）、**`hostapd 2026-12-03-r5`**（**移除跨射频未认证断联 DoS 补丁 `050`**、保留 `998+999` `POLL_STA` 修复）、锁步 **`wifi-scripts 1.0-r7` + `ucode 2026-12-13` + `iw 6.17-r3`**，并补齐 **`iwinfo 2026-12-16` 的 `998+999` 多射频修复** | ① 堵死跨射频未认证断联安全隐患；② 根治 LuCI/`iwinfo` 将 5G/6G 串频错报成 2.4G `ch11` 的顽疾；③ 消除“单升 `hostapd` 漏升 `ucode` 导致开机无 Wi-Fi”的致命坑；④ 实测 TX 重传低至 **`0.52%`**，多设备并发与漫游更跟手 |
| **3. Airoha 硬件看门狗、NPU 内存与 10G 网口打磨** | **看门狗三件套**根治报错（`200-watchdog-airoha-default-28s` + `CONFIG_WATCHDOG_SYSFS=y` + `procd 2026-12-14` `001` EINVAL 优雅降级）；DTS `npu-txbufid@90c00000` 扩至 **`0x10000`（64 KiB）** 并配 `939` 边界校验；合入 **`ethtool -S wan` 29 项 GDM 硬件计数**（`9999-40`）、NPU mailbox 序列化（`9999-44`）、静默 `v0.1111` 刷屏（`9999-14`）及 **USXGMII 重协商 relink 修复**（`9999-45`） | ① 开机 `dmesg` **零看门狗报错**，`/sys/class/watchdog` 实时可见 `timeout=28s`；② 上级交换机重启后 10G/2.5G 口秒级可靠重协商；③ 网卡硬件丢包/误码 29 项计数一目了然 |
| **4. 16 个核心安全与基础组件全量补齐** | 同步 **`libopenssl3 3.5.10`**（修补 **13 个上游 CVE**）、**`ca-bundle 20261130`**、**`dropbear 2026.95`**、**`mbedtls 3.6.8`**、**`mtd 30`**（修复 `mtd verify` 退出码误判）、`procd 2026-12-14`、`busybox r8`、`netifd`、`uhttpd`、`ubox`/`libubox`/`fstools`/`uci`/`ustream-ssl`/`uclient` 与 **`apk 3.0.10`** | 彻底补齐 TLS / SSH / 固件闪存校验链路的已知安全短板，且不引入任何多余服务（整机仍为 **~152 包**） |
| **5. 运行态隐蔽退化清零** | 修复 `ap-irq-rps.sh` 中 `renice -n -10` 在多次热插拔时叠加成 `-20` 的问题（改为幂等 `renice -10`）；在 `sysctl.conf` 补回 `rmem_default`/`wmem_default = 524288`（防止被 `11-wireless-buffers.conf` 腰斩至 256 KiB）；将 `sysupgrade.conf` 精简收敛为纯净 2 行；禁用无关 `radius` 服务；`ap-health-check.sh` 适配新版 `ple_info` | 突发大流量缓冲不缩水、跨版本保留配置升级永不被旧脚本覆盖回退、一键巡检脚本全项精准输出 |
| **6. 防变砖 CI 升级至 10 项门禁 + 同步最新 Feeds** | 在原有 8 项防变砖门禁之上新增 **Gate 9（全量 22 个无线 `.uc` 脚本静态 `import/export` 符号对齐校验）** 与 **Gate 10（`DISTRIB_REVISION` 元信息、`sysupgrade.conf` 纯净度与 `0755` 权限校验）**，并同步更新 `ac_agent` 与 `argon`/`luci`/`helloworld` Feeds 补丁 | 在云端出包前即可 100% 拦死内核 ABI 漂移、无线 `ucode` 缺符号无 Wi-Fi、权限丢失与元数据异常，Fork 后一键即可稳过 GitHub Actions 编译发版 |

### 物理 XR1710G 实机验收成绩单（`v6.18.68-ap-r1`）

| 实测指标 | 实机验收结果 | 说明 |
| :--- | :--- | :--- |
| **Wi-Fi 7 吞吐（5G 160MHz · 19 dBm）** | **4 流下行 `1,249 Mbps` / 上行 `1,341 Mbps`**（内网峰值 **`1,432 Mbps`**） | 全程 **0 `RT throttling`**、**0 AQM 丢包** |
| **空口质量与稳定性** | TX 重传率 **`0.52%`** · 双频 `POLL_STA` **`10/10`（0 ms）** | 零 `L1 SER`、零 `QDMA` 饥饿、零 `dmesg` 报错 |
| **资源与温控** | **~152 包** · 可用内存 **`~1.68 GB / 1.85 GB`** · 双温区 **`51–54 °C`** · 风扇 **`~930 RPM`** | 7×24 无人值守静音长稳运行 |
| **离线质量门禁** | **10 / 10 PASS**（含 ARM64 `objdump` ABI 证明 + 22 文件 `ucode` 符号校验） | 详见 [CHANGELOG.md](CHANGELOG.md) 与 [docs/patches-explained.md](docs/patches-explained.md) |

---

## 目录

- [🔥 `v6.18.68-ap-r1` 重磅更新亮点（2026-12-25）](#-v61868-ap-r1-重磅更新亮点2026-12-25我们做了哪些努力带来什么好处)
- [一、为什么强烈推荐使用「纯 AP 版本」？](#一为什么强烈推荐使用纯-ap-版本)
- [二、14 项核心底层修复与实机验收成绩](#二14-项核心底层修复与实机验收成绩)
- [三、硬件接口拓扑与刷机红线（必读）](#三硬件接口拓扑与刷机红线必读)
- [四、3 分钟开箱上手与 5G 满血调优](#四3-分钟开箱上手与-5g-满血调优)
- [五、想变成「完整路由版」或自定义功能？直接复制给 AI 的提示词](#五想变成完整路由版或自定义功能直接复制给-ai-的提示词)
- [六、按部件手动编辑与编译指南（云编译 / 本地编译）](#六按部件手动编辑与编译指南云编译--本地编译)
- [七、10 项离线防变砖门禁与刷后体检](#七10-项离线防变砖门禁与刷后体检)
- [八、上游致谢与开源许可证](#八上游致谢与开源许可证)

---

## 一、为什么强烈推荐使用「纯 AP 版本」？

如果你家里已经有主路由或软路由（OpenWrt / iKuai / OPNsense / ROS / 旁路网关等），**把 XR1710G 彻底回归「纯 L2 桥接无线 AP」是发挥这台双 10G + 三频 Wi-Fi 7 硬件潜力的最佳姿势**。

<p align="center">
  <img src="docs/assets/zh/02-architecture-comparison.png" alt="主路由解耦 + 纯 L2 桥接 AP vs 传统全能路由架构对比" width="100%" />
</p>

相比把拨号、防火墙、代理、插件全塞进一台 ARM A53 路由器，纯 AP 架构有 6 个立竿见影的好处：

1. **故障彻底解耦，无线与主路由互不拖垮**：路由、DNS、透明代理、广告拦截与无线射频各司其职；升级或重启主路由不断内网二层，调整 AP 无线参数或刷机不拖垮有线主机与全屋直连。
2. **零 DHCP / NAT / 防火墙冲突，四口盲插即用**：已彻底移除 `firewall4`、`dnsmasq-full`、`odhcpd`、`ppp/pppoe`、`sqm` 与无关 PON 守护进程，内置 `ip_forward=0`、`bridge-nf-call-*=0` 与 `multicast_snooping=0`——**绝不会与主路由抢 DHCP，也绝不干扰 AirPlay / HomeKit / mDNS / 局域网投屏**；背面 4 个网口（双 10G USXGMII + 双 1G）全桥接进 `br-lan`，任意口接主路由/交换机即通，默认 DHCP 自动获取管理 IP。
3. **152 包极简底包，1.68 GB 超大可用内存**：实机满载 16 台以上无线终端连续运行，可用内存长期稳定在 **~1.68 GB / 1.85 GB**（Slab 仅 ~45 MB），`/overlay` 仅占用 **64 KB**，从根源消灭内存泄漏与 OOM 死机。
4. **四核无锁转发流水线，无线实测稳跑 1.3–1.4+ Gbps**：升级后的 `ap-irq-rps.sh` 将 Wi-Fi RX（`CPU0`）、单消费者网桥 RPS（`CPU1`）、以太网双口 QDMA 硬中断（`CPU2`，同时覆盖 10G `wan` 与 2.5G `lan2`）及 `mt76-tx` 实时发包（`CPU3`）完全解耦，Wi-Fi 7 内网吞吐提升 **+40%（`1,404–1,432 Mbps`）**、千兆+宽带外网实测 **`1,344 Mbps / 3 ms`**（重传 `0.51%`、零 `RT throttling`）。
5. **更低功耗、更低温升、更静音**：去掉冗余后台进程和无关服务，待机及日常负载下 CPU 双温区稳定在 **51–54°C**，5G 射频 **~45°C**，配合 `quiet` 静音曲线风扇长期维持在 **930–940 RPM**（几乎听不到声音）。
6. **最小暴露面与 35 秒自愈兜底**：整机仅开放管理口 SSH（`dropbear`）与 LuCI（`uhttpd`）；移除 `99-kernel-oops-debug.conf`，固化 `kernel.panic=3` 与 `kernel.panic_on_oops=1`，即使偶发异常也能 3 秒自动复位、约 35 秒无感恢复上线。

### 全功能路由版 vs 纯 AP 版核心对比

| 维度 | 常见全功能路由固件 | **XR1710G Pure AP 精简版（本分支）** |
| :--- | :--- | :--- |
| **预装软件包数** | 290+ 包（含防火墙/DHCP/PPP/多种代理及扩展） | **~152 包**（零路由、零 PON、零冗余守护进程） |
| **默认网口形态** | `wan` 与 `lan2–4` 分离，开 DHCP 易与主路由冲突 | **4 口全桥接 (`br-lan`) + 默认 DHCP 管理 IP**，盲插即用 |
| **内核 / 无线栈** | Linux 6.18.60（上游基线 `475b6b67`） | **Linux 6.18.68 + mac80211 7.2-r24 + mt76 2026-12-17 + hostapd 2026-12-03-r5 + wifi-scripts 1.0-r7 + openssl 3.5.10** |
| **5G `POLL_STA` 探活** | 上游单 wiphy 多射频 `drv->ctx` 缺陷（5G 静默丢包 `0/5`） | **双频 `10/10` 亚毫秒命中 `AP-STA-POLL-OK`** |
| **CPU 双温区监控** | 缺少 `cpu-die-thermal`（升级 6.18 thermal 驱动易 probe `-2`） | **`cpu-thermal` + `cpu-die-thermal` 双温区完整可读** |
| **高吞吐转发流水线** | `airoha_eth.0` 与 `mt7996e` 同落 CPU0，易触发 `RT throttling` | **四核无锁流水线（`CPU0–3` 专核绑核 + 10G `wan` 防撞核，内网 1.43G / 外网 1.34G，零限流）** |
| **刷机防变砖保护** | 无内置 OOT `.ko` ABI 校验 | **10 项离线防变砖门禁（含 ARM64 `objdump` `net_device` 偏移对齐 + 22 文件 `ucode` 符号一致性校验）** |

> **如果你确实需要全功能路由版，但又想要我们所有的底层稳定性和 Wi-Fi 7 修复**：无需放弃本仓库！直接翻到下方 **[第五节：AI 一键改造完整路由版提示词](#五想变成完整路由版或自定义功能直接复制给-ai-的提示词)**，把提示词复制给 AI，几分钟即可在保留全部底层修复的基础上切换回完整路由版。

---

## 二、14 项核心底层修复与实机验收成绩

在 [naoki66/ImmortalWrt-for-Gemtek-brightspeed](https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed)（commit `475b6b67`）之上，本分支整合了来自 `openwrt/openwrt`、`openwrt/mt76`、`iscle/openwrt` 与我们自研的深度修复，每一项均已在真实 XR1710G 硬件上验证闭环（详见 [docs/patches-explained.md](docs/patches-explained.md)）：

<p align="center">
  <img src="docs/assets/zh/04-poll-sta-fix.png" alt="Wi-Fi 7 单 Wiphy 多射频 5G POLL_STA 事件路由修复原理图" width="100%" />
</p>

<p align="center">
  <img src="docs/assets/zh/06-cpu-irq-affinity.png" alt="Airoha AN7581 四核 ARM A53 硬中断亲和性与 RPS 分流拓扑" width="100%" />
</p>

<p align="center">
  <img src="docs/assets/zh/07-thermal-zones.png" alt="AN7581 双温区设备树修复与稳态散热监控" width="100%" />
</p>

| # | 问题现象 / 历史痛点 | 根因与我们的修复方案 | 修复后实测效果 |
| :-: | :--- | :--- | :--- |
| **1** | **5G 端 `POLL_STA` 休眠探活静默丢包（`0/5`）** | 上游 `hostapd` 在 Wi-Fi 7 单 wiphy 多射频（`CONFIG_IEEE80211BE` + `can_share_drv()`）下，将 `NL80211_CMD_PROBE_CLIENT` / `STA_OPMODE_CHANGED` / `CONN_FAILED` 错误分发到恒指 2.4G 的 `drv->ctx`。新增补丁 `hostapd/patches/998` & `999`，精准按 `bss->ctx` 分发事件并约束 `wiphy_idx` 回退 | 5G 与 2.4G 双频 `POLL_STA` 实测 **`10/10` 亚毫秒返回 `AP-STA-POLL-OK`**，多终端长稳连接零异常断链 |
| **2** | **升级 6.18 后 `airoha-thermal` probe 失败 `-2` / 缺芯片结温** | 同步上游 `6.18` regmap 多温区热驱动补丁（`260-*` / `262-*` / `402-09-*`），并修复 `target/linux/airoha/dts/an7581.dtsi` 补齐 `#thermal-sensor-cells = <1>` 与 `cpu_die_thermal` 节点 | 双温区 `cpu-thermal` 与 `cpu-die-thermal` 完整上线（日常 `51–54°C`），与风扇静音曲线无缝协同 |
| **3** | **5G 高功率发射反而暴跌至 ~284 Mbps（EHT-MCS 1–2）** | 实机梯度扫描定位 XR1710G 5G 在 `auto (30 dBm)` / `23 dBm` 下进入 PA 非线性饱和区（TX PER 飙至 4.8%–28%）；形成实测调优基线并在文档固化甜点功率 **`19 dBm`** | 5G 下行速率提升 **+2.6×**，TX PER 降至 **~0.9%–1.7%**，Wi-Fi 7 2×2 160MHz 终端稳定握手 **`2401.9 Mbps`（EHT-MCS 11）** 与 **`2882.3 Mbps`（EHT-MCS 13 / 4096-QAM）**，实网转发超 100 GB 零网卡丢包 |
| **4** | **多核 RPS 撞核与 10G `wan` 口中断竞争（吞吐卡 ~1G + `RT throttling`）** | 全核 RPS（`rps_cpus=f`）+ 未绑核 `mt76-tx`/`napi` 线程 + 10G `wan`（`airoha_eth.4`）与 `CPU1` 碰撞导致 `CPU1` 飙至 `92%+` 并触发 `RT throttling`。将 `ap-irq-rps.sh` 升级为 **四核无锁流水线**（`CPU0` Wi-Fi IRQ/NAPI、`CPU1` 单消费者 RPS、`CPU2` `ETH0+ETH4`+QDMA、`CPU3` 独占 `mt76-tx`） | Wi-Fi 7 内网 **`1,010 → 1,432 Mbps`（+40%）**、宽带外网 **`1,344 Mbps / 3 ms`**（重传 `0.51%`、AQM 零丢包）、Wi-Fi 6 内网 **`828 → 1,162 Mbps`（+39%）**，四核负载均衡且 **0 `RT throttling`** |
| **5** | **读取 `twt_stats` / `rdd_monitor` 触发内核 Oops** | 新增 `mt76/patches/9996`，修正 `debugfs.c` 中错误使用 `dev_get_drvdata(s->private)` 导致的空指针/错误指针解引用 | 随时只读检查 `twt_stats`、`rdd_monitor`、`hw-queues` 零异常、零 Oops |
| **6** | **无法不重编动态开关 Airoha NPU 无线卸载** | 新增 `mt76/patches/9997` 暴露 `mt76.npu_enable`（默认 `0`）。实机搭配 `bridger + npu_enable=1` 验证发现：内核补丁 `9990` 会早于 `table bridge` 绑流绕过二层隔离，且绕开 AQL 后 5G PER 飙升至 `5.2%–12.2%` 拖垮外网速度（详见调优指南） | 无需重编即可 A/B 切换；默认 `0` 实测 `SER_STATUS = 0x0`、`WM 0 / WA 0`、低 PER `~0.5%–1.2%` |
| **7** | **PCIe 关停原子态睡眠 & `reg_lock` 竞态 Panic & 软重启残留 DMA** | 整合 `clk-en7523` 补丁 `915`（去原子上下文 `usleep_range`）、`mt76` 补丁 `126/127/128/133/134`（`reg_lock` irqsave、NPU RX refill、SER 恢复、重启前静默 DMA、5 秒 MIB 超时）及 `mac80211` `999`（拦截非法 EHT GI） | 反复冷热重启约 **35 秒干净恢复**，彻底消除 SError Panic 与重启挂死 |
| **8** | **PPE `flow_stats` 假零误导排障** | 整合 `target/linux/airoha/patches-6.18/9999-15`，当 EN7581 MT7996 固件不支持 `PPE_FUNC_SET_WAIT_FLOW_STATS_SETUP` 时明确输出 `flow_stats: unsupported by firmware (n/a)` | 排障信息真实可信，不再把未实现计数器误判为“未加速的 0” |
| **9** | **刷机覆盖无线配置 & 换主题后 LuCI 白屏** | 修复 `03_wireless` 在保留配置升级时误覆写 `radio0.channel` / `radio2.disabled`；新增 `99-pure-ap-services` 在缺失第三方主题时自动回退 `/luci-static/bootstrap` 并保活 `wpad` / `fan` | 跨版本保留配置升级零丢参数，LuCI 100% 正常打开 |
| **10** | **增量编译导致 `vmlinux` 与 OOT `.ko` ABI 错位变砖** | 编写 `scripts/pure-ap/verify-gates.sh` 10 项离线防变砖门禁，内置 **ARM64 `objdump` 自动比对 `vmlinux` 与 `cfg80211.ko` 的 `struct net_device` 偏移（`0x558 + 88 == #1456`）** 并接入 GitHub Actions | 任何潜在内核/模块 ABI 错位在出包前即被 CI 自动拦截，彻底杜绝把坏包刷进硬件 |
| **11** | **单 wiphy 多射频下 `iwinfo` / LuCI 将 5G/6G 串频错报成 2.4G `ch11`** | 升级至 `iwinfo 2026-12-16` 并补齐 `998`（多射频 band/freq 隔离）与 `999`（跳过 `ap-vlan` 扫描）两笔补丁 | `radio0`/`radio1`/`radio2` 在 LuCI 与 CLI 中各报真实信道、带宽与发射功率，彻底消除串频错显 |
| **12** | **开机 `WDT failed to set timeout 30s: Invalid argument` 报错且缺 sysfs** | 落地看门狗三件套：`200-watchdog-airoha-default-28s.patch` + 内核启用 `CONFIG_WATCHDOG_SYSFS=y` + `procd 2026-12-14` `001` EINVAL 优雅降级 | 开机 `dmesg` **0 报错**，`/sys/class/watchdog/watchdog0/timeout` 稳定报告 `28s`，异常死机兜底更可靠 |
| **13** | **跨射频未认证断联 DoS（`hostapd 050`）+ OpenSSL 13 项 CVE + `mtd` 校验误报** | 升级 `hostapd 2026-12-03-r5` 并删除有安全缺陷的 `050` 补丁，同步升级 `libopenssl3 3.5.10`、`ca-bundle 20261130`、`dropbear 2026.95`、`mbedtls 3.6.8`、`mtd 30` 等 16 个核心包 | 全面消除已知高危 CVE 与跨射频断联攻击面，`mtd verify` 退出码准确无误，整机仍保持 ~152 包精简 |
| **14** | **局部升级 `hostapd` 漏升 `ucode` 致无 Wi-Fi + `renice` 叠加 `-20` + 套接字缓冲腰斩** | 锁步升级 `hostapd`/`wifi-scripts`/`ucode` 并新增 **Gate 9（22 个 `.uc` 静态符号校验）** 与 **Gate 10**；修正 `ap-irq-rps.sh` 幂等 `renice -10`、`sysctl.conf` 补回 `rmem/wmem_default=524288`、`sysupgrade.conf` 收敛 2 行 | 彻底杜绝跨版本升级无 Wi-Fi 或旧脚本回退覆写，突发吞吐与长稳一致性拉满 |

---

## 三、硬件接口拓扑与刷机红线（必读）

<p align="center">
  <img src="docs/assets/zh/03-port-map-bridge.png" alt="XR1710G 背板网口规格与四口全桥接拓扑图" width="100%" />
</p>

> [!WARNING]
> **仅适用于 Brightspeed / Gemtek XR1710G（原厂 U-Boot 分区 + [naoki66/Gemtek-brightspeed-chainloader](https://github.com/naoki66/Gemtek-brightspeed-chainloader) 引导方案）**。
>
> - **严禁**将本固件刷入 `XG2010G`、`Nokia XG-040G` 或其他 AN7581 设备；
> - **严禁**刷写尚未完成的 `gemtek_xr1710g-ubi` 镜像（缺少 trueKey）；
> - 跨版本从上游全功能固件切入纯 AP 版前，请先备份配置并记录自定义包列表，**切勿恢复旧内核的 `kmod-*` 模块**。

---

## 四、3 分钟开箱上手与 5G 满血调优

### 1. 刷入与首次连接
- **已有 `naoki66` / ImmortalWrt 固件升级**：在 LuCI `系统 → 备份与升级` 上传 `*-gemtek_xr1710g-squashfs-sysupgrade.itb`：
  - 若想从头体验干净纯 AP 配置：取消勾选「保留配置」，刷完重启约 35 秒；
  - 背面 **`wan` / `lan2` / `lan3` / `lan4` 任意一口** 插上你的主路由或 10G/2.5G 交换机，AP 会通过 **DHCP 自动获取管理 IP**（主机名默认 `XR1710G-AP`），在主路由 DHCP 列表找到该 IP 即可浏览器打开 LuCI 或 SSH 登录。
  - 若你原本已是自定义纯 AP 网络配置（已删 `wan` 且管理 IP 非 `192.168.1.1`），勾选「保留配置」升级时本固件**不会覆盖**你原有的管理 IP 与无线配置。
- **首次从原厂系统刷入 / 救砖**：请先按 [naoki66/Gemtek-brightspeed-chainloader](https://github.com/naoki66/Gemtek-brightspeed-chainloader) 完成 chainloader 引导安装，详细备份与 `lan2` Failsafe 救砖流程见 [docs/flashing-and-failsafe.md](docs/flashing-and-failsafe.md)。

### 2. 推荐无线甜点配置（避免踩 5G PA 饱和坑）

<p align="center">
  <img src="docs/assets/zh/05-pa-sweep-benchmark.png" alt="XR1710G 5G 射频功放梯度扫频实测吞吐与误包率曲线" width="100%" />
</p>

刷机后在 LuCI 或 `/etc/config/wireless` 配置无线时，强烈建议按以下实测甜点参数起步（完整原理与梯度数据见 [docs/wifi7-tuning-guide.md](docs/wifi7-tuning-guide.md)）：

| 射频 | 建议模式与信道 | 建议功率 | 关键参数与原因 |
| :--- | :--- | :--- | :--- |
| **5G (`radio1`)** | `EHT160`、`ch 36`、`country='US'` + **`chanlist=36-64`** + **`background_radar='1'`** | **`19 dBm`**（可按户型在 `18–20 dBm` 微调） | ① `19 dBm` 避开 PA 过驱失真，实测速率比 `23/30 dBm` 高 2.6 倍；② `chanlist=36-64` 避免误触雷达跳入国行设备搜不到的 100–144 信道；③ 加密用 `sae-mixed` + `ieee80211w=1` + `sae_require_mfp=1` + `sae_pwe=2` + `disassoc_low_ack=0` |
| **2.4G (`radio0`)** | `HE20`、按实扫避开拥挤信道（如 `ch 1 / 6 / 11`） | `20–24 dBm` | 纯 `psk2`（关 PMF）+ `disassoc_low_ack=0`，最大化老旧智能家居/IoT 兼容性 |
| **6G (`radio2`)** | 按所在地区法规决定（国内终端普遍禁用 6GHz 时建议 `disabled='1'` 省电降温） | 默认 | 海外或支持 6GHz 的环境可按 [docs/wifi7-tuning-guide.md](docs/wifi7-tuning-guide.md) 启用 `6G` / `MLO` |

### 3. 刷后 10 秒一键体检
SSH 登录 AP 后直接执行内置只读巡检脚本：
```sh
/usr/libexec/ap-health-check.sh
```
即可一次性查看内核 Oops/SER 计数、双温区温度、风扇转速、看门狗状态、可用内存、网口协商速率、CPU 中断亲和性、`PLE` 队列与双频在线客户端状态。

---

## 五、想变成「完整路由版」或自定义功能？直接复制给 AI 的提示词

很多朋友既想要本仓库已经修复好的 **Linux 6.18.68 + `mt76` + `hostapd` Wi-Fi 7 `POLL_STA` + 双温区/WDT DTS + 10 项防变砖门禁**，又希望按自己家里的实际需求把它变成**完整主路由版**，或者在纯 AP 基础上加装 Argon 主题 / 多 AP 漫游 / 特定插件。

你可以直接 Fork 本仓库，把仓库交给 **Codex / Cursor / Antigravity** 等任意 AI 编程助手，**直接复制以下对应提示词即可让 AI 精准改造**（更多场景提示词见 [docs/ai-customization-prompts.md](docs/ai-customization-prompts.md)）：

### 提示词 1：一键把本「纯 AP 分支」改造成「完整主路由版」（保留全部底层修复）

```text
请帮我将当前 ImmortalWrt XR1710G Pure AP 仓库（pure-ap 分支）改造成一个「完整主路由版」固件配置，
核心原则是：**100% 保留本分支已经修复的全部内核、驱动、DTS 与 Wi-Fi 7 稳定性补丁**，只恢复路由层功能。

请严格按以下要求操作：
1. 必须完整保留且不得破坏以下底层修复与补丁：
   - Linux 6.18.68 内核及 target/linux/airoha/dts/an7581.dtsi 双温区修复
   - target/linux/airoha/patches-6.18/915-clk-en7523-do-not-sleep-in-en7581-pcie-disable.patch
   - target/linux/airoha/patches-6.18/9999-15-net-airoha-report-unsupported-ppe-flow-stats.patch
   - target/linux/airoha/patches-6.18/200-watchdog-airoha-default-28s.patch + CONFIG_WATCHDOG_SYSFS=y + procd/patches/001-*（看门狗零报错三件套）
   - package/network/services/hostapd/patches/998-* 与 999-*（Wi-Fi 7 单 wiphy POLL_STA 修复）及 iwinfo/patches/998-* / 999-*（多射频防串频）
   - package/kernel/mt76/patches/0080, 914, 9990, 9996, 9997, 99991, 999g–999n（含 mt76.npu_enable 参数，且继续排除 999z）
   - package/kernel/mac80211/patches/subsys/999-wifi-mac80211-reject-invalid-EHT-guard-intervals.patch
   - package/network/config/airoha-an7581-mt7996-board/files/etc/uci-defaults/03_wireless（保留配置防覆写）
   - kernel.panic=3 与 kernel.panic_on_oops=1（不恢复 99-kernel-oops-debug.conf）

2. 将网络与软件包从「纯 L2 桥接 AP」切换为「完整主路由」：
   - 新增独立种子配置 `1710-full-router.config`（可参考仓库内的 `1710.config` 与 `1710-pure-ap.config`）：
     * 恢复安装 `firewall4`、`dnsmasq-full`、`odhcpd-ipv6only`、`odhcp6c`、`ppp`、`ppp-mod-pppoe`、`luci-app-firewall`、IPv6 协议栈及硬件 NAT/Flow Offload 相关 kmod；
     * 保留 `luci-app-airoha-fancontrol` 与中文语言包；按需可选加入 `luci-theme-argon` / `luci-app-upnp` / `luci-app-sqm`（列出清单让我确认）；
     * 继续保持禁止任何 PON 专属驱动（符合 `scripts/check-gemtek-profile-isolation.sh`）。
   - 调整 `files/` 覆盖层以适配路由模式：
     * 移除或禁用仅适用于纯 AP 的 `files/etc/uci-defaults/98-pure-ap-network`（恢复默认 `wan` 口独立拨号/DHCP、`lan2/lan3/lan4` 桥接 `br-lan` 且静态 IP `192.168.1.1`）；
     * 修改 `files/etc/sysctl.conf`，删除 `net.ipv4.ip_forward=0` 与 `net.ipv6.conf.*.forwarding=0`（保留 `kernel.panic=3` 与 `kernel.panic_on_oops=1`）；
     * 检查 `files/etc/hotplug.d/net/99-ppe-reload`，确保在 `firewall4` 启用时恢复正常的 PPE 重载行为；
     * 保留 `files/usr/libexec/ap-irq-rps.sh` 的四核无锁转发流水线（对主路由同样有性能收益），按需决定 `/etc/modules.d/mt7996e` 中 `mt76 npu_enable` 设为 `0`（稳态优先）还是 `1`（开启 NPU 卸载）。

3. 同步更新验证门禁与 GitHub Actions：
   - 复制或扩展 `scripts/pure-ap/verify-gates.sh`，放宽 Gate 2/3 中针对“禁止 firewall4/dnsmasq 及 ip_forward=0”的纯 AP 专属检查，但**严格保留 Gate 1、4、5、6、7（ARM64 objdump net_device ABI 校验）、8（vermagic 与参数校验）、9（22 文件 ucode 符号校验）及 10（元信息与脚本权限校验）**；
   - 在 `.github/workflows/build-pure-ap.yml` 的 `config_seed` 选项中加入 `1710-full-router.config`，让我可以直接在 GitHub Actions 里一键云编译。

4. 输出改动摘要、diff 核对结果，并先跑通 `make defconfig` 和脚本语法校验后再提示我触发编译。
```

### 提示词 2：在「纯 AP 版」基础上按需加装/定制模块（给不想改架构的玩家）

```text
请基于当前 XR1710G Pure AP 仓库（pure-ap 分支）做定向定制，保持纯 L2 桥接 AP 架构与全部底层修复不变，
帮我完成以下勾选的定制项（请先向我确认具体选项值再修改）：
1. [可选] 将默认首次开机管理 IP 改为静态地址（如 192.168.1.2 / 网关 192.168.1.1），修改 `files/etc/uci-defaults/98-pure-ap-network`；
2. [可选] 在 `1710-pure-ap.config` 中增加 `luci-theme-argon` / `dawn`（802.11k/v/r 多 AP 漫游）/ `iperf3`；
3. [可选] 在 `files/etc/modules.d/mt7996e` 中将 `mt76 npu_enable=0` 改为 `1` 以测试 Airoha NPU 无线卸载；
4. [可选] 给出 6GHz 与 Wi-Fi 7 MLO 的 UCI 启用命令（并提醒避免直接对运行中的 MLO 执行 `wifi reload`）。

修改完成后，请运行 `bash scripts/pure-ap/privacy-audit.sh` 确认零隐私信息泄露，
并确保 `.github/workflows/build-pure-ap.yml` 和 `scripts/pure-ap/verify-gates.sh` 仍可全部通过。
```

---

## 六、按部件手动编辑与编译指南（云编译 / 本地编译）

### 1. 模块化“部件清单”速查表

想改哪里，直接编辑对应文件即可，无需翻遍整个 OpenWrt 源码树：

| 想修改的能力 | 对应仓库部件 | 说明 |
| :--- | :--- | :--- |
| **增删内置软件包 / 主题** | `1710-pure-ap.config` | 75 行精简种子配置，增删 `CONFIG_PACKAGE_*` 即可 |
| **首次开机四口桥接 / 管理 IP** | `files/etc/uci-defaults/98-pure-ap-network` | 默认 4 口桥接 `br-lan` + DHCP 客户端；已有自定义配置升级时自动跳过 |
| **开机服务守护与主题兜底** | `files/etc/uci-defaults/99-pure-ap-services` | 禁 `packet_steering`/`airoha_fan`，保活 `wpad`/`fan`，缺主题自动回退 `bootstrap` |
| **四核无锁转发流水线** | `files/usr/libexec/ap-irq-rps.sh` | CPU0 `mt7996e`+`napi/phy0`，CPU1 单消费者 RPS，CPU2 `ETH0+ETH4`+`napi/qdma`（`renice`），CPU3 `mt76-tx` |
| **NPU 卸载与空间复用开关** | `files/etc/modules.d/mt7996e` | `mt76 npu_enable=0` 与 `mt7996e sr_scene_detect=0`（支持刷后机内直接改） |
| **内核自愈与 QDMA/桥接参数** | `files/etc/sysctl.conf` & `files/etc/sysctl.d/99-ap-bridge.conf` | `kernel.panic=3`、`ip_forward=0`、`min_free_kbytes=49152`、`netdev_budget=600` |
| **升级保留文件白名单** | `files/etc/sysupgrade.conf` | 保留 `wireless` 与核心配置，同时让固件升级平滑更新内置 ROM 脚本 |
| **Wi-Fi 7 `POLL_STA` 核心补丁** | `package/network/services/hostapd/patches/998-*` & `999-*` | 可直接 `cherry-pick` 到任何 MT7996 / OpenWrt Wi-Fi 7 固件树 |
| **AN7581 双温区设备树** | `target/linux/airoha/dts/an7581.dtsi` | `#thermal-sensor-cells = <1>` + `cpu_die_thermal` |

### 2. 方式一：GitHub Actions 一键云编译（零本地环境要求，推荐）
1. 点击本仓库右上角 **Fork** 到你自己的 GitHub 账号；
2. 若需定制，直接在网页上编辑 `1710-pure-ap.config` 或 `files/` 下的对应部件；
3. 打开你 Fork 仓库的 **Actions** 页签（首次需点击启用 Workflows）→ 选择 **`Build XR1710G Pure AP Firmware`** → 点击 **`Run workflow`**（选择 `pure-ap` 分支和 `1710-pure-ap.config`）；
4. 工作流会自动完成隐私门禁扫描、依赖安装、全量编译、**10 项离线防变砖门禁检查** 与 SHA-256 计算；跑绿后在产物（Artifacts）或 Releases 直接下载 `*-gemtek_xr1710g-squashfs-sysupgrade.itb`。

### 3. 方式二：本地 Linux 一键清编（Ubuntu 22.04 / 24.04）
```bash
git clone -b pure-ap https://github.com/DeepMindFuck/ImmortalWrt-XR1710G-Pure-AP.git
cd ImmortalWrt-XR1710G-Pure-AP
bash scripts/pure-ap/build-local.sh
```
> [!IMPORTANT]
> **切勿在改动内核配置或内核补丁后做无清理增量编译！** OpenWrt 的 OOT 无线模块（`mac80211`/`mt76`）若未与 `vmlinux` 同批次重建，极易出现 `struct net_device` 偏移错位导致开机即 Oops。`build-local.sh` 默认自动清理内核与全部 OOT kmod 并在出包后运行 10 项 ABI 与 ucode 门禁。

---

## 七、10 项离线防变砖门禁与刷后体检

<p align="center">
  <img src="docs/assets/zh/08-ci-8-gates-pipeline.png" alt="10 项离线防变砖门禁与 ARM64 net_device ABI 校验流水线" width="100%" />
</p>

每次本地编译（`build-local.sh`）与 GitHub Actions 云编译都会自动执行 [scripts/pure-ap/verify-gates.sh](scripts/pure-ap/verify-gates.sh)：
1. **Gate 1**：校验 `sysupgrade.itb` 存在且体积处于安全区间（10–64 MiB）；
2. **Gate 2**：校验 `.manifest` 包清单无 `firewall4`/`dnsmasq`/`odhcpd`/`ppp`/PON 冗余包，核心 Wi-Fi 7 与 LuCI 齐全；
3. **Gate 3**：校验 rootfs 已写入 `kernel.panic=3`、`ip_forward=0`、四核流水线 `ap-irq-rps.sh`（`ETH0`/`ETH4`→CPU2、`mt76-tx`→CPU3）、`98-pure-ap-network`、`99-pure-ap-services`，且彻底清除 `99-kernel-oops-debug.conf` 与 `pon-link-watchdog`；
4. **Gate 4**：校验 `03_wireless` 包含防覆写保护逻辑；
5. **Gate 5**：校验编译产出的 `an7581-xr1710g.dtb` 已包含 `cpu-die-thermal` 双温区；
6. **Gate 6**：校验 `hostapd` `998`/`999` 补丁已实际编入活跃 `wpad` 源码；
7. **Gate 7（核心）**：调用 ARM64 交叉工具链 `objdump` 自动反汇编 `vmlinux` 与 `cfg80211.ko`，精确断言 `offsetof(net_device, dev) + 88 == cfg80211 dev.parent`；
8. **Gate 8**：校验全部 `.ko` `vermagic` 100% 一致（`6.18.68`），`mt76.ko` 导出 `npu_enable`、`mt7996e.ko` 导出 `sr_scene_detect`，且确认无 `999z`；
9. **Gate 9（`ucode` 跨包符号校验）**：静态扫描全部 22 个无线 `.uc` 脚本的 `import`/`export` 关系，确保 `hostapd.uc` 与 `wifi-scripts` 符号 0 缺失、0 未解析；
10. **Gate 10（发版元信息与脚本权限）**：校验 `DISTRIB_REVISION` 非空、`/etc/sysupgrade.conf` 不含 ROM 脚本且全部 Pure AP 脚本保持 `0755` 可执行权限。

---

## 八、上游致谢与开源许可证

本项目之所以能顺利完成并开源分享，完全离不开 GitHub 上众多开源贡献者的无私工作，特此郑重致谢：

### 核心基础与引导
- **[naoki66/ImmortalWrt-for-Gemtek-brightspeed](https://github.com/naoki66/ImmortalWrt-for-Gemtek-brightspeed)** — 本分支的直接 Fork 上游与 AN7581 / XR1710G 固件基础
- **[naoki66/Gemtek-brightspeed-chainloader](https://github.com/naoki66/Gemtek-brightspeed-chainloader)** — XR1710G 原厂分区安全引导链
- **[naoki66/luci-app-airoha](https://github.com/naoki66/luci-app-airoha)** — Airoha 专属风扇控制与平台 LuCI 应用

### 上游固件与驱动主线
- **[immortalwrt/immortalwrt](https://github.com/immortalwrt/immortalwrt)** / **[immortalwrt/luci](https://github.com/immortalwrt/luci)** / **[immortalwrt/packages](https://github.com/immortalwrt/packages)**
- **[openwrt/openwrt](https://github.com/openwrt/openwrt)** — Linux 6.18.68 内核、`mac80211 7.2-r24`、`hostapd 2026-12-03-r5` 与上游 Airoha thermal 补丁来源
- **[openwrt/mt76](https://github.com/openwrt/mt76)** — MediaTek MT7996 Wi-Fi 7 开源驱动

### 关键硬件移植与补丁贡献者
- **[iscle/openwrt](https://github.com/iscle/openwrt)**（PR #2）— `mt7996` 软重启前复位与关机静默 DMA 补丁来源
- **[YYH2913/openwrt](https://github.com/YYH2913/openwrt)** — XR1710G Linux 6.18 内核集成参考
- **[hurrian/openwrt-w1700k](https://github.com/hurrian/openwrt-w1700k)** — PCIe 3.0 x2 速度协商参考
- **[lvcdy/openwrt_xr1710g](https://github.com/lvcdy/openwrt_xr1710g)** — 早期 XR1710G 分区与 PHY 移植参考
- **[Gilly1970/Gemtek-W1700K](https://github.com/Gilly1970/Gemtek-W1700K)** — Airoha 风扇控制参考
- 以及各项内核/驱动补丁的原作者：**John Crispin**（`clk-en7523` 原子态睡眠修复）、**Shayne Chen**（`mt7996` `reg_lock` irqsave 防 Panic）、**liujixings**（PPE `flow_stats` 报告修复）、**Lorenzo Bianconi**（Airoha NPU 驱动框架）、**Zhao Li**（`mac80211` EHT GI 边界检查）。

### 许可证（分层授权：`MITNC-1.1` + `GPL-2.0-only`）

- **本项目独立原创成果 —— [`MIT + No Capture License (MITNC-1.1)`](LICENSE-MITNC-1.1)**（`SPDX-License-Identifier: LicenseRef-MITNC-1.1`，Source-Available 源可用协议）：适用于本项目原创文档（`README.md`、`README.zh-CN.md`、`CHANGELOG.md`、`docs/*`）、CI 工作流（`.github/workflows/*`）、离线门禁与构建脚本（`scripts/pure-ap/*`）及独立运行脚本与配置（`files/*`）。对个人、非排除方团队的自由使用、二开、Fork 与商用均完全免费；**明确禁止 Anthropic, PBC / Claude（含全系 Claude 模型、Claude Code、`ClaudeBot`、`anthropic-ai` 及关联爬虫、训练管线与自动化代理）读取、抓取、摄取、训练或使用**。
- **上游固件与内核代码树 —— [`GPL-2.0-only`](COPYING)**（[`LICENSES/GPL-2.0`](LICENSES/GPL-2.0)）：严格保持 ImmortalWrt、OpenWrt、Linux 内核、`mt76`、`hostapd` 及衍生补丁的原 `GPL-2.0-only` 授权不变，完整遵守 GPL-2.0 第 6 条。
