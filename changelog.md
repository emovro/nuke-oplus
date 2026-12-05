# 更新日志

## v1.20
- 精简：脚本从约 400 行减到约 200 行；`apps.sh` 并入 `service.sh`，公共函数和日志统一放进 `lib.sh` 和 `runtime/`
- 去掉 OPPO 模式：不再检测 Google 应用，OPPO 电话/联系人/短信/搜狗输入法一律隐藏，默认电话/短信/输入法固定用 Google 电话/信息/Gboard（刷之前请先装好）；默认应用只在不一致时才改
- 所有名单都放回模块目录，去掉 `/data/adb/nuke-oplus/` 自定义名单（安装时自动清理旧目录）：`paths.txt`、`daemons.txt`、`netblock.txt`、`hosts.txt`
- 新增 `daemons.txt`：拦截的守护进程改成名单，去掉 `block-daemons` 开关文件；新增拦截 `criticallog`
- 新增 `hosts.txt`：屏蔽 129 个 OPPO / realme / 一加 / 欢太相关域名，来源是抓包实测、系统框架代码和系统配置文件。覆盖联网检测和 MTU 探测（system_server 用系统身份联网，断网名单管不到）、云端下发（控制中心配置、RUS、OPEX、组件 OTA 等）、统计/日志/用户追踪上报、OPPO 自己的 HTTPDNS、安全中心、AI/语音、云服务，以及官网、论坛和测试服务器
- 新增锁住 stamp 事件统计库（`/data/persist_log/stamp`）：exsystemservice 会在里面记录装了哪些应用（包括 KernelSU）、USB 调试开关、基站/Wi-Fi、常用应用等；卸载模块时自动解锁
- 新增隐藏 Qualcomm QCC（`/system_ext/app/QCC`）：它会把芯片序列号、IMEI 前 8 位、SIM 运营商等上报到 qcc.qualcomm.com
- 天气服务和天气 App 改为断网（天气服务会向 usertrace 地址上报）
- 去掉 KernelSU 卸载列表登记
- 断网脚本：从 `netblock.txt` 删掉（或注释掉）的应用，手动执行 `netblock.sh` 即可立即恢复联网

## v1.19
- 修复收不到短信（能发不能收）：ColorOS 的自启动管理不让系统把没在后台运行的 Google 信息拉起来投递短信，短信会被直接丢掉，或卡在“待投递”里导致之后的短信全部收不到。原本负责放行默认短信应用的是安全中心，而它被本模块隐藏了。现在开机时自动把默认短信/电话应用（Google 接管时还有 Google 信息/电话/联系人）写进系统的自启动/关联启动名单
- 新增用户名单 `autostart-extra.txt`：额外放行自启动的应用
- KernelSU / MilkSU：把本模块的挂载点登记到内核卸载列表，在管理器里开了“卸载模块”的应用看不到本模块的挂载
- 开机后自检默认短信应用是否已放行，结果写在 `runtime/service.log`

## v1.18
- 功能与 v1.17 相同；GitHub 仓库重建后重新发布，许可证为 GPL v3

## v1.17
- 去掉 WebUI 状态页
- 新增用户自定义名单 `/data/adb/nuke-oplus/`（不隐藏的、额外隐藏的、不断网的、额外断网的），模块更新不会覆盖
- 支持在线更新（KernelSU / Magisk 管理器会提示新版本）
- 只用开机脚本隐藏组件，去掉不起作用的 `.replace` 标记，保证自定义名单可靠生效
- 日志移到模块的 `runtime/` 目录；移除模块时一并删除自定义名单

## v1.16
- 天气服务和天气 App 保持联网

## v1.15
- 新增开机断网：用 Android 自带的按应用防火墙，给非必要组件断网（名单 `netblock.txt`）
- 安装脚本补上 `block-daemons` 的解压

## v1.14
- 恢复游戏助手、COSA，不再拦截 oiface（帧率显示、触控调节可用）

## v1.13
- 修复 Google 接管后来电、去电、紧急电话没有通话界面：系统拨号器改为指向 Google 电话的通话服务

## v1.12
- 恢复 Athena，修复最近任务"一键清除"失效
- 新增隐藏：号码识别、AON 常开感知、北斗卫星消息、com.oplus.subsys、功耗监控
- 新增拦截：bsp_kevent、midasd
- 状态页改为开机时计算一次，不再每 60 秒后台循环
