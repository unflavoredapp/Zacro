#!/usr/bin/env bash
# Export OpenRealm Godot client for iOS as an Xcode project, then optionally
# package an unsigned .ipa (no Apple ID required).
#
# Usage:
#   GODOT=/path/to/Godot ./OpenRealm/scripts/export-ios.sh
#   GODOT=... ./OpenRealm/scripts/export-ios.sh --ipa   # also xcodebuild + package
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CLIENT="$ROOT/godot-client"
OUT_DIR="$ROOT/build/ios"
GODOT_BIN="${GODOT:-godot}"
DO_IPA=0

for arg in "$@"; do
  case "$arg" in
    --ipa) DO_IPA=1 ;;
    --xcode) DO_IPA=0 ;;
  esac
done

mkdir -p "$OUT_DIR"

if ! command -v "$GODOT_BIN" >/dev/null 2>&1 && [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot binary not found. Set GODOT=/path/to/Godot (.NET / mono build)."
  exit 1
fi

# Godot requires a non-empty Team ID even for unsigned/project-only export.
python3 - <<PY
import re
from pathlib import Path
path = Path("$CLIENT/export_presets.cfg")
text = path.read_text()
text = text.replace(
    "application/export_project_only=false",
    "application/export_project_only=true",
)
text, n = re.subn(
    r'application/app_store_team_id="[^"]*"',
    'application/app_store_team_id="UNSIGNED00"',
    text,
    count=1,
)
if n != 1:
    raise SystemExit("failed to set dummy app_store_team_id")
path.write_text(text)
PY

echo "==> Importing project (headless)"
"$GODOT_BIN" --headless --path "$CLIENT" --editor --quit-after 1 || true

echo "==> Exporting Xcode project → $OUT_DIR/OpenRealm"
"$GODOT_BIN" --headless --path "$CLIENT" --export-release "iOS" "$OUT_DIR/OpenRealm"

if [[ "$DO_IPA" -eq 1 ]]; then
  if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "xcodebuild only on macOS — Xcode project is at $OUT_DIR/OpenRealm"
    exit 0
  fi
  PROJ="$(find "$OUT_DIR" -name '*.xcodeproj' -type d | head -1)"
  DIR="$(dirname "$PROJ")"
  SCHEME="OpenRealm"
  echo "==> Unsigned xcodebuild in $DIR"
  (
    cd "$DIR"
    xcodebuild \
      -project "$(basename "$PROJ")" \
      -scheme "$SCHEME" \
      -configuration Release \
      -sdk iphoneos \
      -destination 'generic/platform=iOS' \
      -derivedDataPath DerivedData \
      CODE_SIGNING_ALLOWED=NO \
      CODE_SIGNING_REQUIRED=NO \
      CODE_SIGN_IDENTITY="" \
      build
  )
  APP="$(find "$DIR/DerivedData/Build/Products" -path '*/Release-iphoneos/*.app' -type d | head -1)"
  mkdir -p "$ROOT/build/artifacts"
  "$ROOT/scripts/package-ipa.sh" "$APP" "$ROOT/build/artifacts/OpenRealm.ipa"
  echo "==> Unsigned IPA: $ROOT/build/artifacts/OpenRealm.ipa"
fi

echo "==> Done"
ls -lah "$OUT_DIR" || true
