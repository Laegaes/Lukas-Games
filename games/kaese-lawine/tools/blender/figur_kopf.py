"""Kopf, Gesichter, Hände, Arme, Beine, Körper-Besonderheiten, Haare, Bärte und Brillen."""
from figur_mass import *

def haut(p):
    r = max(math.exp(-(((p.x - .235 * x) / .075) ** 2 + ((p.z - 1.615) / .05) ** 2)) for x in (-1, 1)) if p.y > .1 else 0
    return ("S", (1 + .03 * r, 1 - .17 * r, 1 - .13 * r))
ohren = lambda: spiegel(lambda x: [B((.392 * x, -.015, 1.69), (.05, .062, .085), s_(.97), (0, 12 * x, -18 * x), 9), B((.418 * x, .012, 1.69), (.026, .036, .055), s_(.8), (0, 12 * x, -18 * x), 6)])
put("kopf__head", skull(0, haut, 24, 14), *ohren(), s=.35, hohl=())
put("kopf_f__head", cut(skull(0, haut, 24, 14), HL + .06, HT), *ohren(), s=.35, hohl=())       # unter großen Hüten
put("hals__torso", loft([(1.27, .1, .095), (1.33, .088, .085), (1.42, .1, .1)], s_(.93), 12, cap=(False, False)), s=.5, occ=[head0], hohl=())
put("nase__head", B((0, .375, 1.655), (.062, .06, .054), ("S", (1.0, .86, .82))), s=.3, occ=[head0])

# Augen: Weiß fest am Kopf, Iris am Augenknochen, Lid schrumpft nach oben (Drehpunkt am oberen Rand)
put("auge__head", *spiegel(lambda x: B((EX * x, EY, EZ), (.1, .062, .124), "fffdf6", (0, 0, -14 * x), 14)), s=.25, occ=[head0])
weiss = B((EX, EY, EZ), (.1, .062, .124), "ffffff", (0, 0, -14), 14)
put("iris__eye", B((EX + .008, EY + .044, EZ), (.062, .026, .078), "4a2f22", (0, 0, -14)), B((EX + .009, EY + .051, EZ - .002), (.045, .025, .058), "1c1416", (0, 0, -14), 10),
    B((EX - .012, EY + .072, EZ + .034), (.019, .009, .022), "ffffff", (0, 0, -14), 8), B((EX + .028, EY + .068, EZ - .03), (.01, .007, .011), "ffffff", (0, 0, -14), 6), s=0, hohl=[weiss])
def lid():
    r = [[(lambda d: V(d.x * .11, d.y * .074, d.z * .134))(dr(-100 + 20 * j, 90 - 36 * i)) for j in range(11)] for i in range(6)]
    o = fix(grid(r, lambda p: s_(.86 + .1 * ss(-.1, .1, p.z))))
    if sum(p.normal.y for p in o.data.polygons) < 0: o.data.flip_normals()
    l = T([(d.x * .112, d.y * .078, d.z * .134) for d in (dr(a, -62 + abs(a) * .5) for a in (-84, -56, -28, 0, 28, 56, 84))], [.007, .012, .014, .015, .014, .012, .007], K, 5, 9)
    return [move(q, Matrix.Translation((EX, EY, EZ)) @ Matrix.Rotation(math.radians(-14), 4, "Z")) for q in (o, l)]
put("lid__lid", *lid(), s=0)
put("braue__brow", T([fp(x, z, .016)[0] for x, z in ((.055, 1.895), (.13, 1.918), (.215, 1.885))], [.021, .027, .014], h_(.72), 6, 7, .7, (0, 1, 0)), s=0)
def mund():
    nx, nz = 10, 5
    o = grid([[fp(x, MZ + MK * x * x - (MD * max(0, 1 - (x / MW) ** 2) ** .6 + .004) * j / nz, .01)[0] for x in [-MW + 2 * MW * i / nx for i in range(nx + 1)]] for j in range(nz + 1)], None)
    def c(p):
        v = (MZ + MK * p.x * p.x - p.z) / MD
        return "fffaf0" if v < .24 and abs(p.x) < .085 else "e8707a" if v > .5 and abs(p.x) < .066 else "5a1c22"
    faces(o, c)
    if o.data.polygons[0].normal.y < 0: o.data.flip_normals()
    return [o, T([fp(x, MZ + MK * x * x, .008)[0] for x in (-.125, -.08, -.03, .03, .08, .125)], [.008, .011, .011, .011, .011, .008], "6a2a26", 5, 9)]
put("mund__mouth", *mund(), s=0)

def hand(spec, k=1.0):
    o = [ball((.265, .004, .655), (.056 * k, .078 * k, .078 * k), None, seg=12), ball((.25, .088 * k, .655), (.03 * k, .032 * k, .058 * k), None, (34, 0, 0), 10)]
    for i, y in enumerate((-.046, .002, .05)): o.append(ball((.258, y * k, .588 - (.012 if i == 1 else 0)), (.034 * k, .031 * k, .062 * k), None, (-6 * (i - 1), 10, 0), 10))
    return tint(blob(o, "ffffff", .013, 3, 190), spec)
put("hand__hand", hand(S), s=.4, dist=.12)
put("handschuh__hand", hand(W, 1.12), loft([(.715, .085, .085, .265), (.735, .094, .094, .265), (.775, .1, .1, .265), (.79, .09, .09, .265)], W, 12), s=.4, dist=.12)

ARM = smooth([(1.242, .02, .02, .235, 0), (1.228, .062, .068, .243, 0), (1.19, .09, .094, .257, 0), (1.13, .088, .09, .264, 0), (1.03, .076, .08, .265, 0), (.95, .076, .08, .265, 0), (.87, .074, .076, .265, 0), (.78, .062, .064, .265, 0), (.70, .056, .058, .265, 0)], 60)
LEG = smooth([(.76, .07, .08, .11, 0), (.72, .118, .125, .12, 0), (.64, .126, .132, .125, 0), (.52, .108, .115, .125, 0), (.41, .096, .102, .125, .004), (.3, .092, .098, .125, -.006), (.2, .078, .084, .125, -.004), (.1, .07, .078, .125, 0)], 60)
def glied(tab, off, z0, z1, spec, rows=12, by_face=False, seg=14):
    """Arm oder Bein von z0 hinunter bis z1, off dicker"""
    o = off if callable(off) else lambda z: off
    z0 = min(z0, tab[0][0]); z1 = max(z1, tab[-1][0]); r = []
    for i in range(rows): z = z0 + (z1 - z0) * i / (rows - 1); q = min(tab, key=lambda q: abs(q[0] - z)); r.append((z, q[1] + o(z), q[2] + o(z), q[3], q[4]))
    if z0 == tab[0][0]: r[0] = (z0, tab[0][1] + o(z0) * .4, tab[0][2] + o(z0) * .4, tab[0][3], 0); r.insert(1, (lambda q: (q[0], q[1] + o(q[0]), q[2] + o(q[0]), q[3], q[4]))(min(tab, key=lambda q: abs(q[0] - z0 + .014))))
    return loft(r, spec, seg, by_face=by_face)
def arm(*a, **k): return glied(ARM, *a, **k)
def leg(*a, **k): return glied(LEG, *a, **k)
put("arm__arm", arm(0, 1.09, 0, S, 10), s=.3)
put("bein__leg", leg(0, .68, 0, S, 11), s=.3)

# ---------------------------------------------------------------- Besonderheiten der Körper
def fleck(p, r, c, lift=.006): return tint(patch(head0, ball(p, r, None), "ffffff", lift), c)
put("body_sonnenbrand__head", *spiegel(lambda x: ribbon([fp(EX * x + .128 * c, EZ + .148 * s, .001) for c, s in map(cs, umlauf(16))], .035, .006, ("S", (1.12, 1.45, 1.5)), True)),
    T([fp(x, 1.672 + .012 * math.cos(x * 40), 0)[0] + V(0, .055 - abs(x) * .7, 0) for x in (-.06, -.03, 0, .03, .06)], [.014, .022, .022, .022, .014], W, 6, 7), s=0)
put("body_robo__head", *spiegel(lambda x: [C((.42 * x, 0, 1.7), .085, .07, .08, "7b8592", (0, 90 * x, 0), 12), C((.47 * x, 0, 1.7), .035, .03, .06, ROT, (0, 90 * x, 0), 10)]),
    X((0, .37, 1.655), (.1, .07, .075), ("G", "ff5a4a"), bevel=.025, seg=2), *[B(fp(x, z)[0], .018, "7b8592", seg=8) for x, z in ((-.25, 1.88), (.25, 1.88), (-.29, 1.6), (.29, 1.6), (-.17, 1.475), (.17, 1.475))],
    ribbon([cast(hb, (0, 3 * c, 1.74 + 3 * s), (0, -c, -s)) for c, s in [cs(math.radians(q)) for q in range(58, 240, 13)]], .035, .014, "98a3b0"), s=.4, occ=[head0])
put("body_zombie__head", fleck((.3, .2, 1.58), .1, "6f9448"), fleck((-.2, .22, 1.96), .13, "7fa455"), fleck((-.36, -.1, 1.55), .12, "6f9448"),
    T([fp(x, z, .004)[0] for x, z in ((.06, 2.0), (.13, 1.985), (.2, 1.94))], .009, "5a3a4a", 5, 6), *[T([fp(x - .008, z - .028, .006)[0], fp(x + .012, z + .028, .006)[0]], .008, "5a3a4a", 5, 3) for x, z in ((.09, 1.995), (.14, 1.98), (.18, 1.955))], s=0)
def zotteln(n, r, spec, z, r0, ln, cx): return [T([(cx + r0 * c, r0 * s, z), (cx + (r0 + ln * .55) * c, (r0 + ln * .55) * s, z - ln * .4), (cx + (r0 + ln * .5) * c, (r0 + ln * .5) * s, z - ln)], [r, r * .7, .004], spec, 5, 5) for c, s in map(cs, umlauf(n))]
put("body_yeti__head", skull(lambda a, e: -.03 + .075 * ss(38, 62, abs(a)) * (1 - ss(60, 88, e)) + .012 * math.sin(a * .3) * math.sin(e * .25), s_(.97), 26, 12),
    *[T([hp(dr(a, e)), hp(dr(a + (6 if a > 0 else -6), e - 9), .09), hp(dr(a, e - 24), .11)], [.06, .045, .004], s_(.9), 5, 5) for a in (52, 78, 112, 150, 180, -150, -112, -78, -52) for e in ((-22, 14) if abs(a) < 100 else (-28,))],
    *[T([hp(dr(a, -52)), hp(dr(a, -66), .07), hp(dr(a, -80), .12)], [.06, .04, .004], s_(.9), 5, 5) for a in (-36, 0, 36)],
    *spiegel(lambda x: T([fp(.085 * x, 1.5)[0], fp(.085 * x, 1.545, .02)[0], fp(.085 * x, 1.585, .012)[0]], [.02, .017, .003], "fff8e0", 6, 5)), s=.35, occ=[head0])
put("body_yeti__arm", *zotteln(8, .035, s_(.92), .82, .055, .09, .265), s=.3)
put("body_alien__head", *spiegel(lambda x: [B((.142 * x, .312, 1.76), (.125, .062, .15), "1a1626", (0, 24 * x, -16 * x), 16), B((.105 * x, .374, 1.82), (.026, .01, .035), "ffffff", (0, 24 * x, -8 * x), 8), B((.18 * x, .366, 1.71), (.013, .008, .016), "b9a8ff", (0, 0, -20 * x), 6), B(fp(.022 * x, 1.625)[0], (.01, .008, .014), s_(.45), seg=8)]),
    *[B(fp(x, z, -.004)[0], (r, .012, r), s_(.8), seg=8) for x, z, r in ((.0, 1.99, .03), (.075, 2.02, .02), (-.07, 2.03, .024))], s=.3, occ=[head0])
put("body_kuh__head", B((0, .36, 1.655), (.165, .1, .082), "f2a6a0", seg=16), fleck((.2, .24, 1.83), .19, K), fleck((-.3, -.12, 1.95), .2, K), fleck((-.3, .1, 1.5), .13, K),
    *spiegel(lambda x: [B((.066 * x, .452, 1.668), (.025, .015, .03), "9a4a50", (0, 0, -14 * x), 8), B((.47 * x, -.03, 1.73), (.135, .04, .075), S if x < 0 else K, (0, 18 * x, -12 * x), 12), B((.48 * x, -.005, 1.728), (.095, .024, .046), "f2a6a0", (0, 18 * x, -12 * x), 10)]), s=.35, occ=[head0])
put("body_kuh_horn__head", *spiegel(lambda x: T([(.24 * x, -.02, 2.0), (.36 * x, -.02, 2.1), (.37 * x, .0, 2.24)], [.062, .05, .01], lambda p: "e9dcc0" if p.z < 2.17 else "8a6a4a", 8, 7)), s=.4, occ=[head0])

# ---------------------------------------------------------------- Haare: normal und _f (unter dem Hut abgeschnitten)
def hair(name, make, unter=None, s=.5):
    put("hair_%s__head" % name, *make(), occ=[head0], s=s)
    put("hair_%s_f__head" % name, cut(join(*(unter or make)()), HL + .035, HT), occ=[head0], s=s)
LINE = [(0, 40), (35, 37), (56, 20), (66, -8), (80, -16), (90, 8), (104, 6), (116, -22), (180, -34)]
def grad(p): return h_(.86 + .2 * ss(1.55, 2.15, p.z))
def cap(line, t, spec=grad, wave=.0, seg=26, rings=12):
    return skull(lambda a, e: -.024 + (t + .024 + wave * math.sin(a * .22 + e * .1)) * ss(-9, 9, e - lin(line, abs(a))), spec, seg, rings, -60, 88)
def hinten(off, spitz=.05):                 # Strähnen am Hinterkopf: den sieht man beim Spielen am meisten
    return [lock([(a, 20 + 6 * (i % 2)), (a * 1.0, -8, off + .012), (a + (6 if i % 2 else -6), -36 - 5 * (i % 2), off + spitz)], [.03, .085, .006], off, h_(.92 + .12 * (i % 2)), 5, 5, .45) for i, a in enumerate(range(114, 247, 22))]
hair("kurz", lambda: [*hinten(.036), *[lock([(180 + d * .3, 78), (180 + d, 50), (180 + d * 1.35, 16)], [.03, .085, .006], .036, h_(1.0 + .08 * (i % 2)), 5, 5, .45) for i, d in enumerate((-62, -21, 21, 62))],
    cap(LINE, .045, grad, .006), *[lock([(-34 + i * 8, 62 + i * 3), (-20 + i * 15, 50 + i * 2), (2 + i * 15, 33 + i * 3)], [.05, .055, .006], .045, h_(.98 + .05 * (i % 2)), 6, 6) for i in range(4)],
    T([hp(dr(180, 80), .03), hp(dr(200, 78), .12), hp(dr(120, 84), .16)], [.04, .03, .004], H, 6, 6)])
hair("zopf", lambda: [cap([(0, 36), (50, 30), (66, 4), (90, 6), (115, -20), (180, -34)], .035, grad, .004), *spiegel(lambda x: [lock([(177 * x, e), (138 * x, e - 14), (98 * x, -4 - i * 3)], [.05, .105, .05], .037, h_(.93 + .13 * (i % 2)), 5, 6, .4) for i, e in enumerate((70, 42, 14, -12))]),
    *spiegel(lambda x: [lock([(6 * x, 62), (30 * x, 44), (62 * x, 20)], [.045, .055, .02], .035, h_(1.05), 6, 6), lock([(2 * x, 74), (44 * x, 58), (84 * x, 22)], [.03, .05, .02], .035, h_(.96), 6, 6)])])
put("hair_zopf_z__braid", *[B((.375 + i * .006 + s * .02, -.02 + s * .006, 1.555 - i * .066 - (.03 if s > 0 else 0)), ((.062 - i * .005) * .75, (.062 - i * .005) * .85, (.062 - i * .005) * .8), h_(1.03 if s > 0 else .93), (0, 28 * s, 0), 8) for i in range(5) for s in (-1, 1)],
    R((.402, -.02, 1.195), .03, .02, ROT, seg=10, k=6), *[B((.402 + .035 * s, .012, 1.2), (.036, .018, .028), ROT, (0, 20 * s, 0), 8) for s in (-1, 1)], T([(.402, -.02, 1.2), (.404, -.02, 1.13), (.41, -.015, 1.07)], [.028, .036, .004], H, 6, 5), s=.4, dist=.12)
def dutt(r): return [B((0, 0, 0), r, H, seg=14), *[T([V(math.cos(q) * r * k, math.sin(q) * r * k, r * math.sqrt(max(0, 1 - k * k)) * 1.02) for q, k in ((a, .2), (a + .7, .62), (a + 1.3, .9))], [.008, .014, .006], h_(.78), 5, 5) for a in (0, 2.1, 4.2)]]
glatt = lambda: cap([(0, 39), (50, 32), (66, 6), (90, 9), (112, -16), (180, -30)], .032, grad, .004)
hair("dutt", lambda: [glatt(), *[lock([(a, -24), (a, 20), (180, 74)], [.05, .11, .05], .032, h_(.92 + .12 * (i % 2)), 5, 6, .4) for i, a in enumerate((112, 146, 180, 214, 248))], *[lock([(a, 40 if abs(a) < 40 else 20), (a * 1.05, 62), (180 if a > 0 else -180, 82)], [.03, .045, .03], .026, h_(.97 + .06 * (i % 2)), 6, 6) for i, a in enumerate((-70, -30, 10, 50, 85))],
    *[move(q, Matrix.Translation((0, -.13, 2.2))) for q in dutt(.135)], R((0, -.115, 2.11), .085, .022, ROT, (-14, 0, 0), 14)], lambda: [glatt(), *[lock([(a, 24), (a, -4), (180 + (a - 180) * .3, -18)], [.05, .1, .05], .032, h_(.92 + .12 * (i % 2)), 5, 6, .4) for i, a in enumerate((112, 146, 214, 248))]])
put("hair_dutt_g__head", glatt(), *[lock([(a, 24), (a, -4), (180 + (a - 180) * .3, -18)], [.05, .1, .05], .032, h_(.92 + .12 * (i % 2)), 5, 6, .4) for i, a in enumerate((112, 146, 214, 248))], s=.5, occ=[head0])      # Dutt im Nacken, kleiner Hut obendrauf
put("hair_dutt_f2__head", *[move(q, Matrix.Translation((0, -.39, 1.62)) @ Matrix.Rotation(math.radians(70), 4, "X")) for q in dutt(.115)], s=.4, occ=[head0])
def az(a, r, z): return V(math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r * .93, z)
def lang():
    L = [(0, 38), (24, 35), (46, 12), (58, -30), (66, -60), (180, -60)]
    return [skull(lambda a, e: -.024 + (.074 + .035 * ss(10, -50, e) * ss(60, 100, abs(a))) * ss(-9, 9, e - lin(L, abs(a))), grad, 26, 12, -60, 88),
        *[T([hp(dr(a, -20), .05), hp(dr(a, -42), .11), az(a, .36, 1.27), az(a, .43, 1.245)], [.07, .1, .075, .008], h_(.92 + .09 * (i % 2)), 8, 8, .6, dr(a, 0)) for i, a in enumerate((70, 98, 126, 153, 180, -153, -126, -98, -70))],
        lock([(-8, 66), (22, 50), (48, 22), (60, -8)], [.03, .06, .05, .01], .05, h_(1.06), 6, 8), lock([(-12, 66), (-30, 50), (-50, 20), (-61, -8)], [.03, .055, .05, .01], .05, h_(1.02), 6, 8)]
hair("lang", lang)
AL = [(0, 30), (30, 27), (55, 5), (64, -14), (74, -30), (180, -40)]
def afro():
    rnd = random.Random(4); c = V(0, -.1, 1.87); o = [ball(c, (.447, .396, .404), None, seg=16)]
    for i in range(60):
        z = 1 - 2 * (i + .5) / 60; k, s = cs(i * 2.39996); q = math.sqrt(1 - z * z); p = c + V(k * q * .416, s * q * .368, z * .376)
        if p.y < .16 or p.z > 2.0: o.append(ball(p, .15 * rnd.uniform(.85, 1.15), None, seg=10))
    return tint(blob(o, "ffffff", .035, 2, 560), lambda p: h_(.84 + .24 * ss(1.5, 2.3, p.z)))
def afro_f():
    o = [ball(az(a, .42, z) - V(0, .04, 0), .15, None, seg=10) for a in range(68, 293, 25) for z in (1.62, 1.79)] + [ball((0, -.12, 1.72), (.36, .32, .24), None)]
    return tint(blob(o, "ffffff", .035, 2, 460), lambda p: h_(.86 + .15 * ss(1.5, 1.95, p.z)))
put("hair_afro__head", afro(), cap(AL, .03), occ=[head0], s=.4)
put("hair_afro_f__head", afro_f(), cut(cap(AL, .03), HL + .035, HT), occ=[head0], s=.4)
stoppel = lambda: cap(LINE, .008, h_(.8))
put("hair_iro_g__head", stoppel(), s=.4, occ=[head0])
def iro():
    o = [stoppel()]
    for i in range(8):
        d = dr(0, 28 + i * 21); q = dr(0, 40 + i * 21); L = .2 + .14 * math.sin(math.pi * (i + .8) / 8.6); b = hp(d)
        o.append(T([hp(d, -.02), hp(d, L * .5), hp(q, L)], [.085, .068, .006], lambda p: h_(.8 + .4 * ss(0, L, (p - b).length)), 8, 6, .55, (1, 0, 0)))
    return o
hair("iro", iro, lambda: [stoppel()], s=.4)
hair("vokuhila", lambda: [cap([(0, 42), (32, 38), (54, 16), (66, 4), (90, 8), (108, -10), (124, -40), (180, -50)], .045, grad, .006),
    *[lock([(-30 + i * 14, 66), (-26 + i * 14, 48), (-27 + i * 14, 27)], [.04, .05, .008], .045, h_(1.02 - .05 * (i % 2)), 6, 6) for i in range(5)],
    *[T([hp(dr(a, 6), .03), hp(dr(a, -28), .1), az(a, .33, 1.3), az(a, .44, 1.2)], [.05, .085, .07, .006], h_(.9 + .1 * (i % 2)), 8, 8, .65, dr(a, 0)) for i, a in enumerate((128, 145, 162, 180, -162, -145, -128))]])

# ---------------------------------------------------------------- Gesicht
put("face_schnauz__head", *spiegel(lambda x: T([(.0, .408, 1.602), (.07 * x, .408, 1.612), (.145 * x, .375, 1.592), (.2 * x, .335, 1.625), (.185 * x, .345, 1.662)], [.03, .042, .032, .018, .005], lambda p: h_(.82 + .25 * ss(1.59, 1.65, p.z)), 8, 12)), s=.3)
def bart(a, e):
    p = hp(dr(a, e)); b = lin([(0, -14), (28, -12), (52, -14), (66, -4), (78, 10), (90, -8), (110, -30), (180, -60)], abs(a)); t = -.024 + .1 * ss(-9, 9, b - e)
    if t > 0: t += .035 * ss(-30, -60, e) * ss(80, 40, abs(a))
    return min(t, -.024 + .12 * ss(.75, 1.75, (p.x / .15) ** 2 + ((p.z - 1.525) / .078) ** 2)) if p.y > 0 else t
put("face_bart__head", skull(bart, lambda p: h_(.84 + .22 * ss(1.35, 1.65, p.z)), 32, 17, -84, 20), *[T([hp(dr(a, -44), .05), hp(dr(a, -62), .09), hp(dr(a * .6, -80), .17)], [.06, .055, .006], h_(.93 + .1 * (i % 2)), 6, 6) for i, a in enumerate((-60, -32, 0, 32, 60))],
    *spiegel(lambda x: T([(0, .405, 1.607), (.07 * x, .405, 1.617), (.14 * x, .37, 1.595), (.17 * x, .335, 1.56)], [.028, .038, .03, .006], h_(1.06), 8, 8)), s=.35, occ=[head0])
def vor(x, y, z, d=0.0): return V(EX * x + y * x, .433 + d - .16 * abs(EX * x + y * x) ** 1.2, EZ - .006 + z)
def frame(f, w, spec): return spiegel(lambda x: T([vor(x, *f(math.tau * i / 16)) for i in range(17)], w, spec, 6, 23))
def glass(f, spec):
    def one(x):
        n = 16; ps = [f(a) for a in umlauf(n)]; vs = [vor(x, 0, 0, .018)] + [vor(x, p[0] * .6, p[1] * .6, .012) for p in ps] + [vor(x, *p) for p in ps] + [vor(x, *p, -.03) for p in ps]
        return fix(mk(vs, [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)] + [[1 + q * n + i, 1 + (q + 1) * n + i, 1 + (q + 1) * n + (i + 1) % n, 1 + q * n + (i + 1) % n] for q in (0, 1) for i in range(n)] + [[1 + 2 * n + i for i in range(n)]], spec))
    return spiegel(one)
def rund(r): return lambda a: (math.cos(a) * r, math.sin(a) * r * 1.04)
def temple(spec, x0=.255, r=.011): return spiegel(lambda x: T([(x0 * x, .375, EZ + .01), (.375 * x, .2, EZ), (.425 * x, .0, EZ), (.405 * x, -.06, 1.7)], r, spec, 5, 7))
def bridge(spec, r=.012): return [T([(-.035, .43, EZ + .005), (0, .438, EZ + .02), (.035, .43, EZ + .005)], r, spec, 6, 5)]
put("face_brille__head", *frame(rund(.128), .0145, "8a3a2a"), *bridge("8a3a2a"), *temple("8a3a2a"), s=0)
pilot = lambda a: (math.cos(a) * (.145 if math.sin(a) > 0 else .125), math.sin(a) * (.095 if math.sin(a) > 0 else .125) * (1 + .1 * math.cos(a)))
put("face_sonne__head", *glass(pilot, lambda p: "2a2c3a" if p.z < 1.79 else "4a5270"), *frame(pilot, .013, GOLD), *bridge(GOLD), *temple(GOLD), *[T([V(x, .455 - .16 * abs(x) ** 1.2, z), V(x + .035, .455 - .16 * abs(x) ** 1.2, z + .05)], .012, "aeb9dc", 5, 3, .5, (0, 1, 0)) for x, z in ((-.18, 1.745), (.1, 1.745))], s=0)
put("face_clown__head", B((0, .425, 1.655), .1, "f0281e", seg=16), B((-.035, .5, 1.7), (.024, .015, .02), "ffb8a8", (-30, 0, 0), 8), *spiegel(lambda x: B(fp(.26 * x, 1.585, -.002)[0], (.055, .014, .05), "ff7a86", (0, 0, -38 * x), 10)), s=.2)
put("face_monokel__head", frame(rund(.13), .017, GOLD)[1], T([(.265, .37, 1.72), (.3, .345, 1.6), (.27, .31, 1.45), (.2, .24, 1.28)], .007, GOLD, 5, 9), B((.268, .372, 1.715), .016, GOLD, seg=8),
    *spiegel(lambda x: T([(0, .405, 1.603), (.06 * x, .405, 1.612), (.13 * x, .38, 1.594), (.185 * x, .35, 1.615), (.19 * x, .345, 1.655), (.16 * x, .37, 1.66)], [.018, .028, .02, .012, .009, .004], H, 7, 12)), s=0)
put("face_klappe__head", tint(ball((-EX, .345, EZ), (.128, .062, .138), None, (0, 0, 14), 16), "33292c"), stirnband(1.79, .032, .014, "33292c", .3), *[B((-EX + dx, .408, EZ + dz), (.02, .008, .02), W, seg=8) for dx, dz in ((-.026, .012), (.026, .012))], B((-EX, .405, EZ + .022), (.045, .01, .036), W, seg=10), s=0)
def goggles(spec, rim, rx=.31, rz=.14, y=.02):
    n = 22; vs = []; fs = []
    def pt(a, k, o):
        c, s = cs(a); u = abs(c) ** .75 * math.copysign(1, c) * rx * k; v = abs(s) ** .75 * math.copysign(1, s) * rz * k
        if s < 0: v += .05 * math.exp(-(u / .07) ** 2) * k
        return V(u, .39 + y + o - 1.35 * u * u, EZ + v)
    lay = ((1.06, .0), (1.08, .04), (1.0, .062), (.9, .058), (.86, .05), (.45, .066))
    for k, o in lay: vs += [pt(a, k, o) for a in umlauf(n)]
    vs.append(V(0, .39 + y + .07, EZ))
    for q in range(5):
        for i in range(n): fs.append([q * n + i, q * n + (i + 1) % n, (q + 1) * n + (i + 1) % n, (q + 1) * n + i])
    fs += [[5 * n + i, 5 * n + (i + 1) % n, len(vs) - 1] for i in range(n)]
    o = fix(mk(vs, fs, "ffffff")); a = o.data.color_attributes["Col"]      # Ring 4-5 und Mitte = Glas
    inner = {tuple(round(q, 4) for q in v) for v in vs[4 * n:]}
    for p in o.data.polygons:
        g = all(tuple(round(q, 4) for q in o.data.vertices[i].co) in inner for i in p.vertices); c = rgba(rim)
        for l in p.loop_indices: a.data[l].color = rgba(spec(o.data.vertices[o.data.loops[l].vertex_index].co)) if g else c
    return o
def auf(x, z, d=.005): return V(x, .478 + d - 1.35 * x * x, z)
put("face_skibrille__head", goggles(lambda p: "%02x%02x4a" % (255 - int(20 * ss(EZ, EZ - .12, p.z)), 80 + int(115 * ss(EZ - .12, EZ + .12, p.z))), W), stirnband(EZ, .085, .02, "3a4a78", a0=48, a1=312, dip=.05), *[T([auf(x, EZ - .05), auf(x + .06, EZ + .07)], .014, "ffe6b0", 5, 4, .4, (0, 1, 0)) for x in (-.2, -.155)], s=0)
def star(x, c):
    n = 10; r = lambda i: .185 if i % 2 == 0 else .1
    vs = [V(0, .05, 0)] + [V(math.sin(a) * r(i), y, math.cos(a) * r(i)) for y in (.02, -.02) for i, a in enumerate(umlauf(n))]
    o = fix(mk(vs, [[0, 1 + i, 1 + (i + 1) % n] for i in range(n)] + [[1 + i, 1 + n + i, 1 + n + (i + 1) % n, 1 + (i + 1) % n] for i in range(n)] + [[1 + n + i for i in range(n)]], None, False))
    faces(o, lambda p: ("G", c) if p.y > .022 else W)
    return move(o, Matrix.Translation((EX * 1.05 * x, .435, EZ)) @ Matrix.Rotation(math.radians(-12 * x), 4, "Z"))
put("face_disco__head", star(1, "2ed6ee"), star(-1, "ff4fc0"), *bridge(W, .016), *temple(W, .27, .013), s=0)
put("face_schlaf__head", goggles(lambda p: "7a58c0", "5a3fa0", .3, .135, -.006), stirnband(EZ, .06, .016, "4a3390", a0=48, a1=312, dip=.05), *spiegel(lambda x: [T([auf(x * (.09 + .11 * i / 4), EZ - .035 * math.sin(math.pi * i / 4), -.012) for i in range(5)], .01, W, 5, 7),
    *[T([auf(x * u, EZ - .025, -.012), auf(x * (u + d), EZ - .07, -.012)], .008, W, 5, 3) for u, d in ((.115, -.012), (.145, 0), (.175, .014))]]), s=0)
