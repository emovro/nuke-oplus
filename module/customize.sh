# 安装时执行：KernelSU / Magisk 的安装器和本模块自带的 update-binary 都会调用它。
# 建立用户自定义目录 /data/adb/nuke-oplus/。它不在模块目录里，模块更新时不会被覆盖；
# 已经存在的文件一律不动。
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$1"; }
CFG=/data/adb/nuke-oplus
mkdir -p "$CFG"

new_cfg() {
  f=$CFG/$1
  shift
  [ -f "$f" ] && return 0
  printf '%s\n' "$@" > "$f"
}

new_cfg paths-allow.txt \
  "# 不想隐藏的目录：写在这里的路径，即使在默认隐藏列表（模块里的 paths.txt）中也不会被隐藏。" \
  "# 每行一个，# 开头是注释。例：" \
  "# /product/priv-app/FindMyPhone" \
  "# 改完重启生效。"
new_cfg paths-extra.txt \
  "# 额外要隐藏的系统应用目录（默认列表里没有的）。每行一个，# 开头是注释。例：" \
  "# /product/app/XXX" \
  "# 改完重启生效。"
new_cfg netblock-allow.txt \
  "# 不想断网的应用包名：写在这里的应用，即使在默认断网名单（模块里的 netblock.txt）中也保持联网。" \
  "# 每行一个，# 开头是注释。例：" \
  "# com.coloros.gallery3d" \
  "# 改完重启生效，或执行 su -c sh /data/adb/modules/nuke-oplus/netblock.sh 立即生效。"
new_cfg netblock-extra.txt \
  "# 额外要断网的应用包名（默认名单里没有的）。每行一个，# 开头是注释。例：" \
  "# com.example.app" \
  "# 和系统共用身份（uid 小于 10000）的包会被自动跳过。" \
  "# 改完重启生效，或执行 su -c sh /data/adb/modules/nuke-oplus/netblock.sh 立即生效。"
chmod 700 "$CFG"
chmod 600 "$CFG"/*.txt 2>/dev/null

ui_print "- 自定义名单在 $CFG/ ，模块更新不会覆盖"
