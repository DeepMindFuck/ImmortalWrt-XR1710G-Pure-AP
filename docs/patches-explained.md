# 核心补丁逐条详解与复用指南（Patches Explained）

本文档列出本分支在 `naoki66/ImmortalWrt-for-Gemtek-brightspeed`（`475b6b67`）之上引入与重基的全部关键修复补丁，方便其他 OpenWrt / ImmortalWrt / MT7996 开发者理解原理或直接 `cherry-pick`。

---

## 一、`hostapd` Wi-Fi 7 单 wiphy 多射频事件路由修复（原创核心）

| 文件 | 目标源码 | 解决的问题 |
| :--- | :--- | :--- |
| `package/network/services/hostapd/patches/998-nl80211-use-bss-ctx-for-ap-events.patch` | `src/drivers/driver_nl80211_event.c` | 在 Wi-Fi 7（`CONFIG_IEEE80211BE`）单 wiphy 多射频驱动（如 MT7996）中，`hostapd` 通过 `can_share_drv()` 让 2.4G/5G/6G 共享同一个 `struct wpa_driver_nl80211_data (drv)`，而 `drv->ctx` 恒指向首个射频（通常是 2.4G `phy0.0-ap0`）。`do_process_drv_event()` 虽然已由 `NL80211_ATTR_IFINDEX` 查出精确的 `struct i802_bss *bss`，但 `nl80211_client_probe_event`（`POLL_STA`）、`nl80211_sta_opmode_change_event`、`nl80211_connect_failed_event` 三个处理函数错误地把事件发往了 `drv->ctx`，导致 5G 终端的 `AP-STA-POLL-OK` 全部落进 2.4G 接口并因 `ap_get_sta() == NULL` 静默丢弃。本补丁改为派发到 `bss->ctx` |
| `package/network/services/hostapd/patches/999-nl80211-do-not-match-wiphy-when-ifidx-set.patch` | `src/drivers/driver_nl80211_event.c` | 当某些驱动以独立 `drv` 实例共享同一 `wiphy` 且事件带 `NL80211_ATTR_IFINDEX` 无 `NL80211_ATTR_WDEV` 时，限制 `nl80211_get_event_bss()` 的 `wiphy_idx` 回退仅在 `ifidx == -1` 时生效，防止首接口吞掉其他射频的事件 |

**验证方式**：对 5G 与 2.4G 活跃终端分别下发 `POLL_STA <mac>`，均应稳定返回 `<3>AP-STA-POLL-OK <mac>`（修复前 5G 恒为 `0/5` 超时，修复后双频实测 `10/10` 亚毫秒命中）。

---

## 二、Airoha AN7581 内核、设备树与时钟修复

| 文件 | 来源 / 归属 | 解决的问题 |
| :--- | :--- | :--- |
| `target/linux/airoha/dts/an7581.dtsi` | 本分支适配 `openwrt` 6.18 thermal 驱动 | 将 `thermal-sensor@1efbd000` 的 `#thermal-sensor-cells` 由 `<0>` 改为 `<1>`，并新增只读 `cpu_die_thermal`（`thermal-sensors = <&thermal 1>`），解决升级上游 6.18 regmap 热驱动后 `airoha-thermal` probe 返回 `-2` 的问题，同时获得 `cpu-thermal` 与 `cpu-die-thermal` 双温区 |
| `target/linux/airoha/patches-6.18/915-clk-en7523-do-not-sleep-in-en7581-pcie-disable.patch` | John Crispin（重基至 regmap 版） | `en7581_pci_disable()` 在持有时钟自旋锁且关中断的原子上下文运行，删除其中的 `usleep_range(1000, 2000)`，消除 `BUG: scheduling while atomic` |
| `target/linux/airoha/patches-6.18/9999-15-net-airoha-report-unsupported-ppe-flow-stats.patch` | liujixings | 当 EN7581 MT7996 NPU 固件不支持 `PPE_FUNC_SET_WAIT_FLOW_STATS_SETUP` 时，在 `/sys/kernel/debug/ppe/{summary,entries}` 输出 `flow_stats: unsupported by firmware` 与 `n/a`，而非易误导的 `0 packets / 0 bytes` |
| `target/linux/airoha/patches-6.18/9999-16-net-airoha-size-qdma-rx-page-pool-to-ring.patch` | Pure AP 自研修复 | `airoha_qdma_init_rx_queue()` 原先对所有 RX 队列硬编码 `pp_params.pool_size = 256`，而主队列 Queue 0 有 `1024` 个描述符，2.5G→5G 长突发大流时易触发 `QDMA RX ring out of host descriptors`；改为 `max_t(unsigned int, 256, ndesc)` 后 Queue 0 页池扩至 `1024`（4×）且小队列不浪费内存 |
| `target/linux/airoha/patches-6.18/260-*`、`262-*`、`402-09-*` | `openwrt/openwrt@7f31e2bf` | 上游 Airoha AN7581/AN7583 regmap 与多温区 ADC 串行化热驱动补丁 |

---

## 三、`mt76` / `mt7996e` 与 `mac80211` 驱动修复

| 文件 | 来源 / 归属 | 解决的问题 |
| :--- | :--- | :--- |
| `package/kernel/mt76/patches/9996-wifi-mt76-mt7996-fix-twt-stats-and-rdd-oops.patch` | 社区修复重基至 `mt76 2026-11-27` | 修复读取 `/sys/kernel/debug/ieee80211/phy0/mt76/{twt_stats,rdd_monitor}` 时 `dev_get_drvdata(s->private)` 错误解引用导致的内核 Oops |
| `package/kernel/mt76/patches/9997-wifi-mt76-add-npu-enable-param.patch` | 本分支原创 | 为 `mt76.ko` 新增内核模块参数 `npu_enable`（默认 `1`，纯 AP 通过 `/etc/modules.d/mt7996e` 设为 `0`），允许在不重编固件的前提下自由开关 Airoha NPU 无线卸载与直连 PCIe DMA。实机验证表明：开启 `npu_enable=1` 时，上游内核补丁 `9990` 会在 RX 驱动层早于 `table bridge` 绑流绕过二层隔离，且绕开 `mac80211` AQL 后 5G PER 升至 `5.2%–12.2%` 导致长 RTT 外网倒退，因此纯 AP 默认保持 `0`（详见 [docs/wifi7-tuning-guide.md](wifi7-tuning-guide.md)） |
| `package/kernel/mt76/patches/126-mt76-npu-fix-rx-refill-ownership.patch` | 重基适配 `10be1829` | 修正 NPU RX 队列重填归属权 |
| `package/kernel/mt76/patches/127-wifi-mt76-mt7996-reg_lock-irqsave-prevent-AP-panic.patch` | Shayne Chen (MediaTek) | 将 `dev->reg_lock` 改为 `spin_lock_irqsave/irqrestore`，防止硬中断重入寄存器重映射窗口触发 Asynchronous SError AP Panic |
| `package/kernel/mt76/patches/128-wifi-mt76-mt7996-npu-reset-and-ser-recovery.patch` | 重基适配 `10be1829` | 全芯片复位与 L1 SER 恢复后正确重启 NPU |
| `package/kernel/mt76/patches/133-mt7996-reset-before-master-and-quiesce-on-shutdown.patch` | `iscle/openwrt` PR #2 适配 | 探测前先复位共享射频；关机/软重启时清除双接口 Bus Master 防止热重启遗留 DMA 异常 |
| `package/kernel/mt76/patches/134-mt7996-use-five-second-channel-MIB-query-deadline.patch` | 重基适配 `10be1829` | 放宽信道 MIB 查询超时阈值至 5 秒，降低高负载下误超时 |
| `package/kernel/mt76/patches/010-*` ~ `022-*`（13 笔） | `openwrt/mt76` master (`10be182..ddead0a`) | 补齐 RX `hdr_gap` 越界防崩、TXS 越界读、`mt76_tx` 空指针、L1 SER `wiphy_lock`、EHT 能力小端读取、分链路 TX 统计、NPU RX/probe 清理与负 MCU 命令保留 |
| `package/kernel/mt76/patches/030-*` ~ `043-*`（14 笔） | `openwrt/mt76` `2026-12-08` AP 安全/稳定性修复 | 补齐 IGTK/BIP 释放后使用（UAF）、密钥安装 `GFP_KERNEL`/索引竞态、`rx_lock` 下 PN 初始化、Disassoc 走 ALTX 防休眠卡顿、5G 基础速率、TX status 清理、补丁信号量超时释放与零下温传上报 |
| `package/kernel/mt76/Makefile` (`PKG_RELEASE 16`) | `openwrt/openwrt@789ea1cb` | 启用 `-DCONFIG_MAC80211_DEBUGFS` 补齐每终端 `mt7996` debugfs 诊断接口，保持与 `Linux 6.18.66` / `mac80211 7.2-r20` 零 ABI 变动 |
| `package/kernel/mt76/patches/044-*` ~ `046-*`（3 笔） | `openwrt/mt76` 非 MLO 精准修复 | `e267055` + `245f890` 补齐 `mt7996` RX 帧实际接收信道上报；`3a31dd8` 仅对主 phy 创建 `led_active_low`（刻意跳过依赖 MLO/新版 `mac80211` 的提交以保持 `6.18.66` 零回归） |
| `package/kernel/mt76/patches/9998-wifi-mt76-mt7996-fix-u32-overflow-in-tx-stats-per.patch` | Pure AP 自研修复 | 修复 `mt7996/debugfs.c` 中 `success * 100 / attempts` 与 `tx_amsdu[i] * 100 / tx_amsdu_cnt` 的 32 位整数溢出（超过 `42.9M` MPDU 后 `tx_stats` 假报 `Tx PER: 98%`），统一改用 64 位 `div_u64()` |
| `package/kernel/mac80211/patches/subsys/999-wifi-mac80211-reject-invalid-EHT-guard-intervals.patch` | Zhao Li（Linux 6.18.66 backport） | 在 `ieee80211_calc_rx_airtime()` 拦截超出 `NL80211_RATE_INFO_EHT_GI_3_2` 的非法 EHT GI，防止越界查表 |

---

## 四、板级脚本与纯 AP 工程加固

- `package/network/config/airoha-an7581-mt7996-board/files/etc/uci-defaults/03_wireless`：升级保留配置时检测到 `wireless.radio0` 已存在即直接退出，防止覆写用户信道与射频开关。
- `files/usr/libexec/ap-irq-rps.sh` + `files/etc/hotplug.d/iface/95-ap-irq-rps` + `files/etc/rc.local`：四核无锁流水线——`CPU0` 承载 `mt7996e` MSI + `napi/phy0*`，`CPU1` 专责 `wan/lan2/cpu` 单消费者 RPS（`rps_cpus=2`），`CPU2` 承载 `airoha_eth.0`（QDMA0）+ `airoha_eth.4`（QDMA1 / 10G `wan`）硬中断与 `napi/qdma*`，`CPU3` 独占 `mt76-tx phy0`（`SCHED_FIFO`），消除多核自旋锁竞争、10G `wan` 口撞核与 `RT throttling`。
- `files/etc/uci-defaults/98-pure-ap-network` & `99-pure-ap-services`：首次刷机自动配好 4 口全桥接 DHCP 管理口，保留配置升级不覆写；缺主题自动回退 `/luci-static/bootstrap`。
- 移除 `99-kernel-oops-debug.conf`（防止覆盖 `kernel.panic=3`）与 `pon-link-watchdog`（XR1710G 无 PON 硬件）。

---

## 五、`v6.18.68-ap-r1`（2026-12-25）新增内核 / 无线 / 用户态补丁总账

| 组件 / 文件 | 来源 / 归属 | 解决的问题 |
| :--- | :--- | :--- |
| `target/linux/generic` + `include/kernel-6.18` | `immortalwrt/master` (`6.18.68`) | 升级至 `Linux 6.18.68`（刻意跳过存在 TUN/ping 回归的 `6.18.69`），重基保留 `675-07` 与 `744` Realtek SerDes |
| `target/linux/airoha/patches-6.18/200-watchdog-airoha-default-28s.patch` + `an7581/config-6.18` (`CONFIG_WATCHDOG_SYSFS=y`) + `package/system/procd/patches/001-watchdog-fallback-to-driver-timeout.patch` | `naoki66` / `immortalwrt` | 三件套彻底根治开机 `WDT failed to set timeout 30s: Invalid argument` 报错并开放 `/sys/class/watchdog/watchdog0/*`（`timeout=28s`） |
| `target/linux/airoha/patches-6.18/939-*` + `an7581-npu-wlan.dtsi` | `naoki66` + Pure AP 适配 | 校验 `tx-bufid` 预留边界并将 `npu-txbufid@90c00000` 扩至 `0x10000`（`64 KiB`）、`npu-ba` 顺移至 `0x90c10000`（`2 MiB`） |
| `target/linux/airoha/patches-6.18/9999-{14,40,44,45}-*` | `naoki66` | 静默 NPU `v0.1111` 告警、开放 `ethtool -S wan` 29 项 GDM 硬件计数、序列化 NPU mailbox、修复 USXGMII 重协商 relink |
| `package/kernel/mac80211` (`7.2-r24`) + `901/902/903` | `immortalwrt/master` + 重命名防冲突 | 对齐 `mt76 2026-12-17` API；将三笔定制补丁重命名为唯一 `901/902/903` 消除编号碰撞（含 `retry_short/long` 提前校验） |
| `package/kernel/mt76` (`2026-12-17~8ff5a5a1`) + `0080/914/9990/99991/999g/999h/999l/999m/999n` | `immortalwrt/master` + `naoki66` 精选 | 上游已原生合入 64 位 `Tx PER`、16 桶 A-MPDU、`ple_info/pse_info` 拆分、L1 SER 升级、无密钥丢弃与组播 PN 校验；精选补齐 RRO 释放、`MODE_EHT`、A-MSDU 聚包、RXD/MCU 边界校验与 DFS CAC 重校准；**明确排除 `999z`（PPDU 截断停顿嫌疑）与无用 `110-mt7915`** |
| `package/network/services/hostapd` (`2026-12-03-r5`) + `wifi-scripts 1.0-r7` + `ucode 2026-12-13` + `iw 6.17-r3` + `iwinfo 2026-12-16` (`998+999`) | `immortalwrt/master` + `naoki66` | 删除 `050-Fix-OpenWrt-13156` 跨射频未认证断联漏洞；锁步升级 `wifi-scripts`/`ucode` 保持 `common.uc` 符号 100% 对齐；补齐 `iwinfo 998+999` 根治多射频共享 `phy0` 串频到 2G `ch11` |
| `libopenssl3 3.5.10` / `ca-bundle 20261130` / `mtd 30` / `dropbear 2026.95` / `mbedtls 3.6.8` / `busybox r8` / `netifd` / `uhttpd` / `ubox` / `libubox` / `fstools` / `uci` / `ustream-ssl` / `uclient` / `apk 3.0.10` | `immortalwrt/master` | 同步全部安全补丁（含 OpenSSL 13 个 CVE、`mtd verify` 退出码修复、Dropbear/mbedTLS CVE）与基础库 |
