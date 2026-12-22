"""Gargantua: null geodesics of a Schwarzschild black hole (rs = 1) traced to a thin accretion disk seen near edge-on.
Same math as the terminal version in core/interstellar (which is pure Python); this one is vectorized for the wallpaper."""
import numpy as np

RS, BC = 1.0, 3 * np.sqrt(3) / 2          # horizon radius and critical impact parameter (2.598)
THETA0 = np.radians(85.0)                  # camera inclination above the disk plane's pole
DPHI, PHIMAX = 0.004, 3 * np.pi + 0.2


def table(nb=1600, bmax=16.0):
    """u = 1/r along the ray as a function of swept angle phi, for a grid of impact parameters (sqrt-spaced)."""
    s = np.linspace(0, 1, nb); b = 0.2 + (bmax - 0.2) * s ** 2
    n = int(PHIMAX / DPHI) + 1
    U = np.zeros((nb, n)); u = np.zeros(nb); v = 1.0 / b
    f = lambda u: -u + 1.5 * u * u
    for k in range(n):
        U[:, k] = u
        k1u, k1v = v, f(u); k2u, k2v = v + .5 * DPHI * k1v, f(u + .5 * DPHI * k1u)
        k3u, k3v = v + .5 * DPHI * k2v, f(u + .5 * DPHI * k2u); k4u, k4v = v + DPHI * k3v, f(u + DPHI * k3u)
        u = u + DPHI / 6 * (k1u + 2 * k2u + 2 * k3u + k4u); v = v + DPHI / 6 * (k1v + 2 * k2v + 2 * k3v + k4v)
        u = np.where(u > 3, 3, u)         # fell in: stays "inside the horizon"
    return b, U


def lookup(b, U, bq, phi):
    ib = np.interp(bq, b, np.arange(len(b)))
    ip = np.clip(phi / DPHI, 0, U.shape[1] - 1.001)
    i0, p0 = np.floor(ib).astype(int).clip(0, len(b) - 2), np.floor(ip).astype(int)
    fb, fp = ib - i0, ip - p0
    return ((U[i0, p0] * (1 - fp) + U[i0, p0 + 1] * fp) * (1 - fb) + (U[i0 + 1, p0] * (1 - fp) + U[i0 + 1, p0 + 1] * fp) * fb)


def trace(X, Y, tab, rin=3.0, rout=13.0):
    """For image-plane points (X, Y) in rs: per image order n=0 (direct), 1 (over the top / underneath): hit radius r,
    disk azimuth psi, or r=nan if the ray misses the disk. Also b and the shadow flag."""
    b, U = tab
    B = np.hypot(X, Y); Bs = np.maximum(B, 1e-6)
    A, Bz = np.cos(THETA0), (Y / Bs) * np.sin(THETA0)
    phi0 = np.arctan2(A, -Bz)                      # first plane crossing, in (0, pi)
    ex, ey = np.array([0, 1, 0]), None
    out = []
    n_o = np.array([np.sin(THETA0), 0, np.cos(THETA0)])
    # unit vectors: e_X=(0,1,0), e_Y=(-cos t, 0, sin t); b_hat = (X e_X + Y e_Y)/B
    bhx, bhy, bhz = -Y / Bs * np.cos(THETA0), X / Bs, Y / Bs * np.sin(THETA0)
    for n in range(2):
        phi = phi0 + n * np.pi
        u = lookup(b, U, Bs, phi)
        r = np.where((u > 1e-4) & (u < 1.0 / 1.0), 1.0 / np.maximum(u, 1e-6), np.nan)
        px = np.cos(phi) * n_o[0] + np.sin(phi) * bhx
        py = np.cos(phi) * n_o[1] + np.sin(phi) * bhy
        psi = np.arctan2(py, px)
        ok = (r >= rin) & (r <= rout)
        out.append((np.where(ok, r, np.nan), psi))
    return B, out
