#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/Mythra"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "Installing XcodeGen via Homebrew..."
  brew install xcodegen
fi

xcodegen generate
echo "Generated $ROOT/Mythra/Mythra.xcodeproj"
echo "Open with: open \"$ROOT/Mythra/Mythra.xcodeproj\""
