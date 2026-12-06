#!/usr/bin/env bash
# Usage: write-export-options.sh <out.plist> <team_id> [method]
set -euo pipefail
OUT="${1:?}"
TEAM="${2:?}"
METHOD="${3:-ad-hoc}"
cat > "$OUT" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key>
  <string>${METHOD}</string>
  <key>signingStyle</key>
  <string>manual</string>
  <key>teamID</key>
  <string>${TEAM}</string>
  <key>compileBitcode</key>
  <false/>
</dict>
</plist>
EOF
