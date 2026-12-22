# shellcheck shell=bash
# Shared by the install scripts: what this machine has, and which parts to install.
# KIT_PARTS (comma list) is set by apply-everything.sh; a script run on its own installs everything it covers.
KIT_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
want() { [ -z "${KIT_PARTS+x}" ] && return 0; case ",$KIT_PARTS," in *",$1,"*) return 0;; esac; return 1; }
has() { command -v "$1" >/dev/null 2>&1; }
# a desktop app however it was installed: command, .deb, snap, flatpak or a launcher of your own
app() {
  has "$1" && return 0
  [ -n "$(ls /usr/share/applications /var/lib/snapd/desktop/applications /var/lib/flatpak/exports/share/applications \
     "$HOME/.local/share/flatpak/exports/share/applications" "$HOME/.local/share/applications" 2>/dev/null | grep -i -- "$1")" ]
}
gnome_ok() { local v; v=$(gnome-shell --version 2>/dev/null | grep -oE '[0-9]+' | head -1 || true); [ -n "$v" ] && [ "$v" -ge 42 ]; }

# gnome, kde, xfce, cinnamon, mate or other. The session says so; without one (ssh, text console) what is installed decides.
desktop() {
  local x d; x=$(printf %s "${XDG_CURRENT_DESKTOP:-}" | tr '[:upper:]' '[:lower:]')
  for d in cinnamon kde xfce mate gnome; do case $x in *$d*) echo "$d"; return;; esac; done
  case $x in ""|ubuntu) ;; *) echo other; return;; esac
  if has gnome-shell; then echo gnome; elif has plasmashell; then echo kde; elif has cinnamon; then echo cinnamon; elif has xfce4-session; then echo xfce; elif has mate-session; then echo mate; else echo other; fi
}
DESK=$(desktop)
gnome() { [ "$DESK" = gnome ] && gnome_ok; }
on() { local d; for d in "$@"; do [ "$d" = "$DESK" ] && return 0; done; return 1; }
# GNOME's settings don't exist everywhere: elsewhere a missing one is fine, on GNOME it is an error
gsettings() { if gnome_ok; then command gsettings "$@"; else command gsettings "$@" 2>/dev/null || [ "$1" = set ]; fi; }
# Whole output first, then compare: "gsettings ... | grep -q" under pipefail fails now and then, when grep leaves early (SIGPIPE)
has_line() { case $'\n'"$1"$'\n' in *$'\n'"$2"$'\n'*) return 0;; esac; return 1; }
has_key() { has_line "$(command gsettings list-keys "$1" 2>/dev/null)" "$2"; }
has_schema() { has_line "$(command gsettings list-schemas 2>/dev/null)" "$1"; }
BMW='burn-my-windows@schneegans.github.com'
motion_on() { case $(gnome-extensions info "$BMW" 2>/dev/null) in *"State: ACTIVE"*|*"State: ENABLED"*) return 0;; esac; return 1; }
# how to install a package here, whatever the distribution: how chafa
how() {
  local p=$1
  if has apt-get; then echo "sudo apt install $p"; return; fi
  case $p in python3-pil) if has pacman; then p=python-pillow; elif has apk; then p=py3-pillow; elif has zypper; then p=python3-Pillow; else p=python3-pillow; fi;;
    gnome-shell-extensions) ! has dnf || p=gnome-shell-extension-user-theme;; esac
  if has dnf; then echo "sudo dnf install $p"; elif has pacman; then echo "sudo pacman -S $p"; elif has zypper; then echo "sudo zypper install $p"
  elif has apk; then echo "sudo apk add $p"; elif has xbps-install; then echo "sudo xbps-install $p"; elif has emerge; then echo "sudo emerge $p"; else echo "install the package $p"; fi
}

# id | group | what it does | offered only when this is true on your machine
KIT_COMPONENTS='
wallpaper|Desktop|Wallpaper + lock screen|gnome || on kde xfce cinnamon mate
wallpapers|Desktop|Random wallpapers fitted to your monitors (downloads ~10)|gnome || on kde xfce cinnamon mate
avatar|Desktop|Profile picture|gnome
desktop|Desktop|Window theme, menus, dark mode (GNOME: top bar too)|gnome || on kde || { ! on gnome && has gsettings; }
icons|Desktop|Icons|gnome || on kde || { ! on gnome && has gsettings; }
cursor|Desktop|Mouse cursor|gnome || on kde || { ! on gnome && has gsettings; }
sounds|Desktop|Sound theme|gnome || on xfce cinnamon mate
effects|Desktop|Motion: windows open and close with an effect|gnome || on kde
dock|Desktop|Dock colors|gnome && has_schema org.gnome.shell.extensions.dash-to-dock
gdm|Desktop|Login screen (asks for your password)|gnome && update-alternatives --query gdm-theme.gresource
terminal|Terminal|GNOME Terminal / Ptyxis colors|has gnome-terminal || has ptyxis
kitty|Terminal|kitty colors|has kitty
alacritty|Terminal|Alacritty colors|has alacritty
foot|Terminal|foot colors|has foot
ghostty|Terminal|Ghostty colors|has ghostty
konsole|Terminal|Konsole colors|has konsole
xfceterm|Terminal|Xfce Terminal colors|has xfce4-terminal
bash|Terminal|bash: banner, command, reactions, motion, colors, prompt|has bash
zsh|Terminal|zsh: banner, command, reactions, motion, colors|has zsh
fish|Terminal|fish: banner, command, reactions, motion, colors|has fish
ksh|Terminal|ksh / mksh: banner, command, motion, colors|has ksh || has mksh
nushell|Terminal|Nushell: banner, command, colors|has nu
p10k|Terminal|Powerlevel10k prompt colors|has zsh && [ -f "$HOME/.p10k.zsh" ]
tmux|Terminal|tmux status bar|has tmux
fastfetch|Terminal|fastfetch config|has fastfetch
btop|Apps|btop|has btop
vim|Apps|vim colors|has vim
bat|Apps|bat|has bat || has batcat
k9s|Apps|k9s skin|has k9s
vscode|Apps|VS Code theme|has code
texteditor|Apps|GNOME Text Editor / gedit colors|has gnome-text-editor || has gedit
firefox|Apps|Firefox|has firefox
chrome|Apps|Chrome theme (one manual step)|has google-chrome || has google-chrome-stable
appfiles|Apps|Telegram / Obsidian theme files|app telegram || app obsidian
'
kit_ids() { printf '%s\n' "$KIT_COMPONENTS" | awk -F'|' 'NF>3{print $1}'; }
# the parts whose app or tool is on this machine
kit_found() {
  local rest id cond
  while IFS= read -r rest; do
    [ -n "$rest" ] || continue
    id=${rest%%|*}; cond=${rest#*|*|*|}                    # the condition may hold | itself
    if (eval "$cond") >/dev/null 2>&1; then echo "$id"; fi
  done <<< "$KIT_COMPONENTS"
}
kit_field() { printf '%s\n' "$KIT_COMPONENTS" | awk -F'|' -v i="$1" -v n="$2" '$1==i{print $n}'; }
print_detected() {   # $1: the found ids (one per line), if already known
  local found=${1:-$(kit_found)} g id y n
  echo "This machine: $(sys_info)"
  for g in Desktop Terminal Apps; do
    y=; n=
    for id in $(kit_ids); do
      [ "$(kit_field "$id" 2)" = "$g" ] || continue
      if echo "$found" | grep -qx "$id"; then y="$y $id"; else n="$n $id"; fi
    done
    printf '  %-9s found:%s%s\n' "$g" "${y:- nothing}" "${n:+   |   not here:$n}"
  done
}

sys_info() {
  local os v="$DESK desktop"
  os=$(. /etc/os-release 2>/dev/null; echo "${NAME:-Linux} ${VERSION_ID:-}")
  [ "$DESK" = gnome ] && v="GNOME $(gnome-shell --version 2>/dev/null | grep -oE '[0-9]+' | head -1 || true)"
  echo "$os, $v, ${XDG_SESSION_TYPE:-unknown} session, Python $(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null || echo '?')"
}

# the window motion part of every "doctor": says which of the usual causes it is
motion_doctor() {   # $1: how to install it again
  if on kde; then ls "$HOME/.local/share/kwin/effects" 2>/dev/null | grep '^kwin' | sed 's/^/  effect installed: /'; echo "  on or off: System Settings > Window Management > Desktop Effects"; return; fi
  gnome || { echo "  window motion needs GNOME 42+ or KDE Plasma. Opening and closing motion inside the terminal works everywhere."; return; }
  local K="$HOME/.local/share/character-kit/kit.py"
  t "effects installed, and made for this GNOME"  "python3 '$K' effects-fit" "$1"
  t "not on GNOME's disabled list"     "! gsettings get org.gnome.shell disabled-extensions | grep -q $BMW" "python3 $K ext-on $BMW"
  t "switched on in your settings"     "gsettings get org.gnome.shell enabled-extensions | grep -q $BMW"    "python3 $K ext-on $BMW"
  t "extensions are allowed at all"    "! gsettings get org.gnome.shell disable-user-extensions | grep -q true" "gsettings set org.gnome.shell disable-user-extensions false"
  t "a character's effect is chosen"   "ls '${XDG_CONFIG_HOME:-$HOME/.config}/burn-my-windows/profiles' | grep -qE '^(doom|stark|interstellar)[.]conf'" "$1"
  t "running in this session"          "motion_on" "log out and back in once (GNOME loads new extensions only at login)"
}
