"""Oberteile, Hosen, Schuhe. Gebaut als Rumpf-, Arm- und Beinringe mit Abstand zur Haut, darauf Kragen, Knöpfe, Säume."""
from figur_mass import *
from figur_kopf import arm, leg, ARM, LEG
def nah(tab, z): return min(tab, key=lambda q: abs(q[0] - z))
def shirt(z0=.77, z1=1.325, off=.02, spec=F, rows=12, seg=22, **kw): return loft(tor(z0, z1, off, rows), spec, seg, cap=(False, False), **kw)
def beule(base=.016, b=.022, z=.86, w=.05): return lambda q: base + b * math.exp(-((q - z) / w) ** 2)
def fall(p): return t_(.9 + .14 * ss(.8, 1.2, p.z))
def rundkragen(spec, r=.1): return R((0, 0, 1.318), r, .02, spec, (6, 0, 0), 18, 6)
def saum(z, off, spec):
    a, b = nah(TOR, z), nah(TOR, z + .03); r = lambda q, k, zz: (zz, q[1] + k, q[2] + k, 0, q[4] + .004)
    return loft([r(a, off - .012, z - .004), r(a, off + .008, z), r(b, off + .008, z + .03), r(b, off - .012, z + .036)], spec, 22, cap=(False, False))
def buendchen(tab, z, h, off, spec, d=.01):
    a, b = nah(tab, z), nah(tab, z + h); r = lambda q, k, zz: (zz, q[1] + k, q[2] + k, q[3], q[4])
    return loft([r(a, off - .018, z), r(a, off + d, z - .002), r(b, off + d, z + h), r(b, off - .012, z + h + .006)], spec, 14, cap=(True, False))
def kurzarm(z1, off=.018, spec=F, flare=.012, cuff=None, rows=6, puff=0.0):
    return [arm(lambda z: off + flare * ss(z1 + .1, z1, z) + puff * math.exp(-((z - z1 - .06) / .05) ** 2), 2, z1, spec, rows), buendchen(ARM, z1 - .012, .034, off + flare, cuff or t_(.86))]
def langarm(spec=F, cuff=None, off=.02, by_face=False, rows=16, wide=.0):
    f = lambda z: off + wide * ss(1.1, .8, z) + .009 * math.sin(z * 95) * math.exp(-((z - .95) / .07) ** 2) + .014 * math.exp(-((z - .79) / .035) ** 2)
    return [arm(f, 2, .745, spec, rows, by_face), buendchen(ARM, .722, .045, .02, cuff or t_(.86))]
def revers(pts, w, th, spec):
    """Kragenflügel aus [(x, y, z, nx, ny, nz)], gespiegelt"""
    return spiegel(lambda x: ribbon([(V(x * p[0], p[1], p[2]), V(x * p[3], p[4], p[5]).normalized()) for p in pts], w, th, spec))
HK = [(.02, .115, 1.3, .3, .9, .3), (.08, .115, 1.305, .55, .75, .3), (.13, .04, 1.325, 1, .3, .3), (.1, -.08, 1.335, .6, -.7, .3), (0, -.122, 1.34, 0, -1, .3)]
def knopf(x, z, off, r, spec=W, back=False): return B(tp(x, z, off, back)[0], (r, r * .55, r), spec, seg=8)
def keil(k=1.0): return fix(mk([(x * k, y, z * k) for y in (0, .025) for x, z in ((-.085, -.05), (.095, -.05), (.095, .02), (-.06, .055))], [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], GOLD, False))

put("top_shirt__torso", shirt(off=beule(.022, .01, .8, .05), spec=fall), saum(.765, .03, t_(.86)), rundkragen(t_(.84)), ribbon([tp(x, 1.12, .022) for x in (-.17, -.12, -.07)], .1, .008, t_(.93), round_=False), ribbon([tp(x, 1.165, .026) for x in (-.172, -.12, -.068)], .02, .01, t_(.8)), s=.4, occ=[head0])
put("top_shirt__arm", *kurzarm(1.03), s=.4)
def karo(n, cx=0): return lambda p: (lambda u, v: F if u and v else t_(.62) if not (u or v) else t_(1.55))(int((math.atan2(p.y, p.x - cx) / math.tau + 1) * n) % 2, int(p.z * 20) % 2)
put("top_hemd__torso", shirt(.75, 1.3, beule(.024, .012, .82, .05), karo(20), 12, 20, by_face=True), ribbon([tp(0, z, .024) for z in (.78, .85, .92, 1.0, 1.08, 1.16, 1.24, 1.29)], .06, .012, t_(.8)), *[knopf(0, z, .037, .015) for z in (.84, .95, 1.06, 1.17)],
    *revers(HK, .06, .016, F), ribbon([tp(.125 + x, 1.1, .024) for x in (-.05, 0, .05)], .1, .01, t_(.8), round_=False), knopf(.125, 1.125, .036, .012), s=.4, occ=[head0])
put("top_hemd__arm", arm(.02, 2, .9, karo(12, .265), 8, True, 12), buendchen(ARM, .888, .05, .03, t_(.75)), s=.35)
put("top_traeger__torso", shirt(.79, 1.32, beule(.02, .014, .84, .05), fall), *[ribbon(wrap(x, -42, 222, .024, 18), .058, .016, LEDER) for x in (-.115, .115)], ribbon([tp(x, 1.05, .026) for x in (-.12, -.06, 0, .06, .12)], .075, .016, LEDER), *[knopf(x, .865, .05, .026, GOLD) for x in (-.115, .115)],
    *[B(tp(0, 1.05, .044)[0] + V(.03 * s, 0, .03 * c), (.017, .01, .017), W, seg=6) for c, s in map(cs, umlauf(6))], B(tp(0, 1.05, .05)[0], (.014, .012, .014), GOLD, seg=6), *revers(HK, .055, .014, F), *[knopf(0, z, .024, .012, t_(.7)) for z in (1.13, 1.21)], s=.42, occ=[head0])
put("top_traeger__arm", *kurzarm(.98, .022, F, -.004, t_(.88), 9, .022), s=.35)
def ringel(p): return W if int(p.z * 21) % 2 else F
put("top_ringel__torso", shirt(16 / 21, 28 / 21, .02, ringel, 13, 18, by_face=True), saum(.765, .02, t_(.9)), rundkragen(t_(.9)), s=.4, occ=[head0])
put("top_ringel__arm", *langarm(ringel, t_(.9), .018, True, 12), s=.3)
def schuerze():
    r = []
    for z, w, off in ((.60, .30, .05), (.70, .29, .044), (.80, .275, .036), (.90, .255, .032), (1.0, .2, .03), (1.08, .165, .03), (1.16, .145, .03)):
        q = []
        for i in range(11):
            x = -w + 2 * w * i / 10
            if z >= .74: xx = max(-.235, min(.235, x)); q.append(tp(xx, z, off)[0] + V(x - xx, -abs(x - xx) * 1.6, 0))
            else: q.append(V(x, .262 - 1.35 * x * x + .012 * math.sin(i * 1.7), z))
        r.append(q)
    a = grid(r, None)
    if sum(p.normal.y for p in a.data.polygons) < 0: a.data.flip_normals()
    mod(a, "SOLIDIFY", thickness=.014, offset=-1); return tint(a, "fbf6ea")
put("top_schuerze__torso", shirt(spec=fall), rundkragen(t_(.84)), schuerze(), move(keil(), Matrix.Translation(tp(0, 1.06, .036)[0]) @ Matrix.Rotation(math.radians(6), 4, "X")), *[B(tp(0, 1.06, .036)[0] + V(x, .022, z), (r, .008, r), "d9962a", seg=8) for x, z, r in ((-.035, -.012, .017), (.045, -.02, .013), (.01, .018, .011))],
    ribbon([(V(-.1, .295, .82), V(-.3, .95, 0)), (V(0, .305, .815), V(0, 1, 0)), (V(.1, .295, .82), V(.3, .95, 0))], .1, .012, "eee3cb"), *spiegel(lambda x: ribbon([tp(.13 * x, 1.15, .03), *wrap(.115 * x, 40, 140, .026, 9)], .035, .012, "e2d5b8")), ribbon(reifen(.9, .028, 15, 160, 385), .035, .01, "e2d5b8"), *spiegel(lambda x: T([(0, -.235, .9), (.07 * x, -.27, .93), (.09 * x, -.262, .87), (.01 * x, -.24, .9)], .012, "e2d5b8", 5, 9)), s=.4, occ=[head0])
put("top_schuerze__arm", *kurzarm(1.03), s=.4)
def weste(spec, off, z0=.77, gap=22, rows=12, by_face=True):
    r = []
    for z, rx, ry, cx, cy in tor(z0, 1.3, off, rows):
        g = gap + 26 * ss(1.1, 1.3, z); r.append([V(cx + rx * c, cy + ry * s, z) for c, s in [cs(math.radians(90 + g + (360 - 2 * g) * i / 20)) for i in range(21)]])
    o = out(grid(r, None)); return faces(o, spec) if by_face else tint(o, spec)
def kante(off, z0, gap, spec, w=.03, th=.012):
    def one(x):
        q = []
        for z, rx, ry, cx, cy in tor(z0, 1.3, off, 9): c, s = cs(math.radians(90 - x * (gap + 26 * ss(1.1, 1.3, z)))); q.append((V(cx + rx * c, cy + ry * s, z), V(c, s, 0)))
        return ribbon(q, w, th, spec)
    return spiegel(one)
def achsel(spec, d=0.0): return loft([(1.255, .07 + d, .075 + d, .247), (1.24, .1 + d, .105 + d, .256), (1.18, .118 + d, .12 + d, .266), (1.153, .116 + d, .119 + d, .268), (1.153, .1, .1, .268)], spec, 14, cap=(True, False))
put("top_weste__torso", shirt(.79, 1.32, .012, "4a5568", 11), weste(lambda p: "f2f06a" if .87 < p.z < .925 or 1.0 < p.z < 1.05 else F, .036), *kante(.034, .77, 22, t_(.8)), X(tp(.13, 1.15, .036)[0], (.07, .018, .05), W, (-8, 0, -12), .006), rundkragen("3c4656"), s=.4, occ=[head0])
put("top_weste__arm", *kurzarm(1.02, .012, "4a5568", .008, "3c4656"), achsel(F), s=.4)
def norweger(p):
    k, u = int((p.z - .77) / .035), int((math.atan2(p.y, p.x) / math.tau + 1) * 24)
    return W if (k == 5 and u % 2) or k == 6 or (k == 7 and u % 2 == 0) else GOLD if k == 9 and u % 2 else F
def rippe(k, n): return lambda p, a, t: V(p.x * (1 + k * math.cos(n * a)), p.y * (1 + k * math.cos(n * a)), p.z)
put("top_pulli__torso", shirt(.77, 1.33, beule(.034, .012, .84, .05), norweger, 17, 24, by_face=True), loft([(.75, .235, .195, 0, .004), (.752, .272, .225, 0, .006), (.80, .285, .24, 0, .008), (.81, .27, .22, 0, .008)], t_(.86), 28, cap=(False, False), fn=rippe(.012, 14)),
    loft([(1.29, .12, .11), (1.3, .135, .128), (1.35, .13, .125), (1.375, .118, .115), (1.37, .1, .1)], t_(1.12), 20, cap=(False, False), fn=rippe(.02, 10)), s=.4)
put("top_pulli__arm", *langarm(lambda p: W if 1.02 < p.z < 1.05 else GOLD if .985 < p.z < 1.005 else F, t_(.86), .032, True, 18, .006), s=.3)
put("top_anzug__torso", shirt(.95, 1.325, .012, W, 9), weste(fall, lambda z: .032 + .024 * math.exp(-((z - .82) / .08) ** 2), .73, 5, 12, False), *kante(.03, .73, 5, t_(.82), .02, .008), *revers([(.035, .245, 1.0, .2, 1, 0), (.085, .222, 1.1, .35, 1, .1), (.11, .178, 1.2, .5, 1, .3), (.125, .095, 1.29, .7, .7, .5), (.115, -.03, 1.335, 1, -.2, .4), (.02, -.115, 1.34, 0, -1, .3)], .07, .016, t_(1.25)),
    T([(0, .118, 1.295), (0, .135, 1.27)], [.03, .024], ROT, 8, 4), ribbon([(V(0, y, z), V(0, 1, n).normalized()) for y, z, n in ((.15, 1.255, .3), (.206, 1.17, .3), (.243, 1.07, .1), (.262, 1.0, 0))], .062, .016, ROT), *[knopf(.045, z, .038, .017, GOLD) for z in (.86, .94)],
    *spiegel(lambda x: [ribbon([tp(x * u, .86, .035) for u in (.1, .15, .2)], .04, .01, t_(.82)), ribbon([(V(x * a, y, z), V(0, -1, .1)) for a, y, z in ((.11, -.21, .8), (.115, -.24, .68), (.1, -.255, .55), (.07, -.25, .47))], .17, .014, t_(.92))]), T([tp(-.145, 1.14, .03)[0], tp(-.14, 1.175, .035)[0], tp(-.125, 1.2, .035)[0]], [.03, .026, .004], W, 6, 5, .5, (0, 1, 0)), s=.4, occ=[head0])
put("top_anzug__arm", *langarm(t_(.95), t_(.84)), loft([(.7, .05, .05, .265), (.702, .072, .074, .265), (.73, .072, .074, .265)], W, 14), *[B((.351, y, .745), (.008, .012, .012), GOLD, seg=6) for y in (-.02, .015)], s=.35)
wappen = fix(mk([(x, y, z) for y in (0, .022) for x, z in ((-.1, .07), (.1, .07), (0, -.095))], [(3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], GOLD, False))
put("top_held__torso", shirt(.76, 1.325, lambda z: .018 + .03 * math.exp(-((z - 1.14) / .08) ** 2), fall, 14), *spiegel(lambda x: B((x * .095, .165, 1.13), (.1, .075, .08), F, (0, 0, -x * 12))), move(wappen, Matrix.Translation((0, .235, 1.12)) @ Matrix.Rotation(math.radians(4), 4, "X")), *[B((x, .262, 1.12 + z), (r, .01, r), "d9962a", seg=8) for x, z, r in ((-.04, .035, .02), (.045, .03, .014), (.002, -.02, .015))],
    loft([(.8, .265, .215, 0, .004), (.802, .292, .242, 0, .006), (.855, .298, .25, 0, .01), (.858, .27, .22, 0, .01)], GOLD, 22, cap=(False, False)), C((0, .262, .83), .055, .055, .03, "ffe07a", (90, 0, 0)), rundkragen(t_(.8)), s=.4, occ=[head0])
put("top_held__arm", arm(lambda z: .014 + .02 * math.exp(-((z - 1.1) / .05) ** 2), 2, .7, F, 14), s=.3)
def kn(pts, r, off=.024, back=False): return T([tp(x, z, off, back)[0] for x, z in pts], r, W, 6, len(pts) + 3)
put("top_skelett__torso", shirt(.768, 1.325, .016, "2a2b33"), rundkragen("1e1f26"), kn([(0, z) for z in (.84, .92, 1.0, 1.08, 1.16, 1.23)], .02), kn([(0, z) for z in (.82, .95, 1.08, 1.22)], .02, .022, True),
    *spiegel(lambda x: [*[kn([(x * u, z - .04 * (u / .2) ** 2 + .012) for u in (0, .07, .14, w)], [.02, .022, .02, .01]) for z, w in ((1.19, .19), (1.11, .215), (1.03, .215), (.95, .2))], kn([(x * u, z) for u, z in ((.03, 1.13), (.1, 1.2), (.16, 1.16), (.11, 1.07), (.03, 1.13))], .014, .022, True), kn([(x * u, z) for u, z in ((.02, .8), (.1, .84), (.17, .87))], [.03, .036, .016], .02)]), s=.35, occ=[head0])
put("top_skelett__arm", *langarm("2a2b33", "1e1f26", .014), *[T([(.265 + d, .1, a) for a in z], r, W, 6, 7) for d, z, r in ((0, (1.17, 1.13, 1.05, 1.0), [.028, .014, .014, .026]), (.02, (.92, .88, .8, .765), [.02, .011, .011, .02]), (-.02, (.92, .88, .8, .765), [.02, .011, .011, .02]))], s=.3)
put("top_muskel__torso", tint(blob([loft([(z, a + .03 * ss(.95, 1.15, z) - .02 * ss(.92, .85, z), b + .02 - .045 * ss(.92, .85, z), c, d) for z, a, b, c, d in tor(.74, 1.32, 0, 12)], None, 20)] + spiegel(lambda x: [ball((x * .115, .15, 1.13), (.135, .11, .1), None, (0, 0, -10 * x)), ball((x * .14, -.05, 1.25), (.13, .1, .09), None, (0, 25 * x, 0)), ball((x * .15, -.13, 1.1), (.12, .09, .13), None)] + [ball((x * .055, .215, z), (.062, .042, .046), None) for z in (.84, .925, 1.005)]), "ffffff", .021, 2, 700), S), *spiegel(lambda x: B((x * .12, .262, 1.1), (.02, .01, .02), ("S", (.88, .66, .62)), seg=8)), s=.6, dist=.12)
put("top_muskel__arm", tint(blob([ball((.27, 0, 1.19), (.125, .13, .115), None), ball((.285, .03, 1.075), (.1, .115, .105), None), ball((.275, -.035, 1.07), (.095, .1, .11), None), loft([(1.05, .08, .085, .27), (.95, .08, .082, .27), (.86, .092, .096, .268), (.76, .068, .07, .265), (.69, .058, .06, .265)], None, 14)], "ffffff", .02, 2, 320), S), s=.55, dist=.12)
put("top_zeit__torso", shirt(.79, 1.32, .014, "4f86c6", 11), weste(lambda p: "d2402e" if p.z < 1.19 else "b8332a", lambda z: .034 + .02 * abs(math.sin((z - .77) * math.pi / .105)), .77, 17, 16, False), *kante(.04, .77, 17, "8d2a22", .035, .016), *revers(HK, .075, .024, "6fa0da"), *[knopf(0, z, .022, .012) for z in (.88, .97, 1.06, 1.15)], X(tp(-.14, 1.12, .062)[0], (.07, .012, .035), GOLD, (0, 0, 24), .005), s=.4, occ=[head0])
put("top_zeit__arm", *langarm("4f86c6", "6fa0da"), achsel("d2402e", .01), s=.4)

# ---------------------------------------------------------------- Hosen: Hüfte + ein Bein
def huefte(spec, off=.012, z1=.86): return loft([(.62, .06, .1, 0, 0), (.64, .17, .15, 0, 0), (.69, .232, .185, 0, 0)] + tor(.74, z1, off, 5), spec, 22, cap=(True, False))
def guertel(spec, buckle, z=.835): return [ribbon(reifen(z, .02), .055, .014, spec, True), X(tp(0, z, .032)[0], (.085, .02, .07), buckle, bevel=.012, seg=2), X(tp(0, z, .044)[0], (.045, .014, .034), spec, bevel=.006)]
def bund(spec, r=.27): return R((0, .008, .85), r, .018, spec, seg=22)
def pants(p): return t_(.88 + .14 * ss(.2, .8, p.z))
def lederf(p): return t_(.86 + .22 * ss(.45, .85, p.z))
def falten(z): return .02 + .01 * math.sin(z * 100) * math.exp(-((z - .41) / .06) ** 2) + .02 * math.exp(-((z - .16) / .05) ** 2)
def bcuff(z, off, spec, h=.05): return buendchen(LEG, z, h, off, spec, .013)
put("legs_leder__hips", huefte(lederf, .02, .87), ribbon([tp(x, .86, .02) for x in (-.13, -.065, 0, .065, .13)], .035, .016, t_(1.4)), *spiegel(lambda x: [ribbon([tp(.12 * x, .86, .022), tp(.12 * x, .8, .02), tp(.1 * x, .745, .018), (V(0, .19, .715), V(0, 1, -.2))], .025, .014, t_(1.4)), knopf(x * .13, .855, .045, .022, "d8c79a")]), *[B(tp(0, .8, .026)[0] + V(.024 * s, 0, .024 * c), (.014, .008, .014), t_(1.5), seg=6) for c, s in map(cs, umlauf(5))], s=.45)
put("legs_leder__leg", leg(lambda z: .016 + .016 * ss(.6, .44, z), 2, .425, lederf, 8), bcuff(.42, .032, t_(1.38), .045), *[B((.27, y, .5), (.01, .014, .014), "d8c79a", seg=6) for y in (-.03, .03)], T([(.262, 0, .47), (.275, 0, .55), (.277, 0, .64)], .008, t_(1.5), 5, 5), s=.4)
put("socke__leg", loft([(.13, .075, .082, .125), (.2, .092, .098, .125, -.004), (.29, .108, .112, .125, -.006), (.33, .11, .114, .125, -.004), (.345, .098, .104, .125)], W, 14, rows=8), bcuff(.315, .012, "e8dfca", .035), R((.125, .004, .295), .112, .009, "4f8a4a", seg=14), s=.4)
put("legs_jeans__hips", huefte(pants, .014, .87), *guertel("4a3226", GOLD), *spiegel(lambda x: [T([tp(x * u, z, .016)[0] for u, z in ((.1, .805), (.15, .775), (.2, .772))], .007, t_(1.4), 5, 5), ribbon([tp(x * u, .765, .016, True) for u in (.06, .1, .14)], .09, .009, t_(1.12), round_=False)]), s=.45)
put("legs_jeans__leg", leg(falten, 2, .12, pants, 15), bcuff(.1, .036, t_(1.3)), T([(.267, 0, .66), (.25, 0, .5), (.24, 0, .35), (.235, 0, .17)], .006, t_(1.35), 4, 5), s=.4)
def rock(z0, z1, r0, r1, spec, rows=6):
    def fn(p, a, t): k = 1 + .05 * (1 - t) * math.cos(9 * a); return V(p.x * k, p.y * k, p.z)
    return loft([(z1 + (z0 - z1) * i / (rows - 1), r1 + (r0 - r1) * (i / (rows - 1)) ** .8, (r1 + (r0 - r1) * (i / (rows - 1)) ** .8) * .88, 0, .004) for i in range(rows)][::-1], spec, 27, cap=(False, False), fn=fn)
a = rock(.405, .865, .438, .262, lambda p: t_(.84 + .2 * ss(.45, .85, p.z)), 7); farbe = a.data.color_attributes["Col"]
for p in a.data.polygons:
    if p.center.z < .455:
        for i in p.loop_indices: farbe.data[i].color = rgba(W)
put("legs_rock__rock", a, innen(a, t_(.6)), R((0, .008, .85), .265, .02, t_(.8), seg=22), s=.4)
put("legs_rock__hips", huefte(W, .0, .84), s=.3)
put("legs_bade__hips", huefte(pants, .022, .855), bund(W), *spiegel(lambda x: T([tp(0, .84, .03)[0], tp(x * .03, .8, .035)[0], tp(x * .045, .76, .03)[0]], .008, W, 5, 5)), *[knopf(x, z, .02, .028, W, bk) for x, z, bk in ((-.14, .78, False), (.12, .77, False), (-.1, .79, True), (.06, .76, True), (.17, .8, True))], s=.4)
def punkt(a, z, r, k=.02, c=GOLD): return B((.125 + r * math.cos(a), r * math.sin(a), z), k, c, seg=6)
put("legs_bade__leg", leg(lambda z: .022 + .03 * ss(.66, .5, z), 2, .49, pants, 8), bcuff(.475, .042, W, .018), *[punkt(a, z, r, .028, W) for a, z, r in ((1.3, .6, .132), (.1, .56, .13), (3.9, .57, .135), (5.2, .64, .13))], s=.4)
put("legs_schlaf__hips", huefte(pants, .024), bund(t_(.8)), *spiegel(lambda x: T([tp(0, .84, .036)[0], tp(x * .045, .815, .04)[0], tp(x * .03, .78, .036)[0]], .009, W, 5, 6)), *[knopf(x, z, .02, .02, GOLD, bk) for x, z, bk in ((-.15, .8, False), (.16, .78, False), (-.08, .78, True), (.12, .8, True))], s=.4)
put("legs_schlaf__leg", leg(lambda z: .026 + .022 * ss(.5, .15, z) + .008 * math.sin(z * 90) * math.exp(-((z - .4) / .08) ** 2), 2, .13, pants, 15), bcuff(.11, .044, t_(.8), .03), punkt(1.5, .6, .145), punkt(.6, .46, .13, .017, W), punkt(1.8, .3, .13), punkt(1.1, .2, .128, .016, W), punkt(4.4, .55, .15), punkt(5.0, .33, .13, .017, W), punkt(3.4, .42, .125), s=.4)
def tutu():
    o = []; n = 28
    for i, (z, r, up) in enumerate(((.79, .5, -.06), (.815, .44, .0), (.84, .37, .05))):
        ring_ = lambda k: [V((.24 + (r - .24) * k) * c, (.24 + (r - .24) * k) * .92 * s, z + up * k + .028 * k * (1 if q % 2 else -1)) for q, (c, s) in enumerate(map(cs, umlauf(n)))]
        m = grid([(lambda q: q + q[:1])(ring_(k)) for k in (.0, .55, 1)], lambda p: t_(1.0 + .14 * i + .3 * ss(.3, .5, math.hypot(p.x, p.y))))
        if sum(p.normal.z for p in m.data.polygons) < 0: m.data.flip_normals()
        o += [m, innen(m, t_(.85 + .1 * i), 1, -.006)]
    return o
put("legs_tutu__hips", huefte(F, .014, .87), *tutu(), ribbon(reifen(.855, .02), .045, .014, t_(.8), True), *spiegel(lambda x: T([(0, .262, .85), (.06 * x, .285, .885), (.085 * x, .28, .84), (.0, .266, .85)], [.01, .022, .022, .01], t_(.8), 6, 7)), s=.3)
put("legs_schlag__hips", huefte(pants, .014, .87), *guertel(W, GOLD), s=.45)
put("legs_schlag__leg", leg(lambda z: .014 + .095 * ss(.42, .06, z), 2, .1, pants, 14, seg=16), loft([(.075, .15, .16, .125), (.074, .182, .192, .125), (.105, .18, .19, .125), (.11, .16, .17, .125)], t_(1.45), 16), *[punkt(a, .16, .175, .026, t_(1.45)) for a in umlauf(6)], s=.35)
put("legs_gold__hips", huefte(lambda p: "ffd95a" if int(p.z * 30) % 3 else "f2ad1e", .014, .87), *guertel(K, "fff0b0"), s=.4)
put("legs_gold__leg", leg(falten, 2, .12, lambda p: "ffe27a" if .9 < (math.atan2(p.y, p.x - .125) % math.tau) < 1.6 else "f4b428", 15), bcuff(.1, .036, "ffe9a0", .035), *[X((.125 + .118 * math.cos(a), .122 * math.sin(a), z), .03 * V(1, 1, 1), "fffbe0", (45, 45, 0), .004) for a, z in ((1.4, .57), (.3, .32), (4.6, .5))], s=.4)

# ---------------------------------------------------------------- Schuhe (rechter Fuß, Knöchel z .12)
def schuh(L=.36, w=.105, h=.13, spec=F, sole=None, toe=1.0, y0=-.1, st=.035):
    n, k = 9, 12; vs = []
    for i in range(n):
        t = i / (n - 1); e = 0 < i < n - 1; wd = w * (.72 + .5 * math.sin(math.pi * (.12 + .72 * t)) * (.75 + .25 * toe)) * (1 if e else .55); hh = lin([(0, .85), (.15, 1), (.4, 1), (.65, .8 * toe), (.9, .72 * toe), (1, .5 * toe)], t) * h
        for c, s in map(cs, umlauf(k)): vs.append(V(.125 + wd * c, y0 + L * t, st + hh * s if s > 0 else st + st * .9 * max(s * 1.6, -1)))
    o = fix(mk(vs, [[i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j] for i in range(n - 1) for j in range(k)] + [list(range(k)), [(n - 1) * k + j for j in range(k)]], None))
    return faces(o, lambda p: sole if sole and p.z < st * .97 else spec)
def senkel(zs, spec, w=.05): return [T([(.125 - w, y - .012, z), (.125, y, z + .012), (.125 + w, y - .012, z)], .011, spec, 5, 5) for y, z in zs]
def schaft(z1, r, spec, r0=None): r0 = r0 or r; return loft([(.08, r0 * .95, r0 * 1.05, .125, -.01), (.14, r0, r0 * 1.06, .125, -.008), (z1 - .015, r, r * 1.05, .125, -.002), (z1, r * .98, r * 1.03, .125, 0), (z1 - .01, r * .86, r * .9, .125, 0)], spec, 14)
def fuss(name, *o): put("shoes_%s__foot" % name, *o, s=.42, dist=.15)
def buegel(r, y, z, a0=0): return [(V(.125 + r * c, y + r * 1.05 * s, z), V(c, s, 0)) for c, s in [cs(a0 + math.pi * i / 8) for i in range(9)]]
fuss("stiefel", schuh(.38, .112, .14, F, "3a2a22", 1.05, -.115, .042), schaft(.225, .098, t_(.92)), R((.125, 0, .225), .096, .022, t_(1.3), seg=14), *senkel(((.13, .165), (.095, .195), (.105, .225)), "f0d9a0"), B((.125, .2, .088), (.085, .07, .06), t_(.82)))
fuss("sneaker", schuh(.37, .108, .125, F, "fbf7ee", 1.0, -.11, .045), schaft(.165, .088, t_(.92)), B((.125, .215, .075), (.082, .055, .045), "fbf7ee"), *senkel(((.15, .13), (.12, .152), (.09, .175)), "fbf7ee"), *spiegel(lambda x: T([(.125 + x * .1, .06, .07), (.125 + x * .1, .02, .125), (.125 + x * .092, -.04, .1)], .012, "fbf7ee", 5, 5)))
fuss("gummi", schuh(.38, .115, .14, F, t_(.6), 1.1, -.115, .038), schaft(.36, .118, lambda p: t_(.95 + .1 * ss(.1, .35, p.z)), .104), R((.125, 0, .352), .118, .018, W, seg=14), B((.095, .19, .15), (.022, .02, .008), t_(1.7), (20, 0, 30), 8))
fuss("latschen", schuh(.34, .095, .115, W, None, 1.0, -.1, .05), schaft(.3, .086, W), *[R((.125, 0, z), .09, .012, c, seg=14, k=5) for z, c in ((.25, "3d78c9"), (.275, "c8372c"))], X((.125, .065, .02), (.24, .42, .04), t_(.75), bevel=.02, seg=2), ribbon([(V(.125 + .118 * c, .12, .03 + .125 * s), V(c, 0, s)) for c, s in [cs(math.pi * i / 8) for i in range(9)]], .13, .018, F), B((.21, .12, .14), .02, GOLD, seg=6))
fuss("clown", schuh(.42, .11, .13, GOLD, "8a4a2a", .9, -.11), B((.125, .33, .11), (.15, .17, .11), F, seg=16), B((.09, .4, .185), (.03, .03, .012), t_(1.7), (-30, 0, 0), 8), schaft(.18, .092, GOLD), R((.125, 0, .175), .092, .022, F, seg=14), *senkel(((.16, .175), (.12, .19)), W, .06), *spiegel(lambda x: B((.125 + x * .05, .17, .205), (.045, .02, .032), W, (0, 25 * x, 0), 8)))
pl = t_(1.55)
fuss("hase", tint(blob([ball((.125, .08, .09), (.125, .2, .095), None), ball((.125, .19, .1), (.115, .11, .095), None), ball((.125, -.04, .12), (.105, .1, .09), None)], "ffffff", .03, 3, 280), pl), B((.125, .303, .1), (.022, .014, .015), "ff7a94", seg=8), B((.125, -.14, .1), .045, W, seg=8),
    *spiegel(lambda x: [T([(.125 + x * .045, .13, .17), (.125 + x * .07, .1, .28), (.125 + x * .1, .06 if x < 0 else .1, .36 if x < 0 else .31)], [.03, .042, .012], pl, 7, 7, .6, (0, 1, .2)), T([(.125 + x * .052, .152, .2), (.125 + x * .072, .128, .28), (.125 + x * .09, .1 if x < 0 else .125, .325 if x < 0 else .3)], [.012, .022, .006], "ff9ab0", 5, 5, .5, (0, 1, .2)), B((.125 + x * .045, .278, .135), (.016, .012, .022), "1c1416", seg=8), X((.125 + x * .012, .298, .068), (.02, .012, .03), W, bevel=.004)]))
def flosse():
    o = grid([[V(.125 + u * w, y - (.03 * u * u if y > .5 else 0), z + (.014 if i % 2 else 0)) for i, u in enumerate([-1 + q / 4 for q in range(9)])] for y, w, z in ((.1, .07, .085), (.2, .1, .06), (.34, .155, .035), (.5, .2, .022), (.58, .19, .02))], None)
    if sum(p.normal.z for p in o.data.polygons) < 0: o.data.flip_normals()
    mod(o, "SOLIDIFY", thickness=.02, offset=-1); return tint(o, lambda p: t_(1.0 + .3 * (p.y > .45)))
fuss("flossen", schuh(.32, .1, .12, F, None, .9, -.1, .03), flosse(), *spiegel(lambda x: T([(.125 + x * .09, .12, .07), (.125 + x * .16, .36, .055), (.125 + x * .195, .54, .035)], [.02, .018, .01], t_(.75), 6, 6)), ribbon(buegel(.1, -.03, .1, math.pi), .04, .014, t_(.7)))
def ski():
    r = [[V(.125 + x * k, y, z + h) for x, h in ((-1, .012), (-.8, .022), (0, .026), (.8, .022), (1, .012), (.9, -.01), (-.9, -.01), (-1, .012))] for y, z, k in zip([-.6, -.57, -.3, 0, .3, .52, .64, .72, .77], [.014, .014, .014, .02, .014, .018, .05, .11, .17], [.05, .062, .06, .055, .062, .07, .064, .045, .012])]
    n = len(r[0]); o = grid(r, None); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.holes_fill(bm, edges=bm.edges); bm.to_mesh(o.data); bm.free()
    return faces(fix(o), lambda p: W if .3 < p.y < .5 or -.5 < p.y < -.4 else F)
fuss("ski", move(schuh(.35, .108, .14, "3a3d4a", "23252e", 1.05, -.11, .04), Matrix.Translation((0, 0, .03))), schaft(.31, .108, "3a3d4a", .1), *[ribbon(buegel(.11, dy, z), .03, .014, F) for z, dy in ((.27, 0), (.21, .005))], X((.125, .22, .055), (.11, .06, .05), STAHL, bevel=.012), X((.125, -.125, .06), (.1, .05, .06), STAHL, bevel=.012), ski())
