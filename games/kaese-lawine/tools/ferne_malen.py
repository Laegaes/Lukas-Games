#!/usr/bin/env python3
"""Rechnet die Bergketten am Horizont (textures/ferne_0..3.webp), halber Rundblick, waagrecht nahtlos.
Kein fertiges Bild, sondern Zutaten, damit Tag, Abendrot und Nacht dieselbe Datei nutzen:
R = Licht, G = Entfernung (Dunst), B = Schnee bzw. Glut, Alpha = Berg oder Himmel. Aufruf: python3 tools/ferne_malen.py [0-3 ...]"""
import sys, pathlib, numpy as np, cv2
from scipy import ndimage as nd
OUT = pathlib.Path(__file__).resolve().parents[1] / "textures"
SS = 2                                         # Überabtastung
W, HP = 3072 * SS, 400 * SS                    # 180 Grad breit
PX = W / np.pi                                 # Bildpunkte je Bogenmass
LO = -0.045                                    # unterster Blickwinkel
R = 2600                                       # Tiefe (log. Abstand), gleiche Auflösung halbiert

def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def feld(lo, hi, seed, w=W // 2, h=R):         # periodisches Rauschen, Mittel 0, Streuung 1
    r = np.random.default_rng(seed)
    n = np.fft.rfft2(r.normal(size=(h, w)))
    k = np.hypot(np.fft.fftfreq(h)[:, None] * h * (w / h), np.fft.rfftfreq(w)[None] * w)
    n *= np.exp(-((np.log(np.maximum(k, .1)) - np.log((lo + hi) / 2)) / 0.33) ** 2) * (k > 0)
    a = np.fft.irfft2(n, s=(h, w))
    return a / a.std()

def grate(seed, basis, okt, scharf=1.0):       # scharfe Bergrücken 0..1
    out, w, amp, tot = 0, 1, 1, 0
    wx, wy = feld(basis, basis * 1.5, seed + 90) * 26, feld(basis, basis * 1.5, seed + 91) * 26
    for o in range(okt):
        f = basis * 2 ** o
        n = 1 - np.minimum(np.abs(feld(f * .8, f * 1.2, seed + o)) * 0.75, 1)
        n = n ** (1.5 * scharf)
        out = out + n * amp * w; tot += amp
        w = np.clip(n * 1.5, 0.15, 1)
        amp *= 0.52
    out /= tot
    yy, xx = np.mgrid[0:R, 0:W // 2]
    return nd.map_coordinates(out, [(yy + wy) % R, (xx + wx) % (W // 2)], order=1, mode="wrap")

def bau(m):
    w = W // 2
    rho = np.linspace(0, 1, R)[:, None]
    th = np.linspace(0, np.pi, w, endpoint=False)[None]
    px = w / np.pi
    def ab(t0, r0):                            # Abstand zu einem Gipfel, waagrecht mit Umlauf, in Bogenmass
        dx = (th - t0 + np.pi / 2) % np.pi - np.pi / 2
        return dx, (rho - r0) * R / px
    def kette(mid, breit, hoch): return np.exp(-((rho - mid) / breit) ** 2) * hoch
    glut = np.zeros((R, w))
    def gipfel(seed, reihen, steil, warp):     # viele kantige Pyramiden: klare Grate, helle und dunkle Flanken
        r = np.random.default_rng(seed)
        fx, fy = feld(26, 40, seed + 1) * warp + feld(60, 90, seed + 2) * warp * 0.45, feld(26, 40, seed + 3) * warp
        h, spitze = np.full((R, w), -0.06), np.full((R, w), 0.1)
        for mid, br, n, lo, hi in reihen:
            for i in range(n):
                t0 = (i + r.uniform(0.15, 0.85)) * np.pi / n; r0 = mid + r.uniform(-br, br); hh = r.uniform(lo, hi)
                lege(t0, r0, hh, steil * r.uniform(0.85, 1.2), r, fx, fy, h, spitze)
        return h, spitze, r, fx, fy
    def lege(t0, r0, hh, st, r, fx, fy, h, spitze, knick=0.0):
        dx, dy = ab(t0, r0)
        dx, dy = dx + fx, dy + fy
        a0, k = r.random() * 6.28, r.integers(4, 6)
        d = np.max([np.cos(a0 + i * 6.2832 / k) * dx + np.sin(a0 + i * 6.2832 / k) * dy for i in range(k)], 0)
        d = np.maximum(d, np.abs(dx) * 0.55)
        f = hh - st * d * (1 + knick * np.clip(1 - d * 9, 0, 1)) + 0.16 * st * d * (1 - np.exp(-d * 7))
        neu = f > h
        h[neu] = f[neu]; spitze[neu] = hh
    if m == 0:                                 # Alpen mit Käsehorn
        h, spitze, r, fx, fy = gipfel(11, [(0.16, 0.05, 15, 0.015, 0.055), (0.46, 0.06, 11, 0.07, 0.15), (0.82, 0.07, 10, 0.13, 0.245)], 0.92, 0.0065)
        lege(1.03, 0.60, 0.315, 1.25, np.random.default_rng(8), fx * 0.7, fy * 0.7, h, spitze, 0.75)
    elif m == 1:                               # Eiszacken
        h, spitze, r, fx, fy = gipfel(21, [(0.16, 0.05, 17, 0.02, 0.08), (0.46, 0.07, 15, 0.09, 0.19), (0.82, 0.08, 14, 0.17, 0.33)], 1.75, 0.0045)
    elif m == 2:                               # Vulkankette mit rauchendem Hauptkegel
        g = grate(300, 9, 6)
        h = -0.05 + g * (kette(0.2, 0.09, 0.15) + kette(0.85, 0.12, 0.20)) * (0.8 + 0.2 * feld(3, 5, 320))
        for t0, r0, hh, br in [(1.05, 0.55, 0.30, 0.42), (2.35, 0.72, 0.19, 0.26), (0.2, 0.78, 0.15, 0.22)]:
            dx, dy = ab(t0, r0)
            d = np.hypot(dx, dy)
            k = hh * np.exp(-d / (br * 0.42)) * 1.25 + (g - 0.45) * 0.05 * ss(0, 0.1, d) - 0.03
            krater = hh * 0.86
            k = np.where(k > krater, krater - (k - krater) * 0.8, k)
            h = np.maximum(h, k)
            a = np.arctan2(dy, dx)
            adern = np.zeros_like(k)
            for aa, ww, ll in [(-1.9, .10, .30), (-1.35, .07, .38), (-1.0, .05, .20), (-2.4, .06, .22), (-0.6, .05, .16)]:
                wob = 0.16 * np.sin(d * 46 + aa * 9) + 0.07 * np.sin(d * 120 + aa * 5)
                adern = np.maximum(adern, (1 - ss(ww * 0.6, ww, np.abs((a - aa + wob + np.pi) % (2 * np.pi) - np.pi))) * (1 - ss(ll * br * 1.4, ll * br * 2.2, d)))
            glut = np.maximum(glut, np.where(k >= h - 1e-6, np.maximum(adern, ss(krater - 0.012, krater - 0.004, k)), 0))
    else:                                      # Krater-Ringe und runde Käsekuppen
        g = grate(400, 7, 4, 0.7)
        h = -0.05 + (0.45 + 0.17 * feld(5, 9, 420) + 0.05 * feld(16, 26, 421)) * (kette(0.2, 0.1, 0.12) + kette(0.52, 0.12, 0.21) + kette(0.85, 0.12, 0.30))
        r = np.random.default_rng(4)
        for _ in range(34):
            dx, dy = ab(r.random() * np.pi, r.uniform(0.1, 0.9)); rad = r.uniform(0.04, 0.17)
            d = np.hypot(dx, dy) / rad
            h += (np.exp(-((d - 1) / 0.16) ** 2) * 0.30 - (1 - ss(.5, .98, d)) * 0.22) * rad
    # Licht: Sonne von links vorn, dazu Schlagschatten entlang der Kette
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * px * 0.5
    gy = np.gradient(h, axis=0) * px
    n = np.stack([-gx, -gy, np.ones_like(h)]) / np.sqrt(gx ** 2 + gy ** 2 + 1)
    L = np.array([-0.70, -0.38, 0.60]); L /= np.linalg.norm(L)
    lam = np.tensordot(L, n, 1)
    best = h.copy()
    for k in range(2, 150, 3): best = np.maximum(best, np.roll(h, k, 1) - k / px * 0.75)
    schatten = 1 - ss(0.0, 0.012, best - h)
    ao = np.clip((h - nd.gaussian_filter(h, (14, 14), mode=("nearest", "wrap"))) * 9 + 0.5, 0, 1)
    licht = (ss(-0.05, 0.35, lam) * 0.55 + ss(0.35, 0.75, lam) * 0.45) * schatten * 0.74 + ao * 0.26
    if m == 2: extra = glut
    elif m == 3: extra = ss(0.3, 0.7, ao)
    else:
        steil = np.hypot(gx, gy)
        tiefe = (spitze - h) / np.maximum(spitze + 0.05, 0.05) + feld(50, 80, 520) * 0.05 + (lam - 0.4) * 0.16     # auf der Schattenseite reicht der Schnee tiefer
        extra = (1 - ss(0.36, 0.40, tiefe)) * ss(0.05, 0.09, spitze) if m == 0 else 1 - 0.75 * ss(0.30, 0.34, tiefe) * (1 - ss(0.60, 0.64, tiefe + feld(20, 40, 531) * 0.05))
    # Sichtbares je Spalte: erster Punkt, der höher steht als alles davor
    cm = np.maximum.accumulate(h, 0)
    el = np.tan(LO + (np.arange(HP) + 0.5) / PX)
    out = np.zeros((HP, W, 4), np.float32)
    for c in range(w):
        j = np.searchsorted(cm[:, c], el)
        ok = j < R
        jj = np.minimum(j, R - 1)
        for q in (0, 1):
            col = out[::-1, c * 2 + q]
            col[:, 0] = licht[jj, c]; col[:, 1] = rho[jj, 0]; col[:, 2] = extra[jj, c]; col[:, 3] = ok
    a = out[..., 3:]
    im = cv2.resize(np.dstack([out[..., :3] * a, a]), (W // SS, HP // SS), interpolation=cv2.INTER_AREA)
    al = im[..., 3:]
    ix = nd.distance_transform_edt(al[..., 0] < 0.5, return_distances=False, return_indices=True)
    rgb = im[..., :3] / np.maximum(al, 1e-3)
    rgb = np.where(al < 0.5, rgb[ix[0], ix[1]], rgb)                     # Farbe über die Kante ziehen, kein Saum
    im = np.dstack([rgb[..., ::-1], 0.004 + 0.996 * al])
    f = OUT / f"ferne_{m}.webp"
    cv2.imwrite(str(f), (np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 84])
    print(f, im.shape, f.stat().st_size // 1024, "KB")
    b = (np.clip(im, 0, 1) * 255).astype(np.uint8)
    cv2.imwrite(f"{sys.argv[1]}/ferne_{m}.png", np.vstack([b[..., 2], b[..., 1], b[..., 0]])) if len(sys.argv) > 1 and "/" in sys.argv[1] else None

if __name__ == "__main__":
    for x in [a for a in sys.argv[1:] if a.isdigit()] or range(4): bau(int(x))
