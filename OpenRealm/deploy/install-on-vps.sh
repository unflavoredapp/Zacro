#!/usr/bin/env bash
# Run ON the VPS (as root) after files are uploaded to /tmp/openrealm-release/
set -euo pipefail

APP_ROOT=/opt/openrealm
RELEASE_SRC=${1:-/tmp/openrealm-release}

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo bash $0"
  exit 1
fi

if [[ ! -f "$RELEASE_SRC/LastLight.Server.dll" ]]; then
  echo "Missing LastLight.Server.dll in $RELEASE_SRC"
  exit 1
fi

id -u openrealm &>/dev/null || useradd --system --home "$APP_ROOT" --shell /usr/sbin/nologin openrealm
mkdir -p "$APP_ROOT/server" "$APP_ROOT/data"

# Install .NET 9 runtime if missing
if ! command -v dotnet >/dev/null 2>&1; then
  echo "Installing .NET 9 runtime..."
  curl -fsSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh
  bash /tmp/dotnet-install.sh --channel 9.0 --runtime dotnet --install-dir /usr/share/dotnet
  ln -sfn /usr/share/dotnet/dotnet /usr/bin/dotnet
fi

rsync -a --delete "$RELEASE_SRC/" "$APP_ROOT/server/"
# Prefer Data next to the DLL
if [[ -d "$RELEASE_SRC/Data" ]]; then
  rsync -a "$RELEASE_SRC/Data/" "$APP_ROOT/server/Data/"
fi

chown -R openrealm:openrealm "$APP_ROOT"

install -m 644 "$(dirname "$0")/openrealm-server.service" /etc/systemd/system/openrealm-server.service
systemctl daemon-reload
systemctl enable --now openrealm-server.service
systemctl --no-pager --full status openrealm-server.service || true

echo
echo "Open UDP 5000 in the firewall, e.g.:"
echo "  ufw allow 5000/udp && ufw reload"
echo "Server should be listening on 0.0.0.0:5000/udp"
