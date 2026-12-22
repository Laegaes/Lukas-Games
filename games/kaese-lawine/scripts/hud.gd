class_name Hud
extends CanvasLayer
## Anzeige und Laden, komplett im Code gebaut.

signal jump
signal to_alm
signal use
signal dress
signal friends
signal shop
signal bau
signal feats
signal options
signal go                     # Käse anschieben, wenn der Zeiger stimmt

const COL := 372.0            # so breit ist die linke Spalte samt Rand

## Knopf, der auf jeden Finger sofort reagiert, auch wenn ein zweiter schon lenkt
class Tap extends Button:
	signal hit
	var held := false
	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		visibility_changed.connect(func() -> void: held = false)
	func _gui_input(e: InputEvent) -> void:
		var mouse: bool = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION
		if e is InputEventScreenTouch or mouse:
			held = e.pressed
			if e.pressed: hit.emit()

## Zeigt den Daumen-Steuerknüppel
class Stick extends Control:
	var tilt := Vector2.ZERO
	func _draw() -> void:
		draw_circle(size / 2, 62, Color(0, 0, 0, 0.25), true, -1, true)
		draw_arc(size / 2, 62, 0, TAU, 48, Color(1, 1, 1, 0.5), 3, true)
		draw_circle(size / 2 + tilt * 40.0, 27, Color(1, 1, 1, 0.55), true, -1, true)

## Pfeil am Rand, wenn das Ziel nicht im Bild ist
class Pointer extends Control:
	func _draw() -> void:
		var v := PackedVector2Array([Vector2(26, 0), Vector2(-16, -20), Vector2(-8, 0), Vector2(-16, 20)])
		draw_colored_polygon(v, Color("ffd21e"))
		v.append(v[0])
		draw_polyline(v, Color("2b2430"), 4, true)

var is_touch := false
var debug: Label
var _root: Control
var _money: Label
var _time: Label
var _speed: Label
var _combo: Label
var _hint: Label
var _msg: Label
var _msg2: Label
var _hp: ProgressBar
var _prog: ProgressBar
var _bar: Control
var _needle: ColorRect
var _shop_btn: Button
var _bau_btn: Button          # erst mit dem Bauhammer
var _bau_badge: Label
var _goal: Label
var _goal_bar: ProgressBar
var _jump: Tap
var _go: Tap
var _drop: Tap
var _stick: Stick
var _ptr: Pointer
var _down: Icon
var _mid: VBoxContainer       # Aufgabe und Meldungen untereinander
var _goal_box: PanelContainer
var _toast_box: PanelContainer
var _rate: Label
var _chips := {}              # Eimer, Kessel, Rohkäse ...: nur sichtbar, was gerade zählt
var _chip_row: HFlowContainer
var _auto: HBoxContainer      # Kette der Maschinen, vorher der Weg zum Bauhammer
var _auto_text: Label
var _pips: Array = []
var _load: ProgressBar
var _load_text: Label
var _goal_text: Label
var _jam: Label
var _shown := 0.0             # Kontostand läuft sichtbar hoch
var _badge: Label
var _help: Label
var _title_name: Label
var _title: Control
var _talk: PanelContainer
var _talk_who: Label
var _talk_text: Label
var _talk_t := 0.0
var _prompt: Tap
var _toast: Label
var _toasts: Array = []
var _toast_t := 0.0
var _menu: HBoxContainer
var _white: ColorRect
var _state := 4
var _quests: Label
var _mates: Label
var _ride: Label
var _bank: Label
var _panel: PanelContainer

func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_money = _label(40, Color("ffe26b"), Control.PRESET_TOP_LEFT, Rect2(24, 14, 400, 50))
	_time = _label(32, Color.WHITE, Control.PRESET_CENTER_TOP, Rect2(-150, 10, 300, 56), true)
	_combo = _label(34, Color("ffb347"), Control.PRESET_CENTER_TOP, Rect2(-250, 92, 500, 46), true)
	_msg = _label(48, Color.WHITE, Control.PRESET_CENTER, Rect2(-450, -170, 900, 60), true)
	_msg2 = _label(66, Color("ffe26b"), Control.PRESET_CENTER, Rect2(-450, -112, 900, 84), true)
	_hint = _label(22, Color.WHITE, Control.PRESET_CENTER_BOTTOM, Rect2(-290, -48, 580, 32), true)
	_speed = _label(34, Color.WHITE, Control.PRESET_BOTTOM_LEFT, Rect2(24, -96, 170, 44))
	debug = _label(15, Color("d0ffd0"), Control.PRESET_TOP_LEFT, Rect2(26, 150, 330, 160))
	debug.visible = false
	_hp = _bar_node(Color("8be36b"), Control.PRESET_BOTTOM_LEFT, Rect2(24, -48, 200, 26))
	_prog = _bar_node(Color("ffe26b"), Control.PRESET_CENTER_TOP, Rect2(-150, 72, 300, 10))
	_bar = Control.new()
	_place(_bar, Control.PRESET_CENTER_BOTTOM, Rect2(-200, -110, 400, 34))
	for seg in [[0.0, 1.0, Color(0, 0, 0, 0.55)], [0.55, 0.33, Color("e8b53a")], [0.88, 0.12, Color("5fdc62")]]:
		var c := ColorRect.new()
		c.color = seg[2]
		c.position = Vector2(400 * seg[0], 0)
		c.size = Vector2(400 * seg[1], 34)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bar.add_child(c)
	_needle = ColorRect.new()
	_needle.size = Vector2(8, 50)
	_needle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(_needle)
	var heil := text("Käse heil", 15, Color("16301a"))
	heil.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp.add_child(heil)
	heil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_jump = _tap("HÜPFEN", 24, Color(0.1, 0.1, 0.15, 0.6), Control.PRESET_BOTTOM_RIGHT, Rect2(-166, -146, 150, 130))
	_jump.hit.connect(func() -> void: jump.emit())
	_go = _tap("LOS!", 38, Color("3f8f46"), Control.PRESET_CENTER_BOTTOM, Rect2(-130, -212, 260, 82))
	_go.hit.connect(func() -> void: go.emit())
	_drop = _tap("", 18, Color("b0601a"), Control.PRESET_BOTTOM_RIGHT, Rect2(-204, -82, 188, 66))
	_drop.hit.connect(func() -> void: use.emit())
	_extra()
	if DisplayServer.is_touchscreen_available():
		set_touch()

func set_touch() -> void:
	if is_touch: return
	is_touch = true
	Guide.touch = true
	get_window().content_scale_factor = 1.2          # Handys sind klein: alles größer
	_help.text = "Links ziehen: laufen   ·   Rechts ziehen: umsehen\nKnöpfe: hüpfen und benutzen"
	_drop.offset_top = -222
	_drop.offset_bottom = -156
	_captions()

func _tap(t: String, size: int, col: Color, preset: int, r: Rect2) -> Tap:
	var b := Tap.new()
	b.text = t
	b.visible = false
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", style(col))
	b.add_theme_stylebox_override("hover", style(col.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", style(col.lightened(0.25)))
	b.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_place(b, preset, r)
	return b

static func text(t: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(t: String, size: int, minimum: Vector2, col: Color) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = minimum
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.5))
	b.add_theme_stylebox_override("normal", style(col, 8))
	b.add_theme_stylebox_override("hover", style(col.lightened(0.15), 8))
	b.add_theme_stylebox_override("pressed", style(col.darkened(0.2), 8))
	b.add_theme_stylebox_override("disabled", style(Color(0.2, 0.2, 0.24, 0.7), 8))
	return b

static func style(c: Color, margin := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(10)
	s.set_content_margin_all(margin)
	if margin == 12:
		s.content_margin_top = 0
		s.content_margin_bottom = 0
	return s

func _place(c: Control, preset: int, r: Rect2) -> void:
	_root.add_child(c)
	c.set_anchors_preset(preset)
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y

func _label(size: int, col: Color, preset: int, r: Rect2, center := false) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.09, 0.06, 0.9))
	l.add_theme_constant_override("outline_size", maxi(size / 5, 9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(l, preset, r)
	return l

func _bar_node(col: Color, preset: int, r: Rect2) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = 1.0
	p.step = 0.0
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("background", style(Color(0, 0, 0, 0.5)))
	p.add_theme_stylebox_override("fill", style(col))
	_place(p, preset, r)
	return p

func hint(t: String) -> void:
	_hint.text = t

func message(a: String, b := "") -> void:
	_msg.text = a
	_msg2.text = b

func _extra() -> void:
	_ride = _label(27, Color.WHITE, Control.PRESET_CENTER_TOP, Rect2(-450, 138, 900, 72), true)
	_title = Control.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_title, Control.PRESET_FULL_RECT, Rect2())
	_title_name = _label(88, Color("ffd83d"), Control.PRESET_CENTER_TOP, Rect2(-500, 86, 1000, 110), true)
	_title_name.text = "KÄSE-LAWINE"
	_title_name.add_theme_constant_override("outline_size", 26)
	var b := _label(24, Color.WHITE, Control.PRESET_CENTER_TOP, Rect2(-500, 196, 1000, 34), true)
	b.text = "Eine Kuh. Ein Eimer. Ein Ziel: 1 Million Käse loswerden."
	_help = _label(19, Color.WHITE, Control.PRESET_CENTER_BOTTOM, Rect2(-500, -66, 1000, 56), true)
	_help.text = "WASD laufen  ·  Maus ziehen: umsehen  ·  UMSCHALT rennen  ·  E benutzen\nLEERTASTE springen  ·  C Bauchrutscher  ·  ESC Einstellungen"
	for l: Label in [_title_name, b, _help]:
		l.reparent(_title)
	_menu = HBoxContainer.new()
	_menu.add_theme_constant_override("separation", 8)
	_place(_menu, Control.PRESET_TOP_RIGHT, Rect2(-592, 12, 580, 70))
	_menu.alignment = BoxContainer.ALIGNMENT_END
	for m in [["BAUEN", "H", "hammer", bau], ["SHOP", "B", "shop", shop], ["Kleidung", "K", "shirt", dress], ["Erfolge", "J", "trophy", feats], ["Freunde", "F", "friends", friends], ["Optionen", "ESC", "gear", options]]:
		var bt := button("", 15, Vector2(90, 70), Color("d98a1e") if m[2] == "shop" else Color("2f6fb0") if m[2] == "hammer" else Color(0.1, 0.1, 0.15, 0.7))
		bt.set_meta("cap", [m[0], m[1]])
		bt.pressed.connect(func() -> void: m[3].emit())
		var ic := Icon.make(m[2], 36)
		ic.position = Vector2(27, 6)
		bt.add_child(ic)
		var l := text("", 14, Color.WHITE)
		l.name = "cap"
		bt.add_child(l)
		l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		l.offset_top = -25
		l.offset_bottom = -3
		_menu.add_child(bt)
		if m[2] == "shop": _shop_btn = bt
		elif m[2] == "hammer": _bau_btn = bt
	_captions()
	_badge = _mark(_shop_btn)
	_bau_badge = _mark(_bau_btn)
	_down = Icon.make("down", 40)
	_root.add_child(_down)
	_prompt = _tap("", 23, Color("3f8f46"), Control.PRESET_CENTER_BOTTOM, Rect2(-240, -256, 480, 64))
	_prompt.hit.connect(func() -> void: use.emit())
	_stick = Stick.new()
	_stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_stick, Control.PRESET_BOTTOM_LEFT, Rect2(24, -152, 134, 134))
	_ptr = Pointer.new()
	_ptr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ptr)
	_side()
	_mid = VBoxContainer.new()
	_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mid.add_theme_constant_override("separation", 8)
	_root.add_child(_mid)
	_goal_box = _pill(Color(0.1, 0.08, 0.05, 0.72))
	_goal = _goal_box.get_child(0)
	_goal.add_theme_font_size_override("font_size", 22)
	_goal.add_theme_color_override("font_color", Color("ffe98a"))
	_toast_box = _pill(Color(0.05, 0.2, 0.1, 0.8))
	_toast = _toast_box.get_child(0)
	_toast.add_theme_color_override("font_color", Color("a8ffb8"))
	_mates = _label(18, Color("9fe8ff"), Control.PRESET_TOP_RIGHT, Rect2(-262, 92, 250, 170))
	_mates.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_talk = PanelContainer.new()
	_talk.add_theme_stylebox_override("panel", style(Color(0.1, 0.09, 0.12, 0.88), 16))
	_talk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk.visible = false
	_place(_talk, Control.PRESET_CENTER_BOTTOM, Rect2(-330, -178, 660, 104))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talk.add_child(v)
	_talk_who = Label.new()
	_talk_who.add_theme_color_override("font_color", Color("ffe26b"))
	_talk_who.add_theme_font_size_override("font_size", 18)
	v.add_child(_talk_who)
	_talk_text = Label.new()
	_talk_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_talk_text.add_theme_font_size_override("font_size", 20)
	v.add_child(_talk_text)
	_white = ColorRect.new()
	_white.color = Color(1, 1, 1, 0)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_white, Control.PRESET_FULL_RECT, Rect2())

func _mark(b: Button) -> Label:
	var l := text("", 17, Color.WHITE)
	l.add_theme_stylebox_override("normal", style(Color("d8362a"), 4))
	b.add_child(l)
	l.position = Vector2(-6, -6)
	l.custom_minimum_size = Vector2(28, 28)
	return l

func _show_mark(b: Button, l: Label, n: int) -> void:
	l.visible = n > 0
	l.text = str(n)
	b.modulate = Color.WHITE.lerp(Color(1.4, 1.3, 1.1), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if n else Color.WHITE

## Linke Spalte: Taler, was gerade zählt, Käselager, Weg zur Million, Automatik, Engpass, Aufträge
func _side() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", style(Color(0.08, 0.08, 0.12, 0.62), 10))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_panel, Control.PRESET_TOP_LEFT, Rect2(12, 12, COL - 24, 0))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 5)
	_panel.add_child(v)
	var a := _row(v, "coin", 34)
	_bank = _part(a, 32, Color("ffe26b"), true)
	_rate = _part(a, 19, Color("9dff9d"))
	_chip_row = HFlowContainer.new()
	_chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip_row.add_theme_constant_override("h_separation", 14)
	_chip_row.add_theme_constant_override("v_separation", 3)
	v.add_child(_chip_row)
	for x in [["pail", "eimer"], ["can", "robo"], ["milk", "kessel"], ["raw", "raw"], ["done", "done"], ["hands", "tragen"]]:
		var c := HBoxContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_theme_constant_override("separation", 6)
		c.add_child(Icon.make(x[1], 26))
		_part(c, 18, Color.WHITE)
		_chip_row.add_child(c)
		_chips[x[0]] = c
	for x in [["cheese", Color("f0b429")], ["goal", Color("6fc26a")]]:
		var r := _row(v, x[0], 26)
		var p := ProgressBar.new()
		p.show_percentage = false
		p.max_value = 1.0
		p.step = 0.0
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size.y = 26
		p.add_theme_stylebox_override("background", style(Color(0, 0, 0, 0.55)))
		p.add_theme_stylebox_override("fill", style(x[1].darkened(0.25)))
		r.add_child(p)
		var l := text("", 16, Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		l.add_theme_constant_override("outline_size", 5)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		p.add_child(l)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if x[0] == "cheese":
			_load = p
			_load_text = l
		else:
			_goal_bar = p
			_goal_text = l
	_auto = _row(v, "auto", 26)
	_auto_text = _part(_auto, 17, Color("7dffb0"), true)
	for i in Calc.CHAIN.size():
		var q := Panel.new()
		q.custom_minimum_size = Vector2(16, 12)
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_auto.add_child(q)
		_pips.append(q)
	_jam = text("", 17, Color("ffb347"))
	_jam.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_jam)
	_quests = text("", 16, Color("fff2c8"))
	_quests.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(_quests)

func _row(v: VBoxContainer, icon: String, px: float) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	h.add_child(Icon.make(icon, px))
	return h

func _part(h: HBoxContainer, size: int, col: Color, wide := false) -> Label:
	var l := text("", size, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if wide else HORIZONTAL_ALIGNMENT_RIGHT
	if wide: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return l

func _pill(col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", style(col, 9))
	p.visible = false
	_mid.add_child(p)
	var l := text("", 21, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return p

func _captions() -> void:
	for b in _menu.get_children():
		var c: Array = b.get_meta("cap")
		b.get_node("cap").text = c[0] if is_touch or c[1] == "ESC" else "%s (%s)" % c

func mode(st: int) -> void:       # 0 anschieben, 1 rollen, 2 Ergebnis, 3 Sieg, 4 laufen, 5 anziehen, 6 Käsino, 7 Fenster, 8 bauen
	_state = st
	var play := st <= 2
	for c: Control in [_hp, _speed, _prog, _hint, _time, _money, _combo, _msg, _msg2]:
		c.visible = play
	for c: Control in [_goal_box, _down, _drop, _stick, _ptr]:
		c.visible = false
	_menu.visible = st == 4
	_mates.visible = play or st == 4
	_ride.visible = st <= 1
	_go.visible = st == 0
	_panel.visible = st == 4 and not _title.visible
	if st == 3:
		_talk_t = 0.0
		_toasts.clear()
		_toast.text = ""
		_toast_t = 0.0

func title(on: bool) -> void:
	_title.visible = on
	_panel.visible = not on and _state == 4

func prompt(t: String) -> void:
	_prompt.visible = t != "" and not _title.visible
	_prompt.text = "E   " + t if not is_touch else t

func talk(who: String, text: String) -> void:
	_talk_who.text = who
	_talk_text.text = text
	_talk_t = 2.5 + text.length() * 0.045

func toast(t: String) -> void:
	_toasts.append(t)

func secret(id: String) -> void:
	var r: Array = Profile.SECRETS[id][2]
	toast("GEHEIMNIS %d/%d: %s   +60 Marken" % [Profile.secrets.size(), Profile.SECRETS.size(), Profile.SECRETS[id][0]])
	if r.size():
		toast("Neu im Schrank: " + Looks.ITEMS[r[0]][r[1]][0])

func ride(a: String, b: String, col: Color) -> void:
	_ride.text = a + ("\n" + b if b != "" else "")
	_ride.add_theme_color_override("font_color", col)

func flash() -> void:
	_white.color.a = 0.75
	_white.create_tween().tween_property(_white, "color:a", 0.0, 0.7)

## Was jetzt zu tun ist: führt am Anfang Schritt für Schritt, siehe Guide
func todo() -> String:
	return Guide.step().text

## Freie Fläche für Aufgabe und Meldungen, je nach Bild
func _arrange() -> void:
	var full := _root.size
	var left := COL if _panel.visible else 12.0
	var right := full.x - (270.0 if _mates.visible and _mates.text != "" else 12.0)
	var w := minf(right - left, 640.0)
	var y := 96.0
	if _state == 4 and _title.visible: y = 240.0
	elif _state in [0, 1]: y = 216.0
	elif _state == 2: y = full.y / 2 - 28.0
	elif _state == 6: y = 70.0
	elif _state == 8: y = 112.0
	_mid.position = Vector2(clampf(full.x / 2 - w / 2, left, maxf(right - w, left)), y)
	_mid.size = Vector2(w, 0)
	var x := maxf(-240.0, left - full.x / 2) if _panel.visible else -240.0      # am Handy rückt der Knopf neben die linke Spalte
	_prompt.offset_left = x
	_prompt.offset_right = x + 480.0

func tick(g: Node, speed: float) -> void:
	var dt := get_process_delta_time()
	_talk_t -= dt
	_talk.visible = _talk_t > 0.0 and _state in [1, 2, 4]
	if _mates.visible: _mates.text = g.mates_text()
	var hidden: bool = _state in [3, 5, 7]          # hinter Fenstern warten Meldungen
	if not hidden:
		_toast_t -= dt
		if _toast_t <= 0.0:
			_toast.text = _toasts.pop_front() if _toasts.size() else ""
			_toast_t = 2.8 if _toast.text != "" else 0.0
	_toast_box.visible = _toast.text != "" and not hidden
	_bar.visible = _state == 0
	_jump.visible = is_touch and _state in [1, 4]
	if _state == 4: _walk_tick(g, dt)
	_arrange()
	if _state > 2:
		return
	_money.text = "+%s Taler" % Economy.fmt(g.roll_money)
	_time.text = "%s Käse geladen" % Economy.fmt(g.cargo)
	_combo.text = "KÄSERAUSCH!  x%d" % g.combo if g.rausch_t > 0.0 else "KOMBO x%d" % g.combo if g.combo >= 3 else ""
	_needle.position = Vector2(400.0 * (g.power() if g.charge >= 0.0 else 0.0) - 4.0, -8)
	_go.modulate = Color(1.3, 1.3, 1.3) if g.charge >= 0.0 and g.power() > 0.88 else Color.WHITE
	var ok: bool = is_instance_valid(g.lead)
	_speed.text = "%d km/h" % roundi(speed * 3.6)
	_hp.value = maxf(g.lead.hp, 0.0) if ok else 0.0
	_prog.value = clampf(g.lead.s / Track.FINISH, 0, 1) if ok else 0.0
	_drop.visible = ok and _state == 1 and g.lead.s >= 30.0 and not g.lead.done
	if _drop.visible: _drop.text = "%sLoslassen\nrettet %s Käse" % ["" if is_touch else "E   ", Economy.fmt(floorf(g.cargo * 0.7 * g.lead.s / Track.FINISH))]
	if debug.visible and ok:
		debug.text = "FPS %d\nTempo %.1f m/s (max %.1f)\nHeil %.0f %%  Tore %d\nQuer %.1f  Laibe %d" % [Engine.get_frames_per_second(), speed, g.lead.top, g.lead.hp * 100, g.lead.gates, g.lead.lat, g.cheeses.size()]

func _walk_tick(g: Node, dt: float) -> void:
	_panel.visible = not _title.visible
	_shown = Farm.bank if _shown > Farm.bank or Farm.bank - _shown < 1.0 else lerpf(_shown, Farm.bank, minf(dt * 7.0, 1.0))
	var inc := Calc.income()
	_bank.text = Economy.fmt(_shown) + (" Taler" if inc <= 0.0 else "")
	_rate.text = "+%s/s" % Farm.num(inc) if inc > 0.0 else ""
	var step := Guide.step()
	_show_chips(step.at)
	var full := Farm.stock / Farm.load_max()
	_load.value = minf(full, 1.0)
	_load_text.text = "%s / %s Käse%s" % [Economy.fmt(Farm.stock), Economy.fmt(Farm.load_max()), "   VOLL!" if full >= 1.0 else ""]
	var from := 0.0 if g._step == 0 else float(Farm.STEPS[g._step - 1][1])
	var to := float(Farm.STEPS[mini(g._step, Farm.STEPS.size() - 1)][1])
	_goal_bar.value = clampf((Farm.sold - from) / maxf(to - from, 1.0), 0.0, 1.0)
	_goal_text.text = "%s / %s: %s" % [Economy.fmt(Farm.sold), Economy.fmt(to), Farm.STEPS[g._step][0]] if g._step < Farm.STEPS.size() else "Käsekönig!"
	_auto.visible = Farm.sold >= 1.0
	_show_auto()
	_goal.text = step.text
	_goal_box.visible = step.text != ""
	_jam.text = Calc.jam()[0] if step.text == "" else ""
	_jam.visible = _jam.text != ""
	var q := "Noch %s Käse bis zur Million\n" % Economy.fmt(Farm.GOAL - Farm.sold) if Farm.sold < Farm.GOAL else ""
	q += "Aufträge (je +1 Shiny-Käse)"
	for a in Quests.active: q += "\n%s   %s/%s" % [Quests.text(a), Economy.fmt(minf(a.p, a.goal)), Economy.fmt(a.goal)]
	_quests.text = q
	_quests.visible = Farm.sold >= 1.0
	_panel.size = Vector2(COL - 24, 0)
	_show_mark(_shop_btn, _badge, Calc.ready_shop())
	_bau_btn.visible = Farm.has("hammer")
	_menu.offset_left = -592.0 if _bau_btn.visible else -494.0
	_show_mark(_bau_btn, _bau_badge, Calc.ready_bau())
	_down.visible = ":" in step.at
	if _down.visible:
		var r := (_bau_btn if step.at.begins_with("bau:") and _bau_btn.visible else _shop_btn).get_global_rect()
		_down.rotation = -PI / 2                    # zeigt nach rechts auf den Knopf
		_down.position = Vector2(r.position.x - 52.0 - 8.0 * absf(sin(Time.get_ticks_msec() * 0.005)), r.get_center().y - 20.0)
	_stick.visible = is_touch and not _title.visible
	if _stick.visible:
		_stick.tilt = g.walker.move.rotated(g.yaw)
		_stick.queue_redraw()
	_point(g, g.guide.point(not _title.visible))

## Mit Hammer: welche Handgriffe schon Maschinen machen. Ohne: wie weit es bis zum Hammer ist (ein Kästchen pro Handarbeit)
func _show_auto() -> void:
	var own := Farm.has("hammer")
	var tabs := Farm.NEED.keys()
	var on: Array = Calc.CHAIN.map(func(c): return Farm.has(c.id)) if own else tabs.map(func(t): return Farm.effort(t) >= Farm.NEED[t])
	if own: _auto_text.text = "Automatisiert %d/%d" % [Calc.autos(), on.size()] if Calc.autos() < on.size() else "Alles automatisch!"
	elif Farm.earned(): _auto_text.text = "Bauhammer: %s Taler" % Economy.fmt(Farm.cost("hammer"))
	else: _auto_text.text = "Bauhammer verdient: %d/%d" % [tabs.reduce(func(n, t): return n + mini(Farm.effort(t), Farm.NEED[t]), 0), Farm.NEED.values().reduce(func(a, b): return a + b, 0)]
	if _auto.has_meta("on") and _auto.get_meta("on") == on: return
	_auto.set_meta("on", on)
	var ic: Icon = _auto.get_child(0)
	ic.id = "auto" if own else "hammer"
	ic.queue_redraw()
	for i in _pips.size():
		_pips[i].visible = i < on.size()
		if i >= on.size(): continue
		var sb := style(Color("5fdc82") if on[i] else Color(1, 1, 1, 0.2), 0)
		sb.set_corner_radius_all(3)
		_pips[i].add_theme_stylebox_override("panel", sb)

## Eimer, Kessel, Rohkäse, gepresst, in der Hand: nur was da ist. Was der Einstieg gerade meint, ist gelb.
func _show_chips(at: String) -> void:
	var own := not Farm.has("leitung")
	var rate := Farm.milk_rate()
	var show := {
		"pail": "%s / %s L" % [Farm.num(snappedf(Farm.pail, 0.01)), Farm.num(snappedf(Farm.pail_max(), 0.01))] if own else "",
		"can": "%s L im Stall" % Economy.fmt(Farm.can) if own and Farm.can >= 1.0 else "",
		"milk": "Rühren %d / %d" % [Farm.stir, Farm.stirs()] if Farm.stir > 0 else "%s L%s" % [Economy.fmt(Farm.milk), "  +%s/s" % Farm.num(rate) if not own and rate > 0.0 else ""] if Farm.milk >= 1.0 or not own else "",
		"raw": ("Pressen %d / %d" % [Farm.push, Farm.pushes()] if Farm.push > 0 else "%s roh" % Economy.fmt(Farm.raw)) if Farm.raw >= 1.0 else "",
		"done": "%s gepresst" % Economy.fmt(Farm.done) if Farm.done >= 1.0 else "",
		"hands": "%s / %s in der Hand" % [Economy.fmt(Farm.hands), Economy.fmt(Farm.hands_max())] if Farm.hands >= 1.0 else ""}
	var hot := "hands" if Farm.hands >= 1.0 else str({"cow": "pail" if own else "milk", "kettle": "pail" if Farm.stir == 0 and Farm.pail > 0.0 and Farm.milk < Farm.MILK else "milk", "press": "done" if Farm.done >= 1.0 else "raw"}.get(at, ""))
	for k: String in _chips:
		var l: Label = _chips[k].get_child(1)
		l.text = show[k]
		_chips[k].visible = show[k] != ""
		l.modulate = Color("ffd83d") if k == hot else Color.WHITE
	_chip_row.visible = _chips.values().any(func(c): return c.visible)

func _point(g: Node, p: Vector3) -> void:
	_ptr.visible = false
	if not p.is_finite(): return
	var full := _root.size
	var behind: bool = g.cam.is_position_behind(p)
	if not behind and Rect2(Vector2(40, 40), full - Vector2(80, 80)).has_point(g.cam.unproject_position(p)): return
	var right: bool = (g.cam.global_transform.basis.inverse() * (p - g.cam.global_position)).x >= 0.0
	_ptr.visible = true
	_ptr.rotation = 0.0 if right else PI
	_ptr.position = Vector2(full.x - 44.0 if right else 44.0, full.y * 0.62) + Vector2(sin(Time.get_ticks_msec() * 0.008) * 8.0, 0)

func use_held() -> bool:
	return _prompt.visible and _prompt.held

func win() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(Color(0.1, 0.09, 0.12, 0.92), 26))
	_place(p, Control.PRESET_CENTER_LEFT, Rect2(24, -240, 600, 480))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	_line(v, "1 MILLION KÄSE!", 52, Color("ffd83d"))
	_line(v, "Wette gewonnen! Der Berg gehört dir.", 30, Color("7dff8a"))
	_line(v, "Angefangen mit einer Kuh, einem Eimer und kalten Händen.\nUnterkäsingen feiert dich als Käsekönig. Und Graf Gouda\nfängt morgen um vier als Praktikant bei den Mäusen an.", 19, Color("e8e8ee"))
	_line(v, "Spielzeit: %d Std. %d Min.  ·  Fahrten: %d  ·  Geheimnisse: %d/%d" % [int(Farm.played / 3600.0), int(Farm.played / 60.0) % 60, Profile.rounds, Profile.secrets.size(), Profile.SECRETS.size()], 18, Color("9fe8ff"))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	var b := button("WEITERSPIELEN", 28, Vector2(0, 64), Color("3f8f46"))
	b.pressed.connect(func() -> void: to_alm.emit())
	v.add_child(b)

func _line(v: VBoxContainer, t: String, size: int, col: Color) -> void:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	v.add_child(l)
