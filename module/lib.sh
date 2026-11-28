#!/system/bin/sh
# 公共函数：把模块自带的默认名单和用户自定义名单合并。
# 用户自定义目录不在模块目录里，模块更新时整个模块目录会被替换，这里的文件不会被动到。
CFG=/data/adb/nuke-oplus

# 输出名单内容：去掉 # 注释和首尾空白，丢掉空行
clean_list() {
  [ -f "$1" ] || return 0
  sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "$1" | grep -v '^$'
}

# build_list <默认名单> <例外名单> <额外名单> <输出文件>
# 结果 = (默认名单 + 额外名单) 去重后，再去掉例外名单里的条目
build_list() {
  { clean_list "$1"; clean_list "$3"; } | sort -u > "$4.tmp"
  clean_list "$2" > "$4.allow"
  if [ -s "$4.allow" ]; then
    grep -vxF -f "$4.allow" "$4.tmp" > "$4"
  else
    cat "$4.tmp" > "$4"
  fi
  rm -f "$4.tmp" "$4.allow"
}
