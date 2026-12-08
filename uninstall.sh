#!/usr/bin/env bash
# Removes Mac-like Dock for the current user.
set -euo pipefail
kpackagetool6 --type Plasma/Applet --remove com.xamir.maclikedock
echo "Removed. Restart Plasma if the widget is still on a panel:"
echo "  systemctl --user restart plasma-plasmashell"
