# Interstellar rollback plan

Everything Interstellar does can be undone. Pick the smallest step that fixes your problem.

## Level 0 — turn the magic down (nothing is removed)
| I want… | Run |
|---|---|
| no more Interstellar comments after commands | `tars off`  (back: `tars on`) |
| no boot sequence | `tars anim off` |
| a plain shell for one session | `INTERSTELLAR_OFF=1 INTERSTELLAR_NO_ANIM=1 zsh` |
| wallpaper static instead of breathing | `~/.local/share/interstellar/rollback/interstellar-rollback.sh wallpapers wallpaper-anim` |

## Level 1 — undo one piece
```
~/.local/share/interstellar/rollback/interstellar-rollback.sh status
~/.local/share/interstellar/rollback/interstellar-rollback.sh <module> [--dry-run]
```
| module | what it undoes |
|---|---|
| `magic` | boot sequence, TARS reactions, `tars` command, colored ls/grep/man/fzf (banner stays) |
| `sounds` | Interstellar sound theme → your previous one |
| `windows` | amber window effects; removes Burn My Windows only if Interstellar installed it; restores your old effect profiles |
| `wallpaper-anim` | breathing wallpaper → static Interstellar wallpaper |
| `apps` | Telegram/Obsidian theme files |
| `icons-cursor` | Interstellar icons + cursor → your previous ones |
| `extras` | dock colors, Text Editor colors, Firefox CSS |
| `ubuntu-theme` | Interstellar window/top-bar theme → Ubuntu's amber (Yaru-viridian-dark) |
| `terminal` | terminal colors, prompt, tmux, btop, vim, bat, k9s, VS Code → your originals (`*.pre-interstellar`) |
| `gdm` | login screen → Ubuntu's (asks for your password) |

Add `--dry-run` first if you want to see exactly what will happen.

## Level 2 — everything
```
~/.local/share/interstellar/rollback/interstellar-rollback.sh all
```
Order is safe (magic first, login screen last). Your Interstellar wallpaper and lock screen stay (you had them before Interstellar).
- `--factory` also resets theme, icons, cursor and dark mode to Ubuntu's own defaults
- `--wallpaper` also puts wallpaper + lock screen back to what they were before Interstellar (or Ubuntu's if not recorded)
- `--purge` finally deletes `~/.local/share/interstellar` (keeps `backup/`)

Files that were edited are never silently overwritten: your version is saved as `<file>.before-rollback`.
The profile picture can't be reverted by script: Settings > System > Users.

## Level 3 — restore point
Every `apply-everything.sh` run first saves your desktop settings and config files in `~/.local/share/interstellar/backup/<date>/`.
```
~/.local/share/interstellar/rollback/interstellar-rollback.sh restore-snapshot ~/.local/share/interstellar/backup/<date>
```
Note: a restore point taken after an earlier Interstellar run holds the Interstellar look; use it to undo only the newest changes.

## Emergencies
**Terminal broken / won't start properly** — open a TTY (Ctrl+Alt+F3) or run `zsh -f` / `bash`, then:
`mv ~/.zshrc ~/.zshrc.interstellar && cp ~/.zshrc.pre-interstellar ~/.zshrc`

**Desktop looks broken after login (blank top bar, no dock)** — Ctrl+Alt+F3, log in, then:
```
gsettings set org.gnome.shell.extensions.user-theme name ''
gsettings reset org.gnome.desktop.interface gtk-theme
gnome-extensions disable burn-my-windows@schneegans.github.com
```
then Ctrl+Alt+F2 (or log out/in).

**Login screen broken / black / loops** — Ctrl+Alt+F3, log in, then:
```
sudo update-alternatives --set gdm-theme.gresource /usr/share/gnome-shell/theme/Yaru/gnome-shell-theme.gresource
sudo systemctl restart gdm3
```
(`sudo update-alternatives --auto gdm-theme.gresource` returns to the package default.)

**Extension crashes the shell** — from a TTY: `gnome-extensions disable burn-my-windows@schneegans.github.com`, or rename `~/.local/share/gnome-shell/extensions/burn-my-windows@schneegans.github.com`.

**Cursor invisible / odd** — `gsettings set org.gnome.desktop.interface cursor-theme Yaru` (also `gsettings reset org.gnome.desktop.interface cursor-theme`).

**Sound too loud / annoying** — `gsettings set org.gnome.desktop.sound event-sounds false` or `interstellar-rollback.sh sounds`.

**Last resort for desktop settings** — `gsettings reset-recursively org.gnome.desktop.interface` (then re-log).
