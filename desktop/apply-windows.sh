#!/usr/bin/env bash
# Window open/close effects: windows open and vanish through an amber wormhole or an ice-blue energy swell.
# Uses the "Burn My Windows" GNOME extension (downloaded from extensions.gnome.org, needs internet).
set -euo pipefail
UUID='burn-my-windows@schneegans.github.com'
EXT="$HOME/.local/share/gnome-shell/extensions/$UUID"
ST="$HOME/.local/share/interstellar/state"; mkdir -p "$ST"
PROF="${XDG_CONFIG_HOME:-$HOME/.config}/burn-my-windows/profiles"

# the amber profile (any existing profiles are moved aside, rollback puts them back)
for f in "$PROF"/*.conf; do                  # any other profile (yours, or the other character kit's) is moved aside
  [ -f "$f" ] && [ "$(basename "$f")" != interstellar.conf ] && { mkdir -p "$PROF.pre-interstellar"; mv -f "$f" "$PROF.pre-interstellar/"; }
done
mkdir -p "$PROF"
cat > "$PROF/interstellar.conf" <<'CONF'
[burn-my-windows-profile]
portal-enable-effect=true
portal-animation-time=1100
portal-color='rgb(255,176,72)'
energize-a-enable-effect=true
energize-a-animation-time=1400
energize-a-color='rgb(143,192,212)'
CONF

if [ ! -d "$EXT" ]; then
  echo "  downloading Burn My Windows..."
  V=$(gnome-shell --version 2>/dev/null | grep -oE '[0-9]+' | head -1 || true); V=${V:-46}
  TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
  if info=$(curl -fsSL --max-time 30 "https://extensions.gnome.org/extension-info/?uuid=$UUID&shell_version=$V") \
     && url=$(python3 -c 'import json,sys; print(json.load(sys.stdin)["download_url"])' <<<"$info") \
     && curl -fsSL --max-time 120 -o "$TMP/bmw.zip" "https://extensions.gnome.org$url" \
     && gnome-extensions install --force "$TMP/bmw.zip"; then
    touch "$ST/windows.installed-by-interstellar"
  else
    echo "  ✗ couldn't download it. Install it yourself (Extension Manager app, or https://extensions.gnome.org/extension/4679/burn-my-windows/)"
    echo "    The Interstellar effect profile is already in place and will be used as soon as it is installed."; exit 0
  fi
fi

[ "$(gsettings get org.gnome.shell disable-user-extensions 2>/dev/null)" = true ] && echo "  ! all user extensions are switched off: gsettings set org.gnome.shell disable-user-extensions false"
[ "$(gsettings get org.gnome.desktop.interface enable-animations 2>/dev/null)" = false ] && echo "  ! animations are switched off: gsettings set org.gnome.desktop.interface enable-animations true"
# enable it (takes effect after the next log out/in if the shell hasn't seen the new extension yet)
gnome-extensions enable "$UUID" 2>/dev/null || {
  list=$(gsettings get org.gnome.shell enabled-extensions)
  new=$(python3 - "$UUID" "$list" <<'PY'
import ast, sys
u, l = sys.argv[1], ast.literal_eval(sys.argv[2].replace("@as ", ""))
if not isinstance(l, list): l = []
print(l if u in l else l + [u])
PY
)
  gsettings set org.gnome.shell enabled-extensions "$new"; touch "$ST/windows.enabled-by-interstellar"
}
echo "  ✓ window effects: an amber wormhole / an ice-blue energy swell (log out and back in once)"
