#!/usr/bin/env bash
# tars doctor: checks the terminal banner, the interstellar command, the cursor and the wallpaper, and says how to fix what's wrong.
INTERSTELLAR="$HOME/.local/share/interstellar"; Z="$HOME/.zshrc"; ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
ok()  { printf '  \e[38;2;238;174;64m✓\e[0m %s\n' "$1"; }
bad() { printf '  \e[38;2;66;81;107m✗ %s\e[0m\n      -> %s\n' "$1" "$2"; }
t()   { if eval "$2" >/dev/null 2>&1; then ok "$1"; else bad "$1" "$3"; fi; }

echo "━━ THIS MACHINE ━━"
. "$(dirname "$(readlink -f "$0")")/lib.sh" 2>/dev/null || . "$INTERSTELLAR/rollback/lib.sh" 2>/dev/null
command -v sys_info >/dev/null && echo "  $(sys_info)"

echo "━━ TERMINAL ━━"
sh=$(basename "$(getent passwd "$USER" | cut -d: -f7)")
echo "  your login shell: $sh"
t "tars command installed"           "[ -x $INTERSTELLAR/interstellar ] && $INTERSTELLAR/interstellar quip"            "run ./apply-everything.sh again (pick your shell in the menu)"
t "tars on your PATH (for other shells)" "command -v tars || [ -x $HOME/.local/bin/tars ]" "log out and in once (Ubuntu adds ~/.local/bin to PATH at login)"
if command -v zsh >/dev/null; then
  t "zsh: Interstellar loads first in ~/.zshrc" "head -1 $Z 2>/dev/null | grep -q interstellar/interstellar.zsh"   "./apply-everything.sh --only zsh"
fi
t "bash: Interstellar in ~/.bashrc"          "grep -q interstellar/interstellar.bash $HOME/.bashrc"              "./apply-everything.sh --only bash"
if command -v fish >/dev/null; then
  t "fish: Interstellar in conf.d"           "[ -f \${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/interstellar.fish ]" "./apply-everything.sh --only fish"
fi
t "interstellar not turned off"              "[ ! -f \${XDG_CONFIG_HOME:-$HOME/.config}/interstellar/off ]" "tars on"

echo "━━ CURSOR ━━"
cur=$(gsettings get org.gnome.desktop.interface cursor-theme 2>/dev/null | tr -d "'")
t "cursor theme set to Interstellar-Cursor (is: ${cur:-?})" "[ \"$cur\" = Interstellar-Cursor ]"            "gsettings set org.gnome.desktop.interface cursor-theme Interstellar-Cursor"
t "cursor files installed"           "[ -f $ICONS/Interstellar-Cursor/cursors/left_ptr ]"      "run icons-cursor/apply-icons-cursor.sh"
t "no other cursor forced by the environment" "[ -z \"\${XCURSOR_THEME:-}\" ] || [ \"\${XCURSOR_THEME:-}\" = Interstellar-Cursor ]" "XCURSOR_THEME=\$XCURSOR_THEME is set in this session: log out and in (the installer wrote ~/.config/environment.d/50-interstellar-cursor.conf)"
t "GTK settings.ini agree"           "! grep -hs '^gtk-cursor-theme-name=' ~/.config/gtk-3.0/settings.ini ~/.config/gtk-4.0/settings.ini | grep -qv Interstellar-Cursor" "run icons-cursor/apply-icons-cursor.sh"
echo "  session: ${XDG_SESSION_TYPE:-unknown}. Some apps only pick up a new cursor after you log out and back in."

echo "━━ WINDOW EFFECTS ━━"
BMW=burn-my-windows@schneegans.github.com
t "Burn My Windows installed"        "[ -d $HOME/.local/share/gnome-shell/extensions/$BMW ] || [ -d /usr/share/gnome-shell/extensions/$BMW ]" "bash desktop/apply-windows.sh   (needs internet)"
t "enabled in your settings"         "gsettings get org.gnome.shell enabled-extensions | grep -q $BMW" "gnome-extensions enable $BMW"
t "running in this session"          "gnome-extensions info $BMW 2>/dev/null | grep -qiE 'state: *(active|enabled)'" "log out and back in once (Wayland only loads new extensions at login)"
t "user extensions allowed"          "[ \"\$(gsettings get org.gnome.shell disable-user-extensions)\" = false ]" "gsettings set org.gnome.shell disable-user-extensions false"
t "animations on"                    "[ \"\$(gsettings get org.gnome.desktop.interface enable-animations)\" = true ]" "gsettings set org.gnome.desktop.interface enable-animations true"
t "Interstellar effect profile"             "[ -f \${XDG_CONFIG_HOME:-$HOME/.config}/burn-my-windows/profiles/interstellar.conf ]" "bash desktop/apply-windows.sh"

echo "━━ WALLPAPER ━━"
t "wallpapers downloaded"            "[ -n \"\$(ls -A $INTERSTELLAR/wallpapers 2>/dev/null)\" ]" "tars wallpaper fetch"
t "rotation timer"                   "systemctl --user is-enabled interstellar-wallpaper.timer" "tars wallpaper on"
[ -x "$INTERSTELLAR/interstellar-wallpaper" ] && "$INTERSTELLAR/interstellar-wallpaper" status | sed 's/^/  /'
