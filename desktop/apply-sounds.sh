#!/usr/bin/env bash
# Interstellar sound theme: tolling bells and dark drones for notifications, login, errors, USB, battery...
set -euo pipefail
cd "$(dirname "$0")"
ST="$HOME/.local/share/interstellar/state"; mkdir -p "$ST" "$HOME/.local/share/sounds"
cur=$(gsettings get org.gnome.desktop.sound theme-name)
[ -f "$ST/sound.prev" ] || [ "$cur" = "'Interstellar'" ] || echo "$cur" > "$ST/sound.prev"
rm -rf "$HOME/.local/share/sounds/Interstellar"; cp -r sounds/Interstellar "$HOME/.local/share/sounds/Interstellar"
gsettings set org.gnome.desktop.sound theme-name 'Interstellar'
echo "  ✓ sounds: Interstellar theme (play one: canberra-gtk-play -i message-new-instant   or   paplay ~/.local/share/sounds/Interstellar/stereo/bell.oga)"
