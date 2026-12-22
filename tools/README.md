# tools - rebuild the assets

Everything binary in this repo is generated, so you can rebuild or retune it (Ubuntu with `yaru-theme-*`, python3-numpy/pil/scipy, opencv, ffmpeg):

```bash
python3 tools/interstellar_colors.py                                  # self-check of the color mapping
python3 tools/build_interstellar_assets.py theme  ubuntu/Interstellar
python3 tools/build_interstellar_assets.py icons  icons-cursor/Interstellar-Icons
python3 tools/build_interstellar_assets.py cursor icons-cursor/Interstellar-Cursor
python3 tools/make_interstellar_art.py /tmp/art                       # wallpaper, avatar, login, new-tab art (ray-traced Gargantua)
python3 tools/build_interstellar_assets.py gdm    gdm/gnome-shell-theme.gresource gdm/interstellar-login.jpg
python3 tools/build_interstellar_sounds.py desktop/sounds/Interstellar/stereo
```

`interstellar_colors.yaru_remap` keeps every Yaru color's meaning: the accent becomes burnt amber, orange and yellow become bright amber,
blue and purple become glacier ice, greys become deep-space blue and cool silver. Change the hues at the top of that file to retune everything.
`garg_np.py` is the Gargantua renderer: Schwarzschild null geodesics traced to a thin accretion disk.
