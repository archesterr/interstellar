#!/usr/bin/env bash
# Window open/close motion for one character, on GNOME 42-51 and KDE Plasma 5/6. Everything needed is in vendor/ (no download).
# Usage: motion.sh CHARACTER DIR     DIR holds motion.conf (GNOME effect profile) and motion.kwin (KDE: effect, then key=value)
set -euo pipefail
cd "$(dirname "$0")"; . ./lib.sh
K=$1 DIR=$2; CFG="${XDG_CONFIG_HOME:-$HOME/.config}"

if [ "$(desktop)" = kde ]; then
  V=$( (plasmashell --version || kwin_wayland --version || kwin_x11 --version) 2>/dev/null | grep -oE '[0-9]+' | head -1 || true); V=${V:-$(has kwriteconfig6 && echo 6 || echo 5)}
  KW=$(command -v "kwriteconfig$V" || true); [ -n "$KW" ] || { echo "  ✗ kwriteconfig$V not found - KDE motion skipped"; exit 1; }
  E="$HOME/.local/share/kwin/effects"; mkdir -p "$E"
  E1=$(head -1 "$DIR/motion.kwin"); ID="kwin${V}_effect_$E1"
  tar -xzf vendor/burn-my-windows-kwin.tar.gz -C "$E" "$ID"
  # only one open/close effect can run at a time
  for x in scale fade glide; do python3 kit.py put kde:kwinrc:Plugins "kwin4_effect_${x}Enabled" false; python3 kit.py put kde:kwinrc:Plugins "${x}Enabled" false; done
  python3 kit.py put kde:kwinrc:Plugins "${ID}Enabled" true
  sed 1d "$DIR/motion.kwin" | while IFS='=' read -r k v; do [ -z "$k" ] || "$KW" --file kwinrc --group "Effect-$ID" --key "$k" "$v"; done
  for q in qdbus6 qdbus qdbus-qt5; do has $q && { $q org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true; $q org.kde.KWin /Effects loadEffect "$ID" >/dev/null 2>&1 || true; break; }; done
  echo "  ✓ window motion (KDE): $E1   (settings: System Settings > Desktop Effects)"; exit 0
fi

UUID=$BMW
EXT="$HOME/.local/share/gnome-shell/extensions/$UUID"; [ -d "$EXT" ] || { [ ! -d "/usr/share/gnome-shell/extensions/$UUID" ] || EXT="/usr/share/gnome-shell/extensions/$UUID"; }
PROF="$CFG/burn-my-windows/profiles"; mkdir -p "$PROF"
for f in "$PROF"/*.conf; do                  # profiles of your own are set aside and come back later
  [ -f "$f" ] && [ "$(basename "$f")" != "$K.conf" ] && { mkdir -p "$PROF.yours"; mv -f "$f" "$PROF.yours/"; }
done
# high priority: the extension writes a default profile of its own, which would otherwise be used first
{ echo '[burn-my-windows-profile]'; echo 'profile-high-priority=true'; echo 'fire-enable-effect=false'; cat "$DIR/motion.conf"; } > "$PROF/$K.conf"

V=$(gnome-shell --version | grep -oE '[0-9]+' | head -1)
supports() { python3 kit.py effects-fit; }
if ! supports; then                          # missing, or too old for this GNOME (an Ubuntu upgrade does that)
  Z=vendor/burn-my-windows-gnome45-51.zip; [ "$V" -ge 45 ] || Z=vendor/burn-my-windows-gnome42-44.zip
  EXT="$HOME/.local/share/gnome-shell/extensions/$UUID"
  mkdir -p "$EXT"; python3 -m zipfile -e "$Z" "$EXT"
  supports || echo "  ! this GNOME ($V) is newer than the bundled effects know. Get a newer build: https://extensions.gnome.org/extension/4679/burn-my-windows/"
fi
if [ ! -f "$EXT/schemas/gschemas.compiled" ] && [ -w "$EXT/schemas" ]; then
  if has glib-compile-schemas; then glib-compile-schemas "$EXT/schemas"; else cp -f vendor/gschemas.compiled "$EXT/schemas/"; fi
fi
python3 kit.py ext-on "$UUID"
[ "$(gsettings get org.gnome.shell disable-user-extensions)" != true ] || gsettings set org.gnome.shell disable-user-extensions false   # comes back when you remove the character
# a running extension re-reads its profiles only when this setting changes
S=org.gnome.shell.extensions.burn-my-windows
gsettings --schemadir "$EXT/schemas" set $S last-extension-version 42 2>/dev/null || true      # else it tries to convert settings from before v26
gsettings --schemadir "$EXT/schemas" set $S active-profile '' 2>/dev/null || true
gsettings --schemadir "$EXT/schemas" set $S active-profile "$PROF/$K.conf" 2>/dev/null || true
sleep 1
if motion_on; then echo "  ✓ window motion is on now: open and close any window"
else echo "  ✓ window motion installed. It starts after you log out and back in once (GNOME loads new extensions only at login)"; fi
