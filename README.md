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
| Shells | **bash, zsh and fish** (ksh, mksh and Nushell get the banner, command and colors): banner with a ray-traced mini Gargantua and a line from TARS, the `tars` command, reactions to typos, failures and long jobs, and amber/ice colors for `ls`, `grep`, `man`, `fzf`, `sudo` and syntax highlighting |
| Terminal | GNOME Terminal, Ptyxis, kitty, Alacritty, foot, Ghostty, Konsole and Xfce Terminal colors, Powerlevel10k colors, tmux, fastfetch config |
| Apps | btop, vim, bat, k9s, VS Code, Firefox, Chrome (one manual step), GNOME Text Editor, Telegram and Obsidian theme files |
| Window motion | Windows open and close through an amber portal or an ice-blue energy swell. [Burn My Windows](https://github.com/Schneegans/Burn-My-Windows) is bundled, so nothing is downloaded. Log out and in once after the first install |
| Terminal motion | The terminal's content animates when a shell opens **and when it closes**, in any terminal on any desktop |
| Safety | Your own settings are remembered before the first install and come back with `--remove` (see `ROLLBACK.md`) |

## What works where

| | Window theme, icons, cursor | Wallpaper | Window motion | Login screen | Terminal, shells, apps |
|---|---|---|---|---|---|
| GNOME 42 to 51 | yes | yes | yes | Ubuntu only | yes |
| KDE Plasma 5, 6 | color scheme, icons, cursor | yes | yes | no | yes |
| Xfce, Cinnamon, MATE | yes | yes | no | no | yes |
| Others (Sway, Hyprland, i3...) | GTK apps | no | no | no | yes |

The installer looks at the machine first and offers only what applies. On Ubuntu the theme and login screen are built from the Yaru theme you have, so they match your GNOME version; elsewhere the shipped copy is used. Hints name your own package manager.

Tested: Ubuntu 24.04 with a real GNOME 46 session (install, switch, remove, window motion), and the settings part for Xfce and KDE. Not tested on real hardware: other Ubuntu releases, other distributions, motion on KDE, Nushell.

## No motion when windows open or close?

Run `tars doctor`. It checks the usual causes and prints the fix:

- You haven't logged out and in since the first install. GNOME loads new extensions only at login.
- The effect was switched off once. GNOME then keeps it on a "disabled" list, where it stays off. Installing again now clears that.
- All extensions are switched off, or the effect's version doesn't fit your GNOME after an upgrade. Installing again fixes both.

## Install

```bash
git clone https://github.com/archesterr/interstellar.git
cd interstellar
./apply-everything.sh        # run as yourself, NOT with sudo
```

The menu lists only the apps and tools found on your machine; your last choice is pre-selected. Without the menu:

```bash
./apply-everything.sh --yes                # last choice, or everything found on this machine
./apply-everything.sh --only zsh,fish,k9s  # exactly these
./apply-everything.sh --skip gdm,vscode    # all but these
./apply-everything.sh --detect             # what was found on this machine
./apply-everything.sh --status             # what is on, and any leftovers of another character
./apply-everything.sh --remove             # everything off, back to your own desktop
```

- Parts: `wallpaper wallpapers avatar desktop icons cursor sounds effects dock gdm terminal kitty alacritty foot ghostty konsole xfceterm bash zsh fish ksh nushell p10k tmux fastfetch btop vim bat k9s vscode texteditor firefox chrome appfiles`.
- What you untick is removed the next time you run it.
- Log out and back in once so the top bar, dock, cursor, window effects and login screen switch over.
- Also using [avengersdoomsday](https://github.com/archesterr/avengersdoomsday) (Doom, Stark)? One character is on at a time: installing one takes the other off completely, including wallpapers and timers.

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
tars show           # screensaver: every visual in random order, until a key is pressed
tars clock          # the time in big digits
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

## Remove

`./apply-everything.sh --remove` (or `python3 ~/.local/share/character-kit/kit.py remove`) takes everything off and puts your own settings back. Emergency steps for a text console: [`ROLLBACK.md`](ROLLBACK.md).

## Rebuilding and retuning

Every binary file is generated from Ubuntu's Yaru theme or from scratch. [`tools/`](tools/README.md) has the scripts. One color function decides the whole look: change its hues to retune everything.

## Status and limits

- Developed on Ubuntu 24.04 (GNOME 46); see *What works where* above for the rest.
- The terminal visuals need a terminal with 24-bit color and at least about 80x24; they never run when output isn't a terminal.
- Not included: Discord and Spotify themes (they need client mods that break those apps' terms), a boot-screen theme.

## Credits and licenses

- Scripts, sounds, CSS and generated art: [MIT](LICENSE).
- Icons, cursor, GTK/Shell theme assets and the login-screen resource are modified from [Yaru](https://github.com/ubuntu/yaru) and stay under their original terms (CC-BY-SA-4.0 for artwork, GPL-3.0+ for code). Details in [`NOTICE.md`](NOTICE.md).
- [Burn My Windows](https://github.com/Schneegans/Burn-My-Windows) (GPL-3.0) is bundled unmodified in [`vendor/`](vendor/README.md).
