# NUKE OPLUS

ColorOS（欧加：OPPO / 一加 / 真我）精简模块：隐藏统计、诊断、推送、广告等预装组件，拦截数据采集守护进程，给非必要组件断网，屏蔽 OPPO / realme / 一加相关域名，默认电话 / 短信 / 输入法改用 Google 电话 / 信息 / Gboard。

> **刷入前请先装好 Google 电话、Google 通讯录、Google 信息、Gboard。** 模块会隐藏欧加自带的电话、通讯录、短信和搜狗输入法，没装 Google 的就会没有拨号和短信应用。

## 测试设备

| 项目 | 信息 |
|---|---|
| 机型 | realme RMX5200 |
| 系统 | 国行 ColorOS，Android 17 |
| 系统版本 | RMX5200_17.0.0.105(CN01) |
| Root | KernelSU 3.3.1 |

在这台设备上测试通过，运行正常，目前没有发现 bug。

## 功能

所有名单都在模块目录里（`/data/adb/modules/nuke-oplus/`），每行一条，`#` 开头是注释，删掉一行或在行首加 `#` 就恢复。

### 1. 隐藏预装组件（`paths.txt`，179 个目录）

开机时用空目录盖住这些系统应用的安装目录，系统就当它们不存在。不改动系统分区，在管理器里停用或移除模块再重启，就会全部恢复。主要包括：

- **统计与诊断**：DCS、日志收集（OLC、OTrace、LogTrial）、质量监控、DeepThinker、功耗监控等
- **推送、广告、账号**：欧加推送（MCS）、广告（ADS）、OpenID 广告标识、欢太账号与云服务
- **系统更新**：OTA、SAU、RomUpdate
- **网络辅助插件**：NetworkAssistSys、NetworkSense、Subsys 系列插件
- **AI 与智能服务**：AIUnit、AON 常开感知、小布语音、场景引擎、OBrain 等
- **预装应用**：浏览器、软件商店、主题商店、钱包、快应用、锁屏杂志等
- **欧加电话、通讯录、短信、通话界面、搜狗输入法**（由 Google 应用替代）
- **Qualcomm QCC**：会把芯片序列号、IMEI 前 8 位、SIM 运营商等定期上报到 qcc.qualcomm.com

### 2. 拦截守护进程（`daemons.txt`，12 个）

`ostatsd`、`ostats_pullerd`、`ostats_tpd`、`opluscvtmanager`、`oplus_theia`、`oplus_gaia`、`gaiaDumpLog`、`oplus_kevent`、`bsp_kevent`、`oplus_trace`、`midasd`、`criticallog`。用空文件盖住它们的可执行文件，系统启动它们时直接失败。

### 3. 断网（`netblock.txt`，35 个）

用 Android 自带的按应用防火墙（OEM 防火墙链 3）给非必要组件断网，Wi-Fi 和移动数据都断：

- 游戏助手、COSA 等游戏组件（帧率显示、触控调节是本机功能，不受影响）
- 相册、相机、截屏、录屏、壁纸、侧边栏等欧加应用
- 天气服务和天气 App（天气服务会向 `mdp-usertrace-cn.heytapdownload.com` 上报）
- 日历、计算器、文件管理、时钟、录音、指南针等预装应用
- 几个用不上的 AOSP / Google 小组件（广告 SDK 沙盒、设备锁、打印推荐、TalkBack、Switch Access）

Google 服务、WebView、电话和网络基础组件不会断。和系统共用身份（uid 小于 10000）的组件无法单独断网，会自动跳过。

改完名单想立即生效：`su -c sh /data/adb/modules/nuke-oplus/netblock.sh`（从名单删掉的应用会自动恢复联网）。

### 4. 屏蔽域名（`hosts.txt`，129 个）

开机时在系统 hosts 文件后面追加屏蔽条目，这些域名解析到空地址。来源是抓包实测、系统框架代码和系统配置文件：

- **联网检测和 MTU 探测**：system_server 用系统身份联网，断网名单管不到，只能按域名拦
- **云端下发**：控制中心配置、RUS、OPEX、组件 OTA 等
- **统计 / 日志 / 用户追踪上报**
- **OPPO 自己的 HTTPDNS**（应用可以用它绕过 hosts）
- **安全中心、AI / 语音、云服务**
- **OPPO / realme / 一加 / 欢太官网、论坛、测试服务器**

Google 的联网检测地址和 Qualcomm 的 GPS 辅助数据（`xtracloud.net`）不屏蔽。hosts 不支持通配符，只能逐个列出。

### 5. 锁住 stamp 事件统计库

`com.oplus.exsystemservice` 会在 `/data/persist_log/stamp/stamp.db` 里记录装了哪些应用（包括 KernelSU）、USB 调试开关、基站 / Wi-Fi、常用应用等。模块开机时清空这个目录并加“不可修改”标记，让它写不进去；卸载模块时自动解锁。

### 6. 默认应用

- 默认电话、短信、输入法设为 Google 电话、Google 信息、Gboard（不一致时才改）
- 系统拨号器指向 Google 电话的通话服务，来电、去电和紧急电话都用 Google 的通话界面
- 把 Google 信息 / 电话 / 通讯录写进 ColorOS 的自启动名单，修复收不到短信

### 7. 其他

- 开机卸载 `oplus_secure_guard_new` 内核模块
- 为用户 0 卸载 AdServices、联邦学习、Health Connect 等几个系统组件和欧加短信
- 防砖：连续 3 次开机没有完成，自动停用模块

## 会失去的功能

查找手机、SOS 紧急联络、系统更新和安全补丁、欢太 / 真我账号与云服务、厂商推送（部分国内 App 的通知可能延迟）、钱包与 NFC 交通卡、车钥匙、eID、号码识别、北斗卫星消息、隔空手势、系统天气等。被断网的应用会失去各自的在线功能，例如相册云端、游戏中心商店。OPPO / realme / 一加的官网和论坛在浏览器里也打不开。

系统发现被隐藏的应用“消失”时会清空它们的数据。以后取消隐藏，它们会以全新状态回来，需要重新设置。

## 安装、更新与卸载

- **安装**：先装好 Google 电话 / 通讯录 / 信息 / Gboard，再在 KernelSU 或 Magisk 管理器里刷入 zip，然后重启。
- **更新**：支持在线更新，有新版本时管理器会提示。模块目录会被整个替换，自己改过的名单需要重新改。
- **卸载**：在管理器里移除模块并重启。隐藏、断网、hosts 屏蔽都会恢复。用 `pm uninstall --user 0` 卸掉的那几个系统组件不会自动装回，需要的话执行 `pm install-existing <包名>`。

## 日志

`/data/adb/modules/nuke-oplus/runtime/`：`post-fs-data.log`、`service.log`、`netblock.log`
