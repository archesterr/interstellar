#!/usr/bin/env python3
"""Checks kit.py on a throwaway home: a character goes off without a trace, and what is yours stays. python3 test_kit.py"""
import os, tempfile
from pathlib import Path
tmp = tempfile.TemporaryDirectory(); H = Path(tmp.name)
os.environ.update(HOME=str(H), XDG_CONFIG_HOME=str(H / ".config"), XDG_CACHE_HOME=str(H / ".cache"))
(H / "bin").mkdir(); os.environ["XDG_CURRENT_DESKTOP"] = "sway"; os.environ["PATH"] = f"{H}/bin:/usr/bin:/bin"
for n in "gsettings gnome-shell xfconf-query xfce4-terminal kitty alacritty konsole gnome-extensions systemctl busctl code sudo update-alternatives dconf gnome-terminal ptyxis pgrep".split():   # never touch the real desktop
    p = H / "bin" / n; p.write_text("#!/bin/sh\nexit 1\n"); p.chmod(0o755)
import kit as K


def put(p, t): p = H / p; p.parent.mkdir(parents=True, exist_ok=True); p.write_text(t); return p


zsh = put(".zshrc", "[[ -r ~/.local/share/doom/doom.zsh ]] && source ~/.local/share/doom/doom.zsh\n"
          "# paused by doom-ubuntu: [[ -r ~/.local/share/stark/stark.zsh ]] && source ~/.local/share/stark/stark.zsh\nalias doomed=ls\nexport A=1\n")
code = put(".config/Code/User/settings.json", '{\n  "workbench.colorTheme": "Doom",\n  "editor.fontSize": 14\n}\n')
k9s = put(".config/k9s/config.yaml", "k9s:\n  ui:\n    skin: doom\n    logoless: true\n")
vim = put(".vimrc", "set nu\ncolorscheme doom\n"); put(".vimrc.pre-doom", "set nu\ncolorscheme stark\n"); put(".vimrc.pre-stark", "colorscheme desert\n")
p10k = put(".p10k.zsh", "a='%F{#6fcf97}'; b='%F{#4ee08f}'; mine='%F{#123456}'\n")
emacs = put(".config/doom/init.el", "(doom! )\n"); put(".config/doom/off", "")          # Doom Emacs shares this folder
timer = put(".config/systemd/user/stark-wallpaper.timer", ""); put(".local/share/stark/wallpapers/123-1920x1080.jpg", "x"); put(".local/share/stark/wallpapers/cat.jpg", "mine")
walls = put(".local/share/doom/wallpapers/9-1920x1080.jpg", "x"); other = put(".local/share/doom/profiles.el", "emacs")

ini = put(".config/gtk-3.0/settings.ini", "[Settings]\ngtk-cursor-theme-name=Doom-Cursor\na=1\n"); put(".config/gtk-3.0/settings.ini.pre-doom", "[Settings]\ngtk-cursor-theme-name=Yaru\n")

assert K.installed() == ["doom", "stark"]
K.begin("doom", "zsh")                                                    # from the older kits: both go, Doom comes back clean
assert zsh.read_text() == "alias doomed=ls\nexport A=1\n", zsh.read_text()
assert code.read_text() == '{\n  "editor.fontSize": 14\n}\n', code.read_text()
assert k9s.read_text() == "k9s:\n  ui:\n    logoless: true\n"
assert vim.read_text() == "set nu\ncolorscheme desert\n"                  # the real original, not the other character's
assert p10k.read_text() == "a='%76F'; b='%196F'; mine='%F{#123456}'\n"
assert not timer.exists() and not (H / ".local/share/stark").exists() and not walls.exists()
assert (H / "Pictures/Stark wallpapers/cat.jpg").read_text() == "mine"
assert ini.read_text() == '[Settings]\ngtk-cursor-theme-name=Yaru\na=1\n'
assert not list(H.glob(".vimrc.pre-*")) and K.leftovers("doom") == []

vim.write_text("set nu\ncolorscheme doom\n"); K.finish("doom", "zsh"); put(".local/share/doom/wallpapers/9-1920x1080.jpg", "x")
K.begin("doom", "zsh"); assert walls.exists() and vim.read_text() == "set nu\ncolorscheme desert\n"      # the same character again: downloads stay
assert K.remove() == 0
assert vim.read_text() == "set nu\ncolorscheme desert\n" and not walls.exists() and emacs.exists() and other.exists() and K.installed() == []

# other terminals: one line in your config, gone without a trace afterwards
kitty, ala, rc = put(".config/kitty/kitty.conf", "font_size 12\n"), put(".config/alacritty/alacritty.toml", "[general]\nlive_config_reload = true\n"), put(".config/konsolerc", "[Desktop Entry]\nDefaultProfile=Mine.profile\n\n[X]\na=1\n")
before = [f.read_text() for f in (kitty, ala, rc)]; K.begin("stark", "kitty,alacritty,foot,ghostty,konsole"); os.environ["KIT_PARTS"] = "kitty,alacritty,foot,ghostty,konsole"
K.terminals("stark", "#000000", "#ffffff", "#ff0000", " ".join(["#123456"] * 16)); K.finish("stark", "kitty")
assert "include " in kitty.read_text() and ala.read_text().startswith("[general]\nimport = [") and "DefaultProfile=Stark.profile" in rc.read_text()
try: import tomllib; tomllib.loads(ala.read_text())
except ImportError: pass
assert K.remove() == 0 and [f.read_text() for f in (kitty, ala, rc)] == before, [f.read_text() for f in (kitty, ala, rc)]
assert not (H / ".config/foot/foot.ini").exists() and not (H / ".config/ghostty/config").exists() and not (H / ".local/share/konsole/Stark.profile").exists()

code.write_text('{ "a": 1, "workbench.colorTheme": "Stark" }'); K.restore_apps({"apps": {}}); assert code.read_text() == '{ "a": 1 }', code.read_text()
print("ok")
