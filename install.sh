#!/usr/bin/env bash
# Installs or updates Mac-like Dock for the current user.
set -euo pipefail
cd "$(dirname "$0")"

ID="com.xamir.maclikedock"

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "kpackagetool6 not found. Mac-like Dock needs KDE Plasma 6." >&2
    exit 1
fi

if [ -d "$HOME/.local/share/plasma/plasmoids/$ID" ]; then
    kpackagetool6 --type Plasma/Applet --upgrade package
    echo "Updated. Restart Plasma to load the new version:"
    echo "  systemctl --user restart plasma-plasmashell"
else
    kpackagetool6 --type Plasma/Applet --install package
    echo "Installed. Right-click a panel > Add or Manage Widgets > search \"Mac-like Dock\"."
fi
