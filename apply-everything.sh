#!/usr/bin/env bash
# Interstellar: looks at what your machine has, you pick the parts, it installs. Run WITHOUT sudo.
#   ./apply-everything.sh                 menus
#   ./apply-everything.sh --yes          no menus: your last choice, or everything found on this machine
#   ./apply-everything.sh --only zsh,fish        ./apply-everything.sh --skip gdm,vscode
#   ./apply-everything.sh --detect        what was found on this machine
#   ./apply-everything.sh --status        which character is on, and any leftovers of another one
#   ./apply-everything.sh --remove        take the character off, back to your own desktop
# Every run first takes the installed character off completely, then installs exactly what you picked.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
ROOT=$PWD
command -v python3 >/dev/null || { echo "python3 is needed. Install it with your package manager first."; exit 1; }
. ./lib.sh
if [ "$(id -u)" = 0 ]; then
  echo "Don't run this with sudo - your theme settings would go to root's account instead of yours."
  echo "Run: ./apply-everything.sh   (it asks for your password only for the login screen)"
  exit 1
fi
kit() { python3 "$ROOT/kit.py" "$@"; }

# the characters in this repo: characters/*, or the repo itself when it holds just one
if [ -d characters ]; then CHARS=$(ls characters); else CHARS=$(basename core/*-env.sh -env.sh); fi
dir_of() { if [ -d "$ROOT/characters/$1" ]; then echo "$ROOT/characters/$1"; else echo "$ROOT"; fi; }
about() { case $1 in interstellar) echo "Interstellar: amber, ice and deep space, with TARS";; esac; }

char=; mode=menu; only=; skip=; remove=0
while [ $# -gt 0 ]; do case $1 in
  --yes|-y|--all) mode=yes;; --menu) mode=menu;;
  --only) only=${2:?--only needs a list}; mode=only; shift;; --only=*) only=${1#*=}; mode=only;;
  --skip) skip=${2:?--skip needs a list}; shift;; --skip=*) skip=${1#*=};;
  --remove|remove) remove=1;; --status|status) kit status; exit 0;; --detect|--list|detect) print_detected; exit 0;;
  -h|--help) sed -n '2,9s/^# \{0,1\}//p' "$0"; exit 0;;
  *) if echo "$CHARS" | grep -qx -- "$1"; then char=$1; else echo "unknown option: $1 (try --help)"; exit 1; fi;; esac; shift; done
[ "$remove" = 0 ] || { kit remove; exit $?; }

active=$(kit active)
[ "$(echo "$CHARS" | wc -l)" = 1 ] && char=$CHARS
tty=0; [ -t 0 ] && [ -t 1 ] && tty=1

# --- 1. which character ---
if [ -z "$char" ]; then
  [ "$tty" = 1 ] || { echo "Which character? ./apply-everything.sh $(echo $CHARS | tr ' ' '|') [--yes]"; exit 1; }
  if has whiptail; then
    items=(); for c in $CHARS; do on=; if [ "$c" = "$active" ]; then on='  (on now)'; fi; items+=("$c" "$(about "$c")$on"); done
    [ -z "$active" ] || items+=(remove "Take $active off, back to your own desktop")
    char=$(whiptail --title "Interstellar" --notags --default-item "${active:-$(echo "$CHARS" | head -1)}" --menu \
      "Choose your character. The other one is removed completely first." 14 84 4 "${items[@]}" 3>&1 1>&2 2>&3) || { echo "Cancelled - nothing changed."; exit 0; }
  else
    echo "Choose your character:"; for c in $CHARS; do echo "  $c - $(about "$c")"; done; [ -z "$active" ] || echo "  remove - take $active off"
    read -rp "> " char; echo "$CHARS" | grep -qx -- "$char" || [ "$char" = remove ] || { echo "Cancelled - nothing changed."; exit 0; }
  fi
  [ "$char" != remove ] || { kit remove; exit $?; }
fi
T=${char^}; KIT=$(dir_of "$char")

# --- 2. what this machine has, and what to install of it ---
found=$(kit_found); print_detected "$found"
last=$(kit saved "$char" | tr ',' '\n')
if [ -n "$last" ]; then defaults=$(echo "$last" | grep -xF "$found" || true); else defaults=$found; fi
sel=$defaults
if [ "$mode" = only ]; then sel=$(echo "$only" | tr ',' '\n')
elif [ "$mode" = menu ] && [ "$tty" = 1 ] && has whiptail; then
  args=()
  for id in $found; do
    echo "$defaults" | grep -qx "$id" && on=ON || on=OFF
    args+=("$id" "$(printf '%-9s %s' "$(kit_field "$id" 2)" "$(kit_field "$id" 3)")" "$on")
  done
  n=$(echo "$found" | wc -l); [ "$n" -le 20 ] || n=20
  sel=$(whiptail --title "$T" --separate-output --checklist \
    "Only what was found on this machine is listed.\nspace = on/off, enter = install. What you leave off is removed if it was on." \
    $((n + 9)) 92 "$n" "${args[@]}" 3>&1 1>&2 2>&3) || { echo "Cancelled - nothing changed."; exit 0; }
elif [ "$mode" = menu ] && [ "$tty" = 1 ]; then
  while :; do
    i=0; echo; echo "Found on this machine (number = on/off, enter = install, q = quit):"
    for id in $found; do i=$((i+1)); echo "$sel" | grep -qx "$id" && m='[x]' || m='[ ]'; printf '  %2d %s %-11s %s\n' "$i" "$m" "$id" "$(kit_field "$id" 3)"; done
    read -rp "> " a; [ -n "$a" ] || break; [ "$a" != q ] || { echo "Cancelled - nothing changed."; exit 0; }
    for k in $a; do
      case $k in *[!0-9]*) continue;; esac
      id=$(echo "$found" | sed -n "${k}p"); [ -n "$id" ] || continue
      if echo "$sel" | grep -qx "$id"; then sel=$(echo "$sel" | grep -vx "$id" || true); else sel=$(printf '%s\n%s' "$sel" "$id"); fi
    done
  done
fi
for s in $(echo "$skip" | tr ',' ' '); do
  has_line "$(kit_ids)" "$s" || { echo "unknown part: $s"; exit 1; }
  sel=$(echo "$sel" | grep -vx -- "$s" || true)
done
bad=$(echo "$sel" | grep . | grep -vxF "$(kit_ids)" || true); [ -z "$bad" ] || { echo "unknown part(s): $bad   (the parts: $(kit_ids | paste -sd, -))"; exit 1; }
gone=$(echo "$sel" | grep . | grep -vxF "$found" || true); [ -z "$gone" ] || echo "Not on this machine, skipped: $(echo $gone)"
sel=$(echo "$sel" | grep . | grep -xF "$found" || true)
[ -n "$sel" ] || { echo "Nothing selected - nothing changed. (To take the character off: ./apply-everything.sh --remove)"; exit 0; }
export KIT_PARTS=$(echo "$sel" | paste -sd, -)
any() { for x in "$@"; do want "$x" && return 0; done; return 1; }
step() { echo; echo "════ $* ════"; }

# --- 3. everything of the last character goes away, then this one goes on ---
step "Clean start"
SH="$HOME/.local/share/character-kit"; mkdir -p "$SH" "$HOME/.local/bin"
# any other kit that keeps its notes here has to go first; its own saved copy knows how
other=$(python3 "$SH/kit.py" active 2>/dev/null || true)
if [ -n "$other" ] && ! has_line "$CHARS" "$other"; then
  echo "Another theme kit is on. Taking it off first:"
  python3 "$SH/kit.py" remove || { echo "It could not be removed completely (see above), so nothing was installed. Finish that, then run this again."; exit 1; }
fi
cp -f kit.py lib.sh undo-gdm.sh "$SH/"
kit begin "$char" "$KIT_PARTS"
echo; echo "Installing $T: ${KIT_PARTS//,/, }"
cd "$KIT"
if any wallpaper avatar desktop terminal kitty alacritty foot ghostty konsole xfceterm tmux p10k; then step "Desktop basics, terminal colors"; bash "core/apply-$char.sh"; fi
if any bash zsh fish ksh nushell; then step "$T in your shells"; bash core/apply-shells.sh; fi
if any fastfetch btop vim bat k9s vscode desktop chrome p10k; then step "Terminal apps"; bash "core/apply-$char-apps.sh"; fi
if want desktop; then step "Window theme"; bash ubuntu/apply-ubuntu-theme.sh; fi
if any dock texteditor firefox; then step "Dock, Text Editor, Firefox"; bash extras/apply-extras.sh; fi
if any icons cursor; then step "Icons and mouse cursor"; bash icons-cursor/apply-icons-cursor.sh; fi
if any sounds wallpapers effects; then
  step "Sounds, wallpapers, window motion"
  if want sounds; then bash desktop/apply-sounds.sh || echo "  sounds skipped"; fi
  # if no wallpaper can be downloaded, the generated one that slowly breathes instead
  if want wallpapers; then bash desktop/apply-wallpapers.sh || bash desktop/apply-wallpaper-anim.sh || echo "  wallpaper step skipped"; fi
  if want effects; then bash desktop/apply-windows.sh || echo "  window effects skipped"; fi
fi
if want appfiles; then step "Telegram / Obsidian theme files"; bash apps/apply-apps.sh || true; fi
if want gdm; then step "Login screen (asks for your password)"; sudo bash gdm/apply-gdm.sh || echo "  login screen not changed"; fi
kit finish "$char" "$KIT_PARTS"

step "Check"; bash "$char-audit.sh"; kit status | grep -A20 leftovers
echo; echo "Log out and back in once so the top bar, dock, cursor, window effects and login screen all switch over."
echo "Change your choice any time: ./apply-everything.sh   Take it off: ./apply-everything.sh --remove"
