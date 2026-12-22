#!/usr/bin/env python3
"""Malt die nahtlosen Bodenbilder (textures/boden_*.webp). Braucht numpy, scipy, opencv.
RGB = Pinselstruktur um 0.5 (wird im Spiel mit 2 x Bergfarbe multipliziert), Alpha = Besonderheit des Bergs:
Wiese: Blüten, Schnee: Glitzer, Lava: Glut in den Ritzen, Mond: Käselöcher. Aufruf: python3 tools/boden_malen.py [name ...]"""
import sys, pathlib, numpy as np, cv2
from scipy import ndimage as nd
from scipy.spatial import cKDTree
OUT = pathlib.Path(__file__).resolve().parents[1] / "textures"
N = 1024
rng = np.random.default_rng(7)

def noise(n, lo, hi, seed, power=1.0):                       # periodisch, weil im Frequenzraum gebaut; 0..1
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.normal(size=(n, n)))
    k = np.hypot(np.fft.fftfreq(n)[:, None], np.fft.fftfreq(n)[None]) * n
    f *= np.where((k >= lo) & (k <= hi), 1.0 / np.maximum(k, 1) ** power, 0)
    a = np.fft.ifft2(f).real
    a = (a - a.mean()) / a.std()
    return np.clip(a * 0.22 + 0.5, 0, 1)

def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def poly(im, pts, col):                                      # mit Umlauf über alle Ränder
    n = im.shape[0]
    lo, hi = pts.min(0), pts.max(0)
    for ox in (-n, 0, n):
        for oy in (-n, 0, n):
            if hi[0] + ox < 0 or lo[0] + ox > n or hi[1] + oy < 0 or lo[1] + oy > n: continue
            cv2.fillPoly(im, [np.round((pts + [ox, oy]) * 16).astype(np.int32)], col, cv2.LINE_AA, 4)

def voronoi(n, cnt, seed, relax=2):                          # F1, F2, Nummer, Mittelpunkte (periodisch)
    r = np.random.default_rng(seed)
    p = r.random((cnt, 2)) * n
    yx = np.stack(np.mgrid[0:n, 0:n][::-1], -1).reshape(-1, 2).astype(float)
    for i in range(relax + 1):
        d, ix = cKDTree(p, boxsize=n).query(yx, k=2)
        if i == relax: break
        dv = (yx - p[ix[:, 0]] + n / 2) % n - n / 2
        w = np.bincount(ix[:, 0], minlength=cnt).clip(1)
        p = (p + np.stack([np.bincount(ix[:, 0], dv[:, k], cnt) / w for k in (0, 1)], -1)) % n
    return d[:, 0].reshape(n, n), d[:, 1].reshape(n, n), ix[:, 0].reshape(n, n), p

def relief(h, strength):                                     # Licht von links oben auf ein Höhenbild
    gx = np.roll(h, -1, 1) - np.roll(h, 1, 1)
    gy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    return (gx + gy) * strength

def save(name, rgb, a, q=86):
    rgb = rgb - rgb.mean((0, 1)) + 0.5
    im = np.dstack([rgb[..., ::-1], 0.2 + 0.8 * a])               # nie 0: WebP verschmiert sonst die Farbe
    im = (np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8)
    OUT.mkdir(exist_ok=True)
    f = OUT / f"boden_{name}.webp"
    cv2.imwrite(str(f), im, [cv2.IMWRITE_WEBP_QUALITY, q])
    print(f, f.stat().st_size // 1024, "KB")

def wiese():                                                 # Kachel = 8 m
    n = N * 2
    im = np.full((n, n, 3), (0.27, 0.30, 0.30), np.float32)
    im += (noise(n, 2, 9, 3)[..., None] - 0.5).astype(np.float32) * 0.14
    flow, tone = noise(n, 1, 4, 5), noise(n, 2, 7, 6)
    cnt = 15000
    for i in range(cnt):
        x, y = rng.random(2) * n
        t = tone[int(y), int(x)]
        lift = i / cnt                                       # später gemalt = weiter oben = heller
        a = -np.pi / 2 + (flow[int(y), int(x)] - 0.5) * 3.2 + rng.normal() * 0.55
        L, w = rng.uniform(44, 104), rng.uniform(5.5, 10.5)
        bend = rng.normal() * 0.35
        u = np.array([np.cos(a), np.sin(a)]); v = np.array([-u[1], u[0]])
        s = np.linspace(0, 1, 6)[:, None]
        mid = np.array([x, y]) + u * L * s + v * L * bend * s * s
        half = v * w * (1 - s ** 1.6) * (0.55 + 0.9 * s * (1 - s) * 2)
        val = 0.30 + 0.20 * lift + 0.17 * (t - 0.5) + rng.normal() * 0.035
        warm = rng.random()
        root = np.array([0.86, 0.98, 1.06]) * val * 0.80
        tip = np.array([1.13, 1.05, 0.72 + 0.2 * (1 - warm)]) * (val + 0.10 + 0.05 * warm)
        for k in range(5):
            c = root + (tip - root) * ((k + 0.5) / 5) ** 1.2
            poly(im, np.vstack([mid[k:k + 2] - half[k:k + 2], (mid[k:k + 2] + half[k:k + 2])[::-1]]), tuple(map(float, c)))
    al = np.zeros((n, n), np.float32)
    for i in range(95):                                      # Blüten: Blätter 0.6, Mitte 1.0
        x, y = rng.random(2) * n
        r = rng.uniform(13, 21)
        k5, a0 = 5 + int(rng.random() < 0.3), rng.random() * 6
        for k in range(k5):
            b = a0 + k * 6.2832 / k5
            cx, cy = x + np.cos(b) * r * 0.75, y + np.sin(b) * r * 0.75
            poly(al, np.array([[cx + np.cos(t) * r * 0.55, cy + np.sin(t) * r * 0.55] for t in np.linspace(0, 6.28, 14)]), 0.6)
        poly(al, np.array([[x + np.cos(t) * r * 0.42, y + np.sin(t) * r * 0.42] for t in np.linspace(0, 6.28, 12)]), 1.0)
    save("wiese", cv2.resize(im, (N, N), interpolation=cv2.INTER_AREA), cv2.resize(al, (N, N), interpolation=cv2.INTER_AREA))

def schnee():                                                # weiche Windwellen, Kachel = 8 m
    n = N
    y, x = np.mgrid[0:n, 0:n] / n
    warp = (noise(n, 1, 4, 11) - 0.5) * 1.0 + (noise(n, 4, 14, 12) - 0.5) * 0.35
    u = (y * 9 + x * 2 + warp * 1.6) % 1
    h = ss(0, 0.72, u) * (1 - ss(0.78, 1.0, u))              # sanft hoch, steil ab
    h = nd.gaussian_filter(h, 9, mode="wrap") * ss(0.35, 0.75, noise(n, 1, 4, 13)) + noise(n, 2, 26, 14, 1.2) * 0.7
    l = relief(nd.gaussian_filter(h, 2.0, mode="wrap"), 3.2)
    v = 0.5 + np.clip(l, -0.16, 0.10) + (noise(n, 60, 300, 15, 0.3) - 0.5) * 0.03
    cold = np.clip(0.53 - v, 0, 1)[..., None]
    rgb = v[..., None] + cold * np.array([-0.5, -0.1, 0.25])
    al = np.zeros((n, n), np.float32)
    for i in range(420):
        px, py = rng.random(2) * n
        r = rng.uniform(1.6, 3.6)
        poly(al, np.array([[px, py - r * 1.7], [px + r * .5, py - r * .5], [px + r * 1.7, py], [px + r * .5, py + r * .5], [px, py + r * 1.7], [px - r * .5, py + r * .5], [px - r * 1.7, py], [px - r * .5, py - r * .5]]), float(rng.uniform(0.5, 1)))
    save("schnee", rgb, al)

def lava():                                                  # erkaltete Schollen mit Glut in den Ritzen, Kachel = 10 m
    n = N
    wx, wy = (noise(n, 2, 14, 21) - 0.5) * 90, (noise(n, 2, 14, 22) - 0.5) * 90
    f1, f2, ix, p = voronoi(n, 60, 23, 1)
    yy, xx = np.mgrid[0:n, 0:n]
    co = [(yy + wy) % n, (xx + wx) % n]
    edge = nd.map_coordinates(f2 - f1, co, order=1, mode="wrap")
    cell = nd.map_coordinates(ix, co, order=0, mode="wrap")
    dome = ss(0, 46, edge) * 0.8
    f1b, f2b, ixb, _ = voronoi(n, 900, 24, 1)
    crumb = ss(0, 9, nd.map_coordinates(f2b - f1b, co, order=1, mode="wrap"))
    ropes = np.sin((yy * 0.10 + noise(n, 2, 9, 25) * 34 + cell * 2.1)) * 0.5 + 0.5     # Fladenlava-Wülste
    h = dome + ropes * 0.10 + crumb * 0.06 + noise(n, 8, 60, 26) * 0.12
    r = np.random.default_rng(3)
    tone = (r.random(60)[cell] - 0.5) * 0.13
    v = 0.46 + tone + np.clip(relief(nd.gaussian_filter(h, 1.4, mode="wrap"), 2.2), -0.2, 0.26) + ropes * 0.04 - (1 - ss(3, 26, edge)) * 0.22
    rgb = v[..., None] * np.array([1.04, 0.97, 1.0]) + np.clip(v - 0.5, 0, 1)[..., None] * np.array([0.25, 0.1, -0.05])
    hot = ss(0.40, 0.62, noise(n, 1, 5, 27))                 # nicht jede Ritze glüht
    al = np.clip((1 - ss(1.5, 11, edge)) * hot + (1 - ss(6, 40, edge)) * hot * 0.22, 0, 1)
    save("lava", rgb, al)

def mond():                                                  # Käsestaub mit Kratern und Löchern, Kachel = 10 m
    n = N
    yy, xx = np.mgrid[0:n, 0:n]
    h = noise(n, 2, 30, 31, 1.3) * 0.5
    al = np.zeros((n, n))
    done = []
    r0 = np.random.default_rng(5)
    for rad in [92, 70, 58, 48, 44] + [34] * 7 + [24] * 12 + [15] * 26 + [9] * 60:
        for _ in range(60):
            c = r0.random(2) * n
            if all(np.hypot(*((c - q + n / 2) % n - n / 2)) > rad * 1.25 + s * 1.25 for q, s in done): break
        done.append((c, rad))
        d = np.hypot((xx - c[0] + n / 2) % n - n / 2, (yy - c[1] + n / 2) % n - n / 2) / rad
        k = rad / 60
        h += (np.exp(-((d - 1.0) / 0.17) ** 2) * 0.40 - (1 - ss(0.45, 0.98, d)) * 0.55) * k
        al = np.maximum(al, (1 - ss(0.72, 0.92, d)) * (1.0 if rad < 60 else 0.55))
    l = relief(nd.gaussian_filter(h, 1.6, mode="wrap"), 3.2)
    v = 0.5 + np.clip(l, -0.22, 0.16) + (noise(n, 40, 260, 32, 0.5) - 0.5) * 0.09
    cold = np.clip(0.5 - v, 0, 1)[..., None]
    save("mond", v[..., None] + cold * np.array([-0.1, -0.35, 0.1]), al)

def fels():                                                  # facettierter Fels für alle Hänge, Kachel = 14 m
    n = N
    yy, xx = np.mgrid[0:n, 0:n]
    wx, wy = (noise(n, 4, 40, 41) - 0.5) * 22, (noise(n, 4, 40, 42) - 0.5) * 22
    r = np.random.default_rng(9)
    v = np.zeros((n, n)); depth = np.ones((n, n))
    for cnt, amp, seed, dark in [(40, 0.20, 43, 0.17), (190, 0.10, 44, 0.03)]:
        f1, f2, ix, p = voronoi(n, cnt, seed, 0)
        co = [(yy + wy) % n, (xx + wx) % n]
        cell = nd.map_coordinates(ix, co, order=0, mode="wrap")
        e = nd.map_coordinates(f2 - f1, co, order=1, mode="wrap")
        ax, ay = r.normal(size=cnt), r.normal(size=cnt)
        dx = (co[1] - p[cell, 0] + n / 2) % n - n / 2
        dy = (co[0] - p[cell, 1] + n / 2) % n - n / 2
        tilt = (dx * ax[cell] + dy * ay[cell]) / np.sqrt(n * n / cnt)
        v += (r.random(cnt)[cell] - 0.5) * amp * 1.5 + np.clip(tilt, -1, 1) * amp * 0.8
        v += np.exp(-((e - 7) / 3.5) ** 2) * amp * 0.55       # heller Grat neben der Kante
        v -= (1 - ss(0, 5, e)) * dark
        depth *= ss(0, 9, e) * 0.5 + 0.5
    v = nd.gaussian_filter(v, 0.8, mode="wrap") + 0.5 + (noise(n, 20, 160, 45, 0.7) - 0.5) * 0.05
    warm = (noise(n, 1, 6, 46) - 0.5)[..., None]
    save("fels", v[..., None] + warm * np.array([0.12, 0.0, -0.12]), np.clip(depth * 0.7 + noise(n, 2, 24, 47) * 0.5 - 0.1, 0, 1))

def rauschen():                                              # grosse Flecken (R grob, G mittel, B fein), bricht Wiederholungen auf
    n = 256
    im = np.dstack([noise(n, 1, 4, 51, 0.5), noise(n, 3, 12, 52, 0.7), noise(n, 10, 60, 53, 0.7)])
    f = OUT / "rauschen.webp"
    cv2.imwrite(str(f), (np.clip(im[..., ::-1], 0, 1) * 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
    print(f, f.stat().st_size // 1024, "KB")

if __name__ == "__main__":
    for k in sys.argv[1:] or ["wiese", "schnee", "lava", "mond", "fels", "rauschen"]: globals()[k]()
