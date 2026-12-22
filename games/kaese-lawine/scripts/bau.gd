class_name Bau
extends RefCounted
## Was wo steht. Jedes Ding auf der Alm ist ein Eintrag in items: der Spieler stellt es hin, verschiebt, dreht, baut aus und verkauft es.
## Nur Daten und Regeln, kein Bild. Bilder (works, empire_view, handwork, hofdinge ...) vergleichen rev und bauen nach.
## Eintrag: {uid, k Art, x, z Weltmeter (z = -s), r Drehung in Grad, n Stufen, paid bezahlte Taler, s Bauform (nur linien)}
## Drehung 0: Vorderseite schaut zur Bergkante (Welt -z). Einzig der Shop steht fest.

const BACK := 0.75                                  # so viel vom Kaufpreis gibt es beim Verkauf zurück
const STEP := 15.0                                  # Drehschritt in Grad
const SHOP := [14.8, 1.6, 110.0, Vector2(5.0, 4.5)]  # x, z, Drehung, Größe: unverrückbar. Schaut schräg zum Startplatz
const FEST := [[16.5, -10.0, 1.9, "Brunnen"], [1.5, 170.0, 1.5, "Schild"]]      # x, z, Radius: steht für immer da

## src: hof = von Anfang an da, unverkäuflich / farm = Farm.LIST / empire = Empire.LIST / deko = nur schön
## size = Grundfläche (Breite, Tiefe) um den Mittelpunkt, slots = so viele kann man hinstellen (weitere Stufen bauen aus), home = [x, z, r]
const KINDS := {
	"melkplatz": {"src": "hof", "name": "Melkplatz", "size": Vector2(5.0, 5.0), "slots": 1, "home": [[-7.0, -1.0, 0.0]]},
	"kessel_hand": {"src": "hof", "name": "Käsekessel", "size": Vector2(3.2, 3.2), "slots": 1, "home": [[5.0, -0.5, 0.0]]},
	"presse_hand": {"src": "hof", "name": "Handpresse", "size": Vector2(6.6, 2.5), "slots": 1, "home": [[-3.0, 9.0, 330.0]]},
	"rampe": {"src": "hof", "name": "Käserampe", "size": Vector2(5.4, 6.8), "slots": 1, "home": [[0.6, -1.5, 0.0]]},
	"schrank": {"src": "hof", "name": "Kleiderschrank", "size": Vector2(2.6, 1.8), "slots": 1, "home": [[-7.5, -7.0, 180.0]]},
	"automat": {"src": "hof", "name": "Käsomat", "size": Vector2(2.4, 2.0), "slots": 1, "home": [[6.0, -8.5, 180.0]]},
	"karte": {"src": "hof", "name": "Bergkarte", "size": Vector2(3.0, 1.4), "slots": 1, "home": [[11.0, -7.5, 180.0]]},
	"huette": {"src": "hof", "name": "Deine Hütte", "size": Vector2(9.0, 8.0), "slots": 1, "home": [[-15.5, -3.0, 210.0]]},
	"garten": {"src": "hof", "name": "Gemüsegarten", "size": Vector2(4.0, 4.0), "slots": 1, "home": [[19.5, -4.0, 165.0]]},
	"leine": {"src": "hof", "name": "Wäscheleine", "size": Vector2(5.0, 1.4), "slots": 1, "home": [[21.0, 1.0, 150.0]]},
	"bienen": {"src": "hof", "name": "Bienenhaus", "size": Vector2(2.4, 1.8), "slots": 1, "home": [[17.0, -13.0, 180.0]]},

	"kuh": {"src": "farm", "name": "Kuh", "size": Vector2(2.2, 3.4), "slots": 13, "home": [[-13.5, -12.0, 45.0], [-10.0, -12.0, 105.0], [-13.5, 6.0, 45.0]]},
	"leitung": {"src": "farm", "name": "Milchtank mit Pumpe", "size": Vector2(2.4, 2.4), "slots": 1, "home": [[-11.0, 3.5, 0.0]]},
	"presse": {"src": "farm", "name": "Dampfpresse", "size": Vector2(4.2, 3.0), "slots": 1, "home": [[-3.0, 9.5, 0.0]]},
	"band": {"src": "farm", "name": "Förderturm", "size": Vector2(4.2, 4.2), "slots": 1, "home": [[-6.5, 5.0, 0.0]]},
	"robo": {"src": "farm", "name": "Melkroboter", "size": Vector2(5.0, 4.2), "slots": 10, "home": [[-14.5, 6.5, 0.0]]},
	"senn": {"src": "farm", "name": "Mäuse-Rührwerk", "size": Vector2(5.0, 5.0), "slots": 8, "home": [[4.0, 13.0, 0.0]]},
	"linien": {"src": "farm", "name": "Fabrikhalle", "size": Vector2(26.0, 9.0), "slots": 20, "home": [[-26.0, 9.0, 0.0], [26.0, 11.0, 0.0]]},
	"helper": {"src": "farm", "name": "KI-Startrampe", "size": Vector2(4.4, 10.0), "slots": 1, "home": [[9.2, 5.0, 0.0]]},

	"laterne": {"src": "deko", "name": "Laterne", "size": Vector2(0.8, 0.8), "slots": 40, "cost": 60.0, "home": [[3.0, 12.0, 0.0]]},
	"kuebel": {"src": "deko", "name": "Blumenkübel", "size": Vector2(1.6, 1.6), "slots": 40, "cost": 40.0, "home": [[3.0, 14.0, 0.0]]},
	"zaun": {"src": "deko", "name": "Zaun", "size": Vector2(3.0, 0.5), "slots": 60, "cost": 30.0, "home": [[6.0, 14.0, 0.0]]},
	"weg": {"src": "deko", "name": "Pflasterweg", "size": Vector2(4.0, 4.0), "slots": 80, "cost": 25.0, "home": [[0.0, 14.0, 0.0]]},
	"tor": {"src": "deko", "name": "Prunktor", "size": Vector2(18.0, 3.0), "slots": 1, "cost": 5000.0, "home": [[0.0, 20.0, 0.0]]},
	"denkmal": {"src": "deko", "name": "Käse-Denkmal", "size": Vector2(4.5, 4.5), "slots": 1, "cost": 50000.0, "home": [[0.0, 53.0, 0.0]]},
}
## Fabrikteile: jeder Kauf von "linien" ist ein eigenes Bauteil. [Name, Grundfläche]
const FORMS := {
	"A": ["Stempelwerk", Vector2(26.0, 9.0)], "B": ["Packerei", Vector2(24.0, 9.0)], "T": ["Wendelturm", Vector2(6.0, 6.0)],
	"W": ["Wachshalle", Vector2(23.0, 16.0)], "O": ["Riesenhalle", Vector2(23.0, 26.0)], "L": ["Hochregallager", Vector2(26.0, 10.0)], "K": ["Goldene Krone", Vector2(16.0, 6.0)]}
const ORDER := ["A", "T", "B", "A", "W", "T", "B", "L", "A", "O", "T", "W", "B", "L", "A", "O", "T", "W", "L", "K"]

static var items: Array[Dictionary] = []
static var rev := 0                                 # zählt jede Änderung
static var lifted := -1                             # uid, das der Bauhammer gerade in der Hand hat: steht so lange nirgends
static var _uid := 0
static var _rings := PackedVector2Array()

# --- Nachschlagen ------------------------------------------------------------

static func src(k: String) -> String: return "empire" if k in Empire.LIST else KINDS[k].src
static func slots(k: String) -> int: return 1 if k in Empire.LIST else int(KINDS[k].slots)
static func homes(k: String) -> Array: return [[Empire.LIST[k].pos.x, Empire.LIST[k].pos.y, 0.0]] if k in Empire.LIST else KINDS[k].home
static func size(k: String, form := "") -> Vector2:
	if k in Empire.LIST: return Empire.LIST[k].size
	return FORMS[form][1] if form in FORMS else KINDS[k].size
static func title(k: String, form := "") -> String:
	if k in Empire.LIST: return Empire.LIST[k].name
	return FORMS[form][0] if form in FORMS else KINDS[k].name

static func all(k: String) -> Array: return items.filter(func(i: Dictionary) -> bool: return i.k == k)
static func first(k: String) -> Dictionary:
	for i in items:
		if i.k == k: return i
	return {}
static func by(uid: int) -> Dictionary:
	for i in items:
		if i.uid == uid: return i
	return {}

## Lage in der Welt, Höhe 0. Eigenes -z des Dings zeigt nach vorn.
static func xf(i: Dictionary) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(i.r)), Vector3(i.x, 0.0, i.z))
## Ein Punkt im Ding (x rechts, z hinten) als (s, quer) für track.world
static func point(k: String, x := 0.0, z := 0.0) -> Vector2:
	var i := first(k)
	if i.is_empty(): i = {"x": homes(k)[0][0], "z": homes(k)[0][1], "r": homes(k)[0][2]}
	var p := xf(i) * Vector3(x, 0, z)
	return Vector2(-p.z, p.x)
## Punkt in der Mitte vor der Vorderkante, gap Meter davor: hier steht man, um es zu benutzen
static func front(i: Dictionary, gap := 1.5) -> Vector3: return xf(i) * Vector3(0, 0, -size(i.k, i.get("s", "")).y * 0.5 - gap)

## Steht es sichtbar da? Die Handpresse ist eingemottet, solange die Dampfpresse läuft, und was man gerade verschiebt, trägt man.
static func shown(i: Dictionary) -> bool: return i.uid != lifted and (i.k != "presse_hand" or not Farm.has("presse"))

# --- Platz -------------------------------------------------------------------

static func corners(sz: Vector2, x: float, z: float, r: float) -> PackedVector2Array:
	var a := deg_to_rad(r)
	var ux := Vector2(cos(a), -sin(a)) * sz.x * 0.5
	var uz := Vector2(sin(a), cos(a)) * sz.y * 0.5
	var c := Vector2(x, z)
	return PackedVector2Array([c - ux - uz, c + ux - uz, c + ux + uz, c - ux + uz])

## Überdecken sich zwei gedrehte Rechtecke? (Trennachsen)
static func hit(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for q: PackedVector2Array in [a, b]:
		for e in 2:
			var n := (q[e + 1] - q[e]).normalized()
			var a0 := INF
			var a1 := -INF
			var b0 := INF
			var b1 := -INF
			for i in 4:
				a0 = minf(a0, a[i].dot(n))
				a1 = maxf(a1, a[i].dot(n))
				b0 = minf(b0, b[i].dot(n))
				b1 = maxf(b1, b[i].dot(n))
			if a1 <= b0 + 0.02 or b1 <= a0 + 0.02: return false
	return true

## "" = passt, sonst der Grund für den Spieler. skip = uid, das gerade verschoben wird
static func fits(k: String, x: float, z: float, r: float, form := "", skip := -1) -> String:
	if not (is_finite(x) and is_finite(z) and is_finite(r)): return "Das geht hier nicht"
	var q := corners(size(k, form), x, z, r)
	var hof := src(k) in ["hof", "deko"] or k == "kuh"
	for p in q:
		if p.y > Track.BACK - 3.0: return "Hier fängt der Fels an"
		if p.y < (-15.5 if hof else -5.0): return "Zu nah am Abhang"
		if absf(p.x) > minf(Track.half(-p.y) - 1.0, Track.WIDE - 2.0) and (p.y > 0.0 or absf(p.x) > 24.0): return "Hier ist es zu steil"
	if k == "helper" and (absf(x) > 13.0 or z < 3.0 or z > 7.0 or fposmod(r, 360.0) != 0.0): return "Die KI-Rampe muss vorn an die Bergkante"
	if hit(q, corners(SHOP[3], SHOP[0], SHOP[1], SHOP[2])): return "Der Shop bleibt, wo er ist"
	for f: Array in FEST:
		if _in(q, f): return "Hier steht schon: " + f[3]
	var mine := size(k, form).length()
	for i in items:
		if i.uid == skip or not shown(i): continue
		var o := size(i.k, i.get("s", ""))
		if Vector2(i.x - x, i.z - z).length() > (o.length() + mine) * 0.5: continue
		if hit(q, corners(o, i.x, i.z, i.r)): return "Hier steht schon: " + title(i.k, i.get("s", ""))
	return ""

## Der nächste freie Platz um einen Punkt: [x, z, r]. Findet sich keiner, bleibt es beim Punkt.
static func spot(k: String, x: float, z: float, r := 0.0, form := "", skip := -1) -> Array:
	if _rings.is_empty():
		var l := []
		for a in range(-60, 61):
			for b in range(-60, 61): l.append(Vector2(a, b) * 1.5)
		l.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.length_squared() < q.length_squared())
		_rings = PackedVector2Array(l)
	for wide: float in [1.0, 2.0]:                   # erst rundum, dann die ganze Alm, dort auch quer gestellt
		for turn: float in [0.0, 90.0]:
			if turn > 0.0 and k == "helper": continue
			for d in _rings:
				var p := Vector2(x, z) + d * wide
				if fits(k, p.x, p.y, r + turn, form, skip) == "": return [p.x, p.y, fposmod(r + turn, 360.0)]
	return [x, z, r]

## Vorschlag für das nächste Ding dieser Art: neben dem letzten, sonst am Stammplatz
static func suggest(k: String, form := "") -> Array:
	var had := all(k)
	if k == "linien" and form == "": form = next_form()
	if had.size() < homes(k).size() or k == "linien":
		var h: Array = homes(k)[mini(had.size(), homes(k).size() - 1)]
		if fits(k, h[0], h[1], h[2], form) == "": return h
	var l: Dictionary = had.back() if had.size() else {"x": homes(k)[0][0], "z": homes(k)[0][1], "r": homes(k)[0][2]}
	return spot(k, l.x, l.z, l.r, form)

## Berührt ein Rechteck etwas Festes? Als Kreis gerechnet
static func _in(q: PackedVector2Array, f: Array) -> bool:
	var m := (q[0] + q[2]) * 0.5
	var d := Vector2(f[0], f[1]) - m
	if d.length() > q[0].distance_to(m) + f[2]: return false
	var ux := (q[1] - q[0]) * 0.5
	var uz := (q[3] - q[0]) * 0.5
	return Vector2(maxf(absf(d.dot(ux.normalized())) - ux.length(), 0.0), maxf(absf(d.dot(uz.normalized())) - uz.length(), 0.0)).length() < f[2]

## Ist dieser Punkt frei zum Stehen? (Figur, Besuch)
static func free_at(x: float, z: float, room := 0.6) -> bool:
	var q := corners(Vector2.ONE * room * 2.0, x, z, 0.0)
	if hit(q, corners(SHOP[3], SHOP[0], SHOP[1], SHOP[2])) or FEST.any(func(f: Array) -> bool: return _in(q, f)): return false
	return not items.any(func(i: Dictionary) -> bool: return shown(i) and i.k != "weg" and hit(q, corners(size(i.k, i.get("s", "")), i.x, i.z, i.r)))

## Dasselbe für alles, was einfach nur Platz braucht, samt Rand der Alm
static func fits_round(x: float, z: float, r: float) -> bool: return free_at(x, z, r) and z > -15.5 and z < Track.BACK - 3.0 and absf(x) < Track.half(-z) + 3.0

# --- Kaufen, verschieben, ausbauen, verkaufen ----------------------------------

static func next_form() -> String:
	var left := ORDER.duplicate()
	for i in items:
		if i.k == "linien": left.erase(i.get("s", ""))
	return left[0] if left.size() else "A"

static func price(k: String) -> float:
	match src(k):
		"farm": return Farm.cost(k)
		"empire": return Empire.cost(k)
		"deko": return KINDS[k].cost
	return 0.0

static func maxed(k: String) -> bool:
	match src(k):
		"farm": return Farm.maxed(k)
		"empire": return Empire.maxed(k)
		"deko": return all(k).size() >= slots(k)
	return true

## Darf man überhaupt schon? "" oder der Grund
static func locked(k: String) -> String:
	if k != "kuh" and not Farm.has("hammer"): return "Dafür brauchst du den Bauhammer"
	if k in Empire.LIST and not Empire.unlocked(k): return "ab %s verkauften Käsen" % Economy.fmt(Empire.LIST[k].unlock)
	if k in Farm.LIST and not Farm.open(k): return Farm.why(k)
	return ""

static func can_buy(k: String) -> bool: return locked(k) == "" and not maxed(k) and Farm.bank >= price(k)
static func room(k: String) -> bool: return all(k).size() < slots(k)        # noch ein eigenes Stück hinstellen? Sonst nur ausbauen

static func _pay(k: String) -> float:
	var c := price(k)
	Farm.bank -= c
	if k in Farm.LIST: Farm.lv[k] = Farm.level(k) + 1
	elif k in Empire.LIST: Empire.lv[k] = Empire.level(k) + 1
	return c

static func _add(k: String, x: float, z: float, r: float, paid: float, n := 1, form := "") -> Dictionary:
	_uid += 1
	var i := {"uid": _uid, "k": k, "x": x, "z": z, "r": fposmod(r, 360.0), "n": n, "paid": paid}
	if k == "linien": i.s = form if form != "" else next_form()
	items.append(i)
	rev += 1
	return i

## Kaufen und hinstellen. Leer = ging nicht (Geld, Platz, gesperrt), dann ist auch nichts bezahlt.
static func place(k: String, x: float, z: float, r: float) -> Dictionary:
	if not can_buy(k) or not room(k) or fits(k, x, z, r, next_form() if k == "linien" else "") != "": return {}
	var i := _add(k, x, z, r, _pay(k))
	Profile.save()
	return i

static func move(uid: int, x: float, z: float, r: float) -> bool:
	var i := by(uid)
	if i.is_empty() or fits(i.k, x, z, r, i.get("s", ""), uid) != "": return false
	i.x = x
	i.z = z
	i.r = fposmod(r, 360.0)
	rev += 1
	Profile.save()
	return true

static func can_up(i: Dictionary) -> bool: return not i.is_empty() and src(i.k) in ["farm", "empire"] and i.k != "linien" and can_buy(i.k)
## Eine Stufe auf ein Ding drauf, gleicher Preis wie ein neues
static func up(uid: int) -> bool:
	var i := by(uid)
	if not can_up(i): return false
	i.paid += _pay(i.k)
	i.n += 1
	rev += 1
	Profile.save()
	return true

static func can_sell(i: Dictionary) -> bool: return not i.is_empty() and src(i.k) != "hof"
static func worth(i: Dictionary) -> float: return floorf(i.paid * BACK)

static func sell(uid: int) -> bool:
	var i := by(uid)
	if not can_sell(i): return false
	Farm.bank += worth(i)
	if i.k in Farm.LIST: Farm.lv[i.k] = maxi(Farm.level(i.k) - i.n, 0)
	elif i.k in Empire.LIST:
		Empire.lv[i.k] = Empire.level(i.k) - i.n
		if Empire.lv[i.k] <= 0: Empire.lv.erase(i.k)
	items.erase(i)
	if i.k == "presse": _refit("presse_hand")       # die Handpresse kommt zurück
	rev += 1
	Profile.save()
	return true

static func _refit(k: String) -> void:
	var i := first(k)
	if i.is_empty() or fits(k, i.x, i.z, i.r, "", i.uid) == "": return
	var p := spot(k, i.x, i.z, i.r, "", i.uid)
	i.x = p[0]
	i.z = p[1]

# --- Abgleich und Spielstand ----------------------------------------------------

## Stufen in Farm/Empire und Dinge auf dem Hof müssen zusammenpassen. Fehlt etwas (alter Spielstand, Test, Bot), bekommt es einen freien Platz.
static func sync() -> void:
	for k: String in KINDS:
		if KINDS[k].src == "hof" and first(k).is_empty(): _add(k, KINDS[k].home[0][0], KINDS[k].home[0][1], KINDS[k].home[0][2], 0.0)
	for k: String in Empire.LIST: _match(k, Empire.level(k), Empire.LIST[k])
	for k: String in ["helper", "presse", "band", "leitung", "senn", "robo", "kuh", "linien"]: _match(k, Farm.level(k), Farm.LIST[k])      # Hallen zuletzt, sie finden immer noch Platz

static func _match(k: String, want: int, d: Dictionary) -> void:
	var have := 0
	for i in items:
		if i.k == k: have += i.n
	if have == want: return
	while have > want:                               # zu viel: das Letzte zuerst weg
		var l: Dictionary = all(k).back()
		var off := mini(l.n, have - want)
		l.paid *= float(l.n - off) / l.n
		l.n -= off
		have -= off
		if l.n < 1: items.erase(l)
		rev += 1
	var forms := []                                  # mehrere Hallen auf einmal: die großen zuerst, solange noch Platz ist
	if k == "linien":
		var left := ORDER.duplicate()
		for i in all(k): left.erase(i.s)
		forms = left.slice(0, want - have)
		forms.sort_custom(func(a: String, b: String) -> bool: return size(k, a).x * size(k, a).y > size(k, b).x * size(k, b).y)
	while have < want:
		var c := roundf(d.cost * pow(d.grow, have))
		if room(k):
			var form: String = forms.pop_front() if forms.size() else ""
			var p := suggest(k, form)
			_add(k, p[0], p[1], p[2], c, 1, form)
		else:
			var low: Dictionary = all(k).reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return b if b.n < a.n else a)
			low.n += 1
			low.paid += c
			rev += 1
		have += 1

static func reset() -> void:
	items.clear()
	lifted = -1
	rev += 1

static func data() -> Array: return items.map(func(i: Dictionary) -> Dictionary:
	var o := {"k": i.k, "x": snappedf(i.x, 0.01), "z": snappedf(i.z, 0.01), "r": i.r, "n": i.n, "paid": i.paid}
	if i.has("s"): o.s = i.s
	return o)

## Nach Farm.read und Empire.read aufrufen. Unsinn fliegt raus, Fehlendes ergänzt sync().
static func read(d) -> void:
	reset()
	if d is Array:
		for e in d:
			if not e is Dictionary or not (str(e.get("k")) in KINDS or str(e.get("k")) in Empire.LIST): continue
			var k := str(e.k)
			if all(k).size() >= slots(k): continue
			var x := _n(e.get("x"))
			var z := _n(e.get("z"))
			var r := snappedf(_n(e.get("r")), STEP)
			var form := ""
			if k == "linien":
				form = str(e.get("s"))
				if not form in FORMS or all(k).filter(func(i: Dictionary) -> bool: return i.s == form).size() >= ORDER.count(form): form = next_form()
			if not is_finite(x + z + r): continue
			if fits(k, x, z, r, form) != "":
				var p := spot(k, clampf(x, -80.0, 80.0), clampf(z, -10.0, 165.0), r if k != "helper" else 0.0, form)
				x = p[0]
				z = p[1]
				r = p[2]
			_add(k, x, z, r, Farm._f(e.get("paid")), maxi(int(minf(Farm._f(e.get("n", 1)), 60.0)), 1), form)
	elif Empire.lv.size():                           # alter Stand: Tor und Denkmal standen schon
		_add("tor", 0.0, 13.0, 0.0, 0.0)
		if Empire.lv.values().reduce(func(a, b): return a + b, 0) >= 12: _add("denkmal", 0.0, 53.0, 0.0, 0.0)
	sync()

static func _n(v) -> float: return clampf(float(v), -1000.0, 1000.0) if (v is float or v is int) and is_finite(float(v)) else NAN
