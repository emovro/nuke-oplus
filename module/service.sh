#!/system/bin/sh
# 开机后执行
MODDIR=${0%/*}
. "$MODDIR/lib.sh"
log_open service
log "start"

# 网络服务一起来就断网，开机完成后再断一次兜底
sh "$MODDIR/netblock.sh" early &

(
  i=0
  until [ "$(getprop sys.boot_completed)" = "1" ] && pm list packages android >/dev/null 2>&1; do
    i=$((i + 1))
    [ $i -ge 150 ] && { log "boot not completed in 300s"; exit 0; }
    sleep 2
  done

  # 必须保留的组件：GMS、Play 商店、两个 Qualcomm XR 组件
  for p in com.google.android.gms com.android.vending com.qualcomm.qti.xrcb com.qualcomm.qti.xrvd.service; do
    pm list packages "$p" | grep -qx "package:$p" || { cmd package install-existing --user 0 "$p" >/dev/null 2>&1 && log "restored $p"; }
  done

  # 为当前用户卸载：AOSP 广告/隐私沙盒/健康连接组件、OPPO 短信
  for p in com.android.adservices.api com.android.ondevicepersonalization.services \
           com.android.federatedcompute.services com.android.healthconnect.controller \
           com.android.health.connect.backuprestore com.android.mms; do
    pm list packages "$p" | grep -qx "package:$p" && pm uninstall --user 0 "$p" >/dev/null 2>&1 && log "removed $p"
  done

  # 默认电话/短信/输入法用 Google 的（不一样时才改）
  set_role() {
    [ "$(cmd role get-role-holders --user 0 "$1" 2>/dev/null | head -n 1)" = "$2" ] && return
    cmd role add-role-holder --user 0 "$1" "$2" >/dev/null 2>&1 && log "role $1 -> $2"
  }
  set_role android.app.role.DIALER com.google.android.dialer
  set_role android.app.role.SMS com.google.android.apps.messaging
  # 系统拨号界面必须指向 Google 电话的通话服务，否则来电/去电/紧急电话没有通话界面
  svc=$(cmd package query-services --components -a android.telecom.InCallService 2>/dev/null | grep -m1 '^com.google.android.dialer/')
  [ -n "$svc" ] && cmd telecom set-system-dialer "$svc" >/dev/null 2>&1
  ime=com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME
  [ "$(settings get secure default_input_method)" = "$ime" ] || { ime set "$ime" >/dev/null 2>&1 && log "ime -> gboard"; }

  sh "$MODDIR/netblock.sh" late
  rmmod oplus_secure_guard_new 2>/dev/null && log "secureguard unloaded"
  # criticallog 的程序已被盖掉，让 init 别再反复拉起它
  setprop ctl.stop criticallog

  echo 0 > "$RT/reboot_count"
  log "boot ok"
) &
