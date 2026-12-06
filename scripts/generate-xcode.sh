#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$ROOT/scripts/sync-web-to-ios.sh"
cd "$ROOT/Depthkeep/ios/Depthkeep"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "Installing XcodeGen via Homebrew..."
  brew install xcodegen
fi

xcodegen generate
echo "Generated $ROOT/Depthkeep/ios/Depthkeep/Depthkeep.xcodeproj"
echo "Open with: open \"$ROOT/Depthkeep/ios/Depthkeep/Depthkeep.xcodeproj\""
