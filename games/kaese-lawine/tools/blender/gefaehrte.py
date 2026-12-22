"""Anbauten am Laib, je Fahrt-Art eine (Rides.LIST). Maße für Radius 1, der Laib reicht in X bis +-0.5, vorwärts = +Y.
Sie hängen an der Achse und rollen nicht mit. fluegel schlägt über die Y-Streckung, sterne dreht sich (siehe Cheese.trim)."""
from fahrt_kit import *
W, D, C, G, HO, HD = "fbf6ea", "382e2c", "fff2dc", "ffc52e", "8a5a34", "6b4226"

def nabe(c="c98d52", r=.2, x=.56):
    for s in (-1, 1): cyl((s * x, 0, 0), r, r * .8, .14, c, (0, 90 * s, 0), 12, .03); ball((s * (x + .07), 0, 0), .07, G, seg=8)

def an(p, s): return (p[0] * s, p[1], p[2])

if __name__ == "__main__":
    reset()
    for s in (-1, 1):                                                          # Riesenkäse: Gewichte
        lathe([(.0, -.34), (.34, -.34), (.36, -.28), (.27, .16), (.2, .22), (0, .22)], "4a4e5c", (.86 * s, 0, 0), seg=14); ring((.86 * s, 0, .3), .13, .045, "6a7080", (90, 0, 90), 12)
        schrift("1 T", .24, (.86 * s, -.36, -.08), G, .03, (78, 0, 0)); schrift("1 T", .24, (.86 * s + .33 * s, 0, -.08), G, .03, (78, 0, 90 * s))
    nabe(); done("riese", .3, .3, False)
    for s in (-1, 1):                                                          # Turbo: Raketen
        o = lathe([(.0, -.62), (.15, -.62), (.21, -.55), (.2, -.42), (.24, -.3), (.25, .2), (.19, .5), (.09, .7), (0, .76)], None, (.82 * s, 0, .05), (-90, 0, 0), 14)
        paintf(o, lambda p: "4a4e5c" if p.y < -.42 else "ff5a4a" if p.y > .3 or p.y < -.28 else W); ball((.82 * s + .2 * s, .12, .1), (.07, .12, .12), "7adcff", seg=8)
        for a in (0, 120, 240): b = box((.82 * s + math.sin(math.radians(a)) * .3, -.4, .05 + math.cos(math.radians(a)) * .3), (.06, .34, .24), "ffc52e", (0, a, 0), .03)
        ball((.82 * s, -.68, .05), (.13, .34, .13), "ffd23a", seg=8, glow=True); ball((.82 * s, -.62, .05), (.17, .22, .17), "ff7a1e", seg=8, glow=True)
    nabe("ff5a4a"); done("turbo", .25, .3, False)
    for s in (-1, 1):                                                          # Glaskäse: Kissen
        blob([ball((.7 * s, 0, 0), (.19, .5, .5), None), ball((.7 * s, .42, .42), (.12, .16, .16), None), ball((.7 * s, -.42, .42), (.12, .16, .16), None), ball((.7 * s, .42, -.42), (.12, .16, .16), None), ball((.7 * s, -.42, -.42), (.12, .16, .16), None)], "cfe6ff", .07, 4, 260)
        for a in (0, 90): ring((.7 * s, 0, 0), .49, .035, "ff7aa8", (a, 90 if a == 0 else 0, 90), 14)
        for y, z in ((.5, .5), (-.5, .5), (.5, -.5), (-.5, -.5)): ball((.72 * s, y, z), .075, G, seg=6)
        ball((.9 * s, 0, 0), (.05, .1, .1), "ff7aa8", seg=8)
    done("glas", .25, .3, False)
    for s in (-1, 1):                                                          # Bombe: Lunten
        ball((.84 * s, 0, 0), .34, "33343f", seg=14); cyl((.84 * s, -.1, .33), .11, .1, .14, "5a5c6a", (16, 0, 0), 10); tube([(.84 * s, -.1, .36), (.88 * s, -.22, .56), (.84 * s, -.38, .58), (.86 * s, -.5, .72)], .035, "d9bd84", seg=6)
        ball((.86 * s, -.52, .75), .085, "ffd23a", seg=6, glow=True); [ball((.86 * s + dx, -.52 + dy, .75 + dz), .04, "ff7a1e", seg=5, glow=True) for dx, dy, dz in ((.1, 0, .05), (-.08, .05, .08), (0, -.09, -.03))]
        ball((.95 * s, -.22, .14), (.07, .07, .1), "8a8c9c", seg=6)
    nabe("ff4a3a"); done("bombe", .25, .3, False)
    for s in (-1, 1):                                                          # Stampede: Hörner und Glocken
        tube([an((.5, .3, .15), s), an((.95, .45, .2), s), an((1.15, .5, .5), s), an((1.08, .5, .86), s)], [.15, .13, .09, .02], "f3e6cc", seg=8); ring(an((.62, .35, .16), s), .15, .045, HO, (0, 75 * s, 30 * s), 12)
        lathe([(0, .1), (.09, .09), (.12, 0), (.19, -.2), (.22, -.25), (0, -.22)], G, an((.74, -.1, -.12), s), seg=12); ball(an((.74, -.1, -.38), s), .06, HO, seg=6); ring(an((.74, -.1, .02), s), .07, .025, "c8372c", (90, 0, 0), 10)
        ball(an((.56, -.1, .1), s), (.1, .28, .28), W, seg=10); ball(an((.62, -.18, .2), s), (.07, .12, .1), D, seg=8)
    done("stampede", .25, .3, False)
    for s in (-1, 1):                                                          # Münzfieber: Geldsäcke
        lathe([(0, -.36), (.26, -.34), (.34, -.18), (.32, .04), (.15, .24), (.12, .28), (.19, .38), (.13, .36), (0, .34)], "c9995a", an((.84, 0, -.02), s), seg=12); ring(an((.84, 0, .25), s), .14, .035, "c8372c", seg=10)
        for i in range(4): cyl(an((.78 + .05 * (i % 2), -.08 + i * .06, .38 + .035 * i), s), .11, .11, .035, "ffc52e", (20 * i - 25, 24, 0), 10, 0)
        ecke(an((.84, -.33, -.06), s), .3, (80, 0, 0), "ff9a1e", "ffd83d")
    nabe(); done("muenzen", .3, .3, False)
    for s in (-1, 1):                                                          # Rennen: Zielflaggen
        cyl(an((.66, -.2, .55), s), .035, .035, 1.5, HO, (12, 0, 0), 6, 0); ball(an((.66, -.36, 1.3), s), .06, G, seg=6)
        paintf(grid(lambda u, v: ((.66 + .62 * u) * s, -.34 - .3 * u + .07 * math.sin(u * 7), .78 + v * .48 - .06 * u), 6, 4, None, .025), lambda p: "2f2a30" if (int((p.x * s - .66) / .104) + int((p.z - .74) / .128)) % 2 else W)
        cyl(an((.56, 0, 0), s), .4, .4, .08, W, (0, 90, 0), 16, .02); schrift("1", .5, an((.61, 0, 0), s), "c8372c", .02, (90, 0, 90 * s))
    done("rennen", .2, .3, False)
    for s in (-1, 1):                                                          # Nachtfahrt: Laternen
        tube([an((.56, 0, 0), s), an((.8, .1, .1), s), an((.86, .45, .5), s), an((.86, .68, .42), s)], .035, D, seg=6)
        lathe([(.19, .2), (.08, .31), (0, .31)], D, an((.86, .68, .08), s), seg=8); ball(an((.86, .68, .13), s), (.17, .17, .19), "ffe08a", seg=10, glow=True); cyl(an((.86, .68, -.05), s), .19, .15, .06, D, seg=8, bevel=0)
        for a in range(4): cyl(an((.86 + .17 * math.cos(a * 1.57), .68 + .17 * math.sin(a * 1.57), .13), s), .014, .014, .32, D, seg=4, bevel=0)
    nabe(); done("nacht", 0)
    for s in (-1, 1):                                                          # Federkäse: Flügel
        for i, (l, w, z) in enumerate(((1.0, .17, .5), (.9, .17, .36), (.76, .16, .22), (.58, .14, .1))):
            grid(lambda u, v: ((.5 + l * u) * s, .28 - i * .17 - .1 * u * u + (v - .5) * w * 2 * math.sin(math.pi * min(1, .14 + u * .86)) ** .6, z * u ** .8 + .06 * math.sin(math.pi * u) - abs(v - .5) * .05 - i * .02), 6, 2, ("ffffff", "eefbe8", "ffffff", "dff6d4")[i], .05)
        ball(an((.6, .06, .04), s), (.16, .36, .13), "ffffff", seg=10)
    done("feder", 0)
    for s in (-1, 1):                                                          # Lawine: Rückspiegel
        tube([an((.56, .1, 0), s), an((.8, .2, .2), s), an((.95, .3, .62), s)], .045, "5a5c6a", seg=6); box(an((1.02, .3, .82), s), (.62, .16, .42), "e0412f", (0, 0, -12 * s), .1); box(an((1.02, .21, .82), s), (.5, .03, .32), "bfeaff", (0, 0, -12 * s), .02)
        for i in range(3): ball(an((.9 + i * .1, .185, .72 + (i % 2) * .05), s), (.09, .02, .08), "ffe07a", seg=6)      # die Lawine im Spiegel
    nabe("e0412f"); done("lawine", .15, .2, False)
    for s in (-1, 1):                                                          # Torlauf: Ski
        grid(lambda u, v: ((.8 + (v - .5) * .24) * s, -1.0 + u * 2.3, -.78 + .5 * max(0, (u - .78) / .22) ** 2), 14, 1, "2f8af0", .07); grid(lambda u, v: ((.8 + (v - .5) * .08) * s, -.95 + u * 2.0, -.735), 6, 1, W, .03)
        tube([an((.56, 0, 0), s), an((.78, 0, -.1), s), an((.8, 0, -.72), s)], .06, "5a5c6a", seg=6); box(an((.8, 0, -.68), s), (.22, .4, .12), "e0412f", bevel=.04)
    nabe("5ab4ff"); done("torlauf", .2, .3, False)
    for s in (-1, 1): cyl(an((.8, 0, -.05), s), .06, .075, .8, HO, seg=8, bevel=.02); ball(an((.8, 0, -.46), s), .09, G, seg=8)      # Vielfraß: Messer und Gabel
    box((-.8, 0, .4), (.16, .07, .16), "dfe6ee", bevel=.02); box((-.8, 0, .56), (.4, .07, .14), "dfe6ee", bevel=.03); [box((-.8 + d, 0, .84), (.075, .06, .5), "dfe6ee", bevel=.025) for d in (-.155, 0, .155)]
    grid(lambda u, v: (.68 + v * .26 * (1 - u ** 3 * .8), 0, .34 + u * .85), 7, 1, "dfe6ee", .06)
    nabe("ff9a5a"); done("wachs", .2, .3, False)
    for s in (-1, 1):                                                          # Fondue: zerlaufener Käse
        pts = [(-.56, .2), (-.22, .55), (.18, .12), (.52, .38)]
        grid(lambda u, v: ((.5 + .14 * math.sin(math.pi * min(1, v * 1.1)) * (1 if v < 1 else 0) + .02) * s, (u - .5) * 1.5 * (.35 + .65 * v), .72 - v * .85 - .09 * math.sin(u * 19) * v), 10, 5, lambda p: mix("ffb028", "ffe48a", (p.z + .3)), .05)
        for y, l in pts: tube([an((.62, y * .92, -.05), s), an((.68, y * .95, -.3), s), an((.64, y * .95, -.36 - l), s)], [.13, .06, .12], "ffc83a", seg=8)
        for y, z in ((-.2, .2), (.25, .05), (.02, .42)): ball(an((.64, y, z), s), .06, "fff0a8", seg=6)
    done("schmelz", .15, .2, False)
    for s in (-1, 1):                                                          # Magnet
        for i in range(8): a0, a1 = math.radians(90 + i * 22.5), math.radians(90 + (i + 1) * 22.5); tube([an((.84, math.cos(a) * .36 - .05, math.sin(a) * .36), s) for a in (a0, (a0 + a1) / 2, a1)], .13, "e8384a", seg=8, res=2)
        for z in (-.36, .36): cyl(an((.84, .1, z), s), .13, .13, .34, "e8384a", (90, 0, 0), 10, 0); cyl(an((.84, .36, z), s), .135, .13, .22, "e8edf2", (90, 0, 0), 10, .02); tube([an((.84, .56, z * .8), s), an((.8, .68, z * .55), s), an((.88, .74, z * .7), s), an((.84, .9, z * .45), s)], .03, "7ae8ff", seg=5, res=2, glow=True)
    nabe("e8384a"); done("magnet", .2, .3, False)
    for i in range(8):                                                         # Drehwurm: Sterne kreisen
        a = i * math.tau / 8; p = (math.cos(a) * 1.12, math.sin(a) * 1.12, 1.0 + .1 * math.sin(a * 2))
        if i % 2: o = cyl(p, .17, .13, .07, "ffe23a", (90, 0, math.degrees(a) + 90), 5, .02, True)
        else: ball(p, (.13, .1, .1), "8ad84a", (0, 0, math.degrees(a) + 90), 8); ball((p[0], p[1], p[2] + .1), .05, "ffffff", seg=6); tube([(math.cos(a + d) * 1.12, math.sin(a + d) * 1.12, p[2] + .06 * (k % 2)) for k, d in enumerate((0, -.12, -.24, -.36))], [.09, .08, .07, .03], "a8f05a", seg=6)
    done("dreh", 0)
    export("gefaehrte", DONE)
    pack("gefaehrte")
