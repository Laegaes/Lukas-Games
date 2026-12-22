class_name Roulette
extends Node3D
## Käsino Royale: Der verkaufte Laib ist die Kugel. Faires Rad mit 37 Feldern, Einsatz sind nur Taler der laufenden Runde.

signal paid(delta: float, jackpot: bool)
signal closed
signal placed            # Der Einsatz liegt: jetzt speichern
signal sound(id: String, pitch: float)

const ORDER := [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const RED := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
## id: [Name, Auszahlung inkl. Einsatz, Felder, Farbe]
const BETS := {
	"rot": ["Rot", 2, 18, "c8322a"], "schwarz": ["Schwarz", 2, 18, "2a2a32"],
	"d1": ["1 bis 12", 3, 12, "2f6fb0"], "d2": ["13 bis 24", 3, 12, "2f6fb0"], "d3": ["25 bis 36", 3, 12, "2f6fb0"],
	"null": ["Käse-Null", 36, 1, "2f9a4a"]}
const MAX_SPINS := 3
const FROM := 25              # verkaufte Käse: Wer eben erst E gelernt hat, soll damit nicht seinen ersten Lohn verspielen
const DUR := 6.5
const PLACE := Vector3(0, 420, 650)

var ui: Control
var spinning := false
var pad := false              # zuletzt kam die Eingabe vom Gamepad
var result := -1
var bet := ""
var stake := 0.0
var spins := 0
var won := false
var ball_r := 1.0
var ball_pos := Vector3.ZERO
var ball_dir := Vector3.FORWARD
var t := 0.0
var _rotor := Node3D.new()
var _ball := MeshInstance3D.new()
var _title: Label
var _info: Label
var _btns: GridContainer
var _again: HBoxContainer
var _tick := 0
var _pay: Button
var _panel: PanelContainer
var _from := Vector3.ZERO

static func wins(b: String, n: int) -> bool:
	match b:
		"rot": return n in RED
		"schwarz": return n > 0 and not n in RED
		"d1": return n >= 1 and n <= 12
		"d2": return n >= 13 and n <= 24
		"d3": return n >= 25
		"null": return n == 0
	return false

static func payout(b: String, n: int, st: float) -> float:
	return st * BETS[b][1] if wins(b, n) else 0.0

static func _lathe(prof: Array, seg: int) -> ArrayMesh:      # prof: [Radius, Höhe, Farbe] von außen nach innen
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size() - 1:
		for j in seg:
			var q: Array = []
			for e in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = e[1] * TAU / seg
				q.append(Vector3(cos(a) * prof[e[0]][0], prof[e[0]][1], sin(a) * prof[e[0]][0]))
			var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
			if n.y < 0.0: n = -n
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_color(prof[i][2] if j % 2 else (prof[i][2] as Color).darkened(0.07))
				st.set_normal(n)
				st.add_vertex(q[k])
	var m: ShaderMaterial = Meshes.mat()
	st.set_material(m)
	return st.commit()

static func open_yet() -> bool: return Farm.sold >= FROM

func _ready() -> void:
	position = PLACE
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var bowl := MeshInstance3D.new()
	bowl.mesh = _lathe([[60.0, -0.4, Color("7a1f34")], [16.5, -0.4, Color("4a2a18")], [15.6, 4.0, Color("ffc93a")], [15.0, 4.0, Color("9a5a2c")], [12.6, 1.9, Color("b8713a")], [10.4, 0.9, Color("8a4e26")], [9.6, 0.4, Color("ffc93a")], [9.4, 0.3, Color("4a2a18")], [0.1, 0.0, Color("4a2a18")]], 74)
	add_child(bowl)
	var lamps: Array = []
	for i in 36:
		var a := i * TAU / 36
		lamps.append([Meshes.ball(0.3, 8), Meshes.at(cos(a) * 15.3, 4.25, sin(a) * 15.3), Color(1.0, 0.85, 0.35, 0.5) if i % 2 else Color(1.0, 0.35, 0.55, 0.5)])
	var lm := MeshInstance3D.new()
	lm.mesh = Meshes.merge(lamps)
	add_child(lm)
	add_child(_rotor)
	var parts: Array = []
	for i in 37:
		var n: int = ORDER[i]
		var a := i * TAU / 37
		var c := Color("2f9a4a") if n == 0 else (Color("c8322a") if n in RED else Color("26262e"))
		var b := Basis(Vector3.UP, -a)
		parts.append([Meshes.box(3.4, 0.3, 1.36), Transform3D(b, b * Vector3(7.6, 0.3, 0)), c])
		var b2 := Basis(Vector3.UP, -a - TAU / 74)
		parts.append([Meshes.box(2.6, 0.7, 0.1), Transform3D(b2, b2 * Vector3(7.2, 0.6, 0)), Color("ffd25a")])
		var l := Label3D.new()
		l.text = str(n)
		l.font_size = 72
		l.outline_size = 0
		l.pixel_size = 0.011
		l.transform = Transform3D(b * Basis(Vector3.UP, -PI / 2) * Basis(Vector3.RIGHT, -PI / 2), b * Vector3(8.75, 0.47, 0))
		_rotor.add_child(l)
	parts.append([Meshes.cyl(5.9, 1.2, 1.7, 24), Meshes.at(0, 1.0, 0), Color("c98d3a")])
	parts.append([Meshes.cyl(0.35, 0.35, 2.6, 10), Meshes.at(0, 2.6, 0), Color("ffd25a")])
	for i in 4:
		parts.append([Meshes.ball(0.4, 8), Meshes.at(cos(i * PI / 2) * 1.7, 3.2, sin(i * PI / 2) * 1.7), Color("ffd25a")])
		parts.append([Meshes.box(1.7, 0.2, 0.2), Meshes.xf(Vector3(cos(i * PI / 2) * 0.85, 3.2, sin(i * PI / 2) * 0.85), Vector3(0, i * 90, 0)), Color("ffd25a")])
	var rm := MeshInstance3D.new()
	rm.mesh = Meshes.merge(parts)
	_rotor.add_child(rm)
	add_child(_ball)
	var sign_ := Label3D.new()
	sign_.text = "KÄSINO ROYALE"
	sign_.font_size = 160
	sign_.pixel_size = 0.03
	sign_.outline_size = 40
	sign_.modulate = Color("ffd83d")
	sign_.outline_modulate = Color("5a1020")
	sign_.position = Vector3(0, 3.2, -21)
	add_child(sign_)
	_build_ui()
	visible = false

func _build_ui() -> void:
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	_panel = p
	p.add_theme_stylebox_override("panel", Hud.style(Color(0.13, 0.05, 0.09, 0.92), 18))
	ui.add_child(p)
	p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	p.offset_left = -430
	p.offset_right = 430
	p.offset_top = -236
	p.offset_bottom = -14
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	_title = Hud.text("", 27, Color("ffe26b"))
	v.add_child(_title)
	_info = Hud.text("", 17, Color("e8dbe0"))
	v.add_child(_info)
	_btns = GridContainer.new()
	_btns.columns = 6
	_btns.add_theme_constant_override("h_separation", 8)
	v.add_child(_btns)
	for id: String in BETS:
		var d: Array = BETS[id]
		var b := Hud.button("%s\nx%d\n%s %%" % [d[0], d[1], ("%.1f" % (d[2] * 100.0 / 37.0)).replace(".", ",")], 17, Vector2(128, 84), Color(d[3]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(place.bind(id))
		_btns.add_child(b)
	_again = HBoxContainer.new()
	_again.add_theme_constant_override("separation", 10)
	v.add_child(_again)
	_pay = Hud.button("Auszahlen", 21, Vector2(0, 46), Color("3f8f46"))
	_pay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pay.pressed.connect(leave)
	_again.add_child(_pay)
	ui.visible = false

func open(value: float, mesh: Mesh, mat: Material) -> void:
	stake = value
	spins = 0
	result = -1
	won = false
	_ball.mesh = mesh
	_ball.material_override = mat
	visible = true
	ui.visible = true
	t = 0.0
	_ask("Alles auf eine Farbe?", "Einsatz: %s Taler. Gewonnen = Wert mal x. Verloren = Käse weg. Auf Dauer gewinnt das Haus." % Economy.fmt(stake))
	_move(0.0)

func _ask(a: String, b: String) -> void:
	_title.text = a
	_info.text = b
	_btns.visible = stake > 0.0 and spins < MAX_SPINS
	_again.visible = true
	_panel.offset_top = -236 if _btns.visible else -150
	if pad: _focus.call_deferred()
	_pay.text = "Mitnehmen: %s Taler" % Economy.fmt(stake) if stake > 0.0 else "Zurück zur Alm"

func place(id: String, forced := -1) -> void:
	if spinning or stake <= 0.0 or spins >= MAX_SPINS:
		return
	bet = id
	spins += 1
	result = randi() % 37 if forced < 0 else forced
	spinning = true
	Farm.bet = payout(bet, result, stake) - stake      # Das Ergebnis steht fest. Wer jetzt das Fenster schließt, findet es im Spielstand
	placed.emit()
	_from = ball_pos
	won = false
	t = 0.0
	_tick = 0
	_btns.visible = false
	_again.visible = false
	_panel.offset_top = -112
	_title.text = "%s Taler auf %s!" % [Economy.fmt(stake), BETS[id][0]]
	_info.text = "Festhalten ..."
	sound.emit("whoosh", 0.8)
	sound.emit("juhu", 1.0)

func leave() -> void:
	if spinning:
		return
	visible = false
	ui.visible = false
	closed.emit()

func _settle() -> void:
	spinning = false
	Farm.bet = 0.0
	var back := payout(bet, result, stake)
	won = back > 0.0
	var col := "Käse-Null" if result == 0 else ("Rot" if result in RED else "Schwarz")
	paid.emit(back - stake, won and bet == "null")
	stake = back
	if won:
		sound.emit("fanfare", 1.0)
		sound.emit("cash", 1.0)
		var more := " Noch %d Mal möglich." % (MAX_SPINS - spins) if spins < MAX_SPINS else " Mehr erlaubt der Wirt nicht."
		_ask("%d %s: GEWONNEN!" % [result, col], "Dein Käse ist jetzt %s Taler wert.%s" % [Economy.fmt(stake), more])
	else:
		sound.emit("schrei", 1.0)
		_ask("%d %s. Leider verloren." % [result, col], ["Die Mäuse-Mafia dankt herzlich.", "Der Käse ist jetzt Eigentum des Hauses.", "Oma Resi hat dich gewarnt."].pick_random())

func _move(dt: float) -> void:
	_rotor.rotation.y += dt * (0.9 if spinning else 0.35)
	var old := ball_pos
	var u := clampf(t / DUR, 0.0, 1.0)
	var rad := 13.6
	var a := -t * 0.3 + PI / 2
	var hop := 0.0
	if result >= 0:
		var goal := -ORDER.find(result) * TAU / 37.0      # Winkel des Fachs im Rad
		a = _rotor.rotation.y + goal + TAU * 4.0 * pow(1.0 - u, 2.0)
		rad = lerpf(13.6, 7.3, smoothstep(0.5, 0.86, u))
		if u > 0.62 and u < 1.0:
			hop = absf(sin((u - 0.62) * 38.0)) * 1.7 * (1.0 - u) / 0.38
	var y := 0.0
	if rad > 12.6: y = remap(rad, 12.6, 15.0, 1.9, 4.0)
	elif rad > 10.4: y = remap(rad, 10.4, 12.6, 0.9, 1.9)
	else: y = remap(rad, 7.3, 10.4, 0.45, 0.9)
	ball_r = 0.8
	ball_pos = PLACE + Vector3(cos(a) * rad, y + ball_r + hop, -sin(a) * rad)
	if spinning: ball_pos = _from.lerp(ball_pos, smoothstep(0.0, 0.7, t))
	var d := ball_pos - old
	d.y = 0.0
	if d.length() > 0.02 and d.length() < 6.0: ball_dir = d.normalized()
	elif d.length() < 0.001 or ball_dir == Vector3.ZERO: ball_dir = Vector3(-sin(a), 0, -cos(a))
	var side := ball_dir.cross(Vector3.UP).normalized()
	var roll := -t * lerpf(26.0, 0.0, smoothstep(0.3, 1.0, u)) if spinning else 0.0
	_ball.global_transform = Transform3D(Basis(side, Vector3.UP, -ball_dir) * Basis(Vector3.RIGHT, roll).scaled(Vector3.ONE * ball_r), ball_pos)

func _focus() -> void:          # nur mit Gamepad, sonst löst die Leertaste einen Einsatz aus
	for b: Button in _btns.get_children() + [_pay]: b.focus_mode = Control.FOCUS_ALL
	(_btns.get_child(0) if _btns.visible else _pay).grab_focus()

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and e.pressed:
		if not pad and visible and not spinning:      # der erste Druck wählt nur aus, setzt aber noch nichts
			_focus()
			if e.button_index == JOY_BUTTON_A: get_viewport().set_input_as_handled()
		pad = true
	elif e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventKey:
		if pad:
			for b: Button in _btns.get_children() + [_pay]: b.focus_mode = Control.FOCUS_NONE
		pad = false

func _process(dt: float) -> void:
	if not visible:
		return
	t += dt
	_move(dt)
	if spinning:
		var k := int(26.0 * (1.0 - pow(1.0 - clampf(t / DUR, 0, 1), 2.0)))
		if k != _tick:
			_tick = k
			sound.emit("thud", 1.6)
		if t >= DUR + 0.5:
			_settle()
