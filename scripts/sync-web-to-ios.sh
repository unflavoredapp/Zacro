#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/Depthkeep/web"
DEST="$ROOT/Depthkeep/ios/Depthkeep/Depthkeep/Resources/web"

rm -rf "$DEST"
mkdir -p "$DEST"
# Copy playable web bundle (no node server needed on device)
if command -v rsync >/dev/null 2>&1; then
  rsync -a --delete \
    --exclude 'server.js' \
    --exclude 'package.json' \
    --exclude 'node_modules' \
    "$SRC/" "$DEST/"
else
  cp -a "$SRC/." "$DEST/"
  rm -f "$DEST/server.js" "$DEST/package.json"
  rm -rf "$DEST/node_modules"
fi

echo "Synced web → $DEST"
find "$DEST" -type f | wc -l | awk '{print $1 " files"}'
