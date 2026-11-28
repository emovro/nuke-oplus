#!/system/bin/sh
MODDIR=${0%/*}
. "$MODDIR/lib.sh"
EMPTY=$MODDIR/empty
LOG=$MODDIR/runtime/post-fs-data.log
mkdir -p "$MODDIR/runtime" "$EMPTY"
echo "[post-fs-data] $(date) start" > "$LOG"

# 重启保护：连续 3 次开机未完成 -> 自动禁用模块
CNT_FILE=$MODDIR/runtime/reboot_count
cnt=$(cat "$CNT_FILE" 2>/dev/null)
case "$cnt" in ''|*[!0-9]*) cnt=0 ;; esac
cnt=$((cnt+1))
if [ "$cnt" -ge 3 ]; then
  touch "$MODDIR/disable"
  echo 0 > "$CNT_FILE"
  echo "[post-fs-data] reboot_count=$cnt -> module auto-disabled" >> "$LOG"
  exit 0
fi
echo "$cnt" > "$CNT_FILE"
echo "[post-fs-data] reboot_count=$cnt" >> "$LOG"

# 拦截数据采集守护进程：用空文件盖住它们的可执行文件
if [ -f "$MODDIR/block-daemons" ]; then
  EMPTYF=$MODDIR/emptyf
  : > "$EMPTYF"
  for b in \
    /system_ext/bin/ostats_pullerd \
    /system_ext/bin/oplus_theia \
    /system_ext/bin/oplus_gaia \
    /system_ext/bin/ostatsd \
    /system_ext/bin/ostats_tpd \
    /system_ext/bin/opluscvtmanager \
    /system_ext/bin/oplus_kevent \
    /system_ext/bin/oplus_trace \
    /system_ext/bin/gaiaDumpLog \
    /system_ext/bin/bsp_kevent \
    /system_ext/bin/midasd
  do
    if [ -f "$b" ] && mount --bind "$EMPTYF" "$b" 2>>"$LOG"; then
      echo "BLOCK: $b" >> "$LOG"
    else
      echo "BLOCK SKIP/FAIL: $b" >> "$LOG"
    fi
  done
fi

# 要隐藏的目录 = 默认 paths.txt + 用户 paths-extra.txt - 用户 paths-allow.txt
LIST=$MODDIR/runtime/paths.effective
build_list "$MODDIR/paths.txt" "$CFG/paths-allow.txt" "$CFG/paths-extra.txt" "$LIST"
echo "[post-fs-data] hide list: $(grep -c . "$LIST") entries" >> "$LOG"

g4=0
for p in com.google.android.dialer com.google.android.contacts com.google.android.inputmethod.latin com.google.android.apps.messaging; do
  if ls /data/app/*/$p-* >/dev/null 2>&1; then
    g4=$((g4+1))
  fi
done
mode=oppo
[ "$g4" = "4" ] && mode=google
echo "[post-fs-data] google=$g4/4 mode=$mode" >> "$LOG"
n=0
while read -r d; do
  [ -z "$d" ] && continue
  if [ "$mode" != "google" ]; then
    case "$d" in
      /product/priv-app/InCallUI|/product/priv-app/Contacts|/product/priv-app/Mms|/product/app/SogouInput_U_Product)
        echo "KEEP: $d" >> "$LOG"
        continue ;;
    esac
  fi
  if [ -d "$d" ]; then
    ctx=$(ls -Zd "$d" 2>/dev/null | awk '{print $1}')
    [ -n "$ctx" ] && chcon "$ctx" "$EMPTY" 2>/dev/null
    if mount --bind "$EMPTY" "$d" 2>>"$LOG"; then
      n=$((n+1))
    else
      echo "BIND FAIL: $d" >> "$LOG"
    fi
  else
    echo "MISSING: $d" >> "$LOG"
  fi
done < "$LIST"
echo "[post-fs-data] done bound=$n mode=$mode" >> "$LOG"
