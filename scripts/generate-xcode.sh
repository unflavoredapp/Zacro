#!/usr/bin/env bash
# MYTHRA ships a checked-in Xcode project (no XcodeGen required).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$ROOT/scripts/sync-web-to-ios.sh"
PROJ="$ROOT/Depthkeep/ios/Depthkeep.xcodeproj"
test -f "$PROJ/project.pbxproj"
echo "Xcode project ready: $PROJ"
echo "Open with: open \"$PROJ\""
