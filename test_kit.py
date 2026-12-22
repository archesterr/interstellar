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


zsh = put(".zshrc", "[[ -r ~/.local/share/interstellar/interstellar.zsh ]] && source ~/.local/share/interstellar/interstellar.zsh\n"
          "alias interstellarx=ls\nexport A=1\n")
code = put(".config/Code/User/settings.json", '{\n  "workbench.colorTheme": "Interstellar",\n  "editor.fontSize": 14\n}\n')
k9s = put(".config/k9s/config.yaml", "k9s:\n  ui:\n    skin: interstellar\n    logoless: true\n")
vim = put(".vimrc", "set nu\ncolorscheme interstellar\n"); put(".vimrc.pre-interstellar", "colorscheme desert\n")
p10k = put(".p10k.zsh", "a='%F{#f0b54e}'; b='%F{#eeae40}'; mine='%F{#123456}'\n")
emacs = put(".config/interstellar/init.el", "mine\n"); put(".config/interstellar/off", "")          # another program's files in the same folder
timer = put(".config/systemd/user/interstellar-wallpaper.timer", ""); put(".local/share/interstellar/wallpapers/123-1920x1080.jpg", "x"); put(".local/share/interstellar/wallpapers/cat.jpg", "mine")
walls = put(".local/share/interstellar/wallpapers/9-1920x1080.jpg", "x"); other = put(".local/share/interstellar/profiles.el", "emacs")

ini = put(".config/gtk-3.0/settings.ini", "[Settings]\ngtk-cursor-theme-name=Interstellar-Cursor\na=1\n"); put(".config/gtk-3.0/settings.ini.pre-interstellar", "[Settings]\ngtk-cursor-theme-name=Yaru\n")

assert K.installed() == ["interstellar"]
K.begin("interstellar", "zsh")                                                    # from an older version: it goes, then comes back clean
assert zsh.read_text() == "alias interstellarx=ls\nexport A=1\n", zsh.read_text()
assert code.read_text() == '{\n  "editor.fontSize": 14\n}\n', code.read_text()
assert k9s.read_text() == "k9s:\n  ui:\n    logoless: true\n"
assert vim.read_text() == "set nu\ncolorscheme desert\n"                  # the real original
assert p10k.read_text() == "a='%76F'; b='%196F'; mine='%F{#123456}'\n"
assert not timer.exists() and not walls.exists()
assert (H / "Pictures/Interstellar wallpapers/cat.jpg").read_text() == "mine"
assert ini.read_text() == '[Settings]\ngtk-cursor-theme-name=Yaru\na=1\n'
assert not list(H.glob(".vimrc.pre-*")) and K.leftovers("interstellar") == []

vim.write_text("set nu\ncolorscheme interstellar\n"); K.finish("interstellar", "zsh"); put(".local/share/interstellar/wallpapers/9-1920x1080.jpg", "x")
K.begin("interstellar", "zsh"); assert walls.exists() and vim.read_text() == "set nu\ncolorscheme desert\n"      # the same character again: downloads stay
assert K.remove() == 0
assert vim.read_text() == "set nu\ncolorscheme desert\n" and not walls.exists() and emacs.exists() and other.exists() and K.installed() == []

# other terminals: one line in your config, gone without a trace afterwards
kitty, ala, rc = put(".config/kitty/kitty.conf", "font_size 12\n"), put(".config/alacritty/alacritty.toml", "[general]\nlive_config_reload = true\n"), put(".config/konsolerc", "[Desktop Entry]\nDefaultProfile=Mine.profile\n\n[X]\na=1\n")
before = [f.read_text() for f in (kitty, ala, rc)]; K.begin("interstellar", "kitty,alacritty,foot,ghostty,konsole"); os.environ["KIT_PARTS"] = "kitty,alacritty,foot,ghostty,konsole"
K.terminals("interstellar", "#000000", "#ffffff", "#ff0000", " ".join(["#123456"] * 16)); K.finish("interstellar", "kitty")
assert "include " in kitty.read_text() and ala.read_text().startswith("[general]\nimport = [") and "DefaultProfile=Interstellar.profile" in rc.read_text()
try: import tomllib; tomllib.loads(ala.read_text())
except ImportError: pass
assert K.remove() == 0 and [f.read_text() for f in (kitty, ala, rc)] == before, [f.read_text() for f in (kitty, ala, rc)]
assert not (H / ".config/foot/foot.ini").exists() and not (H / ".config/ghostty/config").exists() and not (H / ".local/share/konsole/Interstellar.profile").exists()

# every character: its settings are recognised as ours, and it goes off without a trace
for k, T in K.KITS.items():
    assert K.mine(f"'{T}'") and K.mine(f"'{T}-Icons'") and not K.mine(f"my-{k}-things")
    rcf = put(".bashrc", f"[ -r ~/.local/share/{k}/{k}.bash ] && . ~/.local/share/{k}/{k}.bash\nalias x='echo {k}'\n"); put(f".local/share/{k}/{k}", "x")
    for c in K.CMDS[k]: (H / ".local/bin").mkdir(exist_ok=True); (H / ".local/bin" / c).symlink_to(H / f".local/share/{k}/{k}")
    own = put(".local/bin/" + K.CMDS[k][0] + "-mine", "mine")
    K.begin(k, "bash"); assert rcf.read_text() == f"alias x='echo {k}'\n" and own.exists() and not any((H / ".local/bin" / c).is_symlink() for c in K.CMDS[k]), k
    K.finish(k, "bash"); assert K.installed() == [k]; assert K.remove() == 0 and K.installed() == []

code.write_text('{ "a": 1, "workbench.colorTheme": "Interstellar" }'); K.restore_apps({"apps": {}}); assert code.read_text() == '{ "a": 1 }', code.read_text()
print("ok")
