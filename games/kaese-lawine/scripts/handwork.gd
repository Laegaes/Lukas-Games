class_name Handwork
extends Node3D
## Die Handarbeit auf der Alm: melken, Eimer schleppen, rühren, pressen, Laibe tragen. Gerechnet wird in Farm, hier ist das Anfassen.
## Ein Zug läuft immer zu Ende. Gedrückt halten reiht Zug an Zug, wer im grünen Bereich neu drückt, spart den Rest des Zugs.

signal worked(step: String, n: float)     # jeder fertige Handgriff, n = Liter oder Käse, die dabei weitergehen

const REACH := {"cow": 4.2, "kettle": 3.0, "press": 3.0, "ramp": 3.4, "can": 2.6}      # alle Stationen; wo sie stehen, sagt spot()
const TIME := {"milk": 1.1, "fill": 0.9, "pour": 0.9, "stir": 0.8, "push": 1.0, "grab": 0.6, "drop": 0.5}      # Sekunden pro Handgriff
const BEAT := 0.7             # ab hier ist der Zug im grünen Bereich
const UP := {"cow": 2.7, "kettle": 2.75, "press": 3.0, "ramp": 2.5, "can": 2.4}       # Höhe der Anzeige
const CREAM := Color("fff6dc")
const QUIPS := {
	"milk": ["Links, rechts, links ... war das jetzt der Schwanz?", "Die Kuh schaut auf die Uhr.", "Muskelkater in den Fingern. Dass es das gibt!", "Muh heißt bestimmt: schneller."],
	"fill": ["Der Roboter guckt, als hätte er das alles allein gemacht. Hat er."],
	"pour": ["Nur drei Tropfen im Schuh. Neuer Rekord!", "Schwapp! Das gehört so."],
	"stir": ["Mein Arm dreht sich nachts weiter.", "Der Käse hat Drehwurm, ich auch.", "Riecht nach Füßen. Also perfekt."],
	"push": ["Uff! Das machen doch sonst Maschinen, oder?", "Hau ... ruck! Hau ... Rücken!", "Ich presse, also bin ich."],
	"grab": ["Auf den Kopf damit, die Arme streiken.", "Der wiegt mehr als meine Oma. Sagt Oma auch."],
	"drop": ["Plumps. Käse gelandet.", "So. Und das jetzt noch eine Million Mal."]}

var g: Node3D                 # die Hauptszene
var busy := false
var at := ""                  # Station, an der man gerade steht
var pull := 0.0               # Fortschritt des laufenden Zugs, 0..1
var beats := 0                # Züge im Takt hintereinander
var rest := 0.0               # kurz nach dem Ablegen: nicht aus Versehen losfahren
var _step := ""
var _early := false
var _sweat := 0.0
var _talk_in := 12.0
var _hint_in := 0.0
var _bot_in := 0.0
var _turn := 0.0
var _plate_y := 0.0
var _t := 0.0
var _rev := -1
var _ramp: MeshInstance3D
var _rost: MeshInstance3D     # Palette unter dem Käselager
var _can: MeshInstance3D      # Kanne am Roboter, solange keine Leitung liegt
var _bar: MeshInstance3D      # der Hebel selbst, wird mit jeder Stufe länger
var _long := 0.0              # um so viele Meter
var _basket: Node3D           # ab sechs Laiben auf dem Kopf
var _heap: MultiMeshInstance3D
var _press_node: Node3D       # die Handpresse, weicht der Dampfpresse aus Works
var _pallet: Node3D           # hier liegen die fertigen Laibe zum Abholen
var _paddle: MeshInstance3D
var _milk: MeshInstance3D
var _lever: Node3D
var _plate: Node3D
var _raw: Array[MeshInstance3D] = []
var _done: Array[MeshInstance3D] = []
var _pail: Node3D             # steht bei der Kuh
var _stream: MeshInstance3D
var _jet: MeshInstance3D      # Milch vom Euter in den Eimer
var _stool: MeshInstance3D
var _stool_at := Vector3.ZERO
var _lean := Vector3(-0.8, 0, 0.6)     # Seite, zu der der Stiel zeigt
var _blade := Vector3.ZERO
var _shaft := Vector3.UP
var _fire: MeshInstance3D
var _steam: CPUParticles3D
var _held: Node3D             # hängt an der Hand
var _load: Array[MeshInstance3D] = []
var _drops: CPUParticles3D
var _ring: MeshInstance3D
var _ring_mat := ShaderMaterial.new()
var _ring_text: Label3D

# --- Plätze: alles steht, wo der Spieler es hingestellt hat ---------------------

const COW := Basis(Vector3.UP, 1.4)          # so steht die Melkkuh im Unterstand, Stall ungedreht wie in Hofdinge.bild()
const START := Vector2(-0.6, 1.5)            # im Maß der Rampe: hier wartet der Laib auf die Fahrt
const PILE := Vector2(0.0, -2.1)             # und hier liegt das Lager
static var _lay := {}                        # Name -> Lage auf Höhe 0
static var _lay_rev := -1

## Lage einer Station oder eines ihrer Teile, Höhe 0. Merkt sich alles bis zur nächsten Änderung am Hof.
static func lay(id: String) -> Transform3D:
	if _lay_rev != Bau.rev:
		_lay_rev = Bau.rev
		var ramp := _of("rampe")
		_lay = {"cow": _of("melkplatz"), "kettle": _of("kessel_hand"), "press": _of("presse_hand") * Transform3D(Basis(Vector3.UP, PI), Vector3(0.3, 0, 0.35)),
			"ramp": ramp * Transform3D(Basis.IDENTITY, Vector3(START.x, 0, START.y)), "pile": ramp * Transform3D(Basis.IDENTITY, Vector3(PILE.x, 0, PILE.y))}
		_lay.table = _lay.press * Transform3D(Basis.IDENTITY, Vector3(-0.3, 0, 0))
		var auto := Bau.first("presse")
		if not auto.is_empty():
			_lay.press = _beside(auto)
			_lay.table = _lay.press * Transform3D(Basis.IDENTITY, Vector3(-2.46, 0, -0.52))      # der Tisch ist nicht um seine Mitte gebaut
		var robo := Bau.first("robo")
		if not robo.is_empty(): _lay.can = Transform3D(Bau.xf(robo).basis, Bau.front(robo, 0.45))
	return _lay.get(id, _lay.cow)

static func _of(k: String) -> Transform3D:
	var i := Bau.first(k)
	var h: Array = Bau.homes(k)[0]
	return Bau.xf(i if not i.is_empty() else {"x": h[0], "z": h[1], "r": h[2]})

## Ausgabe der Dampfpresse: vorn, und wenn dort schon etwas steht, an der nächsten freien Seite
static func _beside(i: Dictionary) -> Transform3D:
	var sz := Bau.size(i.k)
	for turn: float in [0.0, 90.0, -90.0, 180.0]:
		var out := Basis(Vector3.UP, deg_to_rad(turn))
		var p: Vector3 = Bau.xf(i) * (out * Vector3(0, 0, -(sz.x if absf(turn) == 90.0 else sz.y) * 0.5 - 0.7))
		var q := Bau.corners(Vector2(2.8, 1.1), p.x, p.z, i.r + turn)
		if not Bau.items.any(func(o: Dictionary) -> bool: return o.uid != i.uid and o.k != "weg" and Bau.shown(o) and Bau.hit(q, Bau.corners(Bau.size(o.k, o.get("s", "")), o.x, o.z, o.r))): return Transform3D(Bau.xf(i).basis * out, p)
	return Transform3D(Bau.xf(i).basis, Bau.front(i, 0.7))

## Hat der Bauhammer die Station gerade in der Hand, versinkt alles, was dazugehört. Die Vorschau zeigt sie dann.
static func sunk(id: String) -> float:
	if Bau.lifted < 0: return 0.0
	var k: String = {"cow": "melkplatz", "kettle": "kessel_hand", "press": "presse_hand", "table": "presse_hand", "can": "robo"}.get(id, "rampe")
	if k == "presse_hand" and Farm.has("presse"): k = "presse"
	return -60.0 if Bau.first(k).get("uid", -2) == Bau.lifted else 0.0

## Die Station als (s, quer)
static func spot(id: String) -> Vector2:
	var p := lay(id).origin
	return Vector2(-p.z, p.x)

## Stellt etwas auf den Boden; half = halbe Grundfläche, damit schmiegt es sich an den Hang (ZERO = bleibt gerade)
static func ground(track: Track, t: Transform3D, half := Vector2.ZERO) -> Transform3D:
	var o := track.world(-t.origin.z, t.origin.x)
	if half == Vector2.ZERO: return Transform3D(t.basis, o)
	var at := func(d: Vector3) -> Vector3:
		var p := t.origin + t.basis * d
		return track.world(-p.z, p.x)
	var x: Vector3 = at.call(Vector3(half.x, 0, 0)) - at.call(Vector3(-half.x, 0, 0))
	var z: Vector3 = at.call(Vector3(0, 0, half.y)) - at.call(Vector3(0, 0, -half.y))
	return Transform3D(Basis(x.normalized(), z.cross(x).normalized(), z.normalized()).orthonormalized(), o)

## Sekunden für einen Handgriff
static func time(what: String) -> float: return TIME[what] * (Farm.grip() if what == "milk" else 1.0)

# --- Regeln, ohne Bild: auch für Bot und Simulation --------------------------

## Der nächste Handgriff an einer Station, "" = hier gibt es gerade nichts zu tun
static func step(where: String) -> String:
	match where:
		"cow": return "" if not Farm.has("leitung") and Farm.pail >= Farm.pail_max() else "milk"
		"can": return "fill" if Farm.has("robo") and not Farm.has("leitung") and Farm.pail < Farm.pail_max() and Farm.can >= minf(Farm.squirt(), Farm.pail_max() - Farm.pail) else ""
		"kettle": return "pour" if Farm.pail > 0.0 else "stir" if Farm.milk >= Farm.MILK else ""
		"press": return "grab" if Farm.done >= 1.0 and Farm.hands < Farm.hands_max() else "push" if Farm.raw >= 1.0 else ""
		"ramp": return "drop" if Farm.hands > 0.0 else ""
	return ""

## Die Station, an der die Kette gerade hängt
static func todo() -> String:
	if Farm.hands > 0.0: return "ramp"
	if Farm.raw >= 1.0 or Farm.done >= 1.0: return "press"
	if Farm.pail >= Farm.pail_max() or Farm.pail > 0.0 and Farm.milk + Farm.pail >= Farm.MILK * Farm.batch(): return "kettle"
	return "kettle" if Farm.milk >= Farm.MILK * Farm.batch() else "can" if fetch() else "cow"

## Lohnt sich der Weg zum Melkroboter? Ohne Milchleitung wartet seine Milch dort.
static func fetch() -> bool: return step("can") != "" and Farm.can >= minf(Farm.pail_max() - Farm.pail, Farm.squirt() * 4.0)

static func slow() -> float:
	return maxf((1.0 - 0.4 * minf(Farm.pail / Farm.pail_max(), 1.0) * Farm.burden()) * (1.0 - 0.4 * Farm.burden() if Farm.hands > 0.0 else 1.0), 0.45)

## Text an der Taste
static func text(where: String) -> String:
	var st := step(where)
	match where:
		"cow":
			if st == "": return "Eimer voll! Ab zum Kessel"
			if Farm.has("robo"): return "Läuft von allein   (mithelfen: gedrückt halten)" if Farm.has("leitung") else "Kuh melken   (die Robotermilch kommt mit in den Eimer)"
			return "Kuh melken   (die Milch läuft von allein weiter)" if Farm.has("leitung") else "Kuh melken   (gedrückt halten)"
		"can": return "Robotermilch in den Eimer füllen   (%s L)" % Farm.num(snappedf(Farm.can, 0.1)) if st != "" else "Eimer voll! Ab zum Kessel" if Farm.pail >= Farm.pail_max() else "Der Roboter melkt noch"
		"kettle":
			if st == "pour": return "Eimer in den Kessel kippen"
			if st == "" and Farm.has("senn"): return "Rührt von allein, braucht aber Milch"
			if st == "": return "Zu wenig Milch   (%s von %d Litern)" % [Farm.num(floorf(Farm.milk * 10.0) / 10.0), int(Farm.MILK)]
			return "Läuft von allein   (mithelfen: gedrückt halten)" if Farm.has("senn") else "Käse rühren   (gedrückt halten)"
		"press":
			if st == "push": return "Käse pressen   (gedrückt halten)"
			if st == "grab": return ("Laib auf den Kopf nehmen" if Farm.hands_max() < 2.0 else "Laibe auf den Kopf nehmen, bis zu %s" % Farm.num(Farm.hands_max())) + ("   (gepresst wird von allein)" if Farm.has("presse") else "")
			if Farm.hands > 0.0: return "Kopf voll! Ab zur Rampe"
			if Farm.has("presse"): return "Läuft von allein" if Farm.has("band") else "Presst von allein. Gleich liegt hier Käse!"
			return "Nichts zu pressen. Erst im Kessel rühren"
		"ramp": return "Laib ablegen" if Farm.hands < 2.0 else "%s Laibe ablegen" % Farm.num(Farm.hands)
	return ""

## So weit ist die ganze Arbeit an der Station, 0..1
static func progress(where: String, part := 0.0) -> float:
	match step(where):
		"milk": return fposmod(part, 1.0) if Farm.has("leitung") else clampf((Farm.pail + part * Farm.squirt()) / Farm.pail_max(), 0.0, 1.0)
		"stir": return (Farm.stir + part) / Farm.stirs()
		"push": return (Farm.push + part) / Farm.pushes()
	return part

# --- Arbeiten --------------------------------------------------------------

## Stationen für die Taste E
func spots() -> Array:
	var out: Array = []
	for id: String in REACH:
		if id == "ramp" and Farm.hands <= 0.0 or id == "can" and (not Farm.has("robo") or Farm.has("leitung")): continue
		out.append({"pos": pos(id), "r": REACH[id], "text": text(id), "go": act.bind(id), "rep": id})
	return out

func pos(id: String, up := 0.0) -> Vector3:
	var p := spot(id)
	return g.track.world(p.x, p.y, up + sunk(id))

## Taste gedrückt: Zug anfangen, oder im grünen Bereich den nächsten anhängen
func tap(where: String) -> void:
	at = where
	if step(where) == "":
		_stuck()
	elif not busy: _begin()
	elif pull >= BEAT and not _early:
		beats += 1
		if beats % 5 == 0: g.pop("IM TAKT x%d" % beats, pos(at, 3.4), Color("7dff8a"), 0.8)
		_finish()
		if step(at) != "": _begin()
	else:
		_early = true         # zu früh: kein Nachteil, nur kein Bonus
		beats = 0

## Läuft in jedem Physikbild. where = Station in Reichweite oder ""
func work(dt: float, where: String, held: bool) -> void:
	rest -= dt
	_hint_in -= dt
	_talk_in -= dt
	if where != at or (busy and step(at) != _step): _stop()
	at = where
	if at == "": return
	if not busy:
		if held and step(at) != "": _begin()
		return
	_line_up(dt)
	pull += dt / time(_step)
	if pull >= 1.0:
		beats = 0
		_finish()
		if held and step(at) != "": _begin()

const STOOL := 0.435          # Höhe des Schemels
const SEAT := Vector3(-1.02, 0, -0.45)      # im Maß der Kuh: Sitzplatz, Eimer, Zitzen
const UNDER := Vector3(-0.42, 0.02, -0.45)
const TEAT := Vector3(-0.1, 0.52, -0.45)

## Der Platz, an dem die Hände hinreichen. ZERO = egal, wo man steht
func _place() -> Vector3:
	match _step:
		"milk": return g._cows[0].transform * SEAT
		"stir", "pour": return pos("kettle") + _side("kettle") * 1.84
		"push":
			var p: Vector3 = _press_node.to_local(g.walker.position)      # quer zum Hebel, vor oder hinter der Presse
			return _press_node.transform * Vector3(0.6 if p.x >= 0.0 else -0.6, 0, 1.75 + _long * 0.9 if p.z >= 0.0 else -1.5 - _long * 0.9)
	return Vector3.ZERO

func _side(where: String) -> Vector3:
	var d: Vector3 = (g.walker.position - pos(where)) * Vector3(1, 0, 1)
	return d.normalized() if d.length() > 0.1 else Vector3.BACK

## Rückt beim Arbeiten von allein an den Griff heran
func _line_up(dt: float) -> void:
	var to := _place()
	if to == Vector3.ZERO or g.walker.move.length() > 0.1: return
	var p: Vector3 = g.walker.position
	if _step == "milk":                    # von der falschen Seite: hinten um die Kuh herum statt hindurch
		var c: Vector3 = g._cows[0].transform.affine_inverse() * p
		if c.x > -0.8: to = g._cows[0].transform * (Vector3(-0.95, 0, -1.9) if c.z < -1.75 else Vector3(maxf(c.x, 0.8), 0, -1.9))
	var flat := Vector2(p.x, p.z).move_toward(Vector2(to.x, to.z), dt * 4.5)
	g.walker.position = Vector3(flat.x, maxf(p.y, g.track.height(-flat.y, flat.x - Track.cx(-flat.y))), flat.y)

func _begin() -> void:
	_step = step(at)
	busy = true
	pull = 0.0
	_early = false

func _stop() -> void:
	busy = false
	pull = 0.0

func _finish() -> void:
	busy = false
	pull = 0.0
	act(at)

func _stuck() -> void:
	if _hint_in > 0.0: return
	_hint_in = 3.0
	match at:
		"can": g.hud.talk("Melkroboter", "Piep. Dein Eimer ist voll. Mein Mitgefühl ist leer." if Farm.pail >= Farm.pail_max() else "Piep. Gleich. Kuh lädt.")
		"cow": g.hud.talk("Eimer", "Voll bis zum Rand! Bring mich zum Kessel, aber schwapp nicht so.")
		"kettle": g.hud.talk("Kessel", "Zu wenig Milch! Ein Käse braucht %d Liter. Ab zur Kuh." % int(Farm.MILK))
		"press":
			if Farm.hands > 0.0: g.hud.talk("Dein Kopf", "Mehr passt nicht drauf! Erst an der Rampe ablegen.")
			else: g.hud.talk("Presse", "Läuft von allein. Du darfst zuschauen und wichtig nicken." if Farm.has("presse") else "Leer! Ich presse nur Rohkäse, und der kommt aus dem Kessel.")

## Genau ein Handgriff, sofort. Gibt zurück, was dabei weiterging (-1 = ging nicht)
func act(where: String) -> float:
	var st := step(where)
	if st == "": return -1.0
	var p := pos(where, 1.6)
	var n := 0.0
	match st:
		"milk":
			var crit := randf() < 0.06
			var full := Farm.pail
			n = Farm.squeeze(crit)
			g.quest("milk", 1)
			g.sfx.play("milch", 2.0, 1.4 if crit else 1.0)
			if randf() < 0.05: g.sfx.play("moo", -2.0, randf_range(0.9, 1.2))
			var cow: Kuh = g._cows[0]
			g.pop(("GOLDSTRAHL! +%s L" if crit else "+%s L") % Farm.num(n), cow.position + Vector3(randf_range(-1, 1), 2.6, 1), Color("ffd83d") if crit else Color.WHITE, 1.0 if crit else 0.6)
			g.burst(_pail.position + Vector3.UP * 0.5, Color("ffd83d") if crit else Color.WHITE, 14 if crit else 5)
			cow.gemolken(crit)
			if full < Farm.pail and step("cow") == "":
				g.pop("EIMER VOLL!", cow.position + Vector3.UP * 3.4, Color("9fe8ff"), 1.0)
				g.sfx.play("gate", -4.0)
		"fill":
			n = Farm.fill()
			g.sfx.play("milch", 2.0, 0.8)
			g.burst(_pail.position + Vector3.UP * 0.5, Color.WHITE, 8)
			g.pop("+%s L" % Farm.num(n), p + Vector3.UP, Color.WHITE, 0.9)
		"pour":
			n = Farm.pour()
			g.quest("pour", 1)
			g.sfx.play("blubb", 2.0, 0.8)
			g.sfx.play("whoosh", -8.0, 0.8)
			g.burst(p + Vector3.UP * 0.2, Color.WHITE, 8)
			g.pop("+%s L" % Farm.num(n), p + Vector3.UP, Color.WHITE, 0.9)
		"stir":
			n = maxf(Farm.cook(), 0.0)
			g.quest("cook", 1)
			g.sfx.play("blubb", 0.0, 0.9 + 0.4 * Farm.stir / Farm.stirs())
			if n > 0.0:
				g.pop("+%s Rohkäse" % Farm.num(n), p + Vector3.UP, CREAM, 1.0)
				g.burst(p + Vector3.UP * 0.4, Color("fff2b8"), 16)
				g.sfx.play("gate", -4.0)
		"push":
			n = maxf(Farm.press(), 0.0)
			g.quest("press", 1)
			g.sfx.play("klopf", 0.0, 0.7 + 0.3 * Farm.push / Farm.pushes())
			g.burst(p - Vector3.UP * 0.5, Color("d8f0ff"), 4)
			if n > 0.0:
				g.pop("+%s Käse!" % Farm.num(n), p + Vector3.UP, Color("ffe26b"), 1.1)
				g.burst(p, Color("ffd25a"), 18)
				g.sfx.play("thud")
				g.sfx.play("gate", -4.0, 1.2)
		"grab":
			n = Farm.grab()
			g.sfx.play("aua", -10.0, 0.6)       # Ächz
		"drop":
			n = Farm.drop()
			g.quest("carry", n)
			rest = 0.9
			g.sfx.play("thud", 0.0, 1.1)
			g.sfx.play("coin", -6.0)
			g.pop("+%s im Lager" % Farm.num(n), p + Vector3.UP, Color("ffe26b"), 1.0)
	_sweat = minf(_sweat + time(st) * 0.09, 1.4)
	if _sweat > 1.0 and randf() < 0.05: g.sfx.play("aua", -12.0, 0.55)
	if _talk_in <= 0.0 and not g.bot and randf() < 0.08:
		_talk_in = 30.0
		g.hud.talk("Du", QUIPS[st].pick_random())
	worked.emit(st, n)
	return n

## Testspieler: jeder Handgriff der Kette der Reihe nach, viermal pro Sekunde, ohne Laufwege
func bot(dt: float) -> void:
	_bot_in -= dt
	if _bot_in <= 0.0:
		_bot_in = 0.25
		act(todo())

# --- Bild ------------------------------------------------------------------

func setup(main: Node3D) -> void:
	g = main
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_milk = _model("milch")
	_fire = _model("flammen")
	_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steam = _puffs(Color("fffaf0"), 7, 1.7)
	_ramp = _model("rampe")
	_rost = _model("palette")
	_can = _model("kanne")
	_stool = _model("schemel")
	_paddle = _model("loeffel")
	var press := Node3D.new()
	add_child(press)
	_press_node = press
	_model("presse", press)
	_plate = Node3D.new()
	press.add_child(_plate)
	_model("pressplatte", _plate)
	_lever = Node3D.new()
	_lever.position = Vector3(0, 2.62, 0.2)
	press.add_child(_lever)
	_bar = _model("hebel", _lever)
	for i in 6: _raw.append(_wheel(press, Vector3(-1.45 - (i / 3) * 0.95, 0.67 + (i % 3) * 0.4, 0.1), 0.42))
	_pallet = _model("kaesetisch")
	for i in 9: _done.append(_wheel(_pallet, Vector3(1.5 + (i / 3) * 0.95, 0.68 + (i % 3) * 0.42, 0.5), 0.45))
	_pail = _bucket(self)
	_stream = _model("guss")
	_jet = _model("strahl")
	_held = _bucket(g.hero)
	_held.scale = Vector3.ONE * 0.78
	g.hero.hold = _held
	for i in 5: _load.append(_wheel(g.hero._j.head, Vector3(0, 0.98 + i * 0.36, 0), 0.4))
	_basket = Node3D.new()
	g.hero._j.head.add_child(_basket)
	_part(_wicker(), _basket)
	_heap = Meshes.many(g._pile_up.multimesh.mesh, 21)
	_heap.lod_bias = 0.15
	for i in 21:
		var a := i % 7 * TAU / 6.0 + (i / 7) * 0.5
		var d := 0.0 if i % 7 == 6 else 0.585
		_heap.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3.ONE * 0.29), Vector3(cos(a) * d, 0.24 + (i / 7) * 0.3, sin(a) * d)))
	_basket.add_child(_heap)
	_drops = CPUParticles3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.045
	dm.height = 0.13
	dm.radial_segments = 6
	dm.rings = 3
	var wet := StandardMaterial3D.new()
	wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wet.albedo_color = Color("6ec8ff")
	dm.material = wet
	_drops.mesh = dm
	_drops.amount = 10
	_drops.lifetime = 0.7
	_drops.direction = Vector3.UP
	_drops.spread = 60
	_drops.initial_velocity_min = 1.4
	_drops.initial_velocity_max = 2.4
	_drops.gravity = Vector3(0, -7, 0)
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_drops.emission_sphere_radius = 0.25
	_drops.emitting = false
	add_child(_drops)
	var sh := Shader.new()
	sh.code = RING
	_ring_mat.shader = sh
	_ring_mat.render_priority = 11
	var q := QuadMesh.new()
	q.size = Vector2(1.25, 1.25)
	q.material = _ring_mat
	_ring = MeshInstance3D.new()
	_ring.mesh = q
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_ring_text = _label(0.0075)
	_process(0.0)

## Alles an seinen Platz rücken, sobald sich auf dem Hof etwas geändert hat
func _arrange() -> void:
	_rev = Bau.rev
	_ramp.transform = ground(g.track, lay("ramp"), Vector2(1.6, 1.9))
	_rost.transform = ground(g.track, lay("pile"), Vector2(2.2, 1.1))
	_press_node.transform = ground(g.track, lay("press"))
	_pallet.transform = ground(g.track, lay("table"))
	_can.transform = ground(g.track, lay("can"))
	for q: Array in [[_ramp, "ramp"], [_rost, "pile"], [_press_node, "press"], [_pallet, "table"], [_can, "can"]]: q[0].position.y += sunk(q[1])
	_fire.position = pos("kettle", 0.12)
	_steam.position = pos("kettle", 1.75)
	_stool_at = _home(Vector3(1.35, 0.03, 1.75))
	_stool.position = _stool_at

## Ein Punkt im Unterstand
func _home(p: Vector3) -> Vector3:
	var o := lay("cow") * p
	return g.track.world(-o.z, o.x, p.y + sunk("cow"))

## Der Hebel, um d Meter verlängert: Griff und Kugel rücken nach außen, die Stange streckt sich
static func _longer(d: float) -> ArrayMesh:
	var from := Models.mesh("hebel")
	if d <= 0.0: return from
	var m := ArrayMesh.new()
	for i in from.get_surface_count():
		var a := from.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for j in v.size(): if v[j].x > 0.6: v[j].x += d
		a[Mesh.ARRAY_VERTEX] = v
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(i, from.surface_get_material(i))
	return m

## Tragekorb: Weidengeflecht aus Ringen und Stäben
static func _wicker() -> Array:
	var out := [[Meshes.cyl(0.9, 0.9, 0.08, 14), Meshes.at(0, 0.04, 0), Color("8a5a30")]]
	for i in 5: out.append([Meshes.torus(0.89 + i * 0.03, 1.0 + i * 0.03), Meshes.at(0, 0.09 + i * 0.1, 0), Color("c98d4e") if i % 2 else Color("b0763c")])
	out.append([Meshes.torus(1.0, 1.16), Meshes.at(0, 0.6, 0), Color("8a5a30")])
	for i in 14:
		var a := i * TAU / 14.0
		out.append([Meshes.cyl(0.04, 0.04, 0.56, 5), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.24), Vector3(cos(a) * 1.02, 0.32, sin(a) * 1.02)), Color("9a6634")])
	return out

func _part(parts: Array, to: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Meshes.merge(parts)
	to.add_child(m)
	return m

func _model(id: String, to: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Models.mesh(id)
	if id in ["milch", "schemel", "rampe", "palette", "loeffel", "hebel", "kaesetisch", "pressplatte", "strahl", "guss"]: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)
	return m

func _puffs(c: Color, n: int, life: float) -> CPUParticles3D:      # Dampf
	var p := CPUParticles3D.new()
	p.mesh = Meshes.tinted("puff", c)
	p.amount = n
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 18.0
	p.gravity = Vector3(0, 0.3, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.45
	p.scale_amount_min = 0.16
	p.scale_amount_max = 0.34
	p.scale_amount_curve = Curve.new()
	for q: Vector2 in [Vector2(0, 0), Vector2(0.3, 1), Vector2(1, 0)]: p.scale_amount_curve.add_point(q)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

func _wheel(to: Node3D, p: Vector3, r: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.transform = Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3.ONE * r), p)
	m.visible = false
	to.add_child(m)
	return m

func _label(size: float) -> Label3D:
	var l := Label3D.new()
	l.font_size = 64
	l.pixel_size = size
	l.outline_size = 18
	l.outline_modulate = Color(0.15, 0.1, 0.05)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 12
	l.outline_render_priority = 11
	add_child(l)
	return l

func _bucket(to: Node3D) -> Node3D:
	var n := Node3D.new()
	to.add_child(n)
	_model("eimer", n)
	var m := _model("milch", n)
	m.name = "Milch"
	return n

## Haltung der Figur bei der Arbeit, "" = normale Bewegung
func pose() -> String:
	if not busy: return ""
	return {"milk": "milk", "stir": "stir", "push": "lever", "pour": "pour", "drop": "drop"}.get(_step, "lift")

func _process(dt: float) -> void:
	if _rev != Bau.rev: _arrange()
	var on: bool = g.state == g.St.WALK or g.state == g.St.MENU
	visible = not g.in_round()
	if g.state != g.St.WALK: _stop()
	g.walker.slow = slow()
	_t += dt
	_sweat = maxf(_sweat - dt * 0.05, 0.0)
	var hero: Figure = g.hero
	hero.work = pull
	var in_hand: bool = on and Farm.pail > 0.0 and not (busy and at in ["cow", "kettle", "can"])
	hero.carry = (1 if in_hand else 0) + (2 if on and Farm.hands > 0.0 else 0)
	if busy and at != "" and hero.speed < 0.6:
		var to: Vector3 = pos(at) - g.walker.position
		if _step == "milk": to = g._cows[0].transform * TEAT - g.walker.position
		if _step == "push": to = _press_node.basis * Vector3(-_press_node.to_local(g.walker.position).x, 0, 0)
		if at == "ramp": to = lay("pile").origin - g.walker.position
		to.y = 0.0
		if to.length() > 0.15:
			var a := lerp_angle(atan2(g.walker.face.x, g.walker.face.z), atan2(to.x, to.z), minf(dt * 8.0, 1.0))
			g.walker.face = Vector3(sin(a), 0, cos(a))
	# Eimer
	var fill := clampf((Farm.pail + (pull * minf(Farm.squirt() if _step == "milk" else Farm.can, Farm.pail_max() - Farm.pail) if busy and _step in ["milk", "fill"] else 0.0)) / Farm.pail_max(), 0.0, 1.0)
	_pail.visible = not in_hand and not Farm.has("leitung")
	_pail.position = _home(Vector3(0.55, 0.05, 1.25))
	_pail.rotation = Vector3.ZERO
	if busy and _step == "milk": _pail.position = g._cows[0].transform * UNDER
	if busy and _step == "pour":               # der Eimer kippt über dem Kesselrand
		var side: Vector3 = (g.walker.position - pos("kettle")) * Vector3(1, 0, 1)
		side = side.normalized() if side.length() > 0.1 else Vector3.BACK
		_pail.position = pos("kettle", 1.75 + 0.25 * sin(pull * PI)) + side * 1.05
		_pail.basis = Basis(Vector3.UP.cross(-side).normalized(), smoothstep(0.1, 0.7, pull) * 2.0)
		fill *= 1.0 - smoothstep(0.3, 1.0, pull)
		if pull > 0.35:                        # Milchstrahl
			_stream.position = (_pail.position + pos("kettle", 1.6)) * 0.5
	_can.visible = Farm.has("robo") and not Farm.has("leitung")
	if busy and _step == "fill":               # der Eimer steht unter dem Hahn der Kanne
		_pail.position = _can.transform * Vector3(0, 0.02, -0.62)
		_stream.position = _can.transform * Vector3(0, 0.45, -0.62)
	_stream.visible = busy and (_step == "pour" and pull > 0.35 or _step == "fill")
	_held.visible = in_hand
	for b: Node3D in [_pail, _held]:
		var m: Node3D = b.get_node("Milch")
		m.visible = fill > 0.0
		m.position.y = 0.05 + 0.34 * fill
		m.scale = Vector3(0.24 + 0.055 * fill, 0.6, 0.24 + 0.055 * fill)      # Milchspiegel hat Radius 0.95
		m.rotation.y = _t * 0.4
	# Milchstrahl, erst links, dann rechts; der Schemel rutscht unter den Hintern
	var milking: bool = busy and _step == "milk"
	var side := -0.09 if pull < 0.5 else 0.09
	var squirt := sin(fposmod(pull * 2.0, 1.0) * PI)
	_jet.visible = milking and squirt > 0.25 and _pail.visible
	if _jet.visible:
		var udder: Vector3 = g._cows[0].transform * (TEAT + Vector3(0, -0.06, side))
		var to: Vector3 = _pail.position + Vector3.UP * 0.12 - udder
		var flat := Vector3(to.x, 0, to.z)
		_jet.transform = Transform3D(Basis(to, Vector3.UP * 0.8, flat.cross(Vector3.UP).normalized() * squirt), udder)
	_climb(dt, hero, milking)
	# Laibe auf dem Kopf
	var heavy: bool = on and Farm.hands > 5.0          # was nicht mehr zu balancieren ist, kommt in den Korb
	_loaves(_load, Farm.hands if on and not heavy else 0.0, false)
	_basket.visible = heavy
	if heavy:
		_heap.multimesh.mesh = g._pile_up.multimesh.mesh
		_heap.material_override = g._pile_up.material_override
		_heap.multimesh.visible_instance_count = mini(int(Farm.hands), 21)
		_basket.position = Vector3(sin(_t * 5.0) * 0.03 * minf(hero.speed * 0.4 + 0.3, 1.4), hero.top - 0.02, 0)
		_basket.rotation.z = sin(_t * 5.0 + 0.6) * 0.03
		_basket.scale = Vector3.ONE * clampf(0.7 + 0.08 * log(Farm.hands / 6.0), 0.7, 1.2)
	for i in _load.size():
		_load[i].position.y = hero.top + 0.2 + i * 0.36
		_load[i].position.x = sin(_t * 5.0 + i * 0.6) * 0.025 * (i + 1) * minf(hero.speed * 0.4 + 0.3, 1.4)
	# Kessel
	var lvl := clampf(Farm.milk / (Farm.MILK * maxf(Farm.batch(), 2.0)), 0.0, 1.0)
	_milk.visible = Farm.milk > 0.0
	_milk.position = pos("kettle", lerpf(1.44, 1.6, lvl))
	if busy and _step == "stir": _turn = lerp_angle(_turn, smoothstep(0.0, 1.0, pull) * TAU, minf(dt * 14.0, 1.0))
	_stir_with(_side("kettle") if busy and at == "kettle" else _lean)
	_milk.rotation.y = -_turn * 1.0 - _t * 0.15
	var hot := 1.35 if busy and at == "kettle" else 1.0
	_fire.scale = Vector3(1.0 + 0.05 * sin(_t * 9.0), hot * (1.0 + 0.16 * sin(_t * 13.0) + 0.1 * sin(_t * 21.0 + 1.0)), 1.0 + 0.05 * cos(_t * 8.0))
	_fire.rotation.y = 0.12 * sin(_t * 5.0)
	_steam.emitting = Farm.milk >= Farm.MILK or busy and _step == "stir"
	_paddle.visible = not Farm.has("senn")     # dann schieben die Mäuse ihr Drehkreuz
	# Presse
	if not is_equal_approx(_long, 0.22 * Farm.level("hebel")):
		_long = 0.22 * Farm.level("hebel")
		_bar.mesh = _longer(_long)
	_press_node.visible = not Farm.has("presse")
	_pallet.visible = not Farm.has("presse") or not Farm.has("band")
	var down := sin(pull * PI) if busy and _step == "push" else 0.0
	_lever.rotation.z = lerpf(_lever.rotation.z, lerpf(0.05, -1.2 / (2.0 + _long), down) if busy and _step == "push" else 0.35, minf(dt * 16.0, 1.0) if dt > 0.0 else 1.0)
	if busy and _step == "push":               # der Hebel schwenkt zu dem, der zieht
		_lever.rotation.y = lerp_angle(_lever.rotation.y, -PI / 2 if _press_node.to_local(g.walker.position).z >= 0.0 else PI / 2, minf(dt * 9.0, 1.0))
	var want := 1.55 - 0.5 * (Farm.push + down) / (Farm.pushes() + 1.0) if Farm.raw >= 1.0 else 1.7
	_plate_y = lerpf(_plate_y, want, minf(dt * 10.0, 1.0)) if dt > 0.0 else want
	_plate.position.y = _plate_y
	_loaves(_raw, Farm.raw, true)
	_loaves(_done, Farm.done, false)
	if not _raw.is_empty() and _raw[0].visible:      # der erste liegt unter der Platte
		_raw[0].position = Vector3(0, 0.67 + (_plate_y - 0.82) * 0.5, 0)
		_raw[0].scale = Vector3(0.6 * clampf((_plate_y - 0.72) / 0.8, 0.35, 1.2), 0.6, 0.6)
	# Schweiss
	_drops.emitting = on and _sweat > 0.55
	_drops.position = hero.position + Vector3.UP * (1.9 + hero.raise if hero.pose != "milk" else 1.6)
	_hands(hero)
	# Anzeigen
	var show: bool = g.state == g.St.WALK and at != "" and (busy or progress(at) > 0.0 and step(at) != "")
	_ring.visible = show
	_ring_text.visible = show
	if show:
		_ring.position = pos(at, UP[at])
		var k := _fit(_ring.position)
		_ring.scale = Vector3.ONE * k
		_ring_text.scale = _ring.scale
		_ring_text.position = _ring.position - Vector3.UP * 0.8 * k
		_ring_text.text = {"milk": "%s / %s Liter" % [Farm.num(snappedf(Farm.pail, 0.1)), Farm.num(snappedf(Farm.pail_max(), 0.1))] if not Farm.has("leitung") else "ab in den Kessel",
			"stir": "Umdrehung %d / %d" % [Farm.stir, Farm.stirs()], "push": "Pressen %d / %d" % [Farm.push, Farm.pushes()], "pour": "Schütten ...", "fill": "Abfüllen ...", "grab": "Hau ruck ...", "drop": "Uff ..."}.get(step(at), "")
		_ring_mat.set_shader_parameter("prog", progress(at, pull if busy else 0.0))
		_ring_mat.set_shader_parameter("pull", pull)
		_ring_mat.set_shader_parameter("beat", BEAT)

## Der Schemel: zum Melken unter den Hintern, an Kessel und Presse unter die Füße
func _climb(dt: float, hero: Figure, milking: bool) -> void:
	var up: bool = busy and _step in ["stir", "pour", "push"]
	var home := _home(Vector3(1.35, 0.03, 1.75))
	var far: float = Vector2(hero.position.x - _stool_at.x, hero.position.z - _stool_at.z).length()
	if (milking or up) and hero.speed < 0.6: _stool_at = hero.position
	elif at == "cow" or far > 3.0: _stool_at = home
	if dt <= 0.0: _stool_at = home
	if dt <= 0.0 or _stool.position.distance_to(_stool_at) > 2.5:
		_stool.position = _stool_at
		_stool.scale = Vector3.ONE * (0.2 if dt > 0.0 else 1.0)      # ploppt auf
	_stool.position = _stool.position.lerp(_stool_at, minf(dt * 14.0, 1.0))
	_stool.scale = _stool.scale.lerp(Vector3.ONE, minf(dt * 12.0, 1.0))
	var on_it: bool = up or far < 0.35 and _stool_at != home and hero.pose == "idle"
	var h := STOOL if on_it else 0.0
	if busy and _step == "push": h = maxf(h, _lever.to_global(Vector3(1.6 + _long, 0, 0)).y - hero.position.y - 1.66)      # hängt am Hebel
	hero.raise = lerpf(hero.raise, h, minf(dt * 15.0, 1.0))

## Kelle: das Blatt kreist im Kessel, der Stiel liegt über dem Rand bei dem, der rührt
func _stir_with(side: Vector3) -> void:
	_lean = _lean.lerp(side, 0.2).normalized() if _lean.dot(side) > -0.95 else side
	var across := Vector3.UP.cross(_lean)
	_blade = pos("kettle", 1.1) + _lean * (0.25 + 0.38 * cos(_turn)) + across * 0.4 * sin(_turn)
	var fist := pos("kettle", 1.86) + _lean * (1.05 + 0.12 * cos(_turn)) + across * 0.14 * sin(_turn)
	_shaft = (fist - _blade).normalized()
	_blade = fist - _shaft * 1.02
	var flat := (across - _shaft * across.dot(_shaft)).normalized()
	var a := Vector3(0.264, 0.9645, 0).normalized()      # Richtung des Stiels im Modell
	_paddle.basis = Basis(_shaft, flat.cross(_shaft), flat) * Basis(a, Vector3.BACK.cross(a), Vector3.BACK).transposed()
	var big := 1.0 + 0.13 * Farm.level("loeffel")          # die Kelle wächst in die Breite, der Stiel bleibt gleich lang
	var axes := Basis(_shaft, flat.cross(_shaft), flat)
	_paddle.basis = axes * Basis.from_scale(Vector3(0.63, 0.63 * big, 0.63 * big)) * axes.transposed() * _paddle.basis
	_paddle.position = _blade - _paddle.basis * Vector3(0.19, -0.1, 0)

## Wo die Hände hingehören: rechts, links
func _hands(hero: Figure) -> void:
	hero.grips = []
	if not busy or hero.speed > 0.6: return
	match _step:
		"stir": hero.grips = [_blade + _shaft * 1.09, _blade + _shaft * 0.9]
		"push":
			hero.grips = [_lever.to_global(Vector3(1.86 + _long, 0, 0)), _lever.to_global(Vector3(1.42 + _long, 0, 0))]
			if ((hero.grips[0] - hero.grips[1]) * hero.global_basis).x < 0.0: hero.grips.reverse()
		"pour":
			var axis := Vector3.UP.cross(-_side("kettle")).normalized() * 0.3
			var mid := _pail.position + _pail.basis.y * 0.22
			hero.grips = [mid + axis, mid - axis]
			if (axis * hero.global_basis).x < 0.0: hero.grips.reverse()
		"milk":
			var pull_r := maxf(-sin(pull * TAU), 0.0) * 0.09
			var pull_l := maxf(sin(pull * TAU), 0.0) * 0.09
			var cow: Transform3D = g._cows[0].transform
			hero.grips = [cow * (TEAT + Vector3(0, -pull_r, 0.1)), cow * (TEAT + Vector3(0, -pull_l, -0.1))]
			if ((hero.grips[0] - hero.grips[1]) * hero.global_basis).x < 0.0: hero.grips.reverse()

## Anzeigen direkt vor der Kamera schrumpfen, damit sie nie das Bild füllen
func _fit(p: Vector3) -> float: return clampf(g.cam.position.distance_to(p) / 8.0, 0.1, 1.0)

func _loaves(list: Array[MeshInstance3D], n: float, raw: bool) -> void:
	for i in list.size():
		list[i].visible = n >= i + 1.0
		if list[i].visible:
			list[i].mesh = g.mesh if not raw else _raw_mesh()

var _rm: ArrayMesh
func _raw_mesh() -> ArrayMesh:
	if _rm == null: _rm = Meshes.cheese({"col": CREAM, "rind": Color("efe2c0")})
	return _rm

const RING := "shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, cull_disabled, fog_disabled;
uniform float prog = 0.0;
uniform float pull = 0.0;
uniform float beat = 0.7;
void vertex() {
	float k = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * k, INV_VIEW_MATRIX[1] * k, INV_VIEW_MATRIX[2] * k, MODEL_MATRIX[3]);
}
float band(float d, float a, float b) { return smoothstep(a - 0.02, a, d) * (1.0 - smoothstep(b, b + 0.02, d)); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = fract(atan(p.x, -p.y) / 6.2831853 + 1.0);
	vec4 c = vec4(0.10, 0.07, 0.05, 0.72 * (1.0 - smoothstep(0.95, 0.98, d)));
	float o = band(d, 0.70, 0.90);
	vec3 oc = a < prog ? vec3(1.0, 0.72, 0.10) : vec3(0.30, 0.24, 0.20);
	c = mix(c, vec4(oc, 1.0), o);
	float i = 1.0 - smoothstep(0.56, 0.58, d);
	vec3 ic = a > beat ? vec3(0.10, 0.45, 0.14) : vec3(0.16, 0.13, 0.12);
	if (a < pull) ic = a > beat ? vec3(0.35, 1.0, 0.40) : vec3(0.95, 0.93, 0.86);
	c = mix(c, vec4(ic, 1.0), i);
	ALBEDO = pow(c.rgb, vec3(2.2));
	ALPHA = c.a;
}"
