#!/usr/bin/env python3
"""Erzeugt Musik, Stimmen und Geräusche komplett selbst (keine fremden Aufnahmen) und misst sie.
python3 tools/make_audio.py          -> audio/*.wav neu erzeugen und Messwerte zeigen
python3 tools/make_audio.py messen   -> nur die vorhandenen Dateien messen"""
import numpy as np, wave, pathlib, sys
from scipy.signal import lfilter
R = 22050
out = pathlib.Path(__file__).resolve().parent.parent / "audio"
rng = np.random.default_rng(4)
PEAK = .85               # keine Datei geht höher
LEISE, NORMAL, LAUT = -23, -19, -17      # Ziel-Lautheit (lauteste 200 ms, K-bewertet wie bei LUFS)

def kfilter(x):          # Ohr-Kurve nach ITU-R BS.1770, für unsere Abtastrate berechnet
    def biquad(x, f0, q, gain=None):
        k = np.tan(np.pi * f0 / R); a0 = 1 + k / q + k * k
        a = [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0]
        if gain is None: return lfilter([1, -2, 1], a, x)
        vh = 10 ** (gain / 20); vb = vh ** .4996667741545416
        return lfilter([(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0], a, x)
    return biquad(biquad(x, 1681.974450955533, .7071752369554196, 3.999843853973347), 38.13547087602444, .5003270373238773)
def loud(x, win=.2):     # lautestes Fenster; win=0: ganze Datei
    y = kfilter(np.asarray(x, float)) ** 2
    if win == 0: return -.691 + 10 * np.log10(max(y.mean(), 1e-12))
    n = int(win * R); y = np.concatenate([y, np.zeros(n)]); c = np.concatenate([[0], np.cumsum(y)])
    return -.691 + 10 * np.log10(max(((c[n:] - c[:-n]) / n).max(), 1e-12))
def soft(x):             # Spitzen weich abrunden statt abschneiden
    a = np.abs(x); return np.where(a > .6, np.sign(x) * (.6 + (PEAK - .6) * np.tanh((a - .6) / (PEAK - .6))), x)

def raw(name, x):
    with wave.open(str(out / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
def save(name, x, ziel=NORMAL, win=.2):
    x = np.asarray(x, float); x = x - x.mean()
    for _ in range(4): x = soft(x * 10 ** ((ziel - loud(x, win)) / 20))
    raw(name, x)

def messen():
    bad = 0
    print(f"{'Datei':<16}{'Sek.':>6}{'Spitze':>8}{'Lautheit':>10}")
    for f in sorted(out.glob("*.wav")):
        with wave.open(str(f)) as w: x = np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768
        pk = np.abs(x).max(); clip = pk > PEAK + .01; bad += clip
        print(f"{f.stem:<16}{len(x) / R:>6.2f}{pk:>8.2f}{loud(x, 0 if len(x) > 6 * R else .2):>10.1f}{'  ÜBERSTEUERT' if clip else ''}")
    lay = []
    for n in SCHICHT:
        with wave.open(str(out / f"{n}.wav")) as w: lay.append(np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768)
    assert len({len(x) for x in lay}) == 1, "Musik-Schichten sind verschieden lang"
    for i in range(len(lay)):
        m = sum(lay[:i + 1]); print(f"Alm mit {i + 1} Schicht(en): Lautheit {loud(m, 0):.1f}, Spitze vor dem Musikregler {np.abs(m).max():.2f}")
    print("Übersteuerte Dateien:", bad)
    return bad
SCHICHT = ["musik_alm", "alm_akkord", "alm_melodie", "alm_schlag", "alm_blech"]
if sys.argv[1:] == ["messen"]: sys.exit(1 if messen() else 0)

def t(d): return np.arange(int(d * R)) / R
def hz(n): return 440 * 2 ** ((n - 69) / 12)
def env(x, a=.01, r=.05):
    n = len(x); e = np.ones(n); A = min(int(a * R), n); Q = min(int(r * R), n)
    e[:A] = np.linspace(0, 1, A); e[n - Q:] *= np.linspace(1, 0, Q); return x * e
def low(x, k):
    n = int(k); return np.convolve(x, np.ones(n) / n, "same")

def reed(n, d):          # Akkordeon
    x = t(d); f = hz(n); y = 0
    for det in (-.004, 0, .005):
        for h, a in ((1, 1), (2, .55), (3, .42), (4, .2), (5, .16), (7, .06)):
            y = y + a * np.sin(2 * np.pi * f * h * (1 + det) * x + h)
    return env(y * (1 + .1 * np.sin(2 * np.pi * 6 * x)), .015, .05) * .16
def tuba(n, d):
    x = t(d); f = hz(n)
    return env((np.sin(2*np.pi*f*x) + .5*np.sin(4*np.pi*f*x) + .25*np.sin(6*np.pi*f*x)) * np.exp(-x * 3), .012, .05) * .75
def bell(n, d=.6):
    x = t(d); f = hz(n)
    return (np.sin(2*np.pi*f*x) + .5*np.sin(2*np.pi*f*2.76*x) * np.exp(-x*6)) * np.exp(-x * 7) * .3
def snare(): x = t(.12); return rng.standard_normal(len(x)) * np.exp(-x * 38) * .28
def kick(): x = t(.2); return np.sin(2*np.pi*(48*x + 9*(1-np.exp(-x*30)))) * np.exp(-x * 15) * .95
def hat(): x = t(.05); y = rng.standard_normal(len(x)); return (y - low(y, 4)) * np.exp(-x * 80) * .3

CH = {"G": (43, 59, 62, 67), "C": (48, 60, 64, 67), "D": (50, 57, 62, 66), "e": (52, 59, 64, 67), "a": (45, 57, 60, 64)}
PROG = "G G D D D D G G G G C C D D G G e e a a D D G G C C G G D D G G".split()   # halbe Takte
A = [67,71,74,71, 66,69,72,69, 72,69,66,69, 71,74,79,0, 79,78,79,74, 76,72,76,79, 78,76,74,72, 71,69,67,0]
B = [76,0,79,76, 72,0,76,72, 74,72,69,66, 67,71,74,79, 76,79,84,79, 74,79,83,79, 78,74,72,69, 67,74,67,0]

def pluck(n, d):         # Hackbrett
    x = t(d); f = hz(n)
    return env(sum(np.sin(2*np.pi*f*h*(1 + .0004*h*h)*x) * np.exp(-x * (4 + 3*h)) / h for h in range(1, 7)), .002, .04) * .3
def brass(n, d):
    x = t(d); f = hz(n); g = np.minimum(x / .06, 1)
    return env(sum(np.sin(2*np.pi*f*h*x + .02*np.sin(2*np.pi*5*x)*h) * g ** (h * .5) / h ** 1.1 for h in range(1, 9)), .02, .08) * .3
def third(n):            # zweite Stimme: eine Terz tiefer in G-Dur
    G = [0, 2, 4, 6, 7, 9, 11]; o, k = divmod(n, 12); i = G.index(k) if k in G else 0
    return (o * 12 + G[i - 2]) if i >= 2 else (o - 1) * 12 + G[i - 2]

class Band:              # Endlosschleife: der Ausklang läuft vorn wieder hinein
    def __init__(s, bpm): s.e = 60 / bpm / 2; s.n = int(round(64 * s.e * R)); s.x = np.zeros(s.n)
    def put(s, x, takt, g=1.0): np.add.at(s.x, (int(round(takt * s.e * R)) + np.arange(len(x))) % s.n, x * g)
MEL = [(i, n, 1.9 if (A + B)[(i + 1) % 64] == 0 else .92) for i, n in enumerate(A + B) if n]

def fahrt():
    b = Band(158); e = b.e
    for i, c in enumerate(PROG):
        r, *tri = CH[c]; at = i * 2
        b.put(tuba(r if i % 2 == 0 else r - 5 if r > 45 else r + 7, e * .95), at)
        for n in tri: b.put(reed(n, e * .55), at + 1, .42)
        b.put(kick(), at); b.put(snare(), at + 1)
        for q in range(4): b.put(hat(), at + q / 2)
    for i, n, h in MEL:
        b.put(reed(n + (12 if i >= 32 else 0), e * h), i, .95); b.put(bell(n + 12), i, .35)
    return b.x

def alm():               # fünf gleich lange Schichten, das Spiel blendet sie mit der Größe des Imperiums ein
    L = [Band(104) for _ in SCHICHT]; e = L[0].e
    for i, c in enumerate(PROG):
        r, *tri = CH[c]; at = i * 2; low5 = r - 5 if r > 45 else r + 7
        L[0].put(tuba(r if i % 2 == 0 else low5, e * .95), at, .8)
        for n in tri: L[1].put(reed(n, e * .55), at + 1, .42)
        for q, n in enumerate((tri[0], tri[2], tri[1], tri[2])): L[1].put(pluck(n + 12, e * .9), at + q / 2, .45)
        L[3].put(kick(), at, .7); L[3].put(snare(), at + 1, .8)
        for q in range(4): L[3].put(hat(), at + q / 2, .9 if q % 2 else .5)
        if i % 8 == 7:
            for q in range(4): L[3].put(snare(), at + 1 + q / 4, .3 + .15 * q)
        if i % 2 == 0:
            for n in tri[:2]: L[4].put(brass(n, e * 2.8), at, .3)
            L[4].put(brass(r, e * 2.8), at, .35)
        if i % 4 == 3:
            for q, n in enumerate(tri): L[4].put(brass(n + 12, e * .45), at + q * .5, .5)
    for i, n, h in MEL:
        L[0].put(pluck(n + 12, e * 1.9), i, 1.1)
        if i % 4 == 0: L[0].put(bell(n + 12), i, .4)
        L[2].put(reed(n, e * h), i, .95); L[2].put(reed(third(n), e * h), i, .5)
        if i >= 32: L[4].put(bell(n + 24, .5), i, .3)
    return [b.x for b in L]

layers = alm(); g = 10 ** ((-17 - loud(sum(layers), 0)) / 20)       # gemeinsamer Regler: alle Schichten zusammen = -17
for n, x in zip(SCHICHT, layers): raw(n, soft(x * g))
save("musik_fahrt", fahrt(), -17, 0)

def voice(freqs, d, vib=6, depth=.02, form=((700, 1), (1200, .6), (2600, .25))):
    x = t(d); f = np.interp(x, np.linspace(0, d, len(freqs)), freqs) * (1 + depth * np.sin(2*np.pi*vib*x))
    ph = 2 * np.pi * np.cumsum(f) / R; y = 0
    for h in range(1, 22):
        a = sum(g * np.exp(-((f * h - c) / 260) ** 2) for c, g in form) + .04 / h
        y = y + a * np.sin(h * ph)
    return env(y, .02, .08)
J = lambda n, d, o: voice([hz(n) * .97, hz(n), hz(n)], d, 6, .012, ((430, 1), (900, .6), (2500, .2)) if o else ((720, 1), (1150, .6), (2600, .25)))
save("jodel", np.concatenate([J(62, .2, 1), J(71, .16, 0), J(67, .16, 1), J(74, .34, 0), J(71, .16, 1), J(79, .6, 0)]))
save("schrei", voice([420, 780, 820, 700, 420, 260], 1.1, 9, .05))
save("aua", voice([300, 520, 260], .3, 5, .02))
save("juhu", voice([330, 380, 760, 820, 740], .6, 7, .03, ((420, 1), (900, .5), (2500, .2))))
x = t(.2); save("quak", env(np.tanh(np.sin(2*np.pi*(330*x - 380*x*x)) * 5) * (1 + .6*np.sin(2*np.pi*70*x)), .01, .06))
x = t(2.4); save("ufo", env(np.sin(2*np.pi*(520*x + 14*np.sin(2*np.pi*5.5*x))) * .6 + np.sin(2*np.pi*(780*x + 14*np.sin(2*np.pi*4.1*x))) * .3, .3, .6))
x = t(.8); save("pups", env(np.tanh(np.sin(2*np.pi*(95*x - 28*x*x) + 1.5*np.sin(2*np.pi*23*x)) * 6) * low(rng.random(len(x)) + .5, 60), .02, .15))
x = t(.14); save("fieps", env(np.sin(2*np.pi*(1900*x + 2600*x*x)), .01, .05), LEISE)
x = t(.09); k = env(rng.standard_normal(len(x)) * np.exp(-x*50) + np.sin(2*np.pi*190*x) * np.exp(-x*35), .001, .02); z = np.zeros(int(.09*R)); save("klopf", np.concatenate([k, z, k, z, k]))
x = t(2.0); save("rakete", env(low(rng.standard_normal(len(x)), 14) * (.4 + x), .05, .6))
save("fanfare", np.concatenate([reed(67, .13), reed(67, .13), reed(67, .13), reed(72, .3) + reed(76, .3), reed(71, .15), reed(74, .7) + reed(79, .7) + reed(67, .7)]))
x = t(1.5); save("schnarch", env(low(rng.standard_normal(len(x)), 9) * (1 + np.sin(2*np.pi*32*x)) * np.sin(np.pi*x/1.5), .1, .2))
save("geheim", np.concatenate([bell(n, .11) for n in (74, 78, 81, 86)] + [bell(90, .8)]))

# --- Geräusche ------------------------------------------------------------
def noise(d): return rng.standard_normal(int(d * R))
def band(x, lo, hi):     # Bandpass über das Spektrum; bei Schleifen nahtlos, weil periodisch
    f = np.fft.rfftfreq(len(x), 1 / R); F = np.fft.rfft(x)
    return np.fft.irfft(F * np.exp(-(np.maximum(lo - f, 0) / (lo * .3 + 1)) ** 2 - (np.maximum(f - hi, 0) / (hi * .3)) ** 2), len(x))
def sweep(fr, d): f = np.interp(t(d), np.linspace(0, d, len(fr)), fr); return np.sin(2 * np.pi * np.cumsum(f) / R)
def at(*parts):          # [(Zeit, Klang), ...] zusammensetzen
    n = max(int(s * R) + len(x) for s, x in parts); y = np.zeros(n)
    for s, x in parts: y[int(s * R):int(s * R) + len(x)] += x
    return y
def dec(x, k): return x * np.exp(-np.arange(len(x)) / R * k)

save("thud", env(dec(sweep([95, 60, 45], .28), 13) + dec(band(noise(.28), 60, 900), 26) * .5, .002, .05), LAUT)
save("smash", env(dec(band(noise(.32), 300, 5000), 16) + at(*[(q, dec(band(noise(.05), 900, 6000), 70)) for q in (.03, .07, .12, .19)], (.3, np.zeros(441)))[:int(.32 * R)] * .8 + dec(sweep([210, 120], .32), 18) * .6, .001, .05), NORMAL)
save("coin", at((0, dec(bell(83, .1), 6)), (.06, bell(88, .3))), LEISE)
save("gate", at((0, bell(76, .5)), (.05, bell(80, .5)), (.1, bell(83, .6))))
for i, (f, d) in enumerate(((150, .75), (128, .95), (175, .6))):      # Muh: geschlossen -> offen
    save(f"moo{i + 1}", env(voice([f * .9, f * 1.12, f * 1.05, f * .72], d, 5, .012, ((320, 1), (720, .5), (2300, .08))), .08, .2))
save("cash", at((0, dec(band(noise(.06), 1500, 7000), 50) * .7), (.05, bell(90, .5) + bell(94, .5) * .8), (.13, bell(95, .5))))
save("buy", at((0, pluck(79, .25)), (.05, pluck(84, .3)), (0, bell(91, .2) * .4)))
save("whoosh", env(band(noise(.4), 350, 2600) * np.sin(np.pi * t(.4) / .4) ** 2, .02, .05), LEISE)
for i in range(4):       # Melken: Strahl trifft Blech, dann Schaum
    d = .2 + .02 * i; x = t(d); jet = band(noise(d), 1500 + 250 * i, 6500) * np.sin(np.pi * np.minimum(x / d * 1.15, 1)) ** 1.5 * (.75 + .25 * np.sin(2*np.pi*(38 + 5*i)*x))
    save(f"milch{i + 1}", env(jet + dec(sweep([620 + 90*i, 980 + 90*i], d), 16) * .5, .008, .04), -21)
for i in range(3):       # Rühren: Kelle zieht durch, zwei bis drei Blasen
    bl = [(.05 + .1 * q + .02 * i, env(dec(sweep([170 + 50*q + 25*i, 420 + 110*q + 40*i], .13), 14), .006, .03)) for q in range(2 + i % 2)]
    save(f"blubb{i + 1}", at((0, env(band(noise(.36), 120, 700), .1, .16) * .9), *bl))
def schlag(f): return env(dec(sweep([f, f * .8], .13), 38) + dec(band(noise(.13), 500, 4500), 75) * .7 + dec(np.sin(2*np.pi*f*5.3*t(.13)), 45) * .25, .001, .03)
for i, f in enumerate((240, 285, 215)): save(f"hammer{i + 1}", schlag(f), LAUT)
save("saege", at(*[(q * .17, env(band(noise(.15), 700 + 500 * (q % 2), 3800) * (.6 + .4 * np.sign(np.sin(2*np.pi*90*t(.15)))), .03, .05)) for q in range(4)]), LEISE)
def akk(ns, d): return sum(brass(n, d) for n in ns) + bell(ns[-1] + 12, d)
save("fertig", at((0, akk((67, 71), .12)), (.12, akk((71, 74), .12)), (.24, akk((67, 74, 79), .55))))
save("etappe", at((0, akk((60, 67), .16)), (.16, akk((64, 72), .16)), (.32, akk((67, 76), .16)), (.48, akk((65, 72, 77), .3)), (.8, akk((67, 74, 79), .28)), (1.08, akk((60, 67, 76, 84), 1.1)),
    *[(1.08 + q * .07, bell(84 + (0, 4, 7, 12)[q % 4], .5) * .6) for q in range(10)]), LAUT)
for i, ns in enumerate(((84, 88, 81), (79, 86), (88, 83, 86, 91))):    # Roboter: Pieps und Servo
    p = [(q * .085, env(np.tanh(np.sin(2*np.pi*hz(n)*t(.07)) * 2), .004, .015) * .5) for q, n in enumerate(ns)]
    save(f"robo{i + 1}", at(*p, (len(ns) * .085, env(np.tanh(sweep([260, 480 + 90*i, 330], .22) * 3) * .25, .03, .06))), LEISE)
for i, f in enumerate((720, 810, 640)):         # Kuhglocke
    x = t(.55); save(f"glocke{i + 1}", env((np.sin(2*np.pi*f*x) + .7*np.sin(2*np.pi*f*1.51*x) + .4*np.sin(2*np.pi*f*2.67*x)) * np.exp(-x * 9) + dec(band(noise(.55), 1500, 5000), 90) * .3, .001, .1), LEISE)
for i in range(3): save(f"schritt{i + 1}", env(dec(band(noise(.09), 180 + 60*i, 1700), 45), .004, .03), LEISE)
save("nein", at((0, env(np.tanh(sweep([210, 200], .1) * 2), .005, .03)), (.13, env(np.tanh(sweep([165, 140], .18) * 2), .005, .06))), LEISE)
# Schleifen: aus dem Spektrum gebaut, darum ohne Knacks am Übergang
x = t(3.0); u = 2 * np.pi * x / 3.0
rumpel = band(noise(3.0), 45, 260) * 1.6 + band(noise(3.0), 260, 1100) * .5
save("rollen", rumpel * (.72 + .28 * np.sin(u * 15)), -20, 0)
x = t(4.0); u = 2 * np.pi * x / 4.0
save("wind", band(noise(4.0), 250, 900) * (.7 + .3 * np.sin(u)) + band(noise(4.0), 900, 2600) * .8 * (.5 + .5 * np.sin(u * 3 + 1) ** 2), -20, 0)
sys.exit(1 if messen() else 0)
