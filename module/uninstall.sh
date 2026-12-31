#!/system/bin/sh
settings put secure disable_secure_windows 0 >/dev/null 2>&1 || true
ksud=""
if [ -x /data/adb/ksu/bin/ksud ] && [ ! -L /data/adb/ksu/bin/ksud ]; then
    ksud=/data/adb/ksu/bin/ksud
elif [ -x /data/adb/ksud ] && [ ! -L /data/adb/ksud ]; then
    ksud=/data/adb/ksud
fi
if [ -n "$ksud" ]; then
    KSU_MODULE=disable_secure_windows "$ksud" module config delete --temp override.description >/dev/null 2>&1 || true
fi
