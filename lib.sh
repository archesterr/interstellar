# Shared by the install scripts: what this machine has, and which parts to install.
# KIT_PARTS (comma list) is set by apply-everything.sh; a script run on its own installs everything it covers.
want() { [ -z "${KIT_PARTS+x}" ] && return 0; case ",$KIT_PARTS," in *",$1,"*) return 0;; esac; return 1; }
has() { command -v "$1" >/dev/null 2>&1; }
# a desktop app however it was installed: command, .deb, snap, flatpak or a launcher of your own
app() {
  has "$1" && return 0
  ls /usr/share/applications /var/lib/snapd/desktop/applications /var/lib/flatpak/exports/share/applications \
     "$HOME/.local/share/flatpak/exports/share/applications" "$HOME/.local/share/applications" 2>/dev/null | grep -qi -- "$1"
}
gnome_ok() { local v; v=$(gnome-shell --version 2>/dev/null | grep -oE '[0-9]+' | head -1 || true); [ -n "$v" ] && [ "$v" -ge 42 ]; }

# id | group | what it does | offered only when this is true on your machine
KIT_COMPONENTS='
wallpaper|Desktop|Wallpaper + lock screen|gnome_ok
wallpapers|Desktop|Random wallpapers fitted to your monitors (downloads ~10)|gnome_ok
avatar|Desktop|Profile picture|gnome_ok
desktop|Desktop|Window theme, top bar, menus, dark mode|gnome_ok
icons|Desktop|Icons|gnome_ok
cursor|Desktop|Mouse cursor|gnome_ok
sounds|Desktop|Sound theme|gnome_ok
effects|Desktop|Window open/close effects (installs Burn My Windows)|gnome_ok
dock|Desktop|Dock colors|gnome_ok && gsettings list-schemas | grep -q dash-to-dock
gdm|Desktop|Login screen (asks for your password)|gnome_ok && update-alternatives --query gdm-theme.gresource
terminal|Terminal|Terminal colors (GNOME Terminal / Ptyxis)|has gnome-terminal || has ptyxis
bash|Terminal|bash: banner, command, reactions, colors, prompt|has bash
zsh|Terminal|zsh: banner, command, reactions, colors|has zsh
fish|Terminal|fish: banner, command, reactions, colors|has fish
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
  local ubu gnv g="no GNOME"
  ubu=$(. /etc/os-release 2>/dev/null; echo "${VERSION_ID:-?}")
  gnv=$(gnome-shell --version 2>/dev/null | grep -oE '[0-9]+' | head -1 || true); [ -n "$gnv" ] && g="GNOME $gnv"
  echo "Ubuntu $ubu, $g, ${XDG_SESSION_TYPE:-unknown} session, Python $(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null || echo '?')"
}
