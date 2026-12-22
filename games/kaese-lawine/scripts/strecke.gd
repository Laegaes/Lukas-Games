class_name Strecke
extends RefCounted
## Setzt jede Fahrt aus Abschnitten zusammen. Nur der übergebene Zufall wird benutzt: gleiche Zahl = gleicher Aufbau.
## Jeder Abschnitt verlängert zuerst die sichere Linie von a bis b und stellt dann seine Sachen auf.
## Harte Hindernisse, die der Linie zu nahe kämen, lässt Track.put() weg: Es gibt immer einen freien Weg.

const LEN := {"heu": Vector2(38, 54), "wald": Vector2(36, 52), "dorf": Vector2(42, 58), "weide": Vector2(32, 46), "turbo": Vector2(32, 48), "gabel": Vector2(52, 62), "kegel": Vector2(20, 26),
	"zaun": Vector2(24, 36), "felsen": Vector2(34, 46), "allee": Vector2(34, 48), "muenzen": Vector2(24, 38), "tor": Vector2(16, 22),
	"traktor": Vector2(34, 46), "schafe": Vector2(26, 38), "eis": Vector2(38, 54), "pinguine": Vector2(26, 38), "geysire": Vector2(36, 52), "lava": Vector2(38, 54), "meteore": Vector2(34, 48), "trampolin": Vector2(34, 48)}
const ALLE := ["heu", "wald", "dorf", "weide", "turbo", "gabel", "kegel", "zaun", "felsen", "allee", "muenzen", "tor"]
const BERG := [["traktor", "schafe"], ["eis", "pinguine"], ["geysire", "lava"], ["meteore", "trampolin"]]

var t: Track
var rng := RandomNumberGenerator.new()
var grp := 0
var gates := 0

func build(track: Track, seed_value: int) -> void:
	t = track
	rng.seed = seed_value
	t.line.append(Vector2(0, 0))
	var deck := _deck()
	var a := 38.0
	var last := ""
	for r: float in Maps.m().ramps + [Track.FINISH + 2.0]:
		var e := r - 18.0
		while e - a >= 20.0:
			var fit := deck.filter(func(k: String) -> bool: return LEN[k].x <= e - a and k != last)
			if fit.is_empty():                    # nichts passt mehr: nimm, was bisher am seltensten kam
				fit = LEN.keys().filter(func(k: String) -> bool: return (k in ALLE or k in BERG[Maps.cur]) and LEN[k].x <= e - a and k != last)
				_mix(fit)
				var least: int = fit.map(func(k: String) -> int: return t.parts.count(k)).min()
				fit = fit.filter(func(k: String) -> bool: return t.parts.count(k) == least)
			last = fit[0]
			deck.erase(last)
			var l := minf(rng.randf_range(LEN[last].x, LEN[last].y), e - a)
			if e - a - l < 24.0:                  # kein leeres Reststück lassen
				if e - a <= LEN[last].y * 1.45: l = e - a
				elif e - a - 26.0 >= LEN[last].x: l = e - a - 26.0
			t.parts.append(last)
			t.marks.append([last, a])
			call("_" + last, a, a + l)
			a += l
		if r < Track.FINISH:
			_ramp(r)
			a = r + 22.0
	t.line.append(Vector2(Track.FINISH + 60.0, 0))

## Weide, beide Bergabschnitte und das Thema des Tages kommen sicher früh dran, der Rest gemischt
func _deck() -> Array:
	var rest: Array = ALLE.duplicate()
	_mix(rest)
	var theme: String = (ALLE + BERG[Maps.cur])[rng.randi_range(0, ALLE.size() + 1)]
	var front: Array = ["weide", "tor", theme] + BERG[Maps.cur]
	for k in front: rest.erase(k)
	front.append_array([rest.pop_back(), rest.pop_back()])
	_mix(front)
	return front + rest + [theme] + BERG[Maps.cur]

func _mix(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp

# --- Bausteine --------------------------------------------------------------

func f(a: float, b: float) -> float: return rng.randf_range(a, b)
func side() -> float: return 1.0 if rng.randf() < 0.5 else -1.0
func lat() -> float: return t.line[-1].y

## Linie weiterführen, nie steiler, als ein Laib lenken kann
func go(s: float, want: float) -> float:
	var ds := s - t.line[-1].x
	var m := ds * (0.31 if Maps.m().grip > 0.9 else 0.25)
	var y := clampf(clampf(want, -10.5, 10.5), lat() - m, lat() + m)
	t.line.append(Vector2(s, y))
	return y

## Deutlich zur Seite wechseln, am Rand zurück zur Mitte
func swing(s: float, wide := 9.0) -> float:
	var d := side() if absf(lat()) < 4.0 else -signf(lat())
	return go(s, lat() + d * f(5.0, wide))

func coins(a: float, b: float, n: int) -> void:
	for i in n:
		var s := lerpf(a, b, (i + 0.5) / n)
		t.put("coin", s, t.line_at(s))

func gate(s: float, y: float) -> void:
	if gates >= 3: return
	gates += 1
	t.put("gate", s, y)

func hard(s: float) -> float: return 4.6 - minf(s / 600.0, 1.0) * 0.9

func trees(s: float, open: float, from := 3.4, to := 5.6) -> void:
	var x := -Track.HALF + 1.0
	while x < Track.HALF:
		if absf(x - open) > hard(s): t.put("tree", s + f(-1.6, 1.6), x, rng.randf() * TAU)
		x += f(from, to)

# --- Abschnitte -------------------------------------------------------------

func _heu(a: float, b: float) -> void:            # Slalom: Ballenreihen abwechselnd links und rechts
	var n := maxi(int((b - a) / 13.0), 2)
	var d := -signf(lat()) if absf(lat()) > 3.0 else side()
	var mid := clampf(lat() * 0.4, -3.0, 3.0)
	var step := (b - a) / n
	for i in n:
		var s := a + step * (i + 0.6)
		var y := go(s, mid + d * 5.0)
		t.put("fahne", s, y - d * 3.2, 0.0 if d < 0.0 else PI)
		for k in 3: t.put("hay", s + k * 0.7, y - d * (5.0 + k * 2.1), 0.2 * d)
		if i % 2 == 0: t.put("hay", s, y + d * 5.0, 0.0)
		coins(s - step * 0.5, s + 1.0, 2)
		d = -d
	go(b, lat())

func _wald(a: float, b: float) -> void:
	var n := maxi(int((b - a) / 19.0), 1)
	for i in n:
		var s := a + (b - a) * (i + 0.75) / n
		var y := swing(s)
		go(minf(s + 5.0, b), y)               # geradeaus durch die Lücke
		trees(s, y)
	go(b, lat())
	coins(a, b, 5)

func _dorf(a: float, b: float) -> void:           # Marktgasse: alles darf zu Bruch gehen
	t.deco("wimpel", a + 2.0, 0.0)
	t.deco("wimpel", b - 3.0, 0.0)
	var i := 0
	var s := a + 5.0
	while s < b - 3.0:
		for d in [-1.0, 1.0]: t.deco("haus", s, d * f(21.5, 23.0), -d * PI / 2 + f(-0.2, 0.2), true)
		s += 11.0
	go(a + 6.0, lat())
	s = a + 9.0
	while s < b - 5.0:
		var y := swing(s, 7.0) if i % 2 else go(s, lat())
		t.put("stand", s, y + f(-1.2, 1.2), f(-0.15, 0.15))
		t.put("stand", s + 1.0, y + (6.5 if i % 2 else -6.5), f(-0.2, 0.2))
		for k in 3: t.put("kiste", s + 5.0, y - 1.6 + k * 1.6, f(-0.3, 0.3))
		s += 10.0
		i += 1
	go(b, lat())
	coins(a, b, 3)

func _weide(a: float, b: float) -> void:
	swing(lerpf(a, b, 0.6))
	go(b, lat())
	for k in 6: t.put("fence", a + 2.0, lat() - 7.6 + k * 3.05)
	for k in 7: t.put("cow", lerpf(a + 7.0, b - 5.0, k / 6.0), t.line_at(lerpf(a, b, k / 6.0)) + f(-6.0, 6.0), rng.randf() * TAU)
	for k in 3: t.put("can", b - 4.0, lat() + 4.0 + k * 1.3)
	t.put("hay", (a + b) / 2, lat() + f(6.0, 9.0) * side())
	if Maps.cur == 0: t.put("matsch", lerpf(a, b, 0.5), t.line_at(lerpf(a, b, 0.5)) + 6.5 * side())
	for k in 6: t.put("fence", b - 1.5, lat() - 7.6 + k * 3.05)
	coins(a + 4.0, b, 3)

func _turbo(a: float, b: float) -> void:          # Beschleunigungsstreifen, am Ende etwas zum Umnieten
	swing(lerpf(a, b, 0.7), 7.0)
	go(b, lat())
	var n := maxi(int((b - a) / 11.0), 2)
	for i in n:
		var s := a + 4.0 + i * 10.0
		t.put("boost", s, t.line_at(s))
		t.put("coin", s + 5.0, t.line_at(s + 5.0))
		for d in [-1.0, 1.0]: t.put("fahne", s, t.line_at(s) + d * 5.0, 0.0 if d > 0.0 else PI)
	for k in 6: t.put("can", b - 3.0 - (k % 2) * 1.4, lat() - 3.0 + k * 1.2)

func _gabel(a: float, b: float) -> void:          # links oder rechts: gemütlich oder gierig
	var d := signf(lat()) if absf(lat()) > 0.5 else side()     # Seite des sicheren Wegs
	var s0 := a + maxf(absf(d * 8.5 - lat()) / 0.26 + 3.0, 16.0)
	go(s0, d * 8.5)
	go(b - 3.0, d * 8.5)
	go(b, d * 7.5)
	t.put("pfeil_gut", s0 - 3.0, d * 3.4)
	t.put("pfeil_boese", s0 - 3.0, -d * 3.4)
	var s := s0
	while s < b - 4.0:                            # Insel in der Mitte
		t.put("rock", s, f(-0.7, 0.7), rng.randf() * TAU)
		s += 5.5
	coins(s0, b, 2)
	var i := 0
	s = s0 + 1.0
	while s < b - 3.0:                            # riskante Seite: Bäume wechselseitig, dafür fette Beute
		t.put("tree", s, -d * (4.6 if i % 2 else 12.6), rng.randf() * TAU)
		for k in 3: t.put("coin", s + k * 1.8, -d * (10.4 if i % 2 else 6.8))
		s += 11.0
		i += 1
	t.put("boost", s0 + 6.0, -d * 8.5)
	gate(b - 1.5, -d * 8.8)

func _kegel(a: float, b: float) -> void:          # alle zehn umwerfen
	go(b, lat() + f(-3.0, 3.0))
	grp += 1
	for row in 4:
		for k in row + 1:
			var o := t.put("kegel", b - 7.0 + row * 1.5, t.line_at(b - 7.0) + (k - row / 2.0) * 1.35)
			if o: o.grp = grp
	coins(a, b - 9.0, 3)

func _zaun(a: float, b: float) -> void:           # Hürdenlauf
	go(b, lat() + f(-5.0, 5.0))
	var n := int((b - a) / 8.0)
	for i in n:
		var s := a + 3.0 + i * 8.0
		for k in 5: t.put("fence", s, t.line_at(s) - 6.1 + k * 3.05)
		t.put("coin", s + 4.0, t.line_at(s + 4.0))

func _felsen(a: float, b: float) -> void:
	for i in 2:
		var s := a + (b - a) * (i + 0.7) / 2.0
		var y := swing(s)
		go(minf(s + 5.0, b), y)               # geradeaus durch die Lücke
		for k in 5:
			var x := -14.0 + k * 7.0 + f(-1.5, 1.5)
			if absf(x - y) > hard(s) + 1.4: t.put("rock", s + f(-1.8, 1.8), x, rng.randf() * TAU)
	go(b, lat())
	coins(a, b, 5)

func _allee(a: float, b: float) -> void:          # enger Hohlweg, in der Mitte liegt das Geld
	go(a + 6.0, lat())
	swing(lerpf(a, b, 0.6), 7.0)
	go(b, lat())
	var s := a + 5.0
	while s < b - 1.0:
		for d in [-1.0, 1.0]: t.put("tree", s, t.line_at(s) + d * 5.5, rng.randf() * TAU)
		s += 6.5
	coins(a + 5.0, b, 7)

func _muenzen(a: float, b: float) -> void:        # zwei Münzschlangen
	go(b, lat() + f(-5.0, 5.0))
	var ph := rng.randf() * TAU
	for i in 6:
		var s := lerpf(a + 2.0, b - 2.0, i / 5.0)
		for d in [-1.0, 1.0]: t.put("coin", s, t.line_at(s) + d * (0.9 + 2.2 * absf(sin(ph + i * 0.9))))

func _tor(_a: float, b: float) -> void:
	var y := swing(b - 4.0)
	go(b, y)
	gate(b - 4.0, y)
	for d: float in [-6.5, 6.5]: t.put("tree", b - 4.0, y + d)
	coins(b - 14.0, b - 5.0, 2)

# --- Eigene Hindernisse der Berge -------------------------------------------

func _traktor(a: float, b: float) -> void:        # Sommeralm: Traktoren pendeln neben der Linie
	go(b, clampf(lat() + f(4.0, 7.0) * (signf(lat()) if absf(lat()) > 1.0 else side()), -10.0, 10.0))
	for i in 2:
		var s := lerpf(a, b, 0.45 + i * 0.4)
		var y := t.line_at(s)
		var d := -signf(y) if absf(y) > 0.1 else 1.0
		var x0 := y + d * 6.6
		var x1 := d * 13.5
		if (x1 - x0) * d > 1.0: t.sway(t.put("traktor", s, (x0 + x1) / 2.0), absf(x1 - x0) / 2.0, 0.9, i * 2.0)
		t.put("matsch", s - 7.0, y + d * 6.2)
		for k in 3: t.put("hay", s - 3.0, y + d * (4.0 + k * 2.2))
	for k in 4: t.put("can", a + 6.0, t.line_at(a + 6.0) - 2.0 + k * 1.3)
	coins(a, b, 5)

func _schafe(a: float, b: float) -> void:         # Sommeralm: Herde quert die Piste
	go(b, lat() + f(-6.0, 6.0))
	for k in 10: t.sway(t.put("schaf", lerpf(a + 5.0, b - 3.0, k / 9.0), lat() * 0.5 + f(-3.0, 3.0)), 5.5, 0.8, k * 0.35)
	for k in 5: t.put("fence", b - 1.0, lat() - 6.1 + k * 3.05)
	coins(a, b, 3)

func _eis(a: float, b: float) -> void:            # Eiszapfenberg: spiegelglatt zwischen Zapfen
	for i in 2:
		var s := a + (b - a) * (i + 0.75) / 2.0
		var y := swing(s, 7.0)
		go(minf(s + 5.0, b), y)               # geradeaus durch die Lücke
		t.put("eis", s - 9.0, t.line_at(s - 9.0), f(-0.3, 0.3))
		var x := -14.5
		while x < 15.0:
			if absf(x - y) > hard(s) + 0.4: t.put("zapfen", s + f(-1.5, 1.5), x, rng.randf() * TAU)
			x += f(3.8, 5.6)
	go(b, lat())
	coins(a, b, 5)

func _pinguine(a: float, b: float) -> void:       # Eiszapfenberg: Pinguine rutschen im Rudel
	go(b, lat() + f(-5.0, 5.0))
	for k in 11:
		var row := int((sqrt(8.0 * k + 1.0) - 1.0) / 2.0)
		var s := a + 8.0 + row * 3.0
		t.sway(t.put("pinguin", s, t.line_at(s) + (k - row * (row + 1) / 2.0 - row / 2.0) * 2.0), 3.0, 1.3, row * 0.4)
	t.put("eis", a + 5.0, t.line_at(a + 5.0))
	coins(a, b, 3)

func _geysire(a: float, b: float) -> void:        # Fondue-Vulkan: Fontänen schleudern den Laib hoch
	swing(lerpf(a, b, 0.6), 7.0)
	go(b, lat())
	for i in 5:
		var s := lerpf(a + 6.0, b - 5.0, i / 4.0)
		var y := t.line_at(s) + (0.0 if i % 2 == 0 else f(4.0, 7.0) * side())
		t.deco("schlund", s, clampf(y, -14.0, 14.0))
		var o := t.put("geysir", s, y)
		if o: o.phase = i * 0.55
		t.put("coin", s + 6.0, t.line_at(s + 6.0), 0.0, 3.0)
	for k in 4: t.put("hay", b - 3.0, lat() - 3.4 + k * 2.3)

func _lava(a: float, b: float) -> void:           # Fondue-Vulkan: Käseseen und glühende Säulen
	for i in 3:
		var s := a + (b - a) * (i + 0.8) / 3.0
		var y := swing(s, 7.0)
		go(minf(s + 5.0, b), y)               # geradeaus durch die Lücke
		for d in [-1.0, 1.0]: t.put("lava", s + f(-1.0, 1.0), y + d * f(6.2, 7.5), rng.randf() * TAU)
		t.put("saeule", s - 3.0, t.line_at(s - 3.0) + 6.0 * side(), rng.randf() * TAU)
	go(b, lat())
	coins(a, b, 6)

func _meteore(a: float, b: float) -> void:        # Mond: glühende Brocken, dazwischen Schaulustige
	for i in 2:
		var s := a + (b - a) * (i + 0.7) / 2.0
		var y := swing(s)
		go(minf(s + 5.0, b), y)               # geradeaus durch die Lücke
		for k in 4:
			var x := -13.0 + k * 8.5 + f(-1.5, 1.5)
			if absf(x - y) > hard(s) + 0.6: t.put("meteor", s + f(-4.0, 4.0), x, rng.randf() * TAU)
		for k in 3: t.sway(t.put("alien", s + 5.0 + k, y - 2.0 + k * 2.0, PI), 1.5, 2.2, k)
	go(b, lat())
	coins(a, b, 5)

func _trampolin(a: float, b: float) -> void:      # Mond: hoch hinaus zu den Münzen
	go(b, lat() + f(-5.0, 5.0))
	for i in 2:
		var s := a + 5.0 + i * (b - a) * 0.5
		t.put("trampolin", s, t.line_at(s))
		for k in 4: t.put("coin", s + 5.0 + k * 3.0, t.line_at(s + 5.0 + k * 3.0), 0.0, 3.0 + 3.0 * sin(PI * (k + 0.5) / 4.0))
		for k in 3: t.put("alien", s + 13.0, t.line_at(s + 13.0) - 2.4 + k * 2.4, PI)

## Jede Schanze ist anders: Münzbogen, Käsering, Kühe zum Drüberspringen oder Turbo-Anlauf
func _ramp(r: float) -> void:
	var y := lat()
	go(r - 17.0, y)
	go(r + 21.0, y)
	var pick := rng.randi_range(0, 3)
	if pick == 0 or rng.randf() < 0.25: t.put("boost", r - 13.0, y)
	if pick == 1:
		t.put("ring", r + 11.0, y, 0.0, arc(11.0))
	else:
		for i in 6: t.put("coin", r + 1.0 + i * 3.0, y, 0.0, arc(1.0 + i * 3.0))
	if pick >= 2:
		for i in 4: t.put("cow" if pick == 2 else "kiste", r + 6.0 + (i % 2) * 2.5, y - 3.6 + i * 2.4, rng.randf() * TAU)

## Flughöhe über dem Boden, wenn man an der Kante hüpft
static func arc(u: float) -> float:
	var x := u / 27.0
	return maxf(3.4 + 8.0 * x - 0.5 * Maps.m().grav * x * x, 1.5)
