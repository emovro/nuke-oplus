#!/system/bin/sh
# 移除模块时执行。隐藏、断网、hosts 都只在开机时挂载，移除并重启后自动恢复。
# 解除 stamp 目录的不可修改标记
chattr -i /data/persist_log/stamp 2>/dev/null
# 清理旧版本留下的自定义名单目录
rm -rf /data/adb/nuke-oplus
