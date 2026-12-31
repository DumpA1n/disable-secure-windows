#!/system/bin/sh
RESETPROP="/data/adb/ksu/bin/resetprop"
[ -x "$RESETPROP" ] || RESETPROP="resetprop"

# Wait until WindowManagerService is ready to respond.
i=0
while [ "$i" -lt 60 ]; do
    if dumpsys window windows 2>/dev/null | grep -Fq "mDisableSecureWindows="; then
        break
    fi
    sleep 0.5
    i=$((i + 1))
done

if dumpsys window windows 2>/dev/null | grep -Fq "mDisableSecureWindows=true"; then
    exit 0
fi

ORIG_DEBUGGABLE="$(getprop ro.debuggable 2>/dev/null)"
[ -n "$ORIG_DEBUGGABLE" ] || ORIG_DEBUGGABLE="0"

# Ensure a 0 -> 1 transition fires ContentObserver.onChange even if already 1.
settings put secure disable_secure_windows 0 >/dev/null 2>&1 || true

restore_prop() {
    "$RESETPROP" -n ro.debuggable "$ORIG_DEBUGGABLE" >/dev/null 2>&1 || true
}
trap restore_prop EXIT INT TERM

"$RESETPROP" -n ro.debuggable 1 >/dev/null 2>&1 || exit 1
settings put secure disable_secure_windows 1 >/dev/null 2>&1 || true

j=0
while [ "$j" -lt 50 ]; do
    if dumpsys window windows 2>/dev/null | grep -Fq "mDisableSecureWindows=true"; then
        break
    fi
    sleep 0.1
    j=$((j + 1))
done

restore_prop
trap - EXIT INT TERM
exit 0
