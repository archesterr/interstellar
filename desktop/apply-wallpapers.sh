#!/usr/bin/env bash
# Reads your monitors, downloads ~10 Interstellar wallpapers that fit them, and changes the wallpaper at random.
# Env: INTERSTELLAR_WALLPAPERS=0 skips the download (default 10)   INTERSTELLAR_WALL_MINUTES=30 how often it changes
set -euo pipefail
cd "$(dirname "$0")"
INTERSTELLAR="$HOME/.local/share/interstellar"; W="$INTERSTELLAR/interstellar-wallpaper"; ART="$(cd .. && pwd)/art"
mkdir -p "$INTERSTELLAR/wallpapers"
cp -f interstellar-wallpaper "$W"; chmod +x "$W"
python3 -c 'import PIL' 2>/dev/null || echo "  (to fit pictures to any screen layout: sudo apt install -y python3-pil)"

# your own pictures from art/ join the rotation
for f in "$ART"/wallpaper.{jpg,jpeg,png}; do [ -f "$f" ] && cp -f "$f" "$INTERSTELLAR/wallpapers/own-wallpaper.${f##*.}"; done

[ "${INTERSTELLAR_WALLPAPERS:-10}" -gt 0 ] && { "$W" fetch "${INTERSTELLAR_WALLPAPERS:-10}" || true; }

if [ -n "$(ls -A "$INTERSTELLAR/wallpapers" 2>/dev/null)" ]; then
  "$W" rotate && "$W" on "${INTERSTELLAR_WALL_MINUTES:-30}"
  echo "  ✓ wallpapers fitted to your screens, changing at random (now: tars wallpaper | stop: tars wallpaper off)"
else
  echo "  no wallpapers downloaded (retry later: tars wallpaper fetch)"; exit 3
fi
