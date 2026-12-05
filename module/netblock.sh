#!/system/bin/sh
# 给 netblock.txt 里的应用断网（Android 自带的 OEM 防火墙链 3，按应用 uid 断 Wi-Fi 和移动数据）。
# 断网状态只在内存里，service.sh 每次开机执行。改完名单想立即生效：
#   su -c sh /data/adb/modules/nuke-oplus/netblock.sh
MODDIR=${0%/*}
. "$MODDIR/lib.sh"
log_open netblock
PHASE=${1:-manual}
CUR=$RT/netblock.current

# 等网络服务能响应（最多 180 秒）
i=0
until cmd connectivity get-chain3-enabled >/dev/null 2>&1; do
  i=$((i + 1))
  [ $i -ge 180 ] && { log "[$PHASE] connectivity not ready, skipped"; exit 1; }
  sleep 1
done
cmd connectivity set-chain3-enabled true >/dev/null 2>&1

# 从名单里删掉的应用：之前断过就恢复联网
PREV=$(cat "$CUR" 2>/dev/null)
list "$MODDIR/netblock.txt" > "$CUR"
for p in $PREV; do
  grep -qx "$p" "$CUR" || { cmd connectivity set-package-networking-enabled true "$p" >/dev/null 2>&1 && log "[$PHASE] restored $p"; }
done

all=$(pm list packages -U 2>/dev/null)
ok=0; skip=0
for p in $(cat "$CUR"); do
  uid=$(echo "$all" | grep -m1 "^package:$p uid:" | sed 's/.* uid://')
  [ -z "$uid" ] && continue
  # 和系统共用身份的包不能单独断网，否则会把整个系统的网一起断掉
  if [ "$uid" -lt 10000 ] || [ "$(echo "$all" | grep -c " uid:$uid\$")" -gt 1 ]; then
    skip=$((skip + 1)); continue
  fi
  cmd connectivity set-package-networking-enabled false "$p" >/dev/null 2>&1 && ok=$((ok + 1))
done
log "[$PHASE] cut off: $ok, skipped shared uid: $skip"
