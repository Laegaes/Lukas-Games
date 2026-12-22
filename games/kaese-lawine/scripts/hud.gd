class_name Hud
extends CanvasLayer
## Anzeige und Laden, komplett im Code gebaut.

signal bought(id: String)
signal jump
signal restart

var is_touch := false
var debug: Label
var _root: Control
var _money: Label
var _time: Label
var _earned: Label
var _speed: Label
var _combo: Label
var _hint: Label
var _msg: Label
var _msg2: Label
var _hp: ProgressBar
var _prog: ProgressBar
var _bar: Control
var _needle: ColorRect
var _shop: VBoxContainer
var _btn := {}
var _jump: Button
var _shown := 0.0

func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_money = _label(40, Color("ffe26b"), Control.PRESET_TOP_LEFT, Rect2(24, 14, 400, 50))
	_earned = _label(18, Color.WHITE, Control.PRESET_TOP_LEFT, Rect2(26, 64, 400, 26))
	_time = _label(46, Color.WHITE, Control.PRESET_CENTER_TOP, Rect2(-150, 10, 300, 56), true)
	_combo = _label(34, Color("ffb347"), Control.PRESET_CENTER_TOP, Rect2(-250, 92, 500, 46), true)
	_msg = _label(48, Color.WHITE, Control.PRESET_CENTER, Rect2(-450, -130, 900, 64), true)
	_msg2 = _label(66, Color("ffe26b"), Control.PRESET_CENTER, Rect2(-450, -70, 900, 84), true)
	_hint = _label(22, Color.WHITE, Control.PRESET_CENTER_BOTTOM, Rect2(-450, -48, 900, 32), true)
	_speed = _label(34, Color.WHITE, Control.PRESET_BOTTOM_LEFT, Rect2(24, -92, 300, 44))
	debug = _label(15, Color("d0ffd0"), Control.PRESET_TOP_LEFT, Rect2(26, 100, 420, 160))
	debug.visible = false
	_hp = _bar_node(Color("8be36b"), Control.PRESET_BOTTOM_LEFT, Rect2(24, -44, 240, 20))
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
	_shop = VBoxContainer.new()
	_shop.add_theme_constant_override("separation", 6)
	_place(_shop, Control.PRESET_TOP_RIGHT, Rect2(-274, 16, 256, 0))
	for i in Economy.UPS.size():
		var u: Dictionary = Economy.UPS[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(256, 58)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 15)
		for st in ["normal", "hover", "pressed", "disabled"]:
			var sb := _style({"normal": Color("3f8f46"), "hover": Color("4eab56"), "pressed": Color("2f6e36"), "disabled": Color(0.12, 0.13, 0.16, 0.72)}[st])
			b.add_theme_stylebox_override(st, sb)
		b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.6))
		b.pressed.connect(func() -> void: bought.emit(u.id))
		_shop.add_child(b)
		_btn[u.id] = b
	_jump = Button.new()
	_jump.text = "HÜPFEN"
	_jump.focus_mode = Control.FOCUS_NONE
	_jump.visible = false
	_jump.add_theme_font_size_override("font_size", 24)
	_jump.add_theme_stylebox_override("normal", _style(Color(0.1, 0.1, 0.15, 0.6)))
	_jump.button_down.connect(func() -> void: jump.emit())
	_place(_jump, Control.PRESET_CENTER_BOTTOM, Rect2(-90, -130, 180, 76))
	if DisplayServer.is_touchscreen_available():
		set_touch()

func set_touch() -> void:
	is_touch = true

func _style(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(10)
	s.content_margin_left = 12
	s.content_margin_right = 12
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
	l.add_theme_constant_override("outline_size", maxi(size / 5, 5))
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
	p.add_theme_stylebox_override("background", _style(Color(0, 0, 0, 0.5)))
	p.add_theme_stylebox_override("fill", _style(col))
	_place(p, preset, r)
	return p

func hint(t: String) -> void:
	_hint.text = t

func message(a: String, b := "") -> void:
	_msg.text = a
	_msg2.text = b

func refresh(eco: Economy) -> void:
	for i in Economy.UPS.size():
		var u: Dictionary = Economy.UPS[i]
		var b: Button = _btn[u.id]
		if eco.maxed(u.id):
			b.text = "%d  %s\nMaximum erreicht" % [i + 1, u.name]
		else:
			b.text = "%d  %s   %s\n%s" % [i + 1, u.name, Economy.fmt(eco.cost(u.id)), eco.effect_text(u.id)]
		b.disabled = not eco.can_buy(u.id)

func tick(g: Node, speed: float) -> void:
	var eco: Economy = g.eco
	_shown = lerpf(_shown, eco.money, 0.2) if absf(_shown - eco.money) > 1.0 else eco.money
	_money.text = "%s Taler" % Economy.fmt(_shown)
	_earned.text = "Punkte: " + Economy.fmt(eco.earned)
	var t := ceili(g.time_left)
	_time.text = "%d:%02d" % [t / 60, t % 60]
	_time.modulate = Color("ff7a6a") if t <= 30 else Color.WHITE
	_combo.text = "KOMBO x%d" % g.combo if g.combo >= 3 else ""
	for id: String in _btn:
		if _btn[id].disabled == eco.can_buy(id):
			refresh(eco)
			break
	_bar.visible = g.state == 0
	_needle.position = Vector2(400.0 * (g.power() if g.charge >= 0.0 else 0.0) - 4.0, -8)
	_jump.visible = is_touch and g.state == 1
	var ok: bool = is_instance_valid(g.lead)
	_speed.text = "%d km/h" % roundi(speed * 3.6)
	_hp.value = maxf(g.lead.hp, 0.0) if ok else 0.0
	_prog.value = clampf(g.lead.s / Track.FINISH, 0, 1) if ok else 0.0
	if debug.visible and ok:
		debug.text = "FPS %d\nTempo %.1f m/s (max %.1f)\nHeil %.0f %%  Tore %d\nQuer %.1f  Laibe %d\nWoche %d  Runde Nr. %d" % [
			Engine.get_frames_per_second(), speed, g.lead.top, g.lead.hp * 100, g.lead.gates, g.lead.lat, g.cheeses.size(), g.week, g.rolls]

func end(eco: Economy, list: Array, mark: int, st: Dictionary) -> void:
	for c: Control in [_shop, _bar, _jump, _combo, _hp, _speed, _prog, _hint, _msg, _msg2, _money, _earned, _time]:
		c.visible = false
	var p := PanelContainer.new()
	var sb := _style(Color(0.1, 0.09, 0.12, 0.92))
	sb.set_content_margin_all(28)
	p.add_theme_stylebox_override("panel", sb)
	_place(p, Control.PRESET_CENTER, Rect2(-300, -270, 600, 540))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	_line(v, "Feierabend!", 40, Color.WHITE)
	_line(v, Economy.fmt(eco.earned) + " Punkte", 52, Color("ffe26b"))
	_line(v, "%d Fahrten  ·  %d Laibe geliefert  ·  %d Sachen plattgewalzt  ·  beste Kombo %d" % [st.rolls, st.delivered, st.smashed, st.combo], 16, Color("cfd3e0"))
	_line(v, "Deine Bestenliste auf diesem Berg", 20, Color("9fe8ff"))
	for i in 5:
		if i < list.size():
			_line(v, "%d.   %s   (%s)" % [i + 1, Economy.fmt(list[i].score), list[i].date], 20, Color("7dff8a") if i == mark else Color.WHITE)
	var b := Button.new()
	b.text = "NOCHMAL"
	b.custom_minimum_size = Vector2(0, 64)
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_stylebox_override("normal", _style(Color("3f8f46")))
	b.add_theme_stylebox_override("hover", _style(Color("4eab56")))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: restart.emit())
	v.add_child(b)

func _line(v: VBoxContainer, t: String, size: int, col: Color) -> void:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	v.add_child(l)
