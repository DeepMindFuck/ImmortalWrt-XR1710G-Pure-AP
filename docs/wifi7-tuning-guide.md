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
