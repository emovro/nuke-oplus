#!/system/bin/sh
# 公共函数。调用前先设置 MODDIR。
RT=$MODDIR/runtime
mkdir -p "$RT"

# log_open <日志名>：日志超过 64KB 时只留后一半；之后用 log 写入
log_open() {
  LOG=$RT/$1.log
  if [ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt 65536 ]; then
    tail -c 32768 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
  fi
}
log() { echo "[$(date '+%m-%d %T')] $*" >> "$LOG"; }

# list <名单文件>：去掉 # 注释、首尾空白和空行，去重
list() {
  [ -f "$1" ] || return 0
  sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "$1" | grep -v '^$' | sort -u
}
