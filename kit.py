#!/usr/bin/env python3
"""Shared engine of the character kits (Doom, Stark, Interstellar): remembers what your desktop looked like before any
character, and takes a character off again completely, so nothing of the last one is left when you switch or remove.

  kit.py status            which character is on, and anything left over from another one
  kit.py detect            the apps and tools found on this machine
  kit.py remove            take every character off, back to what you had before
  (used by the install scripts: begin KIT PARTS, finish KIT PARTS, saved KIT, put SCHEMA KEY VALUE, look WHAT NAME,
   ext-on UUID, terminals KIT BG FG CURSOR "16 COLORS")

It edits only its own lines in your files (.zshrc, k9s, VS Code ...); everything else in them stays as it is now."""
import ast, glob, json, os, re, shutil, subprocess, sys, tarfile, time
from pathlib import Path

HOME = Path.home()
CFG = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config")
SHARE = HOME / ".local/share"
BASE = SHARE / "character-kit"
STATE = BASE / "state.json"
KITS = {"doom": "Doom", "stark": "Stark", "interstellar": "Interstellar"}
CMDS = {"doom": ["doom"], "stark": ["stark", "jarvis"], "interstellar": ["interstellar", "tars"]}
# prompt colors each kit wrote into ~/.p10k.zsh, in the order 76 178 39 196 (Powerlevel10k's own)
P10K = {"doom": "6fcf97 9fe0b8 7fc4ad 4ee08f", "stark": "f0bf4e e7cf98 f0c153 eeba40", "interstellar": "f0b54e e7ca98 f0b653 eeae40"}
NAME = r"(?:doom|stark|interstellar)"
# a value one of the kits wrote: 'Doom', 'Doom-Icons', skin: doom, a path in its folder (not just any text with "doom" in it)
MINE = re.compile(rf"(?:^|[\"'\s=]){NAME}(?:-Icons|-Cursor|\.profile)?(?=[\"'\s,]|$)|\.local/share/{NAME}/|{NAME}-THEME", re.I)
CSS = re.compile(rf"{NAME}-THEME", re.I)
# only these files are ours. ~/.config/doom is also where Doom Emacs keeps its config, so those folders are never deleted whole
CONF_FILES = ("off", "no-anim", "components", "humor", "honesty", "callsign")
BMW, UT = "burn-my-windows@schneegans.github.com", "user-theme@gnome-shell-extensions.gcampax.github.com"
IFACE, BG, SS = "org.gnome.desktop.interface", "org.gnome.desktop.background", "org.gnome.desktop.screensaver"
DOCK = "org.gnome.shell.extensions.dash-to-dock"
KEYS = ([(IFACE, k) for k in "gtk-theme icon-theme cursor-theme color-scheme accent-color".split()]
        + [(BG, k) for k in "picture-uri picture-uri-dark picture-options".split()] + [(SS, k) for k in "picture-uri picture-options".split()]
        + [("org.gnome.shell.extensions.user-theme", "name"), ("org.gnome.desktop.sound", "theme-name")]
        + [(DOCK, k) for k in "transparency-mode custom-background-color background-color background-opacity custom-theme-customize-running-dots "
                              "custom-theme-running-dots-color custom-theme-running-dots-border-color".split()]
        + [("org.gnome.TextEditor", "style-scheme"), ("org.gnome.TextEditor", "style-variant"), ("org.gnome.gedit.preferences.editor", "scheme")])
KEYS += [("org.gnome.shell", "disable-user-extensions")]
# the same settings on the other desktops. "xfconf:" and "kde:" are not gsettings, see gget/gput/greset
DESKS = {
    "cinnamon": {"theme": [("org.cinnamon.desktop.interface", "gtk-theme")], "icons": [("org.cinnamon.desktop.interface", "icon-theme")],
                 "cursor": [("org.cinnamon.desktop.interface", "cursor-theme")], "sounds": [("org.cinnamon.desktop.sound", "theme-name")],
                 "wallpaper": [("org.cinnamon.desktop.background", "picture-uri"), ("org.cinnamon.desktop.background", "picture-options")]},
    "mate": {"theme": [("org.mate.interface", "gtk-theme")], "icons": [("org.mate.interface", "icon-theme")], "cursor": [("org.mate.peripherals-mouse", "cursor-theme")],
             "sounds": [("org.mate.sound", "theme-name")], "wallpaper": [("org.mate.background", "picture-filename"), ("org.mate.background", "picture-options")]},
    "xfce": {"theme": [("xfconf:xsettings", "/Net/ThemeName")], "icons": [("xfconf:xsettings", "/Net/IconThemeName")], "cursor": [("xfconf:xsettings", "/Gtk/CursorThemeName")],
             "sounds": [("xfconf:xsettings", "/Net/SoundThemeName")], "wallpaper": []},
    "kde": {"theme": [("kde:kdeglobals:General", "ColorScheme")], "icons": [("kde:kdeglobals:Icons", "Theme")], "cursor": [("kde:kcminputrc:Mouse", "cursorTheme")], "sounds": [], "wallpaper": []}}
KWIN = [("kde:kwinrc:Plugins", f"{x}Enabled") for x in [f"{p}{e}" for p in ("", "kwin4_effect_") for e in ("scale", "fade", "glide")]
        + [f"kwin{v}_effect_{e}" for v in "56" for e in ("portal", "hexagon")]]
TERM = ("use-theme-colors background-color foreground-color bold-color-same-as-fg cursor-colors-set cursor-background-color cursor-foreground-color "
        "highlight-colors-set highlight-background-color highlight-foreground-color palette").split()
FF_PREFS = ['user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);', 'user_pref("browser.theme.content-theme", 0);',
            'user_pref("browser.theme.toolbar-theme", 0);']


def sh(*a, timeout=60):
    try:
        return subprocess.run([str(x) for x in a], capture_output=True, text=True, timeout=timeout)
    except (OSError, subprocess.TimeoutExpired) as e:
        return subprocess.CompletedProcess(a, 1, "", str(e))


def say(s): print("  " + s)
def mine(v): return bool(v and MINE.search(v))
def read(p):
    try: return Path(p).read_text()
    except (OSError, UnicodeDecodeError): return None


def write(p, text):
    """Replace a file's text in one step, through symlinks (dotfile managers) and keeping its mode."""
    p = Path(os.path.realpath(p)); t = p.with_name(p.name + ".kit-tmp")
    t.write_text(text); shutil.copymode(p, t) if p.exists() else None
    os.replace(t, p)


def load():
    try: return json.loads(STATE.read_text())
    except (OSError, ValueError): return {}


def save(st):
    BASE.mkdir(parents=True, exist_ok=True)
    t = STATE.with_suffix(".tmp"); t.write_text(json.dumps(st, indent=1)); os.replace(t, STATE)


def rm(p):
    p = Path(p)
    if p.is_symlink() or p.is_file(): p.unlink()
    elif p.is_dir(): shutil.rmtree(p, ignore_errors=True)


# ---- what each edited file holds: one line/key per app, read and put back without touching the rest ----------------
def bat_conf():
    for b in ("bat", "batcat"):
        if shutil.which(b):
            r = sh(b, "--config-file").stdout.strip()
            if r: return Path(r)
    return CFG / "bat/config"


def app_files():
    """id -> (file, regex of the whole line, replacement when there was nothing before)"""
    return {"btop": (CFG / "btop/btop.conf", r'^color_theme = .*\n?', 'color_theme = "Default"\n'),
            "vim": (HOME / ".vimrc", r'^[ \t]*colorscheme .*\n?', ""),
            "bat": (bat_conf(), r'^--theme=.*\n?', ""),
            "k9s": (CFG / "k9s/config.yaml", r'^[ \t]*skin:.*\n?', ""),
            "vscode": (CFG / "Code/User/settings.json", r'"workbench\.colorTheme"\s*:\s*"[^"]*"', ""),
            "konsole": (CFG / "konsolerc", r'^DefaultProfile=.*\n?', ""),
            **{f"gtk{v}": (CFG / f"gtk-{v}.0/settings.ini", r'^gtk-cursor-theme-name=.*\n?', "") for v in "34"}}


def app_line(app):
    f, rx, _ = app_files()[app]; m = re.search(rx, read(f) or "", re.M)
    return m.group(0) if m else None


def app_mine(app, line):
    return bool(line) and (line.strip() == "--theme=ansi" if app == "bat" else mine(line))


def firefox_dirs():
    out = []
    for b in (HOME / "snap/firefox/common/.mozilla/firefox", HOME / ".mozilla/firefox"):
        for p in re.findall(r"^Path=(.+)$", read(b / "profiles.ini") or "", re.M):
            d = Path(p) if p.startswith("/") else b / p
            if d.is_dir(): out.append(d)
    return out


def gkeys():
    ks = list(KEYS)
    if shutil.which("gnome-terminal"):
        for u in re.findall(r"[0-9a-f-]{8,}", sh("gsettings", "get", "org.gnome.Terminal.ProfilesList", "list").stdout):
            ks += [(f"org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:{u}/", k) for k in TERM]
    if shutil.which("ptyxis"):
        u = sh("gsettings", "get", "org.gnome.Ptyxis", "default-profile-uuid").stdout.strip().strip("'")
        if u: ks.append((f"org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/{u}/", "palette"))
    d = desktop()
    for l in DESKS.get(d, {}).values(): ks += l
    if d == "xfce":
        ks += [("xfconf:xfce4-desktop", p) for p in sh("xfconf-query", "-c", "xfce4-desktop", "-l").stdout.split() if p.endswith(("/last-image", "/image-style"))]
    if shutil.which("xfce4-terminal"): ks += [("xfconf:xfce4-terminal", f"/color-{c}") for c in ("foreground", "background", "cursor", "palette", "cursor-use-default")]
    if d == "kde": ks += KWIN
    return ks


def desktop():
    """gnome, kde, xfce, cinnamon, mate, or other. The session says so; without one (ssh, a text console) what is installed decides."""
    x = os.environ.get("XDG_CURRENT_DESKTOP", "").lower()
    for d in ("cinnamon", "kde", "xfce", "mate", "gnome"):
        if d in x: return d
    if x and x != "ubuntu": return "other"
    for d, c in (("gnome", "gnome-shell"), ("kde", "plasmashell"), ("cinnamon", "cinnamon"), ("xfce", "xfce4-session"), ("mate", "mate-session")):
        if shutil.which(c): return d
    return "other"


def _kde(tool, s):
    _, f, g = s.split(":"); v = "6" if shutil.which(f"{tool}6") else "5"
    return [f"{tool}{v}", "--file", f, "--group", g, "--key"]


def gget(s, k):
    if s.startswith("xfconf:"): return sh("xfconf-query", "-c", s[7:], "-p", k).stdout.strip()
    if s.startswith("kde:"): return sh(*_kde("kreadconfig", s), k).stdout.strip()
    return sh("gsettings", "get", s, k).stdout.strip()


def gput(s, k, v):
    if s.startswith("xfconf:"): return sh("xfconf-query", "-c", s[7:], "-p", k, "-n", "-t", "bool" if v in ("true", "false") else "string", "-s", v)
    if s.startswith("kde:"):
        if k == "ColorScheme" and v and shutil.which("plasma-apply-colorscheme"): return sh("plasma-apply-colorscheme", v)
        if k == "cursorTheme" and v and shutil.which("plasma-apply-cursortheme"): return sh("plasma-apply-cursortheme", v)
        return sh(*_kde("kwriteconfig", s), k, v)
    return sh("gsettings", "set", s, k, v)


def greset(s, k):
    if s.startswith("xfconf:"): return sh("xfconf-query", "-c", s[7:], "-p", k, "-r")
    if s.startswith("kde:"): return sh(*_kde("kwriteconfig", s), k, "--delete")
    return sh("gsettings", "reset", s, k)


def snapshot(): return {f"{s} {k}": v for s, k in gkeys() if (v := gget(s, k))}


# ---- the originals ------------------------------------------------------------------------------------------------------
def our_files(k):
    """What a kit keeps in ~/.local/share/<kit>."""
    d = SHARE / k
    names = {"rollback", "state", "backup", "icons-cursor.prev", "chrome-theme", "terminals", "anim", "current", "app-themes", "wallpapers", f"p10k-{k}.zsh", k}
    return [p for p in d.iterdir() if p.name in names or p.name.startswith((f"{k}-", f"{k}."))] if d.is_dir() else []


def installed():
    """Kits with anything on this machine, including ones installed by the older, separate doom-ubuntu / stark-ubuntu repos."""
    st, out = load(), []
    for k, T in KITS.items():
        data = SHARE / k
        if (st.get("active") == k or our_files(k) or (HOME / f".themes/{T}").exists()
                or (SHARE / f"icons/{T}-Icons").exists() or (SHARE / f"icons/{T}-Cursor").exists() or (CFG / f"systemd/user/{k}-wallpaper.timer").exists()
                or any(re.search(rf"\.local/share/{k}/", read(f) or "") for f in RC_FILES)):
            out.append(k)
    return out


def legacy_originals():
    """The older kits each kept their own 'before' notes. Use the one that doesn't itself describe another character."""
    o = {"gsettings": {}, "apps": {}, "avatar": None, "ext": {}}
    for k in KITS:
        rows = [l.split("|", 2) for l in (read(SHARE / k / "state/original-gsettings") or "").splitlines() if l.count("|") >= 2]
        if rows and not any(mine(r[2]) for r in rows):
            o["gsettings"] = {f"{s} {key}": v for s, key, v in rows}; break
    for app, (f, rx, _) in app_files().items():
        for line in [app_line(app)] + [m.group(0) for k in KITS if (m := re.search(rx, read(f"{f}.pre-{k}") or "", re.M))]:
            if line and not app_mine(app, line): o["apps"][app] = line; break
    if (glob.glob(str(SHARE / "*/state/windows.installed-by-*")) or glob.glob(str(SHARE / "*/state/windows.enabled-by-*"))): o["ext"][BMW] = "absent"
    return o


def record():
    ext = {}
    if shutil.which("gnome-extensions"):
        have, on = sh("gnome-extensions", "list").stdout.split(), sh("gnome-extensions", "list", "--enabled").stdout.split()
        ext = {u: "on" if u in on else "off" if u in have else "absent" for u in (BMW, UT)}
    o = {"gsettings": snapshot(), "apps": {a: l for a in app_files() if (l := app_line(a))}, "ext": ext, "avatar": None,
         "firefox": {str(d): [p for p in FF_PREFS if p in (read(d / "user.js") or "")] for d in firefox_dirs()}}
    ic = avatar_file()
    if ic and ic.is_file():
        BASE.mkdir(parents=True, exist_ok=True); shutil.copyfile(ic, BASE / "original-avatar"); o["avatar"] = str(BASE / "original-avatar")
    return o


ACC = ("org.freedesktop.Accounts", f"/org/freedesktop/Accounts/User{os.getuid()}")
def avatar_file():
    m = re.search(r'"(.+)"', sh("busctl", "get-property", *ACC, "org.freedesktop.Accounts.User", "IconFile").stdout)
    return Path(m.group(1)) if m else None


# ---- taking a character off ---------------------------------------------------------------------------------------------
def backup(kits):
    """One archive of the files about to be edited, in case something goes wrong. The 5 newest are kept."""
    d = BASE / "backup"; d.mkdir(parents=True, exist_ok=True)
    f = d / f"{time.strftime('%Y%m%d-%H%M%S')}.tar.gz"
    pats = [HOME / p for p in (".p10k.zsh", ".vimrc")] + RC_FILES + [CFG / "gtk-4.0/gtk.css"]
    pats += [v[0] for v in app_files().values()]
    files = [p for p in pats if Path(p).is_file()] + [Path(g) for p in pats for k in KITS for g in glob.glob(glob.escape(str(p)) + f".pre-{k}")]
    for x in firefox_dirs(): files += [p for p in (x / "user.js", *x.glob("chrome/user*.css*")) if p.is_file()]
    for k in kits: files += [p for p in SHARE.glob(f"{k}/{k}-portrait.png")]
    dump = sh("dconf", "dump", "/").stdout if shutil.which("dconf") else ""
    with tarfile.open(f, "w:gz") as t:
        for p in files: t.add(p, arcname=str(p.relative_to(HOME)) if p.is_relative_to(HOME) else str(p).lstrip("/"))
        if dump:
            q = d / "dconf.ini"; q.write_text(dump); t.add(q, arcname="dconf.ini"); q.unlink()
    f.chmod(0o600)
    for old in sorted(d.glob("2*.tar.gz"))[:-5]: old.unlink()
    say(f"safety copy: {f}")


def stop_wallpaper(k):
    auto = CFG / f"autostart/{k}-wallpaper.desktop"                                  # systems without systemd
    if auto.exists(): rm(auto); sh("pkill", "-f", f"{k}-wallpaper loop")
    units, u = [f"{k}-wallpaper.timer", f"{k}-wallpaper.service"], CFG / "systemd/user"
    if any((u / x).exists() for x in units) or (u / f"timers.target.wants/{units[0]}").is_symlink():
        sh("systemctl", "--user", "disable", "--now", units[0]); sh("systemctl", "--user", "stop", units[1])
        for x in units: rm(u / x)
        rm(u / f"timers.target.wants/{units[0]}"); sh("systemctl", "--user", "daemon-reload")


RC_FILES = [HOME / f for f in (".zshrc", ".bashrc", ".tmux.conf", ".kshrc", ".mkshrc")] + [CFG / f for f in ("kitty/kitty.conf", "alacritty/alacritty.toml", "foot/foot.ini", "ghostty/config", "nushell/config.nu")]


def clean_text(kits):
    lines = re.compile(r"\.local/share/(?:%s)/|(?:%s)-(?:banner|magic)\.zsh" % ("|".join(kits), "|".join(kits)))
    for f in RC_FILES:
        t = read(f)
        if t is None or not lines.search(t): continue
        out = []
        for l in t.splitlines(keepends=True):
            if lines.search(l):
                if out and out[-1].strip() == "" and ".bash ]" in l: out.pop()      # the blank line the kit put above its own
            else: out.append(l)
        new = "".join(out)
        if f.name not in (".zshrc", ".bashrc") and new.strip() in ("", "[Desktop Entry]"): rm(f)
        else: write(f, new)
    p = HOME / ".p10k.zsh"; t = read(p)
    if t:
        new = t
        for k in kits:
            for hexv, orig in zip(P10K[k].split(), ("76", "178", "39", "196")): new = new.replace("'%%F{#%s}'" % hexv, "'%%%sF'" % orig)
        if new != t: write(p, new)
    css = CFG / "gtk-4.0/gtk.css"; t = read(css)
    if t:
        new = t
        for k in kits: new = re.sub(rf"[^\n]*{k.upper()}-THEME-START.*?{k.upper()}-THEME-END[^\n]*\n?", "", new, flags=re.S)
        if new != t: write(css, new) if new.strip() else rm(css)


def restore_apps(o):
    for app, (f, rx, default) in app_files().items():
        line, t = app_line(app), read(f)
        if not app_mine(app, line): continue                                       # you changed it yourself since: yours stays
        if app == "vscode" and not o["apps"].get(app): rx = rf"\n?[ \t]*{rx}\s*,|,\s*{rx}(?=\s*}})|{rx}"      # the setting goes, with one comma
        new = re.sub(rx, lambda m: o["apps"].get(app) or default, t, count=1, flags=re.M)
        if app == "k9s" and not o["apps"].get(app) and re.fullmatch(r"\s*k9s:\s*ui:\s*", new): new = ""
        if new.strip() in ("", "{}", "[Settings]", "[Desktop Entry]") or (app == "btop" and new.strip() == default.strip() and not o["apps"].get(app)): rm(f)
        else: write(f, new)


def restore_firefox(o):
    left = False
    for d in firefox_dirs():
        for n in ("userChrome.css", "userContent.css"):
            f = d / "chrome" / n
            if CSS.search(read(f) or ""):
                prev = next((p for p in [f"{f}.yours"] + [f"{f}.pre-{k}" for k in KITS] if os.path.exists(p) and not CSS.search(read(p) or "")), None)
                shutil.move(prev, f) if prev else rm(f)
            for k in KITS: rm(f"{f}.pre-{k}")
            rm(f"{f}.yours")
        drop = [p for p in FF_PREFS if p not in o.get("firefox", {}).get(str(d), [])]
        running = bool(sh("pgrep", "-x", "firefox").stdout.strip() or sh("pgrep", "-x", "firefox-bin").stdout.strip())
        for n in ("user.js",) + (() if running else ("prefs.js",)):              # Firefox rewrites prefs.js itself while it runs
            t = read(d / n)
            if t and any(p in t for p in drop): write(d / n, "".join(l for l in t.splitlines(keepends=True) if l.strip() not in drop))
        left = left or running
    if left: say("Firefox is open: close it and open it again to drop the old colors (its dark page setting: Settings > Language and Appearance)")


def restore_gsettings(o, applied):
    now, orig = {}, o["gsettings"]
    for s, k in gkeys():
        key = f"{s} {k}"; cur = gget(s, k)
        if not cur: continue
        if applied and key in applied and cur != applied[key] and not mine(cur): continue   # you changed it yourself since
        want = orig.get(key)
        if want and mine(want): want = None
        greset(s, k)
        if want and gget(s, k) != want: gput(s, k, want)


def restore_extensions(o, keep_bmw):
    prof = CFG / "burn-my-windows/profiles"
    for k in KITS: rm(prof / f"{k}.conf")
    for d in [Path(f"{prof}.yours")] + [Path(f"{prof}.pre-{k}") for k in KITS]:
        for f in d.glob("*.conf"):
            if f.stem not in KITS and not (prof / f.name).exists(): prof.mkdir(parents=True, exist_ok=True); shutil.move(str(f), prof / f.name)
        rm(d)
    if prof.is_dir() and not any(prof.iterdir()): rm(prof.parent)
    for u, was in o.get("ext", {}).items():
        if was == "on" or (u == BMW and keep_bmw): continue
        ext_set(u, False)
        if was == "absent" and u == BMW: sh("gnome-extensions", "uninstall", u); rm(SHARE / "gnome-shell/extensions" / u)
    for e in ("5", "6"):
        for n in ("portal", "hexagon"):
            d, rc = SHARE / f"kwin/effects/kwin{e}_effect_{n}", CFG / "kwinrc"; t = read(rc)
            if d.exists() and t: write(rc, re.sub(rf"\[Effect-{d.name}\]\n(?:[^\[\n][^\n]*\n)*\n?", "", t))
            rm(d)


def ext_set(u, on):
    """Through the two settings lists. `gnome-extensions disable` also puts the extension on a disabled list, where it
    stays off for good: switching it on again later has to clear that list too."""
    for key, want in (("enabled-extensions", on), ("disabled-extensions", False)):
        cur = sh("gsettings", "get", "org.gnome.shell", key).stdout.strip().replace("@as ", "")
        try: l = ast.literal_eval(cur)
        except (ValueError, SyntaxError): continue
        if isinstance(l, list) and (u in l) != want: sh("gsettings", "set", "org.gnome.shell", key, str(l + [u] if want else [x for x in l if x != u]))


def effects_fit():
    """Is the effects extension here, in a version that knows this GNOME? After an Ubuntu upgrade it may not."""
    v = re.search(r"\d+", sh("gnome-shell", "--version").stdout)
    for d in (SHARE, Path("/usr/share"), Path("/usr/local/share")):
        t = read(d / "gnome-shell/extensions" / BMW / "metadata.json")
        if t: return bool(v) and v[0] in json.loads(t)["shell-version"]          # yours wins over the system's, as in GNOME
    return False


def look(what, name):
    """theme / icons / cursor / sounds NAME, wallpaper FILE - on a desktop that isn't GNOME."""
    d = desktop()
    for s, k in DESKS.get(d, {}).get(what, []):
        if k == "picture-options": gput(s, k, "spanned")
        else: gput(s, k, f"file://{name}" if k == "picture-uri" else name)
    if what == "wallpaper" and d == "kde": sh("plasma-apply-wallpaperimage", name)
    if what == "wallpaper" and d == "xfce":
        for s, k in gkeys():
            if k.endswith("/last-image"): gput(s, k, name)


def terminals(k, bg, fg, cur, colors):
    """The character's 16 colors for other terminals, each as its own file that the terminal's config pulls in with one line."""
    T, c = KITS[k], colors.split(); parts = os.environ.get("KIT_PARTS", "").split(","); d = SHARE / k / "terminals"; d.mkdir(parents=True, exist_ok=True)
    assert len(c) == 16, "16 colors"
    rgb = lambda h: ",".join(str(int(h[i:i + 2], 16)) for i in (1, 3, 5))
    def hook(cfg, line, top=False):
        cfg.parent.mkdir(parents=True, exist_ok=True); t = read(cfg) or ""
        if line not in t: write(cfg, line + "\n" + t if top else t + ("" if t.endswith("\n") or not t else "\n") + line + "\n")
    if "kitty" in parts:
        f = d / "kitty.conf"; f.write_text(f"foreground {fg}\nbackground {bg}\ncursor {cur}\nselection_background {cur}\nselection_foreground {bg}\nactive_tab_background {cur}\nactive_tab_foreground {bg}\n"
                                           + "".join(f"color{i} {x}\n" for i, x in enumerate(c)))
        hook(CFG / "kitty/kitty.conf", f"include {f}"); sh("pkill", "-USR1", "-x", "kitty")          # kitty re-reads its config
    names = "black red green yellow blue magenta cyan white".split()
    if "alacritty" in parts:
        f = d / "alacritty.toml"; cfg = CFG / "alacritty/alacritty.toml"
        f.write_text(f'[colors.primary]\nbackground = "{bg}"\nforeground = "{fg}"\n[colors.cursor]\ntext = "{bg}"\ncursor = "{cur}"\n'
                     + "".join(f"[colors.{g}]\n" + "".join(f'{n} = "{c[o + i]}"\n' for i, n in enumerate(names)) for g, o in (("normal", 0), ("bright", 8))))
        m = re.search(r"(\d+)\.(\d+)", sh("alacritty", "--version").stdout); new = not m or (int(m[1]), int(m[2])) >= (0, 14); t = read(cfg) or ""
        if (CFG / "alacritty/alacritty.yml").exists() and not cfg.exists(): say(f"Alacritty still uses its old .yml config: run 'alacritty migrate', then install again")
        elif re.search(r"^\s*(?:general\.)?import\s*=", t, re.M): say(f'Alacritty: your config already imports files - add "{f}" to that list')
        elif new and re.search(r"^\[general\]", t, re.M): write(cfg, re.sub(r"^(\[general\][^\n]*\n)", lambda m: m[1] + f'import = ["{f}"]\n', t, count=1, flags=re.M))
        else: hook(cfg, f'{"general." if new else ""}import = ["{f}"]', top=True)
    if "foot" in parts:
        f = d / "foot.ini"; f.write_text(f"[colors]\nforeground={fg[1:]}\nbackground={bg[1:]}\n" + "".join(f"{g}{i}={c[o + i][1:]}\n" for g, o in (("regular", 0), ("bright", 8)) for i in range(8)))
        hook(CFG / "foot/foot.ini", f"include={f}", top=True)
    if "ghostty" in parts:
        f = d / "ghostty.conf"; f.write_text(f"background = {bg}\nforeground = {fg}\ncursor-color = {cur}\n" + "".join(f"palette = {i}={x}\n" for i, x in enumerate(c)))
        hook(CFG / "ghostty/config", f"config-file = {f}")
    if "konsole" in parts:
        sec = lambda n, h: f"[{n}]\nColor={rgb(h)}\n\n"
        body = f"[General]\nDescription={T}\n\n" + sec("Background", bg) + sec("BackgroundIntense", bg) + sec("Foreground", fg) + sec("ForegroundIntense", fg)
        body += "".join(sec(f"Color{i}", c[i]) + sec(f"Color{i}Intense", c[i + 8]) for i in range(8))
        K = SHARE / "konsole"; K.mkdir(parents=True, exist_ok=True); (K / f"{T}.colorscheme").write_text(body)
        old = (load().get("original") or {}).get("apps", {}).get("konsole", "").strip().split("=", 1)[-1]                    # your own profile stays the parent: font, size, shell
        (K / f"{T}.profile").write_text(f"[Appearance]\nColorScheme={T}\n\n[General]\nName={T}\nParent={K / old if old and (K / old).exists() else 'FALLBACK/'}\n")
        rc = CFG / "konsolerc"; t = read(rc) or ""; l = f"DefaultProfile={T}.profile\n"
        if re.search(r"^DefaultProfile=", t, re.M): t = re.sub(r"^DefaultProfile=.*\n?", l, t, flags=re.M)
        elif "[Desktop Entry]\n" in t: t = t.replace("[Desktop Entry]\n", "[Desktop Entry]\n" + l, 1)
        else: t = "[Desktop Entry]\n" + l + ("\n" + t if t else "")
        rc.parent.mkdir(parents=True, exist_ok=True); write(rc, t)
    if "xfceterm" in parts:
        for key, v in (("foreground", fg), ("background", bg), ("cursor", cur), ("palette", ";".join(c)), ("cursor-use-default", "false")): gput("xfconf:xfce4-terminal", f"/color-{key}", v)
        (SHARE / "xfce4/terminal/colorschemes").mkdir(parents=True, exist_ok=True)
        (SHARE / f"xfce4/terminal/colorschemes/{k}.theme").write_text(f"[Scheme]\nName={T}\nColorForeground={fg}\nColorBackground={bg}\nColorCursor={cur}\nColorPalette={';'.join(c)}\n")
    if desktop() == "kde" and "desktop" in parts:
        groups = {"View": (bg, fg), "Window": (bg, fg), "Button": (c[0], fg), "Selection": (cur, bg), "Tooltip": (c[0], fg), "Complementary": (c[0], fg), "Header": (c[0], fg)}
        body = "".join(f"[Colors:{g}]\nBackgroundNormal={rgb(b)}\nBackgroundAlternate={rgb(c[0])}\nForegroundNormal={rgb(f_)}\nForegroundActive={rgb(cur)}\nForegroundInactive={rgb(c[7])}\nForegroundLink={rgb(c[12])}\n"
                       f"ForegroundVisited={rgb(c[13])}\nForegroundNegative={rgb(c[9])}\nForegroundNeutral={rgb(c[11])}\nForegroundPositive={rgb(c[10])}\nDecorationFocus={rgb(cur)}\nDecorationHover={rgb(cur)}\n\n" for g, (b, f_) in groups.items())
        body += f"[General]\nColorScheme={T}\nName={T}\n\n[WM]\nactiveBackground={rgb(bg)}\nactiveForeground={rgb(cur)}\ninactiveBackground={rgb(bg)}\ninactiveForeground={rgb(c[7])}\n"
        (SHARE / "color-schemes").mkdir(parents=True, exist_ok=True); (SHARE / f"color-schemes/{T}.colors").write_text(body)


def restore_avatar(kits, o):
    ic = avatar_file()
    ours = [SHARE / k / f"{k}-avatar.png" for k in kits]
    if ic and ic.is_file() and any(a.is_file() and a.read_bytes() == ic.read_bytes() for a in ours):
        prev = o.get("avatar"); sh("busctl", "call", *ACC, "org.freedesktop.Accounts.User", "SetIconFile", "s", prev if prev and os.path.exists(prev) else "")


def gdm_kits():
    q = sh("update-alternatives", "--query", "gdm-theme.gresource").stdout
    return [k for k, T in KITS.items() if f"/theme/{T}/" in q]


def remove_gdm():
    if not gdm_kits(): return True
    script = BASE / "undo-gdm.sh"
    if not script.exists(): script = Path(__file__).resolve().parent / "undo-gdm.sh"
    print("  the login screen belongs to root: your password is needed to put Ubuntu's back", flush=True)
    if subprocess.run(["sudo", "bash", str(script)]).returncode == 0: return True
    say(f"! login screen NOT changed. Do it later: sudo bash {script}"); return False


DOWNLOADED = re.compile(r"^\d+-\d+x\d+\.(?:jpe?g|png)$|^own-wallpaper\.")


def delete_files(k, keep):
    T, data = KITS[k], SHARE / k
    for c in CMDS[k]:
        l = HOME / ".local/bin" / c
        if l.is_symlink() and f"/.local/share/{k}/" in os.readlink(l): l.unlink()
    walls = data / "wallpapers"
    if walls.is_dir() and not keep:                                                  # pictures you added yourself are not ours to delete
        own = [p for p in walls.iterdir() if p.is_file() and not DOWNLOADED.match(p.name)]
        if own:
            to = HOME / "Pictures" / f"{T} wallpapers"; to.mkdir(parents=True, exist_ok=True)
            for p in own: shutil.move(str(p), to / p.name)
            say(f"your own pictures moved to {to}")
    if (data / "backup").is_dir():                                                    # restore points of the older kits
        d = BASE / "backup" / f"older-{k}"; d.parent.mkdir(parents=True, exist_ok=True)
        if not d.exists(): shutil.move(str(data / "backup"), d)
    if (data / "chrome-theme").exists() and not keep: say("Chrome: if you loaded its theme, reset it in Settings > Appearance > Reset to default")
    if data.is_dir():
        for p in our_files(k):
            if not (keep and p.name in ("wallpapers", f"{k}-portrait.png")): rm(p)
        if not any(data.iterdir()): data.rmdir()
    for p in [HOME / f".themes/{T}", SHARE / f"icons/{T}-Icons", SHARE / f"icons/{T}-Cursor", SHARE / f"sounds/{T}", SHARE / f"gtksourceview-5/styles/{k}.xml",
              SHARE / f"gtksourceview-4/styles/{k}.xml", SHARE / f"org.gnome.Ptyxis/palettes/{k}.palette", CFG / f"btop/themes/{k}.theme", HOME / f".vim/colors/{k}.vim",
              CFG / f"k9s/skins/{k}.yaml", CFG / f"fastfetch/{k}.jsonc", CFG / f"fastfetch/{k}-logo.txt", CFG / f"fish/conf.d/{k}.fish",
              CFG / f"fish/conf.d/{k}.fish.paused", CFG / f"environment.d/50-{k}-cursor.conf",
              SHARE / f"nushell/vendor/autoload/{k}.nu", SHARE / f"konsole/{T}.colorscheme", SHARE / f"konsole/{T}.profile", SHARE / f"color-schemes/{T}.colors", SHARE / f"xfce4/terminal/colorschemes/{k}.theme"]:
        rm(p)
    if not keep:
        for n in CONF_FILES: rm(CFG / k / n)
        if (CFG / k).is_dir() and not any((CFG / k).iterdir()): (CFG / k).rmdir()
    for p in Path(os.environ.get("XDG_CACHE_HOME") or HOME / ".cache").glob(f"{k}-*"): rm(p)
    idx = HOME / ".icons/default/index.theme"
    if f"{T}-Cursor" in (read(idx) or ""):
        prev = next((p for p in [f"{idx}.yours"] + [f"{idx}.pre-{x}" for x in KITS] if os.path.exists(p) and not mine(read(p))), None)
        shutil.move(prev, idx) if prev else rm(idx)
    if shutil.which("code"):
        for e in sh("code", "--list-extensions").stdout.split():
            if e.split(".")[-1].lower() == f"{k}-theme": sh("code", "--uninstall-extension", e)


def drop_old_copies():
    """The older kits left <file>.pre-doom, .before-rollback ... next to your files. They're in the safety copy now."""
    spots = [str(HOME / f) for f in (".zshrc", ".bashrc", ".p10k.zsh", ".vimrc", ".tmux.conf", ".icons/default/index.theme")] + [str(CFG / "gtk-4.0/gtk.css")]
    spots += [str(v[0]) for v in app_files().values()]
    for s in spots:
        for suf in [f".pre-{k}" for k in KITS] + [".before-rollback", ".before-banner", ".yours"]: rm(s + suf)


def take_off(kits, keep=None, parts=()):
    """keep: the kit about to be installed again (its downloads and settings stay); parts: what will be installed next."""
    st = load(); o = st.get("original") or legacy_originals()
    if not kits: return o
    st["original"] = o; save(st)
    backup(kits)
    for k in kits: stop_wallpaper(k)
    restore_avatar(kits, o); restore_gsettings(o, st.get("applied")); restore_extensions(o, "effects" in parts); restore_apps(o); restore_firefox(o); clean_text(list(KITS))
    if not ("gdm" in parts and gdm_kits() == [keep]): remove_gdm()
    for k in kits: delete_files(k, keep == k)
    drop_old_copies(); st.pop("applied", None); st["active"] = None; save(st)
    return o


def begin(kit, parts):
    """Before an install: everything any character changed goes away first, so the new one starts from your own desktop."""
    was = installed(); others = [KITS[k] for k in was if k != kit]
    if others: print(f"  taking off {' and '.join(others)} first (settings, files, wallpapers, timers)", flush=True)
    # downloads stay when the same character goes on again; the older kits' ones don't, they were mixed with other characters
    o = take_off(was, keep=kit if load().get("active") == kit else None, parts=parts.split(","))
    st, now = load(), record()                              # what is there now is yours: the originals, plus whatever you changed since
    for part in ("gsettings", "apps"): now[part] = {a: b for a, b in now[part].items() if not mine(b)}
    now["ext"] = {**now["ext"], **o.get("ext", {})}; now["avatar"] = o.get("avatar") or now["avatar"]
    st["original"] = now; st["active"] = kit; save(st)
    left = [x for x in leftovers(kit) if "login screen" not in x]
    say("still there from another character:\n    " + "\n    ".join(left) if left else "clean: nothing of another character is left" if was
        else "your current look is remembered, so it can come back")


def finish(kit, parts):
    st = load(); st.update(active=kit, parts=parts, applied=snapshot()); save(st)


def remove():
    was = installed()
    if not was: say("no character is installed"); return 0
    take_off(was)
    left = leftovers(None)
    st = load()
    if gdm_kits(): st["original"], st["active"] = st.get("original"), None; save(st)
    else: rm(STATE); rm(BASE / "original-avatar")
    rm(HOME / ".local/bin/avengers") if (HOME / ".local/bin/avengers").is_symlink() else None
    print("Removed. Log out and back in once." if not left else "Removed, except:\n  " + "\n  ".join(left))
    say(f"safety copies stay in {BASE}/backup (delete the folder when you're happy)")
    return 1 if left else 0


def leftovers(active):
    """Anything of a character that isn't the active one."""
    out = []
    for k, T in KITS.items():
        if k == active: continue
        if (CFG / f"systemd/user/{k}-wallpaper.timer").exists(): out.append(f"{T}: wallpaper timer")
        if our_files(k): out.append(f"{T}: {SHARE / k}")
        for p in (HOME / f".themes/{T}", SHARE / f"icons/{T}-Icons", SHARE / f"icons/{T}-Cursor", SHARE / f"sounds/{T}", CFG / f"fish/conf.d/{k}.fish", CFG / f"burn-my-windows/profiles/{k}.conf", *(CFG / k / n for n in CONF_FILES)):
            if p.exists(): out.append(f"{T}: {p}")
        for f in RC_FILES:
            if f".local/share/{k}/" in (read(f) or ""): out.append(f"{T}: a line in {f}")
        for a in app_files():
            if a != "bat" and re.search(rf"\b{k}\b", app_line(a) or "", re.I): out.append(f"{T}: {a} setting")
        for s, key in gkeys():
            if re.search(rf"\b{k}\b", gget(s, key), re.I): out.append(f"{T}: {s} {key}")
        if k in gdm_kits(): out.append(f"{T}: login screen")
    return out


def status():
    st = load(); a = st.get("active"); was = installed()
    print(f"character: {KITS[a] if a else 'none'}")
    if a: print("parts:     " + st.get("parts", "").replace(",", ", "))
    if not a and was: print("found:     " + ", ".join(KITS[k] for k in was) + " (installed by the older separate kits)")
    left = leftovers(a) if a else []
    print("leftovers: " + ("none" if not left else "\n  " + "\n  ".join(left)))


if __name__ == "__main__":
    c, a = (sys.argv[1:] or ["help"])[0], sys.argv[2:]
    if os.getuid() == 0: sys.exit("Run this as yourself, not with sudo.")
    if c == "begin" and len(a) == 2 and a[0] in KITS: begin(*a)
    elif c == "put" and len(a) == 3: gput(*a)
    elif c == "effects-fit": sys.exit(not effects_fit())
    elif c == "look" and len(a) == 2: look(*a)
    elif c == "ext-on" and a: ext_set(a[0], True)
    elif c == "terminals" and len(a) == 5: terminals(*a)
    elif c == "finish" and len(a) == 2 and a[0] in KITS: finish(*a)
    elif c == "saved": st = load(); print(st.get("parts", "") if st.get("active") == a[0] else "")
    elif c == "active": print(load().get("active") or (installed() + [""])[0])
    elif c == "status": status()
    elif c == "remove": sys.exit(remove())
    elif c == "detect": sys.exit(subprocess.run(["bash", "-c", '. "$1"; print_detected', "_", str(Path(__file__).resolve().parent / "lib.sh")]).returncode)
    else: print(__doc__)
