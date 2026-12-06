#!/usr/bin/env bash
# Export OpenRealm Godot client for iOS (requires Godot 4.3+ .NET build + export templates).
#
# Usage:
#   GODOT=/path/to/Godot ./OpenRealm/scripts/export-ios.sh
#   GODOT=... ./OpenRealm/scripts/export-ios.sh --xcode   # unsigned Xcode project
#   APPLE_TEAM_ID=XXXXXXXX ./OpenRealm/scripts/export-ios.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CLIENT="$ROOT/godot-client"
OUT_DIR="$ROOT/build/ios"
GODOT_BIN="${GODOT:-godot}"
MODE="ipa"

for arg in "$@"; do
  case "$arg" in
    --xcode) MODE="xcode" ;;
    --ipa) MODE="ipa" ;;
  esac
done

mkdir -p "$OUT_DIR"

if ! command -v "$GODOT_BIN" >/dev/null 2>&1 && [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot binary not found. Set GODOT=/path/to/Godot (.NET / mono build)."
  exit 1
fi

if [[ -n "${APPLE_TEAM_ID:-}" ]]; then
  python3 - <<PY
import os, pathlib, re
path = pathlib.Path("$CLIENT/export_presets.cfg")
text = path.read_text()
team = os.environ["APPLE_TEAM_ID"]
text, n = re.subn(
    r'application/app_store_team_id="[^"]*"',
    f'application/app_store_team_id="{team}"',
    text,
    count=1,
)
if n != 1:
    raise SystemExit("failed to inject app_store_team_id")
path.write_text(text)
print(f"Injected APPLE_TEAM_ID into export_presets.cfg")
PY
fi

echo "==> Importing project (headless)"
"$GODOT_BIN" --headless --path "$CLIENT" --editor --quit-after 1 || true

if [[ "$MODE" == "ipa" ]]; then
  echo "==> Exporting iOS IPA → $OUT_DIR/OpenRealm.ipa"
  echo "    (needs Apple Team ID + signing identities in the preset)"
  "$GODOT_BIN" --headless --path "$CLIENT" --export-release "iOS" "$OUT_DIR/OpenRealm.ipa"
else
  echo "==> Exporting Xcode project → $OUT_DIR/OpenRealm/"
  "$GODOT_BIN" --headless --path "$CLIENT" --export-release "iOS" "$OUT_DIR/OpenRealm"
fi

echo "==> Done"
ls -lah "$OUT_DIR" || true
