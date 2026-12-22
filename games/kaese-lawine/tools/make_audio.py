#!/usr/bin/env python3
"""Erzeugt Musik und Stimmen komplett selbst (keine fremden Samples). Aufruf: python3 tools/make_audio.py"""
import numpy as np, wave, pathlib
R = 22050
out = pathlib.Path(__file__).resolve().parent.parent / "audio"
rng = np.random.default_rng(4)

def save(name, x, peak=0.8):
    x = np.asarray(x); x = x / max(1e-9, np.abs(x).max()) * peak
    with wave.open(str(out / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())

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

def song(bpm, wild):
    e = 60 / bpm / 2; total = int(round(64 * e * R)); mix = np.zeros(total + R * 2)
    def put(x, at, g=1.0):
        i = int(round(at * R)); mix[i:i + len(x)] += x * g
    for rep in range(1):
        for i, c in enumerate(PROG):
            b, *tri = CH[c]; at = i * 2 * e
            put(tuba(b if i % 2 == 0 else b - 5 if b > 45 else b + 7, e * .95), at)
            for n in tri: put(reed(n, e * .55), at + e, .42)
            if wild:
                put(kick(), at); put(snare(), at + e)
                for q in range(4): put(hat(), at + q * e / 2)
        for i, n in enumerate(A + B):
            if n:
                hold = 1.9 if (A + B)[(i + 1) % 64] == 0 else .92
                put(reed(n + (12 if wild and i >= 32 else 0), e * hold), i * e, .95)
                if wild or i % 4 == 0: put(bell(n + 12), i * e, .35)
    mix[:R * 2] += mix[total:total + R * 2]
    return mix[:total]
save("musik_alm", song(104, False), .7)
save("musik_fahrt", song(158, True), .75)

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
x = t(.2); save("quak", env(np.tanh(np.sin(2*np.pi*(330*x - 380*x*x)) * 5) * (1 + .6*np.sin(2*np.pi*70*x)), .01, .06), .6)
x = t(2.4); save("ufo", env(np.sin(2*np.pi*(520*x + 14*np.sin(2*np.pi*5.5*x))) * .6 + np.sin(2*np.pi*(780*x + 14*np.sin(2*np.pi*4.1*x))) * .3, .3, .6), .5)
x = t(.8); save("pups", env(np.tanh(np.sin(2*np.pi*(95*x - 28*x*x) + 1.5*np.sin(2*np.pi*23*x)) * 6) * low(rng.random(len(x)) + .5, 60), .02, .15), .7)
x = t(.14); save("fieps", env(np.sin(2*np.pi*(1900*x + 2600*x*x)), .01, .05), .4)
x = t(.09); k = env(rng.standard_normal(len(x)) * np.exp(-x*50) + np.sin(2*np.pi*190*x) * np.exp(-x*35), .001, .02); z = np.zeros(int(.09*R)); save("klopf", np.concatenate([k, z, k, z, k]), .8)
x = t(2.0); save("rakete", env(low(rng.standard_normal(len(x)), 14) * (.4 + x), .05, .6), .8)
save("fanfare", np.concatenate([reed(67, .13), reed(67, .13), reed(67, .13), reed(72, .3) + reed(76, .3), reed(71, .15), reed(74, .7) + reed(79, .7) + reed(67, .7)]))
x = t(1.5); save("schnarch", env(low(rng.standard_normal(len(x)), 9) * (1 + np.sin(2*np.pi*32*x)) * np.sin(np.pi*x/1.5), .1, .2), .5)
save("geheim", np.concatenate([bell(n, .11) for n in (74, 78, 81, 86)] + [bell(90, .8)]), .7)
