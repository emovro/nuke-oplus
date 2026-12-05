# 安装时执行（KernelSU / Magisk 的安装器和本模块自带的 update-binary 都会调用）。
# v1.20 起所有名单都在模块目录里，清理旧版本的自定义名单目录。
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
rm -rf /data/adb/nuke-oplus
ui_print "- 名单都在模块目录里：paths.txt、daemons.txt、netblock.txt、hosts.txt"
ui_print "- 默认电话/短信/输入法固定用 Google 电话/信息/Gboard，请先装好"
