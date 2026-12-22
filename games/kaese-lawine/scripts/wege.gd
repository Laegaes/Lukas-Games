class_name Wege
extends RefCounted
## Wo Rohre und Bänder zwischen den Maschinen laufen: rechtwinklig, um Häuser herum, mit Stützen nur auf freiem Boden.
## Rechnet auf Bau.items, zeichnet nichts. Punkte sind Vector2(x, z), Works macht daraus Netze.

const RAND := 1.1                # so weit bleibt ein Band von Wänden weg
const KNICK := 7.0               # eine Ecke kostet so viel wie sieben Meter Umweg
## Höhe der Dinge, alles andere ist flach genug. Gebäude ragen über jedes Band.
const HOCH := {"robo": 2.6, "leitung": 3.4, "senn": 4.2, "presse": 5.6, "band": 12.0, "kessel_hand": 2.0, "presse_hand": 2.8, "rampe": 1.4, "schrank": 2.6, "automat": 3.0, "karte": 3.0,
	"huette": 7.6, "garten": 1.0, "leine": 2.2, "bienen": 2.4, "kuh": 2.2, "helper": 4.0, "laterne": 4.4, "kuebel": 1.2, "zaun": 1.0, "tor": 16.0, "denkmal": 14.0}

class Klotz:
	var uid: int
	var inv: Transform3D         # Welt -> Ding
	var box: AABB
	var mid: Vector2
	var rad: float

var alle: Array[Klotz] = []      # alles, was steht (für Stützen und Hofbänder)
var hoch: Array[Klotz] = []      # was über Works.HIGH ragt
var strecken: Array = []         # [von, bis] aller verlegten Hochbänder, zum Andocken
var _wurzel := Vector2.ZERO
var _tabu: Array = []            # [Mitte, Radius]: Startplatz und Türen
var _strasse := false

func _init() -> void:
	for i in Bau.items:
		if not Bau.shown(i) or i.k == "weg": continue
		var form: String = i.get("s", "")
		var sz := Bau.size(i.k, form)
		var h: float = 40.0 if Bau.src(i.k) == "empire" else 8.3 if i.k == "linien" else HOCH.get(i.k, 3.0)
		if form in ["T", "L"]: h = 30.0
		var lage := Bau.xf(i)
		alle.append(_klotz(i.uid, lage, Vector2.ZERO, sz, h))
		if form == "T" or i.k != "linien" and h > Works.HIGH - 0.8: hoch.append(alle.back())
		for b: Array in Works.SPITZEN.get(form, []): hoch.append(_klotz(i.uid, lage, b[0], b[1], 30.0))
		if Bau.src(i.k) in ["empire", "hof"]:
			var f := Bau.front(i, 1.4)
			_tabu.append([Vector2(f.x, f.z), 1.5])
		if Bau.src(i.k) == "empire": _strasse = true
		if i.k in ["rampe", "helper"]:           # hier rollen die Laibe los
			for d in 6:
				var f := Bau.front(i, d * 2.5)
				_tabu.append([Vector2(f.x, f.z), 2.8])
	var s: Array = Bau.SHOP
	alle.append(_klotz(-5, Transform3D(Basis(Vector3.UP, deg_to_rad(s[2])), Vector3(s[0], 0, s[1])), Vector2.ZERO, s[3], 5.0))
	var q := Bau.point("rampe", Handwork.START.x, Handwork.START.y)
	_tabu.append([Vector2(q.y, -q.x), 2.0])
	_tabu.append([Vector2(0.0, 4.5), 3.6])

static func _klotz(uid: int, lage: Transform3D, m: Vector2, sz: Vector2, h: float) -> Klotz:
	var k := Klotz.new()
	k.uid = uid
	k.inv = lage.affine_inverse()
	k.box = AABB(Vector3(m.x - sz.x * 0.5, -3.0, m.y - sz.y * 0.5), Vector3(sz.x, h + 3.0, sz.y))
	var w := lage * Vector3(m.x, 0, m.y)
	k.mid = Vector2(w.x, w.z)
	k.rad = sz.length() * 0.5
	return k

## Darf hier eine Stütze stehen? Nicht in Dingen, vor Türen, auf dem Startplatz, in der Bahn der Laibe und auf der Hauptstraße
func frei(p: Vector2, room := 0.5) -> bool:
	if _strasse and absf(p.x) < 4.2 and p.y > 9.0 and p.y < 152.0: return false
	for t: Array in _tabu:
		if p.distance_squared_to(t[0]) < t[1] * t[1]: return false
	var w := Vector3(p.x, 0, p.y)
	for k in alle:
		if p.distance_squared_to(k.mid) < (k.rad + room) * (k.rad + room) and k.box.grow(room).has_point(k.inv * w): return false
	return true

## So viele Dinge stehen dem Band von a nach b in Höhe y im Weg
static func im_weg(liste: Array[Klotz], a: Vector2, b: Vector2, y: float, ohne: Array, rand := RAND) -> int:
	var n := 0
	var p := Vector3(a.x, y, a.y)
	var q := Vector3(b.x, y, b.y)
	for k in liste:
		if k.uid in ohne: continue
		if Geometry2D.get_closest_point_to_segment(k.mid, a, b).distance_squared_to(k.mid) > (k.rad + rand) * (k.rad + rand): continue
		if k.box.grow(rand).intersects_segment(k.inv * p, k.inv * q): n += 1
	return n

# --- Im Hof: von Punkt zu Punkt mit höchstens drei Geraden ---------------------------

func hof(a: Vector2, b: Vector2, y: float, ohne: Array, rand := 0.8) -> PackedVector2Array:
	var d := (b - a).abs()
	if minf(d.x, d.y) < 0.8: 
		if im_weg(alle, a, b, y, ohne, rand) == 0 and not im_hang(a, b): return PackedVector2Array([a, b])
	var best := PackedVector2Array([a, b])
	var score := INF
	var xs := [b.x, a.x]
	var zs := [b.y, a.y]
	var r := Rect2(a, Vector2.ZERO).expand(b).grow(9.0)
	for k in alle:                                       # Ausweichlinien links und rechts von allem, was in der Nähe hoch genug ist
		if k.box.end.y < y - 0.2 or k.uid in ohne or not r.has_point(k.mid): continue
		var e := k.rad + rand + 0.1
		xs.append_array([k.mid.x - e, k.mid.x + e])
		zs.append_array([k.mid.y - e, k.mid.y + e])
	var wahl := []
	for x: float in xs: wahl.append([PackedVector2Array([a, Vector2(x, a.y), Vector2(x, b.y), b])])
	for z: float in zs: wahl.append([PackedVector2Array([a, Vector2(a.x, z), Vector2(b.x, z), b])])
	for w: Array in wahl:
		w[0] = sauber(w[0])
		w.append(laenge(w[0]) + KNICK * 0.5 * w[0].size())
	wahl.sort_custom(func(p: Array, q: Array) -> bool: return p[1] < q[1])
	for w: Array in wahl:
		if w[1] >= score: break
		var c: float = w[1]
		for j in w[0].size() - 1: c += 60.0 * (im_weg(alle, w[0][j], w[0][j + 1], y, ohne, rand) + 2 * int(im_hang(w[0][j], w[0][j + 1])))
		if c < score:
			score = c
			best = w[0]
	return best

static func laenge(p: PackedVector2Array) -> float:
	var l := 0.0
	for j in p.size() - 1: l += p[j].distance_to(p[j + 1])
	return l

## Doppelte Punkte und Punkte mitten auf einer Geraden weglassen
static func sauber(p: PackedVector2Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q in p:
		if o.size() and o[-1].distance_to(q) < 0.05: continue
		if o.size() > 1 and absf((o[-1] - o[-2]).normalized().cross((q - o[-1]).normalized())) < 0.001 and (o[-1] - o[-2]).dot(q - o[-1]) > 0.0: o.remove_at(o.size() - 1)
		o.append(q)
	return o

# --- Hochbänder: ein Baum von allen Hallen zum Förderturm ------------------------------

## wurzel = Mitte des Förderturms, turm = seine uid, ziele: id -> [Punkt, uid]. Gibt je Halle den Weg bis zum nächsten Stück Netz oder bis zum Turm
func netz(wurzel: Vector2, turm: int, ziele: Dictionary) -> Dictionary:
	var out := {}
	strecken = [[wurzel, wurzel]]
	_wurzel = wurzel
	if ziele.is_empty(): return out
	var fest := [wurzel]
	for id in ziele: fest.append(ziele[id][0])
	var xs := _linien(fest.map(func(p: Vector2) -> float: return p.x), 0)
	var zs := _linien(fest.map(func(p: Vector2) -> float: return p.y), 1)
	var nz := zs.size()
	var ast := AStar3D.new()                              # zwei Lagen: unten geht es entlang x, oben entlang z. Umsteigen kostet einen Knick
	ast.reserve_space(xs.size() * nz * 2 + 1)
	for a in xs.size():
		for b in nz:
			var id := (a * nz + b) * 2
			ast.add_point(id, Vector3(xs[a], 0, zs[b]))
			ast.add_point(id + 1, Vector3(xs[a], KNICK, zs[b]))
			ast.connect_points(id, id + 1)
	var eigen := {turm: [wurzel, true]}
	for id in ziele: eigen[ziele[id][1]] = [ziele[id][0], false]
	var zu := _gesperrt(xs, zs, eigen)
	for a in xs.size():
		for b in nz:
			var id := (a * nz + b) * 2
			if a + 1 < xs.size() and not zu.has(id): ast.connect_points(id, id + nz * 2)
			if b + 1 < nz and not zu.has(id + 1): ast.connect_points(id + 1, id + 3)
	var drin := {_id(xs, zs, wurzel): true}                # Gitterpunkte, die schon zum Netz gehören
	var knapp := false
	var nah := {}
	for id in ziele: nah[id] = [_abstand(ziele[id][0], wurzel), wurzel]
	while nah.size():
		var next = nah.keys().reduce(func(p, q): return q if nah[q][0] < nah[p][0] else p)
		var from: Vector2 = ziele[next][0]
		var to: Vector2 = nah[next][1]
		nah.erase(next)
		var lage := 0 if absf(to.x - from.x) > absf(to.y - from.y) else 1
		var weg := PackedVector2Array([from])
		var ids := ast.get_id_path(_id(xs, zs, from) + lage, _id(xs, zs, to) + lage)
		if ids.is_empty() and not knapp:                      # eingezwängt: jetzt darf es auch dicht an Wänden entlang
			knapp = true
			for e: int in zu:
				if not zu[e] and (e / 2 % nz + 1 < nz if e % 2 else e / 2 / nz + 1 < xs.size()): ast.connect_points(e, e + (2 if e % 2 else nz * 2))
			ids = ast.get_id_path(_id(xs, zs, from) + lage, _id(xs, zs, to) + lage)
		var neu := []
		for q in ids:
			var c := q / 2 * 2
			neu.append(c)
			weg.append(Vector2(xs[q / 2 / nz], zs[q / 2 % nz]))
			if drin.has(c): break
		if ids.is_empty(): weg = PackedVector2Array([from, Vector2(to.x, from.y), to])      # ringsum zugebaut: dann eben mitten durch
		for c: int in neu: drin[c] = true
		weg = sauber(weg)
		out[next] = weg
		for j in weg.size() - 1:
			strecken.append([weg[j], weg[j + 1]])
			for id in nah:
				var p: Vector2 = ziele[id][0]
				var c := p.clamp(weg[j].min(weg[j + 1]), weg[j].max(weg[j + 1]))
				if _abstand(p, c) < nah[id][0] and ids.size(): nah[id] = [_abstand(p, c), c]
	return out

static func _abstand(a: Vector2, b: Vector2) -> float: return absf(a.x - b.x) + absf(a.y - b.y)
static func _id(xs: PackedFloat32Array, zs: PackedFloat32Array, p: Vector2) -> int: return (xs.bsearch(p.x - 0.005) * zs.size() + zs.bsearch(p.y - 0.005)) * 2

## Gitterlinien: durch jeden Anschluss und außen an allem Hohen vorbei
func _linien(fest: Array, achse: int) -> PackedFloat32Array:
	fest.sort()
	var l := PackedFloat32Array()
	for v: float in fest:
		if l.is_empty() or v - l[-1] > 0.004: l.append(v)
	for k in hoch:
		var r := _umriss(k)
		for v: float in [r.position[achse] - RAND - 0.1, r.end[achse] + RAND + 0.1]:
			var i := l.bsearch(v)
			if i < l.size() and l[i] - v < 0.1 and _egal(l[i], fest) or i > 0 and v - l[i - 1] < 0.1 and _egal(l[i - 1], fest): continue
			if absf(v) < Track.WIDE - 3.0 or achse == 1 and v > -4.0 and v < Track.BACK: l.insert(i, v)
	return l

## Linie von etwas Hohem liegt dicht neben einer anderen solchen: eine reicht. Neben einem Anschluss braucht es beide.
static func _egal(v: float, fest: Array) -> bool: return not fest.any(func(f: float) -> bool: return absf(f - v) < 0.02)

static func _umriss(k: Klotz) -> Rect2:
	var t := k.inv.affine_inverse()
	var r := Rect2(k.mid, Vector2.ZERO)
	for i in 4:
		var p := t * k.box.get_endpoint(i if i < 2 else i + 2)
		r = r.expand(Vector2(p.x, p.z))
	return r

## Gitterkanten, die durch etwas Hohes oder in den Hang führen (true) oder ihm nur zu nahe kommen (false). Kante nach rechts = gerade Nummer, nach hinten = ungerade
## eigen: uid -> [Anschluss, mitten im Ding?]. Geradeaus vom eigenen Anschluss weg darf das Band dicht an der eigenen Wand liegen
func _gesperrt(xs: PackedFloat32Array, zs: PackedFloat32Array, eigen: Dictionary) -> Dictionary:
	var zu := {}
	var nz := zs.size()
	for b in nz:
		if zs[b] > 1.0: break
		for a in xs.size():
			if not am_hang(Vector2(xs[a], zs[b])): continue
			var id := (a * nz + b) * 2
			zu[id] = true
			zu[id + 1] = true
			zu[id - nz * 2] = true
			if b > 0: zu[id - 1] = true
	for k in hoch:
		var r := _umriss(k).grow(RAND)
		var box := k.box.grow(RAND)
		var eng := k.box.grow(0.05)
		var an: Array = eigen.get(k.uid, [Vector2.INF, false])
		var a0 := maxi(xs.bsearch(r.position.x) - 1, 0)
		var a1 := mini(xs.bsearch(r.end.x), xs.size() - 1)
		var b0 := maxi(zs.bsearch(r.position.y) - 1, 0)
		var b1 := mini(zs.bsearch(r.end.y), nz - 1)
		for a in range(a0, a1 + 1):
			for b in range(b0, b1 + 1):
				var id := (a * nz + b) * 2
				var p := k.inv * Vector3(xs[a], 5.0, zs[b])
				for hin in 2:
					if zu.get(id + hin, false) or (b + 1 >= nz if hin else a + 1 >= xs.size()): continue
					var q := k.inv * (Vector3(xs[a], 5.0, zs[b + 1]) if hin else Vector3(xs[a + 1], 5.0, zs[b]))
					var gerade := absf((xs[a] - an[0].x) if hin else (zs[b] - an[0].y)) < 0.01
					if gerade and an[1]: continue
					if (eng if gerade else box).intersects_segment(p, q): zu[id + hin] = eng.intersects_segment(p, q) != null
	return zu

## Vorn neben der Bergkante steigen die Flanken an
## Läuft das gerade Stück irgendwo in den Berghang? Alle zwei Meter nachsehen, beide Enden inklusive
static func im_hang(a: Vector2, b: Vector2) -> bool:
	var n := maxi(ceili(a.distance_to(b) / 2.0), 1)
	for q in n + 1:
		var p := a.lerp(b, float(q) / n)
		if absf(p.x) > Track.half(-p.y) + 1.0: return true
	return false

static func am_hang(p: Vector2) -> bool: return p.y < 1.0 and absf(p.x) > Track.half(-p.y) + 4.0

## Vom Gebäude (Punkt p, eigene Nummer uid) ans nächste Netzstück
func andocken(p: Vector2, uid: int) -> PackedVector2Array:
	var wahl := []
	for s: Array in strecken:
		var c := p.clamp((s[0] as Vector2).min(s[1]), (s[0] as Vector2).max(s[1]))
		wahl.append([_abstand(p, c), c])
	wahl.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var best := PackedVector2Array()
	var score := INF
	for w: Array in wahl.slice(0, 8):
		if w[0] >= score: break
		for ecke: Vector2 in [Vector2(w[1].x, p.y), Vector2(p.x, w[1].y)]:
			var weg := _bis_netz(sauber(PackedVector2Array([p, ecke, w[1]])))
			var c := laenge(weg)
			for j in weg.size() - 1: c += 60.0 * im_weg(hoch, weg[j], weg[j + 1], 8.0, [uid], 0.8)
			if c < score:
				score = c
				best = weg
	for j in best.size() - 1: strecken.append([best[j], best[j + 1]])
	return best

## Trifft der Weg vorher schon auf ein Band, hört er dort auf
func _bis_netz(weg: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([weg[0]])
	for j in weg.size() - 1:
		var hit := weg[j + 1]
		var found := false
		for s: Array in strecken:
			if absf(hit.x - weg[j].x) + absf(hit.y - weg[j].y) < 0.05: break
			var q = Geometry2D.segment_intersects_segment(weg[j], hit, s[0], s[1])
			if q == null or (q as Vector2).distance_to(weg[j]) < 0.05: continue
			hit = q
			found = true
		out.append(hit)
		if found: break
	return out

## Stützen unter einem Band: alle paar Meter eine, dort wo Platz ist. [Punkt, Richtung des Bandes]
func beine(weg: PackedVector2Array, abstand: float, breit: float, von := 1.6, bis := 1.6) -> Array:
	var out := []
	for j in weg.size() - 1:
		var len_ := weg[j].distance_to(weg[j + 1])
		var d := (weg[j + 1] - weg[j]) / maxf(len_, 0.01)
		var lo := von if j == 0 else 0.0
		var hi := len_ - (bis if j == weg.size() - 2 else 0.0)
		var n := maxi(roundi((hi - lo) / abstand), 1)
		for i in n:
			for off: float in [0.0, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0]:
				var u := lerpf(lo, hi, (i + 0.5) / n) + off
				if u < lo or u > hi: continue
				var p := weg[j] + d * u
				var side := d.orthogonal() * breit
				if frei(p + side) and frei(p - side) and frei(p):
					out.append([p, d])
					break
	return out
