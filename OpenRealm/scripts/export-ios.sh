#!/usr/bin/env bash
# Export OpenRealm Godot client for iOS (requires Godot 4.3+ .NET build + export templates).
#
# Usage:
#   GODOT=/path/to/Godot ./OpenRealm/scripts/export-ios.sh
#   # or rely on `godot` on PATH
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CLIENT="$ROOT/godot-client"
OUT_DIR="$ROOT/build/ios"
GODOT_BIN="${GODOT:-godot}"

mkdir -p "$OUT_DIR"

if ! command -v "$GODOT_BIN" >/dev/null 2>&1 && [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot binary not found. Set GODOT=/path/to/Godot (.NET / mono build)."
  exit 1
fi

echo "==> Importing project (headless)"
"$GODOT_BIN" --headless --path "$CLIENT" --editor --quit-after 1 || true

echo "==> Exporting iOS preset → $OUT_DIR/OpenRealm.ipa"
"$GODOT_BIN" --headless --path "$CLIENT" --export-release "iOS" "$OUT_DIR/OpenRealm.ipa"

echo "==> Done: $OUT_DIR/OpenRealm.ipa"
ls -lh "$OUT_DIR" || true
