"""Kuh: Rumpf mit Flecken, Kopf mit Augen und Glocke. kuh.glb = festes Netz, kuh_anim.glb = mit Skelett (stehen, kauen, gemolken, laufen)."""
from kit import *
W, B, P, H, G = "fbf6ea", "382e2c", "f0a09c", "d9bd84", "ffc52e"

def parts():
    # schaut nach -Y (im Spiel +Z)
    body = blob([ball((0, .1, 1.3), (.62, 1.0, .6), None), ball((0, -.65, 1.38), (.54, .55, .58), None), ball((0, .75, 1.36), (.57, .5, .56), None),
        ball((0, -1.08, 1.72), (.34, .42, .42), None, (-35, 0, 0)), ball((0, .35, 1.0), (.5, .6, .4), None)], W, .06, 12, 1300)
    out = [body]
    for p, s in [((.62, -.05, 1.5), (.35, .38, .34)), ((-.6, .55, 1.4), (.35, .42, .38)), ((.45, .95, 1.7), (.4, .38, .36)), ((-.5, -.62, 1.62), (.3, .3, .33)), ((-.1, .1, 1.95), (.33, .3, .25))]:
        out.append(patch(body, ball(p, s, None, seg=20), B))
    out.append(ball((0, .42, .74), (.3, .32, .24), P, seg=14))
    for x in (-.11, .11):
        for y in (.32, .54): out.append(cyl((x, y, .52), .035, .05, .16, P, seg=8))
    head = [blob([ball((0, -1.48, 2.0), (.38, .4, .37), None), ball((0, -1.75, 1.88), (.3, .28, .25), None)], W, .05, 8, 700)]
    head += [patch(head[0], ball((.25, -1.62, 2.2), (.24, .26, .26), None, seg=18), B)]
    head += [ball((0, -1.86, 1.84), (.33, .25, .235), P, seg=16), tube([(-.17, -2.05, 1.74), (0, -2.1, 1.69), (.17, -2.05, 1.74)], .02, "8a3f42")]
    for x in (-1, 1):
        head += [ball((.12 * x, -2.08, 1.92), (.045, .035, .055), "7a3438", seg=10),
            ball((.235 * x, -1.73, 2.16), (.105, .085, .135), "ffffff", (0, 0, 20 * x)), ball((.25 * x, -1.79, 2.16), (.066, .05, .092), "1c1416", (0, 0, 20 * x), 12), ball((.235 * x, -1.835, 2.2), .024, "ffffff", seg=8),
            ball((.52 * x, -1.4, 2.12), (.26, .07, .13), B if x > 0 else W, (0, 22 * x, 14 * x), 12), ball((.52 * x, -1.45, 2.115), (.19, .05, .085), P, (0, 22 * x, 14 * x), 10),
            tube([(.2 * x, -1.38, 2.3), (.34 * x, -1.38, 2.42), (.36 * x, -1.44, 2.62)], [.075, .06, .012], H)]
    head += [ball((0, -1.5, 2.37), (.15, .17, .1), B if False else "f3e6cc", seg=12)]
    neck = [ring((0, -1.16, 1.62), .38, .05, "c8372c", (-52, 0, 0)), lathe([(0, .16), (.07, .15), (.1, .02), (.15, -.1), (.155, -.13), (0, -.12)], G, (0, -1.5, 1.24)), ball((0, -1.5, 1.09), .05, "8a5a14", seg=8)]
    legs = {}
    for n, x, y in (("vl", -.33, -.62), ("vr", .33, -.62), ("hl", -.34, .78), ("hr", .34, .78)):
        legs[n] = [lathe([(.2, .98), (.17, .6), (.135, .35), (.15, .16)], W, (x, y, 0), seg=14), lathe([(.15, .2), (.19, .03), (.185, 0), (0, 0)], B, (x, y, 0), seg=14)]
    tail = [tube([(0, 1.2, 1.6), (0, 1.42, 1.5), (0, 1.46, 1.1), (0, 1.42, .82)], [.05, .04, .032, .03], W), ball((0, 1.42, .72), (.085, .085, .17), B, seg=10)]
    return out, head, neck, legs, tail

if __name__ == "__main__":
    reset(); parts(); finish("kuh")
    reset(); b, h, n, l, t = parts()
    ar = rig("Kuh", {"rumpf": ((0, .8, 1.3), (0, -.7, 1.3), None), "kopf": ((0, -1.05, 1.7), (0, -1.9, 1.95), "rumpf"), "schwanz": ((0, 1.2, 1.6), (0, 1.44, .75), "rumpf"),
        **{k: ((x, y, 1.0), (x, y, .05), "rumpf") for k, x, y in (("vl", -.33, -.62), ("vr", .33, -.62), ("hl", -.34, .78), ("hr", .34, .78))}})
    groups = [(b + n, "rumpf"), (h, "kopf"), (t, "schwanz")] + [(l[k], k) for k in l]
    done = []
    for obs, bone in groups: done.append((join(*obs), bone))
    for o, _ in done: ao(o, .5, others=[x for x, _ in done if x is not o])
    for o, bone in done: bind(o, ar, bone)
    k = join(*[o for o, _ in done]); k.name = "Kuh_Netz"; k.data.materials.clear()
    z = (0, 0, 0)
    action(ar, "stehen", 90, {"kopf": [(0, z), (25, (4, 0, 8)), (60, (-3, 0, -10)), (90, z)], "schwanz": [(0, (0, 0, -14)), (22, (0, 0, 16)), (45, (0, 0, -14)), (67, (0, 0, 16)), (90, (0, 0, -14))], "rumpf": [(0, z, z, (1, 1, 1)), (45, z, z, (1.012, 1, 1.02)), (90, z, z, (1, 1, 1))]})
    action(ar, "gemolken", 12, {"rumpf": [(0, z, z, (1, 1, 1)), (4, z, (0, 0, -.05), (1.07, 1, .92)), (12, z, z, (1, 1, 1))], "kopf": [(0, z), (4, (-14, 0, 6)), (12, z)], "schwanz": [(0, z), (5, (30, 0, 30)), (12, z)]})
    g = lambda s: [(0, (24 * s, 0, 0)), (10, (-24 * s, 0, 0)), (20, (24 * s, 0, 0))]
    action(ar, "laufen", 20, {"vl": g(1), "hr": g(1), "vr": g(-1), "hl": g(-1), "kopf": [(0, z), (5, (5, 0, 0)), (10, z), (15, (5, 0, 0)), (20, z)], "rumpf": [(0, z, z), (5, (0, 2, 0), (0, 0, .05)), (10, z, z), (15, (0, -2, 0), (0, 0, .05)), (20, z, z)]})
    export("kuh_anim", [ar, k], True)
