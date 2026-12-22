#!/usr/bin/env python3
"""Generate Interstellar's default (original) art: wallpaper, breathing pulse, login background, avatar, Chrome NTP.
No third-party art: Gargantua is ray-traced here (Schwarzschild null geodesics, thin disk), the Endurance is drawn as a
silhouette. Usage: make_interstellar_art.py OUTDIR"""
import math, sys, pathlib
import numpy as np, cv2
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import garg_np as G

out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
W, H = 3840, 1080
SPACE = np.array([11, 7, 5], np.float32)          # BGR deep space


def ramp(v):
    """Disk heat -> BGR: dark umber, burnt orange, amber, cream-white."""
    v = np.clip(v, 0, 1.6)[..., None]
    stops = [(0.0, (8, 14, 28)), (0.25, (14, 46, 120)), (0.55, (40, 120, 226)), (0.9, (120, 200, 255)), (1.3, (225, 244, 255)), (1.6, (255, 252, 250))]
    res = np.zeros(v.shape[:-1] + (3,), np.float32)
    for (a, ca), (b, cb) in zip(stops, stops[1:]):
        m = ((v[..., 0] >= a) & (v[..., 0] <= b))
        f = ((v[..., 0] - a) / (b - a))[..., None]
        res = np.where(m[..., None], np.array(ca, np.float32) * (1 - f) + np.array(cb, np.float32) * f, res)
    return res


def gargantua(w=1920, h=1080, scale=56.0, tab=None):
    """Float BGR image of the black hole, centered; scale = pixels per rs."""
    tab = tab or G.table(900, 18.0)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    X, Y = (xx - w / 2) / scale, (h / 2 - yy) / scale
    B, hits = G.trace(X, Y, tab, rin=1.35, rout=13.0)
    img = np.zeros((h, w, 3), np.float32); img[:] = SPACE
    heat = np.zeros((h, w), np.float32)
    for n, (r, psi) in enumerate(hits):
        ok = ~np.isnan(r); rr = np.where(ok, r, 5.0)
        tex = 0.72 + 0.28 * np.sin(rr * 7.0 + 3 * np.sin(rr * 1.7)) * np.cos(psi * 3 + rr * 0.9)
        e = (2.6 / rr) ** 1.35 * tex * (1 + 0.18 * np.sin(psi)) ** 3
        e *= np.clip((rr - 1.35) / 0.5, 0, 1) * np.clip((13.0 - rr) / 3.0, 0, 1)
        heat = np.where(ok, np.maximum(heat, e * (1.0 if n == 0 else 0.92)), heat)
    shadow = B < G.BC * 0.995
    heat = np.where(shadow & (heat < 0.01), 0, heat)
    img = np.where((heat > 0.002)[..., None], ramp(heat * 0.9), img)
    return img, heat


def stars(img, seed, n=900, region=None):
    rng = np.random.default_rng(seed); h, w = img.shape[:2]
    x0, x1 = region or (0, w)
    for _ in range(n):
        x, y = int(rng.uniform(x0, x1)), int(rng.uniform(0, h)); b = float(rng.random() ** 3)
        c = (np.array([205, 190, 175]) * (0.25 + 0.75 * b)).astype(int)
        cv2.circle(img, (x, y), 1 if b < 0.9 else 2, tuple(int(v) for v in c), -1, cv2.LINE_AA)


def bloom(img, k1=3, k2=14, a1=0.55, a2=0.55):
    small = cv2.resize(img, (img.shape[1] // 4, img.shape[0] // 4), interpolation=cv2.INTER_AREA)
    g1 = cv2.resize(cv2.GaussianBlur(small, (0, 0), k1), img.shape[1::-1]); g2 = cv2.resize(cv2.GaussianBlur(small, (0, 0), k2), img.shape[1::-1])
    return cv2.add(cv2.add(img, cv2.convertScaleAbs(g1, alpha=a1)), cv2.convertScaleAbs(g2, alpha=a2))


def endurance(img, cx, cy, R, ang=0.0):
    """The Endurance: a ring of 12 modules around a hub, lit amber from Gargantua's side, seen at a shallow angle."""
    tilt = 0.34; col_dark, col_lit = (46, 38, 32), (88, 150, 214)
    cv2.ellipse(img, (cx, cy), (R, int(R * tilt)), 0, 0, 360, (36, 30, 26), max(2, R // 70), cv2.LINE_AA)
    for k in range(12):
        a = 2 * math.pi * k / 12 + ang
        px, py = cx + R * math.cos(a), cy + R * tilt * math.sin(a)
        lit = 0.5 + 0.5 * math.cos(a - 0.4)
        c = tuple(int(col_dark[i] + (col_lit[i] - col_dark[i]) * lit * 0.85) for i in range(3))
        w, h = int(R * 0.11), int(R * 0.05 * (0.7 + 0.5 * math.sin(a) ** 2))
        cv2.rectangle(img, (int(px - w / 2), int(py - h / 2)), (int(px + w / 2), int(py + h / 2)), c, -1, cv2.LINE_AA)
    for k in range(0, 12, 2):                                                      # spokes
        a = 2 * math.pi * k / 12 + ang
        cv2.line(img, (cx, cy), (int(cx + R * 0.9 * math.cos(a)), int(cy + R * tilt * 0.9 * math.sin(a))), (40, 34, 30), max(1, R // 160), cv2.LINE_AA)
    cv2.rectangle(img, (cx - R // 40, cy - int(R * 0.22)), (cx + R // 40, cy + int(R * 0.22)), (70, 100, 130), -1, cv2.LINE_AA)   # hub axis
    cv2.circle(img, (cx, cy), R // 12, (120, 190, 235), -1, cv2.LINE_AA)


def wallpaper(gain=1.0, tab=None):
    img = np.zeros((H, W, 3), np.float32); img[:] = SPACE
    g, heat = gargantua(1920, H, 56.0, tab)
    img[:, 1920:] = g
    base = np.clip(img, 0, 255).astype(np.uint8)
    stars(base, 4, 800, (0, 3840))
    bg = base[:, :1920].astype(np.float32)                                       # left screen: a dim glow of the same light
    yy, xx = np.mgrid[0:H, 0:1920].astype(np.float32)
    glow = np.exp(-(((xx - 1300) / 520) ** 2 + ((yy - 540) / 380) ** 2)) * 30
    bg += glow[..., None] * np.array([0.35, 0.65, 1.0], np.float32)
    left = np.clip(bg, 0, 255).astype(np.uint8)
    endurance(left, 900, 540, 440, 0.5)
    base[:, :1920] = left
    layer = np.zeros_like(base); layer[:, 1920:] = np.clip(g * 0.9 * gain, 0, 255).astype(np.uint8); layer[:, :1920] = left
    lit = bloom(base, 3, 14, 0.5 * gain, 0.55 * gain)
    vig = (1 - 0.55 * (((np.mgrid[0:H, 0:W][1] % 1920) - 960) / 960.0) ** 2)[..., None]
    lit = (lit * vig).astype(np.uint8)
    noise = np.random.default_rng(1).normal(0, 1.3, lit.shape).astype(np.float32)
    return np.clip(lit + noise, 0, 255).astype(np.uint8)


tab = G.table(900, 18.0)
base, pulse = wallpaper(1.0, tab), wallpaper(1.5, tab)
cv2.imwrite(str(out / "interstellar-wallpaper-3840x1080.jpg"), base, [cv2.IMWRITE_JPEG_QUALITY, 92])
cv2.imwrite(str(out / "interstellar-wallpaper-pulse.jpg"), pulse, [cv2.IMWRITE_JPEG_QUALITY, 92])
cv2.imwrite(str(out / "ntp.jpg"), base[:, 1920:], [cv2.IMWRITE_JPEG_QUALITY, 88])
cv2.imwrite(str(out / "interstellar-login.jpg"), (base[:, 1920:] * 0.85).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90])
g2, _ = gargantua(512, 512, 24.0, tab); av = bloom(np.clip(g2, 0, 255).astype(np.uint8), 2, 8, 0.5, 0.5)
cv2.imwrite(str(out / "interstellar-avatar.png"), av)
print("ok", sorted(p.name for p in out.iterdir()))
