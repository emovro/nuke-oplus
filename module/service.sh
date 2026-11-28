#!/system/bin/sh
MODDIR=${0%/*}
LOG=$MODDIR/runtime/service.log
mkdir -p "$MODDIR/runtime"
if [ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt 65536 ]; then
  tail -c 32768 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
fi
echo "[service] start $(date)" >> "$LOG"

# 断网：系统网络服务一起来就给名单里的应用断网
sh "$MODDIR/netblock.sh" early &

# 等系统启动完成：设置默认应用，再断一次网兜底，卸载 secureguard，重置防砖计数
(
  ok=0
  i=0
  while [ $i -lt 150 ]; do
    if [ "$(getprop sys.boot_completed)" = "1" ] && pm list packages android >/dev/null 2>&1; then
      ok=1
      break
    fi
    i=$((i+1))
    sleep 2
  done
  sh "$MODDIR/apps.sh"
  echo "[apps] exit=$?" >> "$LOG"
  sh "$MODDIR/netblock.sh" late
  rmmod oplus_secure_guard_new 2>/dev/null && echo "[secureguard] unloaded" >> "$LOG"
  if [ "$ok" = "1" ]; then
    echo 0 > "$MODDIR/runtime/reboot_count" 2>/dev/null
    echo "[guard] boot ok, reboot_count reset" >> "$LOG"
  fi
) &
