"""Extras auf dem Rücken: beginnen bei y -.24 und enden oben bei z 1.3, damit lange Haare darüber passen."""
from figur_mass import *
def straps(spec, w=.05): return spiegel(lambda x: ribbon(wrap(x * .135, -14, 200, .036, 16), w, .016, spec))
def diag(spec, w=.045): return ribbon([cast(tb, (c * 1.6, s * 1.6, 1.04 + c * .55), (-c, -s, -c * .27), .04) for c, s in map(cs, umlauf(26))], w, .014, spec, True)
def lo(o, m): return [move(q, m) for q in o]
kragen = lambda a, r=.0: V((.155 + r) * math.cos(a), (.135 + r) * math.sin(a) + .035, 1.285 - .09 * max(0, math.sin(a)) + .035 * max(0, -math.sin(a)))
put("back_glocke__torso", ribbon([(kragen(a), V(math.cos(a), math.sin(a), .5).normalized()) for a in umlauf(22)], .06, .018, LEDER, True), *[B(kragen(a, .017) + V(0, 0, .01), .016, GOLD, seg=6) for a in (.5, 1.0, 2.14, 2.64)], s=.4)
put("back_glocke__bell", loft([(.955, .0, .0, 0, .29), (.955, .1, .1, 0, .29), (.95, .118, .118, 0, .29), (.965, .12, .12, 0, .29), (1.0, .102, .102, 0, .29), (1.08, .085, .085, 0, .29), (1.125, .05, .05, 0, .29), (1.135, 0, 0, 0, .29)], lambda p: "ffd050" if p.z > .975 else "e09a20", 18), R((0, .28, 1.145), .028, .01, "c98a1e", (90, 0, 0), 10, 5), B((0, .29, .94), .032, "7a4a1a", seg=10), R((0, .29, 1.03), .098, .007, "e09a20", seg=18, k=4), s=.4)
def sack(p, s, spec, pw=.1): return tint(blob([box(p, s, None, bevel=pw, seg=4)], "ffffff", .035, 4, 230), spec)
put("back_rucksack__torso", sack((0, -.36, 1.0), (.42, .25, .46), lambda p: t_(.9 + .16 * ss(.8, 1.2, p.z))), sack((0, -.5, .92), (.29, .12, .22), t_(1.1), .05), ribbon([(V(0, -.38 - .135 * s, 1.13 + .1 * c), V(0, -s, c)) for c, s in [cs(math.radians(q)) for q in (-50, -20, 10, 40, 70, 100)]], .37, .02, t_(.8)),
    *spiegel(lambda x: [ribbon([(V(x * .11, -.51, 1.14), V(0, -1, .1)), (V(x * .11, -.52, 1.06), V(0, -1, 0))], .035, .016, LEDER), X((x * .11, -.535, 1.06), (.045, .016, .04), GOLD, bevel=.008), C((x * .12, -.35, 1.285), .082, .082, .035, LEDER, (0, 90, 0), 14, .008), B((x * .235, -.35, 1.285), (.012, .04, .04), "a08a5e", seg=10)]),
    C((0, -.35, 1.285), .075, .075, .46, "cbb68a", (0, 90, 0), 14, .02), *straps(LEDER), T([(.24, -.36, .9), (.29, -.36, .92), (.3, -.36, 1.02), (.26, -.36, 1.05)], .013, STAHL, 6, 8), C((.27, -.36, .86), .055, .05, .1, "c8d0d8", seg=12), s=.45)
def umhang():
    r = []
    for j in range(9):
        t = j / 8; w = lin([(0, .15), (.12, .27), (.4, .36), (1, .5)], t); y = lin([(0, -.15), (.07, -.235), (.14, -.262), (.4, -.285), (1, -.33)], t); q = ss(.1, .35, t)
        r.append([V(w * u, y + (.13 - .05 * t) * u * u + .05 * t * q * math.cos(u * 11), 1.29 - .97 * t + .02 * t * math.cos(u * 11)) for u in [-1 + i / 8 for i in range(17)]])
    o = grid(r, lambda p: t_(.82 + .24 * ss(.3, 1.2, p.z) + .06 * math.cos(p.x * 30)))
    if sum(p.normal.y for p in o.data.polygons) > 0: o.data.flip_normals()
    d = innen(o, t_(1.35), 1, 0)
    for v in d.data.vertices: v.co.y += .014
    return [o, d]
put("back_umhang__cape", *umhang(), s=.3)
put("back_umhang__torso", ribbon([(V(.15 * c, .125 * s, 1.315 - .012 * s), V(c, s, .45).normalized()) for c, s in map(cs, umlauf(20))], .085, .026, t_(.85), True), B((0, .152, 1.3), (.035, .02, .035), GOLD, seg=10), s=.4)
put("back_brot__torso", *lo([loft([(-.56, .02, .02), (-.52, .06, .06), (-.4, .083, .08), (.0, .092, .088), (.4, .083, .08), (.52, .06, .06), (.56, .02, .02)], lambda p: "e0a050" if abs(p.z) < .5 else "c27f36", 12, rows=13), *[B((0, -.078, z), (.066, .024, .026), "f7dca0", (0, 32, 0), 8) for z in (-.36, -.18, 0, .18, .36)],
    loft([(-.03, .1, .1), (-.028, .108, .106), (.108, .108, .106), (.11, .1, .1)], "f3ead8", 12, cap=(False, False))], Matrix.Translation((0, -.34, 1.02)) @ Matrix.Rotation(math.radians(38), 4, "Y")), diag(LEDER), s=.4)
def horn_(p): return "c98a50" if int((p - V(.32, -.38, 1.6)).length * 7) % 2 else "b87840"
put("back_alphorn__torso", T([(.36, -.36, 1.72), (.2, -.38, 1.35), (.0, -.4, .9), (-.16, -.42, .55), (-.3, -.5, .33), (-.46, -.62, .33)], [.022, .034, .05, .066, .085, .11], horn_, 10, 16), *lo([loft([(0, .1, .1), (.05, .15, .15), (.12, .195, .195), (.125, .2, .2), (.115, .18, .18), (.03, .09, .09), (.02, 0, 0)], lambda p: "d9a468" if math.hypot(p.x, p.y) > .19 or p.z > .12 else "8a5426", 18, cap=(True, False))], Matrix.Translation((-.42, -.59, .325)) @ V(-.62, -.55, .3).to_track_quat("Z", "Y").to_matrix().to_4x4()),
    *[q for p, r in (((.2, -.38, 1.35), .038), ((.0, -.4, .9), .054), ((.09, -.39, 1.12), .046)) for q in lo([R((0, 0, 0), r, .013, ROT, seg=12, k=5)], Matrix.Translation(p) @ V(.18, .02, .42).to_track_quat("Z", "Y").to_matrix().to_4x4())], R((.365, -.36, 1.735), .02, .01, "6a4020", (0, 22, 0), 10, 5), diag(LEDER), s=.4)
def fluegel():
    o = []
    for i in range(6):
        a = math.radians(62 - i * 24); L = .56 - i * .055; b = V(.1 + .03 * i, -.27 - .008 * i, 1.13 - i * .035); d = V(math.cos(a), -.16, math.sin(a))
        o.append(T([b, b + d * L * .5 + V(0, 0, .04), b + d * L], [.05, .082, .02], (lambda b: lambda p: "f2ede0" if (p - b).length < .28 else "fbf8f0")(b), 7, 8, .3, (0, 1, 0)))
    for i in range(4):
        a = math.radians(50 - i * 28); b = V(.08, -.295, 1.12 - i * .03); d = V(math.cos(a), -.12, math.sin(a)); o.append(T([b, b + d * .15, b + d * .3], [.05, .065, .02], "e6e0f0", 6, 6, .32, (0, 1, 0)))
    return o
put("back_fluegel__wing", *fluegel(), B((.07, -.25, 1.1), (.06, .06, .09), "fbf8f0", seg=10), s=.4, dist=.2)
def tank(x): return [loft([(.76, .07, .07, x, -.36), (.78, .12, .12, x, -.36), (.85, .13, .13, x, -.36), (1.1, .13, .13, x, -.36), (1.17, .115, .115, x, -.36), (1.25, .06, .06, x, -.36), (1.31, .012, .012, x, -.36)], lambda p: F if p.z > 1.13 else ("d5dbe2" if p.z > .8 else "8d98a4"), 14, rows=12), C((x, -.36, .74), .1, .06, .08, "4a4f5c", seg=12), R((x, -.36, .95), .131, .013, "8d98a4", seg=14, k=5)]
put("back_jetpack__torso", *tank(.145), *tank(-.145), X((0, -.33, 1.0), (.16, .13, .28), "6f7a86", bevel=.03, seg=2), B((0, -.405, 1.05), (.035, .02, .035), ("G", "ff5a3a"), seg=10), *spiegel(lambda x: X((.29 * x, -.36, .86), (.09, .025, .17), F, (0, -24 * x, 0), .012)), *straps("4a4f5c"), s=.45)
put("back_jetpack__flame", *spiegel(lambda x: [T([(.145 * x, -.36, .72), (.145 * x, -.36, .62), (.145 * x, -.36, .44)], [.062, .075, .006], ("G", "ff8a1e"), 8, 7), T([(.145 * x, -.36, .72), (.145 * x, -.36, .64), (.145 * x, -.36, .53)], [.075, .05, .006], ("G", "ffe26b"), 8, 6)]), s=0)
put("back_ring__hips", faces(R((0, .006, .9), .38, .125, F, (0, 0, 0), 32, 10), lambda p: W if int((math.atan2(p.y, p.x) / math.tau + 1) * 8 + .25) % 2 else F), T([(0, .45, .98), (0, .5, 1.02), (0, .52, 1.12)], [.075, .07, .06], "ffd23a", 10, 7), B((0, .53, 1.19), (.09, .095, .085), "ffd23a", seg=14), B((0, .63, 1.175), (.045, .05, .016), "ff8a1e", seg=10), *spiegel(lambda x: B((x * .045, .605, 1.215), (.014, .012, .02), "1c1416", seg=6)), s=.35)
put("back_schluessel__torso", C((0, -.225, 1.05), .07, .06, .05, "b98a2a", (90, 0, 0), 14), R((0, -.215, 1.05), .07, .012, "8a6420", (90, 0, 0), 14, 5), s=.4)
put("back_schluessel__key", C((0, -.33, 1.05), .024, .024, .2, GOLD, (90, 0, 0), 10), *spiegel(lambda x: R((.115 * x, -.44, 1.05), .085, .032, GOLD, (90, 0, 0), 16, 7)), B((0, -.44, 1.05), (.055, .035, .05), GOLD, seg=10), s=.35)
# Melkschemel, erscheint nur beim Melken unter der Figur
put("schemel__fest", loft([(.3, .16, .16), (.302, .175, .175), (.335, .175, .175), (.345, .16, .16)], "a8743c", 16), *[T([(.09 * c, .09 * s - .0, .31), (.15 * c, .15 * s, .02)], [.032, .024], "7a4f2c", 6, 3) for c, s in map(cs, umlauf(3, .25))], s=.4)
