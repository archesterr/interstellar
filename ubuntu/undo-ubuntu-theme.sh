#!/usr/bin/env bash
# Goes back to Ubuntu's amber (viridian) theme.
set -euo pipefail
gsettings set org.gnome.desktop.interface gtk-theme 'Yaru-viridian-dark'
gsettings set org.gnome.shell.extensions.user-theme name '' 2>/dev/null || true
sed -i '/INTERSTELLAR-THEME-START/,/INTERSTELLAR-THEME-END/d' "$HOME/.config/gtk-4.0/gtk.css" 2>/dev/null || true
echo "Back to Yaru-viridian-dark. Reopen apps to see it."
