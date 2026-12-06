#!/usr/bin/env bash
# Package a .ipa from a built .app (device or simulator).
# Usage: package-ipa.sh <App.app> <out.ipa>
set -euo pipefail

APP_PATH="${1:?Usage: package-ipa.sh <App.app> <out.ipa>}"
OUT_IPA="${2:?Usage: package-ipa.sh <App.app> <out.ipa>}"

if [[ ! -d "$APP_PATH" ]]; then
  echo "error: app bundle not found: $APP_PATH" >&2
  exit 1
fi

STAGE="$(mktemp -d)"
cleanup() { rm -rf "$STAGE"; }
trap cleanup EXIT

mkdir -p "$STAGE/Payload"
cp -R "$APP_PATH" "$STAGE/Payload/"

# Optional SwiftSupport / WatchKit stubs omitted — WKWebView shell needs none.
(
  cd "$STAGE"
  zip -yr "$OUT_IPA" Payload >/dev/null
)

echo "Wrote IPA: $OUT_IPA ($(du -h "$OUT_IPA" | awk '{print $1}'))"
unzip -l "$OUT_IPA" | head -20
