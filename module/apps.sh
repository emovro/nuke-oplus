#!/system/bin/sh
export PATH=/system/bin:/system_ext/bin:/product/bin:/vendor/bin:/sbin:$PATH
MODDIR=/data/adb/modules/nuke-oplus
LOG=/data/local/tmp/nuke_apps.log
if [ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt 65536 ]; then
  tail -c 32768 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
fi
exec >>"$LOG" 2>&1

echo "[apps] start $(date)"

echo "[apps] keep-list ensure"
for k in \
  com.qualcomm.qti.xrcb \
  com.qualcomm.qti.xrvd.service \
  com.google.android.gms \
  com.android.vending
do
  echo -n "[apps] ensure $k: "
  cmd package install-existing --user 0 "$k" 2>&1
done

echo "[apps] nuke-list remove (5 packages)"
for p in \
  com.android.adservices.api \
  com.android.ondevicepersonalization.services \
  com.android.federatedcompute.services \
  com.android.healthconnect.controller \
  com.android.health.connect.backuprestore
do
  echo -n "[apps] remove $p: "
  pm uninstall --user 0 "$p" 2>&1
done

echo "[apps] google replacement check"
have_g=0
for g in \
  com.google.android.dialer \
  com.google.android.contacts \
  com.google.android.inputmethod.latin \
  com.google.android.apps.messaging
do
  if pm list packages "$g" 2>/dev/null | grep -qx "package:$g"; then
    have_g=$((have_g+1))
  fi
done
echo "[apps] google apps present: $have_g/4"

if [ "$have_g" = "4" ]; then
  echo "[apps] mode=google: takeover + hide oplus phone apps"
  echo -n "[apps] set default dialer: "
  cmd role add-role-holder --user 0 android.app.role.DIALER com.google.android.dialer 2>&1
  echo -n "[apps] set default sms: "
  cmd role add-role-holder --user 0 android.app.role.SMS com.google.android.apps.messaging 2>&1
  # 系统拨号器必须指向 Google 电话的通话服务（InCallService），不能是 MainActivity，
  # 否则来电/去电/紧急电话都没有通话界面
  gsvc=com.google.android.dialer/com.android.incallui.InCallServiceImpl
  svcs=$(cmd package query-services --components -a android.telecom.InCallService 2>/dev/null)
  if ! echo "$svcs" | grep -qx "$gsvc"; then
    alt=$(echo "$svcs" | grep -m1 '^com.google.android.dialer/')
    [ -n "$alt" ] && gsvc=$alt
  fi
  echo -n "[apps] set system dialer override to google ($gsvc): "
  cmd telecom set-system-dialer "$gsvc" 2>&1
  echo -n "[apps] remove oplus mms: "
  pm uninstall --user 0 com.android.mms 2>&1
  echo -n "[apps] set gboard default: "
  ime set com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME 2>&1
else
  echo "[apps] mode=oppo: restore oplus phone apps"
  echo -n "[apps] restore oplus mms: "
  cmd package install-existing --user 0 com.android.mms 2>&1
  echo -n "[apps] set default sms to oplus: "
  cmd role add-role-holder --user 0 android.app.role.SMS com.android.mms 2>&1
  echo -n "[apps] reset system dialer override: "
  cmd telecom set-system-dialer default 2>&1
  echo -n "[apps] restore sogou ime: "
  sime=$(ime list -s 2>/dev/null | grep -i sogou | head -1)
  if [ -n "$sime" ]; then
    ime set "$sime" 2>&1
  else
    echo "sogou ime not found, skip"
  fi
fi

echo "[apps] done $(date)"
