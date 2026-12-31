#!/system/bin/sh
MODDIR="${0%/*}"
RESETPROP="/data/adb/ksu/bin/resetprop"
[ -x "$RESETPROP" ] || RESETPROP="resetprop"
ROLE='Disable FLAG_SECURE screenshot & screen-record block'

publish_desc() {
    ksud=""
    if [ -x /data/adb/ksu/bin/ksud ] && [ ! -L /data/adb/ksu/bin/ksud ]; then
        ksud=/data/adb/ksu/bin/ksud
    elif [ -x /data/adb/ksud ] && [ ! -L /data/adb/ksud ]; then
        ksud=/data/adb/ksud
    fi
    [ -n "$ksud" ] || return 0
    if [ -e "$MODDIR/remove" ]; then
        line2='⚪ Pending uninstall'
    elif [ -e "$MODDIR/disable" ]; then
        line2='⚪ Disabled'
    elif dumpsys window windows 2>/dev/null | grep -Fq "mDisableSecureWindows=true"; then
        line2='🟢 Applied · screenshots allowed (no mounts)'
    else
        line2='🔴 Not applied · tap Action to retry'
    fi
    desc=$(printf '%s\n%s' "$ROLE" "$line2")
    KSU_MODULE=disable_secure_windows "$ksud" module config set --temp override.description "$desc" </dev/null >/dev/null 2>&1 || true
}

if [ "${1:-}" = "--status-only" ]; then
    publish_desc
    exit 0
fi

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
    publish_desc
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

"$RESETPROP" -n ro.debuggable 1 >/dev/null 2>&1 || {
    publish_desc
    exit 1
}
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
publish_desc
exit 0
