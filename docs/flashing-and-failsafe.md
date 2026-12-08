# 刷机、备份、Failsafe 救砖与可选二层隔离指南

## 一、刷机前置条件与安全备份

1. **确认硬件与引导**：本固件仅适用于已安装 **[naoki66/Gemtek-brightspeed-chainloader](https://github.com/naoki66/Gemtek-brightspeed-chainloader)** 的 **Gemtek XR1710G**（原厂 U-Boot 分区布局）。**严禁**刷写到 XG2010G 或未完成的 UBI 布局。
2. **首次刷机前务必备份原厂分区**（已刷过 OpenWrt/ImmortalWrt 的设备同样建议留档）：
   ```sh
   # 在原 OpenWrt SSH 中备份配置与软件包列表
   sysupgrade -b /tmp/xr1710g-config-backup.tar.gz
   apk list -I > /tmp/xr1710g-packages.txt
   ```
   将上述文件用 `scp` 拉回本地电脑妥善保存。

---

## 二、刷入与升级步骤

### 情况 A：首次切入纯 AP 版（推荐不保留原路由配置）
1. 在 LuCI `系统 → 备份与升级` 上传 `*-gemtek_xr1710g-squashfs-sysupgrade.itb`（核对 `sha256sums-pure-ap.txt` 一致）；
2. 取消勾选 **「保留配置」** 并执行刷写；
3. 等待约 **35–60 秒** 重启完成；
4. 用网线将背面 **任意电口**（`wan` / `lan2` / `lan3` / `lan4`，其中 `wan` 与 `lan2` 为 10G 电口）接入你的主路由或交换机；
5. 在主路由的 DHCP 客户端列表中查找主机名 `XR1710G-AP` 拿到的 IP，浏览器打开 `http://<AP-IP>/` 进入 LuCI，先设 root 密码再配置无线。

### 情况 B：已是纯 AP 版（升级新版纯 AP 固件）
- 直接在 LuCI 勾选 **「保留配置」** 上传新版 `.itb` 即可；
- `/etc/sysupgrade.conf` 已列出 `/etc/config/wireless`、`/usr/libexec/ap-irq-rps.sh` 等关键文件，`98-pure-ap-network` 会自动识别已有自定义网络配置并跳过覆盖，`03_wireless` 也会跳过覆盖现有无线配置。

---

## 三、OpenWrt Failsafe 救砖手册（`lan2` 接口）

如果误改了网络配置、把管理 IP 改丢或误配防火墙导致无法访问 LuCI/SSH：

1. 将电脑网线直连 XR1710G 背面的 **`lan2`** 口，手动将电脑网卡设为静态 IP **`192.168.1.2 / 255.255.255.0`**（无需网关）；
2. 给 XR1710G 断电再重新通电；
3. 当指示灯开始快速闪烁（或电脑 `ping 192.168.1.1` / 收到 UDP 4919 failsafe 广播）时，连续短按机身 **Reset** 键直到进入 Failsafe 快速狂闪模式；
4. 通过 SSH 登录（Failsafe 下无需密码）：
   ```sh
   ssh root@192.168.1.1
   mount_root
   # 查看/修复错误配置，或直接恢复出厂：
   # firstboot -y && reboot -f
   ```

---

## 四、进阶可选：通用 Bridge `nftables` 二层访客/IoT 隔离示例

本固件默认已包含 `kmod-nft-bridge` 与 `nftables-json`（但不预装任何规则，以免影响开箱即用）。如果你希望在纯 AP 的二层网桥上阻止某些无线终端横向扫描内网，可以参考下面的**通用示例**（请将 `192.168.1.1` 和 `aa:bb:cc:dd:ee:ff` 替换为你自己主路由的真实 IP 与网关 MAC）：

```nft
# 示例（请先用 nft -c -f 测试语法，确认无误后再加载）
table bridge ap_isolate_example {
    set trusted_macs {
        type ether_addr
        elements = { 11:22:33:44:55:66 } # 放行允许内网互通的无线设备 MAC
    }

    set wired_ports {
        type ifname
        elements = { "wan", "lan2", "lan3", "lan4" }
    }

    chain forward {
        type filter hook forward priority 0; policy accept;
        iifname @wired_ports accept
        ether saddr @trusted_macs accept
        # 其余未入白名单的无线终端：仅允许与主路由网关单播通信 + 网关 ARP + DHCP
        ether daddr aa:bb:cc:dd:ee:ff accept
        arp ptype ip arp daddr ip 192.168.1.1 accept
        ip protocol udp udp sport 68 udp dport 67 accept
        counter drop
    }
}
```
