#!/system/bin/sh
# 给名单里的应用断网。用的是 Android 自带的 OEM 防火墙链 3（按应用 uid 拦截，Wi-Fi 和移动数据都断）。
# 这个状态只存在内存里，所以每次开机都要执行：service.sh 在开机早期调用一次（early），
# 开机完成后再调用一次（late）兜底。改完名单想立即生效，也可以手动执行：
#   su -c sh /data/adb/modules/nuke-oplus/netblock.sh
# 断网名单 = 默认 netblock.txt + 用户 netblock-extra.txt - 用户 netblock-allow.txt
MODDIR=${0%/*}
. "$MODDIR/lib.sh"
LOG=$MODDIR/runtime/netblock.log
PHASE=${1:-manual}
mkdir -p "$MODDIR/runtime"
if [ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt 65536 ]; then
  tail -c 32768 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
fi
LIST=$MODDIR/runtime/netblock.$PHASE
build_list "$MODDIR/netblock.txt" "$CFG/netblock-allow.txt" "$CFG/netblock-extra.txt" "$LIST"

# 等系统网络服务能响应（最多 180 秒）
i=0
until cmd connectivity get-chain3-enabled >/dev/null 2>&1; do
  i=$((i+1))
  if [ $i -ge 180 ]; then echo "[net:$PHASE] connectivity service not ready, skipped" >> "$LOG"; exit 1; fi
  sleep 1
done

cmd connectivity set-chain3-enabled true >/dev/null 2>&1
all=$(pm list packages -U 2>/dev/null)
ok=0; miss=0; shared=0
while read -r p; do
  [ -z "$p" ] && continue
  uid=$(echo "$all" | grep -m1 "^package:$p uid:" | sed 's/.* uid://')
  if [ -z "$uid" ]; then
    miss=$((miss+1)); continue
  fi
  # 和系统共用身份的包不能单独断网，否则会把整个系统的网一起断掉
  if [ "$uid" -lt 10000 ] || [ "$(echo "$all" | grep -c " uid:$uid\$")" -gt 1 ]; then
    shared=$((shared+1)); echo "[net:$PHASE] skip shared uid $uid: $p" >> "$LOG"; continue
  fi
  cmd connectivity set-package-networking-enabled false "$p" >/dev/null 2>&1 && ok=$((ok+1))
done < "$LIST"

# 用户放行的应用：如果这次开机里之前被断过，恢复联网（方便改完名单后手动执行立即生效）
for p in $(clean_list "$CFG/netblock-allow.txt"); do
  cmd connectivity set-package-networking-enabled true "$p" >/dev/null 2>&1
done
echo "[net:$PHASE] $(date '+%F %T') cut off: $ok, not installed: $miss, skipped shared uid: $shared, chain3=$(cmd connectivity get-chain3-enabled 2>&1)" >> "$LOG"
