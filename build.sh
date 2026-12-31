#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
MODULE_DIR="$ROOT_DIR/module"
BUILD_DIR="$ROOT_DIR/build"
OUT_ZIP="$BUILD_DIR/disable_secure_windows.zip"
EXPECTED_ID="disable_secure_windows"

for forbidden in system vendor product system_ext; do
    if [ -e "$MODULE_DIR/$forbidden" ]; then
        echo "error: forbidden overlayfs directory under module/: $forbidden" >&2
        exit 1
    fi
done

if ! grep -Fq "id=$EXPECTED_ID" "$MODULE_DIR/module.prop"; then
    echo "error: module.prop missing id=$EXPECTED_ID" >&2
    exit 1
fi

for script in "$MODULE_DIR"/*.sh; do
    [ -f "$script" ] || continue
    sh -n "$script"
    if grep -Eq '(^|[^A-Za-z0-9_])awk([^A-Za-z0-9_]|$)' "$script"; then
        echo "error: toybox-incompatible awk invocation in $script" >&2
        exit 1
    fi
done

mkdir -p "$BUILD_DIR"

python3 - "$MODULE_DIR" "$OUT_ZIP" <<'PY'
import hashlib
from pathlib import Path
import sys
import zipfile

module_dir = Path(sys.argv[1])
out_zip = Path(sys.argv[2])

files = sorted(p for p in module_dir.rglob("*") if p.is_file() and p.name != ".DS_Store")
with zipfile.ZipFile(out_zip, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
    for path in files:
        data = path.read_bytes()
        if b"\r\n" in data:
            raise SystemExit(f"error: CRLF line ending detected in {path}")
        rel = path.relative_to(module_dir).as_posix()
        info = zipfile.ZipInfo(rel, date_time=(1980, 1, 1, 0, 0, 0))
        info.compress_type = zipfile.ZIP_DEFLATED
        mode = 0o755 if path.suffix == ".sh" else 0o644
        info.external_attr = (0o100000 | mode) << 16
        zf.writestr(info, data)

digest = hashlib.sha256(out_zip.read_bytes()).hexdigest()
print(f"built {out_zip} ({out_zip.stat().st_size} bytes, sha256={digest})")
PY
