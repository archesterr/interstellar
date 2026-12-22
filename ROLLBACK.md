# Switch, change, remove

There is one tool for all of it: `./apply-everything.sh`. Every run takes the installed character off completely first, then installs exactly what you picked. Nothing of the last character stays: no settings, theme files, wallpapers, background timers or shell lines.

| I want... | Run |
|---|---|
| see which character is on, and any leftovers | `./apply-everything.sh --status` |
| change the parts | `./apply-everything.sh` and tick or untick them. What you untick is removed |
| everything gone | `./apply-everything.sh --remove` |
| the same without this folder | `python3 ~/.local/share/character-kit/kit.py remove` |

## What "back" means

Before the first install, your settings are written down in `~/.local/share/character-kit/state.json`, and `--remove` puts them back. In your own files (`.zshrc`, `.bashrc`, `.vimrc`, k9s, btop, VS Code...) only the kit's lines are taken out, so edits you made since stay. A setting you changed yourself after installing is left as you set it.

If a character was installed by the older, separate repos, their notes are used when they are reliable. Otherwise that setting goes back to Ubuntu's default.

- Downloaded wallpapers of the removed character are deleted. Pictures you added yourself move to `~/Pictures/<Character> wallpapers`.
- Chrome, Telegram and Obsidian themes are switched back inside those apps.
- Before each run your config files and desktop settings are saved in `~/.local/share/character-kit/backup/` (the 5 newest). They can hold private settings, so don't share them.

## Emergencies

**Terminal won't start properly**: press Ctrl+Alt+F3, log in and run `python3 ~/.local/share/character-kit/kit.py remove`. To get the saved copies: `mkdir /tmp/old && tar -xzf ~/.local/share/character-kit/backup/<date>.tar.gz -C /tmp/old`.

**Blank top bar or no dock after login**: Ctrl+Alt+F3, log in, then:

```
gsettings set org.gnome.shell.extensions.user-theme name ''
gsettings reset org.gnome.desktop.interface gtk-theme
gnome-extensions disable burn-my-windows@schneegans.github.com
```

**Login screen black or looping**: Ctrl+Alt+F3, log in, then:

```
sudo bash ~/.local/share/character-kit/undo-gdm.sh && sudo systemctl restart gdm3
```
