#!/usr/bin/env bash
# Interstellar sound theme: tolling bells and dark drones for notifications, login, errors, USB, battery...
set -euo pipefail
cd "$(dirname "$0")"
. ../lib.sh
mkdir -p "$HOME/.local/share/sounds"
rm -rf "$HOME/.local/share/sounds/Interstellar"; cp -r sounds/Interstellar "$HOME/.local/share/sounds/Interstellar"
gsettings set org.gnome.desktop.sound theme-name 'Interstellar'
python3 "$KIT_ROOT"/kit.py look sounds Interstellar
echo "  ✓ sounds: Interstellar theme (play one: canberra-gtk-play -i message-new-instant   or   paplay ~/.local/share/sounds/Interstellar/stereo/bell.oga)"
