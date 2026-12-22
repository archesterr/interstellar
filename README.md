# interstellar

An amber, ice and deep-space themed desktop for **Ubuntu 22.04 – 26.04 (GNOME 42 – 50)**, inspired by the film *Interstellar*. One command themes the shell, apps, terminal, icons, cursor, sounds, window effects and login screen, and gives your terminal a TARS with adjustable humor and honesty settings.

> Fan project. Not affiliated with or endorsed by the film's studios. "Interstellar", "Gargantua", "Endurance" and "TARS" belong to their owners. This repo ships **no film artwork**: the wallpaper, avatar and login background are generated (Gargantua is ray-traced from the Schwarzschild null-geodesic equations in [`tools/garg_np.py`](tools/garg_np.py); the Endurance is drawn as a silhouette). Fetched wallpapers stay on your machine.

![Default wallpaper: the Endurance on one monitor, ray-traced Gargantua on the other](docs/wallpaper.jpg)
![Terminal visuals: Gargantua, Endurance docking, wormhole, Miller's planet, tesseract, launch](docs/visuals.gif)

## What you get

| Area | What changes |
|---|---|
| Desktop | GTK3/GTK4/libadwaita theme, GNOME Shell (top bar, menus, dock), dark mode, wallpaper + lock screen |
| Login screen | GDM theme (asks for `sudo` once; skippable) |
| Icons and cursor | `Interstellar-Icons` (about 4,600 recolored icons: amber folders on deep-space blue) and `Interstellar-Cursor` (deep-space steel, amber trim) |
| Wallpapers | Reads your monitor count and resolutions, downloads about 10 Interstellar wallpapers that fit them from [4kwallpapers.com](https://4kwallpapers.com/interstellar) (to your machine only), and changes them at random at login and every 30 minutes |
| Shells | **bash, zsh and fish**: banner with a ray-traced mini Gargantua and a line from TARS, the `tars` command, reactions to typos, failures and long jobs, and amber/ice colors for `ls`, `grep`, `man`, `fzf`, `sudo` and syntax highlighting |
| Terminal | GNOME Terminal / Ptyxis palette, Powerlevel10k colors, tmux, fastfetch config |
| Apps | btop, vim, bat, k9s, VS Code, Firefox, Chrome (one manual step), GNOME Text Editor, Telegram and Obsidian theme files |
| Extras | Window effects: windows open and close through an amber wormhole or an ice-blue energy swell (on Wayland, log out and back in once after installing; installs [Burn My Windows](https://extensions.gnome.org/extension/4679/burn-my-windows/)) |
| Safety | A restore point before every run, per-part rollback, a full rollback and a `--dry-run` (see `ROLLBACK.md`) |

## Which Ubuntu?

Ubuntu **22.04, 24.04, 25.10 and 26.04** (GNOME 42 to 50, X11 or Wayland), and any Ubuntu flavor for the terminal and app parts. At install time the desktop theme and the login screen are **built from the Yaru that is installed on your machine**, so they match your release; if that isn't possible, a copy built from Ubuntu 24.04's Yaru is used. Monitors are read from Mutter on Wayland (`xrandr` on X11). Without GNOME 42 or newer the desktop parts are skipped and the terminal and app parts still install.

Honest limit: built and tested on 24.04 and with simulated GNOME 42, 46 and 50 environments; the real 22.04, 25.10 and 26.04 desktops are on you to confirm. If something looks off, run `tars doctor`.

## Install

```bash
git clone https://github.com/archesterr/interstellar.git
cd interstellar
./apply-everything.sh        # run as yourself, NOT with sudo
```

A menu lets you pick what Interstellar takes over. What fits your machine is pre-selected (a tool you don't have is unchecked), and next time your last choice is. Without the menu:

```bash
./apply-everything.sh --yes                # last choice, or what fits your machine
./apply-everything.sh --all                # everything
./apply-everything.sh --only zsh,fish,k9s  # just these (adds to your choice)
./apply-everything.sh --skip gdm,vscode    # all but these
./apply-everything.sh --list               # the parts
```

- Parts: `wallpaper wallpapers avatar desktop icons cursor sounds effects dock gdm terminal bash zsh fish p10k tmux fastfetch btop vim bat k9s vscode texteditor firefox chrome appfiles`.
- Unchecking a part later doesn't remove it; use the rollback below.
- Log out and back in once so the top bar, dock, cursor, window effects and login screen switch over.
- Also using [doom-ubuntu](https://github.com/archesterr/doom-ubuntu) or [stark-ubuntu](https://github.com/archesterr/stark-ubuntu)? Only one character runs in your terminal at a time: installing one pauses the others' shell lines, and its rollback brings them back. The desktop theme is whichever you applied last.

## The tars command

Visuals (any key stops one):

```bash
tars gargantua      # a black hole: lensed accretion disk, photon ring, ray-traced live in your terminal
tars endurance      # the ring station turns; Ranger matches its spin and docks
tars tesseract      # the lattice of time, with a message in Morse
tars miller         # the water planet: swells, a wall of water, one hour here is seven years at home
tars dust           # a dust storm that settles into lines
tars wormhole       # fly through
tars launch         # T-minus countdown and ascent
tars signals        # listening: this machine's real network connections arrive as incoming signals
tars mission        # launch, wormhole, Gargantua
```

Tools with real data:

```bash
tars status                 # Endurance systems: every CPU core, memory, disks, network, battery, temperature, top processes
tars k8s                    # your current Kubernetes context as the ship's modules: nodes, unhealthy pods, warning events (read-only kubectl)
tars scan example.com       # DNS, TCP latency, TLS certificate and days to expiry, HTTP status (any host[:port])
tars timer 25m "deploy"     # big T-minus countdown, then a desktop notification and a chime
```

TARS in every terminal:

- A boot sequence, the banner and a greeting for the time of day.
- Reactions to typos, failed commands and long jobs, in the voice of your **humor** and **honesty** settings.
- A desktop notification with a chime when a command that took over a minute finishes or fails, so you can look away (`INTERSTELLAR_NOTIFY_AFTER=120` changes the minute; editors, ssh and other interactive programs never notify).

```bash
tars humor 75        # humor setting, 0-100 (default 75): higher adds jokes
tars honesty 90      # honesty setting, 0-100 (default 90): from 60 up the reactions are blunt
tars callsign Brand  # what TARS calls you (default Cooper)
tars say Hello       # TARS says it
tars quip            # one of TARS's lines
tars off | on        # reactions to your commands off / on
tars anim off        # no boot sequence
tars doctor          # what works, and how to fix the rest (shells, cursor, window effects, wallpaper)
```

`interstellar` is the same command. `INTERSTELLAR_BANNER=0` hides the banner, `INTERSTELLAR_PROMPT=0` keeps your bash prompt.

## Wallpapers

```bash
tars wallpaper            # new random wallpaper now, fitted to the monitors you have today
tars wallpaper fetch      # download more (about 10 per run)
tars wallpaper off | on   # stop / start the automatic change (default every 30 min)
```

The installer reads your layout from Mutter (Wayland) or `xrandr` (X11). If the site has a picture made for your whole desktop (for example 3840x1080 for two 1080p screens) it downloads that; otherwise it picks the smallest size that covers a monitor and gives each screen its own picture.

## Use your own pictures

Put `wallpaper.jpg` or `avatar.png` in `art/` before installing. See [`art/README.md`](art/README.md).

## Something not working?

Run `tars doctor` (or `bash ~/.local/share/interstellar/interstellar-doctor.sh`): it checks the banner, the `tars` command in each shell, the cursor, the window effects and the wallpaper, and prints the fix for each problem.

## Rollback

```bash
~/.local/share/interstellar/rollback/interstellar-rollback.sh status
~/.local/share/interstellar/rollback/interstellar-rollback.sh all --dry-run   # preview
~/.local/share/interstellar/rollback/interstellar-rollback.sh all             # undo everything
~/.local/share/interstellar/rollback/interstellar-rollback.sh icons-cursor    # or one part
```

Modules: `magic` (tars command + bash/zsh/fish), `sounds windows wallpapers wallpaper-anim apps icons-cursor extras ubuntu-theme terminal gdm`. If the desktop or login screen ever looks wrong, [`ROLLBACK.md`](ROLLBACK.md) has recovery steps that work from a text console.

## Rebuilding and retuning

Every binary file is generated from Ubuntu's Yaru theme or from scratch. [`tools/`](tools/README.md) has the scripts. One color function decides the whole look: change its hues to retune everything.

## Status and limits

- Developed on Ubuntu 24.04 (GNOME 46); see *Which Ubuntu?* above for the other releases.
- The profile picture can't be rolled back by script (set it again in Settings > System > Users).
- The terminal visuals need a terminal with 24-bit color and at least about 80x24; they never run when output isn't a terminal.
- Not included: Discord and Spotify themes (they need client mods that break those apps' terms), a boot-screen theme.

## Credits and licenses

- Scripts, sounds, CSS and generated art: [MIT](LICENSE).
- Icons, cursor, GTK/Shell theme assets and the login-screen resource are modified from [Yaru](https://github.com/ubuntu/yaru) and stay under their original terms (CC-BY-SA-4.0 for artwork, GPL-3.0+ for code). Details in [`NOTICE.md`](NOTICE.md).
- [Burn My Windows](https://github.com/Schneegans/Burn-My-Windows) (GPL-3.0) is downloaded at install time, not bundled.
