# AI 辅助定制提示词手册（AI Prompt Pack）

本仓库按清晰模块化结构组织。你可以直接 Fork 本仓库并在本地或云端交给 **Claude Code / Codex / Cursor / Antigravity** 等 AI 编程助手，复制下面对应场景的提示词，即可在不破坏任何底层内核与 Wi-Fi 7 修复的前提下，快速定制属于你的专属固件。

---

## 场景 1：一键改造成「完整主路由版」（保留全部底层修复）

> 适用人群：家里没有独立软路由，希望用 XR1710G 直接 PPPoE 拨号、开防火墙/DHCP/IPv6/硬件加速，同时享受本分支的 `Linux 6.18.66`、`hostapd` Wi-Fi 7 `POLL_STA`、双温区 DTS、IRQ 分流和 8 项防变砖门禁。

```text
请帮我将当前 ImmortalWrt XR1710G Pure AP 仓库（pure-ap 分支）改造成一个「完整主路由版」固件配置，
核心要求：**100% 保留全部底层内核、mt76、hostapd、DTS 与 ABI 门禁修复，只恢复路由层功能**。

请严格执行以下步骤：
1. 完整保留且不得删除以下修复：
   - Linux 6.18.66 与 target/linux/airoha/dts/an7581.dtsi 双温区
   - target/linux/airoha/patches-6.18/915-clk-en7523-do-not-sleep-in-en7581-pcie-disable.patch
   - target/linux/airoha/patches-6.18/9999-15-net-airoha-report-unsupported-ppe-flow-stats.patch
   - package/network/services/hostapd/patches/998-* 与 999-*
   - package/kernel/mt76/patches/126, 127, 128, 133, 134, 9995, 9996, 9997
   - package/kernel/mac80211/patches/subsys/999-wifi-mac80211-reject-invalid-EHT-guard-intervals.patch
   - package/network/config/airoha-an7581-mt7996-board/files/etc/uci-defaults/03_wireless
   - kernel.panic=3 与 kernel.panic_on_oops=1（切勿恢复 99-kernel-oops-debug.conf）

2. 新增 `1710-full-router.config`（参考仓库内原 `1710.config` 与 `1710-pure-ap.config`）：
   - 恢复 `firewall4`、`dnsmasq-full`、`odhcpd-ipv6only`、`odhcp6c`、`ppp`、`ppp-mod-pppoe`、`luci-app-firewall`、`kmod-nft-nat`、`kmod-nft-offload`、`kmod-nf-flow`；
   - 保留 `luci-app-airoha-fancontrol` 与中文界面；
   - 严禁勾选任何 PON 相关包（必须通过 `scripts/check-gemtek-profile-isolation.sh`）。

3. 调整 `files/` 为主路由模式：
   - 删除纯 AP 专用的 `files/etc/uci-defaults/98-pure-ap-network`（恢复 `wan` 独立 + `lan2/lan3/lan4` 桥接 `br-lan` 静态 `192.168.1.1`）；
   - 修改 `files/etc/sysctl.conf`，删除 `net.ipv4.ip_forward=0` 与 `net.ipv6.conf.*.forwarding=0`；
   - 保留 `files/usr/libexec/ap-irq-rps.sh`（主路由同样受益于以太网/Wi-Fi 硬中断分离）；
   - 先询问我 `/etc/modules.d/mt7996e` 中的 `mt76 npu_enable` 设为 `0`（稳态优先）还是 `1`（开启 NPU 卸载）。

4. 更新验证与 CI：
   - 新增或扩展门禁脚本以支持 `1710-full-router.config`（放宽纯 AP 专属包黑名单，但强制保留 Gate 1/4/5/6/7/8，尤其是 Gate 7 ARM64 objdump net_device ABI 校验）；
   - 在 `.github/workflows/build-pure-ap.yml` 增加 `1710-full-router.config` 选项。

5. 修改后运行 `make defconfig`、脚本语法检查与 `bash scripts/pure-ap/privacy-audit.sh`，并把完整改动清单列给我确认。
```

---

## 场景 2：在纯 AP 基础上打造「多台 XR1710G 无缝漫游版」（802.11r / k / v + DAWN）

```text
请基于当前 XR1710G Pure AP 仓库（pure-ap 分支），在保持纯 L2 桥接 AP 架构不变的前提下，
帮我定制一套支持多台 AP 无缝漫游的版本：
1. 在 `1710-pure-ap.config` 中确认 `wpad-mesh-mbedtls`（或 `wpad-openssl`）已完整支持 802.11r/k/v，并按需加入 `dawn` 与 `luci-app-dawn`（或 `usteer` + `luci-app-usteer`，先给我对比建议再落盘）；
2. 编写一份 `docs/roaming-setup.md`，给出两台以上 XR1710G 在同一主路由下配置相同 mobility_domain、ft_over_ds、rssi 门限与不同非重叠 5G 信道（如 ch36 与 ch149）的完整 UCI 示例；
3. 确保不引入 firewall4/dnsmasq，且仍通过 `scripts/pure-ap/verify-gates.sh` 全部 8 项门禁与 `privacy-audit.sh`。
```

---

## 场景 3：长期维护——帮我同步上游新内核 / 新 `mt76` 并自动过 8 项门禁

```text
请帮我将当前 `pure-ap` 分支同步到最新的 `openwrt/openwrt` main（或 `naoki66` 最新 master）的内核、`mac80211`、`mt76` 与 `hostapd` 版本。
请严格遵循以下安全流程：
1. 先只读检查上游自上次同步以来对 `target/linux/airoha`、`package/kernel/mt76`、`package/network/services/hostapd` 和 `package/kernel/mac80211` 的提交摘要，识别哪些补丁已被上游合入（可移除）、哪些需要重基（rebase）；
2. 特别检查上游 `hostapd` 的 `driver_nl80211_event.c` 是否已经修复单 wiphy 多射频 `bss->ctx` 问题；若未修复，则重基保留 `998` 与 `999` 补丁；
3. 特别检查 `an7581.dtsi` 双温区、`mt76` 补丁 `9996/9997`、`clk-en7523` 补丁 `915` 与 `03_wireless` 防覆写；
4. 每次内核/DTS 变动后，必须运行 `CLEAN_KERNEL=1 bash scripts/pure-ap/build-local.sh`（或触发 GitHub Actions），确保 `scripts/pure-ap/verify-gates.sh` 全部 8 项（尤其是 Gate 7 ARM64 objdump ABI 校验）100% 通过后才算完成；
5. 运行 `bash scripts/pure-ap/privacy-audit.sh` 并更新 `CHANGELOG.md`。
```
