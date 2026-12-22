#!/usr/bin/env bash
# Checks every Interstellar customization and reports what is / isn't applied. Changes nothing.
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
INTERSTELLAR="$HOME/.local/share/interstellar"
ok=0; bad=0
. "$HOME/.local/share/character-kit/lib.sh"
[ -n "${KIT_PARTS+x}" ] || KIT_PARTS=$(python3 "$HOME/.local/share/character-kit/kit.py" saved interstellar)
any() { for x in "$@"; do want "$x" && return 0; done; return 1; }
G=$'\e[38;2;238;174;64m'; D=$'\e[38;2;66;81;107m'; R=$'\e[0m'
pass() { printf '  %s✓%s %s\n' "$G" "$R" "$1"; ok=$((ok+1)); }
fail() { printf '  %s✗ %s%s  -> %s\n' "$D" "$1" "$R" "$2"; bad=$((bad+1)); }
check() { if eval "$2" >/dev/null 2>&1; then pass "$1"; else fail "$1" "$3"; fi; }
gs() { gsettings get "$@" 2>/dev/null; }

echo "${G}━━ DESKTOP ━━${R}"
any wallpaper wallpapers && check "Wallpaper"                 "gs org.gnome.desktop.background picture-uri | grep -qE \"interstellar-wallpaper|interstellar-breathe|/interstellar/current/\""      "./apply-everything.sh"
any wallpaper wallpapers && check "Wallpaper (dark mode)"     "gs org.gnome.desktop.background picture-uri-dark | grep -qE \"interstellar-wallpaper|interstellar-breathe|/interstellar/current/\"" "./apply-everything.sh"
any wallpaper wallpapers && check "Lock screen"               "gs org.gnome.desktop.screensaver picture-uri | grep -qE \"interstellar-wallpaper|/interstellar/current/\""     "./apply-everything.sh"
want desktop && check "Dark mode"                 "gs org.gnome.desktop.interface color-scheme | grep -q prefer-dark"          "./apply-everything.sh"
want desktop && check "Window theme = Interstellar"       "gs org.gnome.desktop.interface gtk-theme | grep -qx \"'Interstellar'\""            "./apply-everything.sh"
want desktop && check "Interstellar theme files"          "[ -f $HOME/.themes/Interstellar/gtk-3.0/gtk.css ]"                                  "./apply-everything.sh"
gnome && want desktop && check "Top bar / menus = Interstellar"    "gs org.gnome.shell.extensions.user-theme name | grep -qx \"'Interstellar'\""       "./apply-everything.sh"
gnome && want desktop && check "User Themes extension on"  "gnome-extensions list --enabled | grep -q user-theme"                       "gnome-extensions enable user-theme@gnome-shell-extensions.gcampax.github.com"
want desktop && check "GNOME apps (libadwaita)"   "grep -q INTERSTELLAR-THEME-START $CFG/gtk-4.0/gtk.css"                              "./apply-everything.sh"
want icons && check "Icons (Interstellar-Icons)"        "gs org.gnome.desktop.interface icon-theme | grep -qx \"'Interstellar-Icons'\" && [ -f $HOME/.local/share/icons/Interstellar-Icons/index.theme ]" "./apply-everything.sh"
want cursor && check "Mouse cursor (Interstellar-Cursor)" "gs org.gnome.desktop.interface cursor-theme | grep -qx \"'Interstellar-Cursor'\" && [ -f $HOME/.local/share/icons/Interstellar-Cursor/cursors/left_ptr ]" "./apply-everything.sh"
want sounds && check "Sounds (Interstellar theme)"        "gs org.gnome.desktop.sound theme-name | grep -qx \"'Interstellar'\" && [ -f $HOME/.local/share/sounds/Interstellar/stereo/bell.oga ]" "./apply-everything.sh"
gnome && want wallpapers && check "Animated wallpaper (rotating or breathing)" "gs org.gnome.desktop.background picture-uri | grep -qE \"interstellar-breathe|/interstellar/current/\""  "tars wallpaper fetch"
want wallpapers && check "Wallpapers fitted + rotating" "[ -n \"\$(ls -A $INTERSTELLAR/wallpapers 2>/dev/null)\" ] && systemctl --user is-enabled interstellar-wallpaper.timer" "tars wallpaper fetch && tars wallpaper on  (needs internet)"
want cursor && check "Cursor forced everywhere"    "grep -q Interstellar-Cursor $HOME/.config/environment.d/50-interstellar-cursor.conf" "./apply-everything.sh"
on kde && any effects && check "Window motion (KDE)" "[ -d $HOME/.local/share/kwin/effects ] && ls $HOME/.local/share/kwin/effects | grep -q kwin" "./apply-everything.sh"
gnome && want effects && check "Window motion: installed for this GNOME" "[ -f $CFG/burn-my-windows/profiles/interstellar.conf ] && python3 $HOME/.local/share/character-kit/kit.py effects-fit" "./apply-everything.sh"
gnome && want effects && check "Window motion: running" "gnome-extensions info burn-my-windows@schneegans.github.com | grep -qE 'State: (ACTIVE|ENABLED)'" "log out and back in once (GNOME loads new extensions only at login)"
want dock && check "Dock colors"               "gs org.gnome.shell.extensions.dash-to-dock background-color | grep -qi 08090c" "./apply-everything.sh"
want avatar && check "Profile picture"           "busctl get-property org.freedesktop.Accounts /org/freedesktop/Accounts/User$(id -u) org.freedesktop.Accounts.User IconFile | grep -q . && cmp -s \$(busctl get-property org.freedesktop.Accounts /org/freedesktop/Accounts/User$(id -u) org.freedesktop.Accounts.User IconFile | cut -d'\"' -f2) $INTERSTELLAR/interstellar-avatar.png" "Settings > System > Users > pick $INTERSTELLAR/interstellar-avatar.png"
want gdm && check "Login screen (GDM)"        "readlink -f /usr/share/gnome-shell/gdm-theme.gresource | grep -q /Interstellar/"    "./apply-everything.sh   (needs your password)"

echo "${G}━━ TERMINAL ━━${R}"
if want terminal && command -v gnome-terminal >/dev/null; then
  for u in $(gs org.gnome.Terminal.ProfilesList list | tr -d "[]',"); do
    n=$(gs "org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$u/" visible-name)
    check "Terminal profile $n palette" "gs org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$u/ palette | grep -qE \"'#0b1018', ?'#c8561a'\"" "./apply-everything.sh"
  done
fi
any bash zsh fish && check "tars command"     "[ -x $INTERSTELLAR/interstellar ] && $INTERSTELLAR/interstellar quip"           "./apply-everything.sh"
want zsh && has zsh && check "zsh: Interstellar (first line of .zshrc)" "head -1 $HOME/.zshrc | grep -q interstellar/interstellar.zsh" "./apply-everything.sh"
want bash && check "bash: Interstellar in .bashrc"  "grep -q interstellar/interstellar.bash $HOME/.bashrc"            "./apply-everything.sh"
want fish && has fish && check "fish: Interstellar in conf.d" "[ -f $CFG/fish/conf.d/interstellar.fish ]"     "./apply-everything.sh"
want p10k && check "Prompt colors (p10k)"      "grep -q p10k-interstellar.zsh $HOME/.zshrc"                                         "./apply-everything.sh"
want tmux && check "tmux"                      "grep -q interstellar.tmux $HOME/.tmux.conf"                                         "./apply-everything.sh"
want fastfetch && check "fastfetch config"          "[ -f $CFG/fastfetch/interstellar.jsonc ]"                                           "./apply-everything.sh"

echo "${G}━━ APPS ━━${R}"
want btop && command -v btop >/dev/null && check "btop"  "grep -q '^color_theme = \"interstellar\"' $CFG/btop/btop.conf"            "./apply-everything.sh"
want vim && command -v vim  >/dev/null && check "vim"   "grep -q '^\s*colorscheme interstellar' $HOME/.vimrc"                       "./apply-everything.sh"
want bat && { has bat || has batcat; } && check "bat"   "grep -q -- '--theme=ansi' \$(\$(command -v bat || command -v batcat) --config-file)"                  "./apply-everything.sh"
want k9s && command -v k9s  >/dev/null && check "k9s"   "grep -q 'skin: interstellar' $CFG/k9s/config.yaml"                         "./apply-everything.sh"
if want vscode && command -v code >/dev/null; then
  check "VS Code theme installed" "code --list-extensions | grep -qi interstellar-theme"                               "./apply-everything.sh"
  check "VS Code theme active"    "grep -q '\"workbench.colorTheme\": *\"Interstellar\"' $CFG/Code/User/settings.json" "./apply-everything.sh"
fi
want texteditor && command -v gnome-text-editor >/dev/null && check "Text Editor code colors" "gs org.gnome.TextEditor style-scheme | grep -q interstellar" "./apply-everything.sh"
ff=$(ls -d $HOME/snap/firefox/common/.mozilla/firefox/*/chrome/userChrome.css $HOME/.mozilla/firefox/*/chrome/userChrome.css 2>/dev/null | head -1)
want firefox && command -v firefox >/dev/null && check "Firefox" "[ -n '$ff' ] && grep -q INTERSTELLAR-THEME '$ff'" "./apply-everything.sh"
if want chrome && command -v google-chrome >/dev/null; then
  for p in "$CFG"/google-chrome/Default "$CFG"/google-chrome/Profile*; do
    [ -f "$p/Preferences" ] || continue
    check "Chrome $(basename "$p")" "grep -qs 'interstellar/chrome-theme' '$p/Preferences' '$p/Secure Preferences'" "chrome://extensions > Developer mode > Load unpacked > $INTERSTELLAR/chrome-theme"
  done
fi

echo
printf '%s%d Interstellar%s, %d not yet\n' "$G" "$ok" "$R" "$bad"
