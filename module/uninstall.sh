#!/system/bin/sh
# 在 KernelSU / Magisk 里移除本模块时执行：删除用户自定义名单。
# 断网规则和隐藏都只在开机时生效，移除模块并重启后会自动全部恢复。
rm -rf /data/adb/nuke-oplus
