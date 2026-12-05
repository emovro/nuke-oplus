#!/system/bin/sh
# 开机早期（系统服务启动之前）执行
MODDIR=${0%/*}
. "$MODDIR/lib.sh"
log_open post-fs-data
log "start"

# 1. 防砖：连续 3 次没开机成功就自动停用模块（service.sh 开机成功后清零）
cnt=$(cat "$RT/reboot_count" 2>/dev/null)
case "$cnt" in ''|*[!0-9]*) cnt=0 ;; esac
cnt=$((cnt + 1))
if [ "$cnt" -ge 3 ]; then
  touch "$MODDIR/disable"; echo 0 > "$RT/reboot_count"
  log "reboot_count=$cnt -> module disabled"
  exit 0
fi
echo "$cnt" > "$RT/reboot_count"

# 2. 拦截守护进程（daemons.txt）：用空文件盖住可执行文件
EMPTYF=$RT/emptyf
: > "$EMPTYF"
n=0
for b in $(list "$MODDIR/daemons.txt"); do
  [ -f "$b" ] && mount --bind "$EMPTYF" "$b" 2>>"$LOG" && n=$((n + 1))
done
log "daemons blocked: $n"

# 3. 屏蔽域名（hosts.txt）：在系统 hosts 后追加指向空地址的条目，再盖回去
HOSTS=$RT/hosts
{
  cat /system/etc/hosts
  for h in $(list "$MODDIR/hosts.txt"); do echo "0.0.0.0 $h"; echo ":: $h"; done
} > "$HOSTS"
chmod 644 "$HOSTS"
chcon u:object_r:system_file:s0 "$HOSTS" 2>/dev/null
mount --bind "$HOSTS" /system/etc/hosts 2>>"$LOG" && log "hosts blocked: $(list "$MODDIR/hosts.txt" | grep -c .)"

# 4. 锁住 stamp 事件统计库（exsystemservice 记录装了哪些应用、USB 调试、基站/Wi-Fi 等）：
#    清空目录并加“不可修改”标记，标记跨重启保留，uninstall.sh 负责去掉
STAMP=/data/persist_log/stamp
if [ -d "$STAMP" ]; then
  chattr -i "$STAMP" 2>/dev/null
  rm -f "$STAMP"/stamp.db*
  chattr +i "$STAMP" 2>>"$LOG" && log "stamp locked"
fi

# 5. 隐藏系统应用（paths.txt）：用空目录盖住应用目录，系统就当它不存在
EMPTY=$RT/empty
mkdir -p "$EMPTY"
n=0
for d in $(list "$MODDIR/paths.txt"); do
  [ -d "$d" ] || { log "missing: $d"; continue; }
  chcon "$(ls -Zd "$d" | awk '{print $1}')" "$EMPTY" 2>/dev/null
  mount --bind "$EMPTY" "$d" 2>>"$LOG" && n=$((n + 1))
done
log "apps hidden: $n"

# 6. 放行 Google 信息/电话/联系人的“自启动”和“关联启动”。
#    安全中心被隐藏后没人放行它们，Google 信息不在后台时收到的短信会被系统丢掉。
#    效果等于在“电池 → 应用耗电管理”里手动打开“允许自动启动/允许关联启动”。
SDL=/data/oplus/os/startup/startup_dynamic_list.xml
if [ ! -f "$SDL" ]; then
  log "autostart list not found yet, skipped (it appears after the first boot)"
else
  tmp=$SDL.nuke
  cat "$SDL" > "$tmp"
  changed=0
  for p in com.google.android.apps.messaging com.google.android.dialer com.google.android.contacts; do
    pre=$(echo "$p" | sed 's/\./\\./g')
    e=$(grep -o "<dynamic [^>]*pkgName=\"$pre\"[^>]*>" "$tmp" | grep 'switch="1"')
    echo "$e" | grep -q 'type="1"' && echo "$e" | grep -q 'type="0"' && continue
    sed -i "s#<dynamic [^>]*pkgName=\"$pre\"[^>]*>##g" "$tmp"
    printf '<dynamic pkgName="%s" type="1" source="1" switch="1" /><dynamic pkgName="%s" type="0" source="1" switch="1" />' "$p" "$p" >> "$tmp"
    log "autostart allowed: $p"
    changed=1
  done
  if [ "$changed" = 1 ]; then
    chown "$(stat -c %u:%g "$SDL")" "$tmp"
    chmod "$(stat -c %a "$SDL")" "$tmp"
    chcon "$(ls -Z "$SDL" | awk '{print $1}')" "$tmp" 2>/dev/null
    mv -f "$tmp" "$SDL"
  else
    rm -f "$tmp"
  fi
fi
log "end"
