# NUKE OPLUS

ColorOS（欧加：OPPO / 一加 / 真我）精简模块：隐藏统计、诊断、推送、广告等预装组件，拦截数据采集守护进程，开机给非必要组件断网，可选让 Google 电话 / 信息 / Gboard 接管。

## 测试设备

| 项目 | 信息 |
|---|---|
| 机型 | realme RMX5200 |
| 系统 | 国行 ColorOS，Android 17 |
| 系统版本 | RMX5200_11.C.26_1260_202609240636 |
| Root | KernelSU 3.3.1 |

在这台设备上测试通过，运行正常，目前没有发现 bug。

## 功能

### 1. 隐藏预装组件（`paths.txt`，178 个目录）

开机时用空目录盖住这些系统应用的安装目录，系统就当它们不存在。不改动系统分区，在管理器里停用或移除模块再重启，就会全部恢复。主要包括：

- **统计与诊断**：DCS、日志收集（OLC、OTrace、LogTrial）、质量监控、DeepThinker、功耗监控等
- **推送、广告、账号**：欧加推送（MCS）、广告（ADS）、OpenID 广告标识、欢太账号与云服务
- **系统更新**：OTA、SAU、RomUpdate
- **网络辅助插件**：NetworkAssistSys、NetworkSense、Subsys 系列插件
- **AI 与智能服务**：AIUnit、AON 常开感知、小布语音、场景引擎、OBrain 等
- **预装应用**：浏览器、软件商店、主题商店、钱包、快应用、锁屏杂志等

### 2. 拦截数据采集守护进程（11 个）

`ostatsd`、`ostats_pullerd`、`ostats_tpd`、`oplus_kevent`、`bsp_kevent`、`oplus_trace`、`oplus_theia`、`oplus_gaia`、`gaiaDumpLog`、`opluscvtmanager`、`midasd`。用空文件盖住它们的可执行文件，系统启动它们时直接失败。

### 3. 开机断网（`netblock.txt`，默认 33 个）

用 Android 自带的按应用防火墙（OEM 防火墙链 3）给非必要组件断网，Wi-Fi 和移动数据都断。默认名单包括：

- 游戏助手、COSA 等游戏组件（帧率显示、触控调节是本机功能，不受影响）
- 相册、相机、截屏、录屏、壁纸、侧边栏等欧加应用
- 日历、计算器、文件管理、时钟、录音、指南针等预装应用
- 几个用不上的 AOSP / Google 小组件（广告 SDK 沙盒、设备锁、打印推荐、TalkBack、Switch Access）

天气默认保持联网。Google 服务、WebView、电话和网络基础组件不会断。和系统共用身份（uid 小于 10000）的组件无法单独断网，会自动跳过。

### 4. Google 接管（自动判断）

用户区装齐 Google 电话、Google 通讯录、Google 信息、Gboard 四个应用时自动开启：

- 隐藏欧加自带的电话、通讯录、短信、通话界面和搜狗输入法
- 把默认电话、短信、输入法设为 Google 的
- 把系统拨号器指向 Google 电话的通话服务，来电、去电和紧急电话都用 Google 的通话界面

没装齐时保持原厂电话和短信。

### 5. 其他

- 开机卸载 `oplus_secure_guard_new` 内核模块
- 为用户 0 卸载 AdServices、联邦学习、Health Connect 等几个系统组件
- 防砖：连续 3 次开机没有完成，自动停用模块

## 会失去的功能

查找手机、SOS 紧急联络、系统更新、欢太 / 真我账号与云服务、厂商推送（部分国内 App 的通知可能延迟）、钱包与 NFC 交通卡、车钥匙、eID、号码识别、北斗卫星消息、隔空手势等。被断网的应用会失去各自的在线功能，例如相册云端、游戏中心商店。

系统发现被隐藏的应用"消失"时会清空它们的数据。以后取消隐藏，它们会以全新状态回来，需要重新设置。

## 自定义名单

安装后会生成 `/data/adb/nuke-oplus/`，模块更新不会覆盖：

| 文件 | 作用 |
|---|---|
| `paths-allow.txt` | 不想隐藏的目录（从默认列表里排除） |
| `paths-extra.txt` | 额外要隐藏的目录 |
| `netblock-allow.txt` | 不想断网的应用包名 |
| `netblock-extra.txt` | 额外要断网的应用包名 |

每行一个，`#` 开头是注释。改完重启生效；断网名单也可以执行 `su -c sh /data/adb/modules/nuke-oplus/netblock.sh` 立即生效。

## 安装、更新与卸载

- **安装**：在 KernelSU 或 Magisk 管理器里刷入 zip，然后重启。
- **更新**：支持在线更新，有新版本时管理器会提示。
- **卸载**：在管理器里移除模块并重启。隐藏和断网都会恢复，自定义名单一起删除。用 `pm uninstall --user 0` 卸掉的那几个系统组件不会自动装回，需要的话执行 `pm install-existing <包名>`。

## 日志

- `/data/adb/modules/nuke-oplus/runtime/`：`post-fs-data.log`、`service.log`、`netblock.log`
- `/data/local/tmp/nuke_apps.log`：默认应用设置
