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

APP_NAME="$(basename "$APP_PATH" .app)"
EXEC="$APP_PATH/$APP_NAME"
PLIST="$APP_PATH/Info.plist"

if [[ ! -f "$PLIST" ]]; then
  echo "error: Info.plist missing in $APP_PATH — refusing empty IPA" >&2
  ls -la "$APP_PATH" >&2 || true
  exit 1
fi

if [[ ! -f "$EXEC" ]]; then
  echo "error: executable missing at $EXEC — refusing empty IPA" >&2
  ls -la "$APP_PATH" >&2 || true
  exit 1
fi

# Bundle id must be concrete (not $(PRODUCT_BUNDLE_IDENTIFIER))
BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$PLIST" 2>/dev/null || true)"
if [[ -z "$BUNDLE_ID" || "$BUNDLE_ID" == *'$('* ]]; then
  echo "error: invalid CFBundleIdentifier='$BUNDLE_ID' in $PLIST" >&2
  exit 1
fi
echo "Packaging $APP_NAME ($BUNDLE_ID) from $APP_PATH"

STAGE="$(mktemp -d)"
cleanup() { rm -rf "$STAGE"; }
trap cleanup EXIT

mkdir -p "$STAGE/Payload"
cp -R "$APP_PATH" "$STAGE/Payload/"

# Ensure Payload/Depthkeep.app layout (zsign / sideload tools expect this)
if [[ ! -d "$STAGE/Payload/${APP_NAME}.app" ]]; then
  echo "error: Payload/${APP_NAME}.app missing after copy" >&2
  exit 1
fi

rm -f "$OUT_IPA"
(
  cd "$STAGE"
  # -y store symlinks as links; -r recurse; no compression issues for Mach-O
  zip -yr "$OUT_IPA" Payload >/dev/null
)

BYTES="$(wc -c < "$OUT_IPA" | tr -d ' ')"
if [[ "$BYTES" -lt 50000 ]]; then
  echo "error: IPA only ${BYTES} bytes — likely empty/corrupt" >&2
  unzip -l "$OUT_IPA" >&2 || true
  exit 1
fi

echo "Wrote IPA: $OUT_IPA ($(du -h "$OUT_IPA" | awk '{print $1}')) bundle=$BUNDLE_ID"
unzip -l "$OUT_IPA" | head -30
