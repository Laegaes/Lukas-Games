class_name Hof
extends Node3D
## Leben auf dem Hof: Besuch bringt Abwechslung zwischen den Handgriffen, ein Sparziel-Schild am Shop zeigt, wofür man schuftet,
## Gekauftes zeigt sich nach dem Shop auf der Alm. Niemand drängelt: Besuch wartet, bis man Zeit hat.

const PLACE := Vector2(3.9, 4.0)       # Welt x, z: hier wartet der Besuch am liebsten, rechts vorne im Bild
const FROM := Vector2(1.5, 30.0)       # von hier kommt er am liebsten, die Hauptstraße herunter
const AREA := Rect2i(-45, -8, 90, 76)  # so weit schaut er sich nach einem Weg um
const ROOM := 0.9                      # halbe Breite, die ein Besuch zum Stehen und Gehen braucht
const STEP := 7.0                      # Meter pro Sekunde
const FIRST := 8.0                     # Sekunden auf der Alm nach der ersten Fahrt
const PAUSE := 140.0                   # Sekunden auf der Alm von einem Besuch zum nächsten
const ORDER := ["post", "kunde", "kuh"]
const AWAY := 1800.0                   # ab so vielen Sekunden Pause gibt es eine Begrüßung
const NOTES := ["Trinkgeld von der Tante. Sie sagt, du sollst mehr schlafen.", "Ein Tal-Bewohner schreibt: Käse gut, Lieferung laut.", "Rückerstattung: Du hast deinen eigenen Käse bestellt.",
	"Gewonnen! Zweiter Platz beim Foto-Wettbewerb. Es gab zwei Fotos.", "Die Gemeinde zahlt fürs Rasenwalzen. Weiter so!"]
const ASKS := ["%s Käse, bitte. Der Supermarkt hat nur welchen ohne Seele.", "%s Käse! Schnell, bevor meine Diät aufwacht.", "Ich will %s Käse und zahle extra, wenn ich nicht mitfahren muss.", "%s Käse für meine Schwiegermutter. Also gern den lauten."]
const THANKS := ["Danke! Ich ess den im Gehen.", "Stimmt so. Der Rest ist Schmerzensgeld.", "Riecht nach Fuß. Perfekt!"]
const MUHS := ["Nachbars Kuh war zu voll und du warst zu nett.", "Muh. (Bei euch ist das Gras lustiger.)", "Sie nennt es Kurzurlaub. Du nennst es Milch."]
## Wo sich ein Kauf auf der Alm zeigt, "" = an dir selbst
const SHOW := {"kuh": "cow", "rasse": "cow", "eimer": "cow", "griff": "cow", "kessel": "kettle", "rezept": "kettle", "sort": "kettle", "loeffel": "kettle", "hebel": "press", "trage": "", "stiefel": "", "polster": "", "hammer": ""}

var g: Node3D
var kind := ""                         # wer gerade da ist, "" = niemand
var nr := 0                            # so viele Besuche waren schon da
var wait_in := FIRST
var _walk := 0.0                       # 0 = weit weg, 1 = angekommen
var _path := PackedVector2Array()      # Welt x, z: um alles herum, was auf dem Hof steht
var _rev := -1
var _going := false
var _guest: Node3D
var _tag: Label3D
var _who := ""
var _t := 0.0
var _had := {}                         # Stufen beim letzten Blick, für cheer()
var _sign: Node3D
var _sign_rev := -1
var _sign_fits := false
var _sign_text: Label3D
var _sign_sum: Label3D
var _fill: MeshInstance3D
var _card: Control
var _card_t := 0.0

# --- Regeln, ohne Bild: auch für die Simulation -----------------------------

## So viel bringt ein Besuch, 0 = geht gerade nicht. Eine halbe Fuhre, mehr nicht: Die Arbeit bleibt das Wichtigste.
static func worth(k: String) -> float:
	match k:
		"post": return ceilf(Farm.load_max() * Farm.price() * 0.6)
		"kunde": return ceilf(order() * Farm.price() * 2.5)
		"kuh": return ceilf(Farm.load_max() * 0.5) * Farm.MILK
	return 0.0

static func order() -> float: return maxf(floorf(Farm.load_max() * 0.4), 1.0)

## Besuch abfertigen. Gibt zurück, was es dafür gab, 0 = noch nicht genug Käse im Lager
static func serve(k: String) -> float:
	var v := worth(k)
	match k:
		"post": Farm.bank += v
		"kuh": Farm.milk += v
		"kunde":
			if Farm.stock < order(): return 0.0
			Farm.stock -= order()
			Farm.sell(order(), v)
	return v

## Wer lange weg war und noch selbst schuftet, findet einen vollen Kessel. Gibt die geschenkten Liter zurück.
static func breakfast(away: float) -> float:
	if away < AWAY or Farm.sold < 1.0 or Calc.next() == "": return 0.0
	var v := maxf(Farm.load_max() * Farm.MILK - Farm.milk, 0.0)
	Farm.milk += v
	return v

# --- Wege -------------------------------------------------------------------

## Karte des Hofs: jedes Feld ein Meter, gesperrt ist alles, was näher als ROOM an einem Ding liegt
static func _grid() -> AStarGrid2D:
	var a := AStarGrid2D.new()
	a.region = AREA
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	var all: Array = [[Bau.SHOP[0], Bau.SHOP[1], Bau.SHOP[2], Bau.SHOP[3]]]
	for i: Dictionary in Bau.items:
		if Bau.shown(i) and i.k != "weg": all.append([i.x, i.z, i.r, Bau.size(i.k, i.get("s", ""))])
	for o: Array in all:
		var half: Vector2 = o[3] * 0.5 + Vector2.ONE * ROOM
		var far := ceili(half.length())
		var turn := deg_to_rad(o[2])
		for x in range(int(o[0]) - far - 1, int(o[0]) + far + 2):
			for z in range(int(o[1]) - far - 1, int(o[1]) + far + 2):
				var p := Vector2i(x, z)
				if not AREA.has_point(p): continue
				var d := Vector2(x - o[0], z - o[1]).rotated(turn)
				if absf(d.x) < half.x and absf(d.y) < half.y: a.set_point_solid(p)
	return a

## Das freie Feld, das einem Punkt am nächsten liegt
static func _next_free(a: AStarGrid2D, to: Vector2) -> Vector2i:
	var best := Vector2i(to.round())
	var far := INF
	for x in range(AREA.position.x, AREA.end.x):
		for z in range(AREA.position.y, AREA.end.y):
			var d := Vector2(x, z).distance_squared_to(to)
			if d < far and not a.is_point_solid(Vector2i(x, z)):
				far = d
				best = Vector2i(x, z)
	return best

## Weg für den Besuch. Ist der Platz zugebaut, endet er am nächsten freien; ist alles eingezäunt, so nah wie es geht.
static func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := _grid()
	var out := PackedVector2Array()
	var ids := a.get_id_path(_next_free(a, from), _next_free(a, to), true)
	for i in ids.size():                       # nur die Ecken behalten
		if i == 0 or i == ids.size() - 1 or ids[i + 1] - ids[i] != ids[i] - ids[i - 1]: out.append(Vector2(ids[i]))
	var k := 0                                 # und abkürzen, wo man geradeaus gehen kann
	while k + 2 < out.size():
		if _clear(a, out[k], out[k + 2]): out.remove_at(k + 1)
		else: k += 1
	if out.size() == 1: out.append(out[0])
	return out

static func _clear(a: AStarGrid2D, p: Vector2, q: Vector2) -> bool:
	var n := ceili(p.distance_to(q) * 3.0)
	for i in n:
		if a.is_point_solid(Vector2i(p.lerp(q, float(i) / n).round())): return false
	return true

func _length() -> float:
	var l := 0.0
	for i in _path.size() - 1: l += _path[i].distance_to(_path[i + 1])
	return maxf(l, 0.01)

## Punkt auf dem Weg, u = 0..1
func _along(u: float) -> Vector2:
	var left := u * _length()
	for i in _path.size() - 1:
		var d := _path[i].distance_to(_path[i + 1])
		if left <= d: return _path[i].move_toward(_path[i + 1], left)
		left -= d
	return _path[-1]

## Der Hof wurde umgebaut, während jemand da ist: von hier aus neu losgehen
func _reroute() -> void:
	_rev = Bau.rev
	var at := _along(_walk)
	var back := _path[0]
	if _going:
		_path = way(back, at)
		_walk = 1.0
	elif _walk < 1.0 or not Bau.free_at(at.x, at.y):
		_path = way(at, PLACE)
		_walk = 0.0

# --- Ablauf ----------------------------------------------------------------

func setup(main: Node3D) -> void:
	g = main
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_had = Farm.lv.duplicate()
	_board()
	_tag = _text(0.0062, Color("ffe26b"))
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.visible = false

func spots() -> Array:
	var out: Array = []
	if not visible: return out
	if kind != "" and _walk >= 1.0 and not _going:
		var t := "Paket annehmen"
		if kind == "kunde": t = "%s Käse verkaufen für %s Taler" % [Economy.fmt(order()), Economy.fmt(worth(kind))]
		elif kind == "kuh": t = "Nachbars Kuh melken"
		out.append({"pos": _guest.position, "r": 2.2, "text": t, "go": take})
	var id := Calc.next()
	if _sign.visible and id != "": out.append({"pos": _sign.position, "r": 2.4, "text": "Sparziel: %s ansehen" % Farm.LIST[id].name, "go": look})
	return out

## Am Sparziel: der Shop geht genau an der richtigen Stelle auf
func look() -> void:
	var id := Calc.next()
	g.open_panel("shop")
	if id != "" and g.panels.page == "shop": g.panels.jump_to(id)

func arrive(k: String) -> void:
	kind = k
	_walk = 0.0
	_going = false
	_rev = Bau.rev
	_path = way(FROM, PLACE)
	if _guest: _guest.queue_free()
	if k == "kunde":
		var who: Array = Looks.CHARS[[1, 3, 4, 2, 5, 6][(nr / ORDER.size()) % 6]]
		var f := Figure.new()
		f.dress(who[3])
		f.pose = "run"
		f.speed = 5.0
		_guest = f
		_who = who[0]
	else:
		_guest = Node3D.new()
		var m: MeshInstance3D = Kuh.new() if k == "kuh" else MeshInstance3D.new()
		if k == "kuh": m.baue(20, 1)                       # die braune vom Nachbarn
		else: m.mesh = Tiere.maus("post", 1.0, 2.4)
		_guest.add_child(m)
		_who = "Nachbars Kuh" if k == "kuh" else "Postmaus"
		if k == "post":
			m.scale = Vector3.ONE * 1.6 * Looks.MAUS
			var box := MeshInstance3D.new()
			box.mesh = Models.mesh("paket")
			box.position = Vector3(0, 1.5, -0.1)
			_guest.add_child(box)
	add_child(_guest)
	_tag.text = {"post": "POST!", "kunde": "KUNDSCHAFT!", "kuh": "BESUCH!"}[k]

## Besuch angesprochen
func take() -> void:
	if kind == "" or _going: return
	var v := serve(kind)
	if v <= 0.0:
		g.hud.talk(_who, "Ich hätte gern %s Käse aus deinem Lager. Lass dir Zeit, ich hab Urlaub." % Economy.fmt(order()))
		g.sfx.play("fieps")
		return
	var p := _guest.position + Vector3.UP * 2.4
	g.burst(p, Color("ffe26b"), 18)
	match kind:
		"post":
			g.pop("+%s Taler" % Economy.fmt(v), p, Color("ffe26b"), 1.2)
			g.sfx.play("cash")
			if Profile.stats.get("postkarte", 0.0) == 0.0 and Calc.next() != "":
				Profile.stats["postkarte"] = 1.0
				postcard()
			else: g.hud.talk(_who, NOTES[(nr / ORDER.size()) % NOTES.size()])
		"kunde":
			g.pop("+%s Taler" % Economy.fmt(v), p, Color("ffe26b"), 1.2)
			g.sfx.play("cash")
			g.quest("sold", order())
			g.hud.talk(_who, THANKS.pick_random())
		"kuh":
			g.pop("+%s L in den Kessel" % Economy.fmt(v), p, Color.WHITE, 1.2)
			g.sfx.play("moo")
			g.sfx.play("milch", 2.0)
			_guest.get_child(0).gemolken(true)
			_guest.get_child(0)._froh = 3.0
			g.hud.talk(_who, MUHS.pick_random())
	nr += 1
	_going = true

func _process(dt: float) -> void:
	_t += dt
	var on: bool = not g.in_round() and g.state != g.St.END
	visible = on
	_card_t += dt
	if not on or g.bot: return
	_board_tick()
	if g.state != g.St.WALK or Farm.sold < 1.0: return
	if kind == "":
		wait_in -= dt
		if wait_in <= 0.0 and g.empire.scene_t <= 0.0: arrive(ORDER[nr % ORDER.size()])
		return
	if _rev != Bau.rev: _reroute()
	var before := _walk
	_walk = clampf(_walk + (-dt if _going else dt) * STEP / _length(), 0.0, 1.0)
	if _going and _walk <= 0.0:
		_guest.queue_free()
		_guest = null
		_tag.visible = false
		kind = ""
		wait_in = PAUSE
		return
	var at := _along(_walk)
	var here := _walk >= 1.0
	_guest.position = g.track.world(-at.y, at.x) + Vector3.UP * (0.0 if here or kind != "post" else 0.05)
	var turn := PI if kind == "kuh" else 0.0             # die Kuh schaut im Modell nach +z
	if here:
		var to: Vector3 = g.walker.position - _guest.position
		_guest.rotation.y = lerp_angle(_guest.rotation.y, 1.9, minf(dt * 4.0, 1.0)) if kind == "kuh" else lerp_angle(_guest.rotation.y, atan2(-to.x, -to.z), minf(dt * 6.0, 1.0))
		if kind == "kunde": _guest.pose = "wave"
		elif kind == "post": _guest.position.y += maxf(sin(_t * 5.0), 0.0) * 0.18
	else:
		var to := (_along(maxf(_walk - 0.02, 0.0)) - at if _going else _along(minf(_walk + 0.02, 1.0)) - at)
		if to.length() > 0.01: _guest.rotation.y = lerp_angle(_guest.rotation.y - turn, atan2(-to.x, -to.y), minf(dt * 9.0, 1.0) if before > 0.0 else 1.0) + turn
		if kind == "kunde": _guest.pose = "run"
	if kind == "kuh":                               # Beine laufen im Shader mit dem Weg, den Rest fühlt sie selbst
		var k: Kuh = _guest.get_child(0)
		k.m.set_shader_parameter("gang", 0.0 if here else 1.0)
		k.lebe(dt, g.hero.global_position, g.cam.global_position)
		if k.herz and g._leben: g._leben.steig(k.global_transform * Vector3(0.4, 2.1, 1.7))
		k.herz = false
	elif kind == "post":                            # Paket federt auf den Pfoten
		_guest.get_child(0).mesh = Tiere.maus("post", 0.0 if here else 1.0, 2.4)
		_guest.get_child(1).position.y = 0.0 if here else absf(sin((_guest.position.x + _guest.position.z) * 2.4 - 0.5)) * 0.26
	_tag.visible = here and not _going
	_tag.scale = Vector3.ONE * g.hand._fit(_guest.position + Vector3.UP * 3.0)
	_tag.position = _guest.position + Vector3.UP * (3.1 + 0.12 * sin(_t * 4.0))
	if here and before < 1.0:
		g.sfx.play({"post": "fieps", "kunde": "klopf", "kuh": "moo"}[kind], 0.0)
		if g.hud._talk_t <= 0.0:
			g.hud.talk(_who, {"post": "Post für dich! Kein Stress, ich warte.", "kunde": ASKS[(nr / ORDER.size()) % ASKS.size()] % Economy.fmt(order()), "kuh": "Muuuh? (Ist hier noch ein Eimer frei?)"}[kind])

# --- Käufe zeigen sich ------------------------------------------------------

## Nach dem Shop: An Kuh, Kessel und Rampe steht kurz, was jetzt besser ist
func cheer() -> void:
	var n := 0
	for id: String in Farm.LIST:
		if Farm.level(id) <= int(_had.get(id, 0)) or id in Farm.AUTO: continue
		var spot: String = SHOW.get(id, "ramp")
		n += 1
		var t: String = "BAUHAMMER!" if id == "hammer" else Farm.effect(id).split("  >  ")[0] + "!"
		var go := func() -> void:
			if g.state != g.St.WALK: return
			var p: Vector3 = g.hand.pos(spot, 1.7) if spot != "" else g.walker.position + Vector3.UP * 2.4
			g.pop(t, p, Color("8dff9a"), 0.7)
			g.burst(p - Vector3.UP, Color("ffe26b"), 16)
			g.sfx.play("gate", -4.0, 0.9 + 0.1 * n)
		create_tween().tween_callback(go).set_delay(0.15 + 0.6 * (n - 1))
		if n >= 5: break
	_had = Farm.lv.duplicate()

# --- Sparziel-Schild ---------------------------------------------------------

func _board() -> void:
	_sign = Node3D.new()
	_sign.scale = Vector3.ONE * 0.8
	add_child(_sign)
	var m := MeshInstance3D.new()
	m.mesh = Meshes.snowy("bauschild", 2.6)
	_sign.add_child(m)
	_fill = MeshInstance3D.new()
	_fill.mesh = Meshes.merge([[Meshes.box(1.0, 0.22, 0.04), Meshes.at(0.5, 0, 0), Color("5fdc62")]])
	_fill.position = Vector3(-1.31, 1.32, 0.1)
	_sign.add_child(_fill)
	_sign_text = _text(0.0056, Color.WHITE, _sign)
	_sign_text.position = Vector3(0, 2.1, 0.08)
	_sign_sum = _text(0.0038, Color.WHITE, _sign)
	_sign_sum.position = Vector3(0, 1.32, 0.14)
	_board_tick()

func _text(px: float, col: Color, to: Node3D = self) -> Label3D:
	var l := Label3D.new()
	l.font_size = 64
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 16
	l.outline_modulate = Color(0.1, 0.08, 0.05)
	to.add_child(l)
	return l

## Neben dem Shop, eine Schrittlänge vor der Theke. Steht dort etwas, rückt das Schild an die nächste freie Ecke.
static func board() -> Transform3D:
	var shop := Bau.xf({"x": Bau.SHOP[0], "z": Bau.SHOP[1], "r": Bau.SHOP[2]})
	var sz: Vector2 = Bau.SHOP[3]
	for at: Vector2 in [Vector2(1.7, 0.2), Vector2(-1.7, 0.2), Vector2(1.7, -1.6), Vector2(-1.7, -1.6), Vector2(1.7, -3.4), Vector2(-1.7, -3.4)]:
		var p := shop * Vector3(signf(at.x) * (sz.x * 0.5 + absf(at.x)), 0, -sz.y * 0.5 - at.y)
		var q := Bau.corners(Vector2(3.0, 0.9), p.x, p.z, Bau.SHOP[2])
		if not Bau.items.any(func(i: Dictionary) -> bool: return Bau.shown(i) and i.k != "weg" and Bau.hit(q, Bau.corners(Bau.size(i.k, i.get("s", "")), i.x, i.z, i.r))):
			return Transform3D(shop.basis * Basis(Vector3.UP, PI), p)
	return Transform3D(Basis.IDENTITY, Vector3.INF)        # ringsum zugebaut: kein Platz für ein Schild

func _board_tick() -> void:
	var id := Calc.next()
	if _sign_rev != Bau.rev:
		_sign_rev = Bau.rev
		var t := board()
		_sign_fits = t.origin.is_finite()
		if _sign_fits: _sign.transform = Handwork.ground(g.track, t) * Transform3D(Basis.from_scale(Vector3.ONE * 0.8))
	_sign.visible = id != "" and Farm.sold >= 1.0 and _sign_fits
	if not _sign.visible: return
	var why := Farm.why(id)                    # erst verdienen, dann sparen
	var k := clampf(Farm.bank / Farm.cost(id), 0.0, 1.0)
	if why != "": k = Farm.NEED.keys().reduce(func(a: float, t: String) -> float: return a + minf(float(Farm.effort(t)) / Farm.NEED[t], 1.0), 0.0) / Farm.NEED.size()
	_sign_text.text = ("JETZT KAUFEN:\n" if k >= 1.0 and why == "" else "SPARZIEL:\n") + Farm.LIST[id].name.to_upper()
	_sign_sum.text = why if why != "" else "%s / %s Taler" % [Economy.fmt(Farm.bank), Economy.fmt(Farm.cost(id))]
	_fill.scale.x = maxf(2.62 * k, 0.01)
	_fit(_sign_text, 0.0056)
	_fit(_sign_sum, 0.0038)

## Lange Namen kleiner schreiben, damit nichts übers Brett ragt
static func _fit(l: Label3D, px: float) -> void: l.pixel_size = minf(px, 2.45 / maxf(_wide(l), 1.0))

static func _wide(l: Label3D) -> float:
	var t := ThemeDB.get_project_theme()
	return (t.default_font if t and t.default_font else ThemeDB.fallback_font).get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x

# --- Wiederkommen -----------------------------------------------------------

func welcome(away: float) -> void:
	var milk := breakfast(away)
	if milk <= 0.0: return
	var id := Calc.next()
	var rest := Farm.cost(id) - Farm.bank
	var goal := "%s: %s!" % [Farm.LIST[id].name, Farm.why(id)] if Farm.why(id) != "" else "%s: noch %s Taler!" % [Farm.LIST[id].name, Economy.fmt(rest)] if rest > 0.0 else "Und das Geld für %s hast du auch schon!" % Calc.thing(id)
	g.hud.talk("Oma Resi", "Da bist du ja! Ich hab schon mal gemolken, %s Liter sind im Kessel. %s" % [Economy.fmt(milk), goal])

# --- Postkarte --------------------------------------------------------------

## Einmal im Spiel: So sieht es hier später aus. Jede Taste schließt sie.
func postcard() -> void:
	_card = ColorRect.new()
	_card.color = Color(0.03, 0.02, 0.06, 0.6)
	g.hud.add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(mid)
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Hud.style(Color("fff6e0"), 16))
	mid.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var pic := TextureRect.new()
	pic.texture = load("res://bilder/zukunft.jpg")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var h := minf(g.hud._root.size.y - 220.0, 414.0)
	pic.custom_minimum_size = Vector2(h * 16.0 / 9.0, h)
	v.add_child(pic)
	v.add_child(Hud.text("Grüße aus der Zukunft!", 32, Color("c8323e")))
	v.add_child(Hud.text("So sieht dein Hof später aus. Halt durch, der Rücken wird wieder.\nDein Ich von morgen", 19, Color("3a2412")))
	v.add_child(Hud.text("Tippen: weiter" if g.hud.is_touch else "Beliebige Taste: zurück an den Eimer", 15, Color("8a6a4a")))
	_card_t = 0.0
	g.walker.active = false
	g.sfx.play("geheim", 2.0)
	p.resized.connect(func() -> void: p.pivot_offset = p.size / 2)
	p.scale = Vector2.ONE * 0.3
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _input(e: InputEvent) -> void:
	if _card == null: return
	if not (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton or e is InputEventScreenTouch): return
	get_viewport().set_input_as_handled()
	if e.pressed and _card_t > 0.8:
		_card.queue_free()
		_card = null
		g.walker.active = true
