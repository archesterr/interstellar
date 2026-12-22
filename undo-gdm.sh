#!/usr/bin/env bash
# Puts Ubuntu's own login screen back and removes every character's. Run with: sudo bash undo-gdm.sh
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Run with sudo: sudo bash $0"; exit 1; }
for K in Doom Stark Interstellar; do
  F=/usr/share/gnome-shell/theme/$K/gnome-shell-theme.gresource
  update-alternatives --remove gdm-theme.gresource "$F" 2>/dev/null || true
  rm -f "$F"; rmdir "/usr/share/gnome-shell/theme/$K" 2>/dev/null || true
done
update-alternatives --auto gdm-theme.gresource
echo "Login screen back to Ubuntu's own ($(readlink -f /usr/share/gnome-shell/gdm-theme.gresource))."
