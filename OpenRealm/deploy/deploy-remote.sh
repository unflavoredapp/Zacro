#!/usr/bin/env bash
# Publish OpenRealm server and install on a VPS over SSH.
#
# Required env:
#   OPENREALM_VPS_HOST   e.g. 203.0.113.10 or game.example.com
#   OPENREALM_VPS_USER   e.g. root or ubuntu
#
# Optional:
#   OPENREALM_SSH_KEY    path to private key (default: ssh-agent / default key)
#   OPENREALM_SSH_PORT   default 22
#
# Example:
#   export OPENREALM_VPS_HOST=1.2.3.4 OPENREALM_VPS_USER=ubuntu
#   export OPENREALM_SSH_KEY=~/.ssh/openrealm_vps
#   ./OpenRealm/deploy/deploy-remote.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
HOST="${OPENREALM_VPS_HOST:?Set OPENREALM_VPS_HOST}"
USER="${OPENREALM_VPS_USER:?Set OPENREALM_VPS_USER}"
PORT="${OPENREALM_SSH_PORT:-22}"
KEY_ARGS=()
if [[ -n "${OPENREALM_SSH_KEY:-}" ]]; then
  KEY_ARGS=(-i "$OPENREALM_SSH_KEY")
fi

SSH=(ssh -p "$PORT" "${KEY_ARGS[@]}" -o StrictHostKeyChecking=accept-new "${USER}@${HOST}")
SCP=(scp -P "$PORT" "${KEY_ARGS[@]}" -o StrictHostKeyChecking=accept-new)

echo "==> Publishing server locally"
PUBLISH_DIR="$(mktemp -d)"
cleanup() { rm -rf "$PUBLISH_DIR"; }
trap cleanup EXIT

dotnet publish "$ROOT/LastLight.Server/LastLight.Server.csproj" -c Release -o "$PUBLISH_DIR/server"
# Ensure Maps/Data are present
mkdir -p "$PUBLISH_DIR/server/Data"
rsync -a "$ROOT/LastLight.Common/Data/" "$PUBLISH_DIR/server/Data/"
cp "$ROOT/deploy/install-on-vps.sh" "$PUBLISH_DIR/"
cp "$ROOT/deploy/openrealm-server.service" "$PUBLISH_DIR/"
# install script looks for service next to itself when run from release dir
mkdir -p "$PUBLISH_DIR/deploy"
cp "$ROOT/deploy/install-on-vps.sh" "$PUBLISH_DIR/deploy/"
cp "$ROOT/deploy/openrealm-server.service" "$PUBLISH_DIR/deploy/"

echo "==> Uploading to ${USER}@${HOST}"
"${SSH[@]}" "mkdir -p /tmp/openrealm-release && rm -rf /tmp/openrealm-release/*"
# shellcheck disable=SC2086
rsync -az -e "ssh -p $PORT ${KEY_ARGS[*]} -o StrictHostKeyChecking=accept-new" \
  "$PUBLISH_DIR/server/" "${USER}@${HOST}:/tmp/openrealm-release/"
"${SCP[@]}" "$ROOT/deploy/install-on-vps.sh" "$ROOT/deploy/openrealm-server.service" \
  "${USER}@${HOST}:/tmp/"

echo "==> Installing on VPS"
"${SSH[@]}" 'sudo bash -s' <<'EOS'
set -euo pipefail
install -m 755 /tmp/install-on-vps.sh /tmp/install-on-vps.sh
mkdir -p /tmp/openrealm-deploy-meta
cp /tmp/openrealm-server.service /tmp/openrealm-deploy-meta/
# install script expects service beside itself
cp /tmp/openrealm-server.service "$(dirname /tmp/install-on-vps.sh)/openrealm-server.service"
bash /tmp/install-on-vps.sh /tmp/openrealm-release
EOS

echo "==> Done. Point the Godot client at: ${HOST}"
echo "    UDP port 5000 must be open."
