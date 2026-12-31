#!/system/bin/sh
MODDIR="${0%/*}"
sh "$MODDIR/boot-completed.sh"
state="$(dumpsys window windows 2>/dev/null | grep -F "mDisableSecureWindows=" | head -n 1)"
echo "$state (ro.debuggable=$(getprop ro.debuggable))"
