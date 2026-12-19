#!/usr/bin/env bash
set -euo pipefail
APP="${1:-/usr/bin/orca-pc-agent}"
if [[ ! -x "$APP" ]]; then
  echo "ORCA agent executable not found or not executable: $APP" >&2
  exit 1
fi
mkdir -p "$HOME/.config/autostart"
cat > "$HOME/.config/autostart/orca-pc-agent.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=ORCA PC Agent
Comment=ORCA PC access and payment screen
Exec=$APP
Terminal=false
X-GNOME-Autostart-enabled=true
DESKTOP
chmod 600 "$HOME/.config/autostart/orca-pc-agent.desktop"
echo "ORCA autostart installed for this desktop user."
