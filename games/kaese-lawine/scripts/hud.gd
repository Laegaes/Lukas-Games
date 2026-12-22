class_name Hud
extends CanvasLayer
## Anzeige und Laden, komplett im Code gebaut.

signal bought(id: String)
signal jump
signal restart
signal to_alm
signal use
signal dress
signal volume
signal friends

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
var _title: Control
var _talk: PanelContainer
var _talk_who: Label
var _talk_text: Label
var _talk_t := 0.0
var _prompt: Button
var _toast: Label
var _toasts: Array = []
var _toast_t := 0.0
var _menu: HBoxContainer
var _white: ColorRect
var _rival: Label
var _state := 4
var _quests: Label
var _mates: Label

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
			var sb := style({"normal": Color("3f8f46"), "hover": Color("4eab56"), "pressed": Color("2f6e36"), "disabled": Color(0.12, 0.13, 0.16, 0.72)}[st])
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
	_jump.add_theme_stylebox_override("normal", style(Color(0.1, 0.1, 0.15, 0.6)))
	_jump.button_down.connect(func() -> void: jump.emit())
	_place(_jump, Control.PRESET_CENTER_BOTTOM, Rect2(-90, -130, 180, 76))
	_extra()
	if DisplayServer.is_touchscreen_available():
		set_touch()

func set_touch() -> void:
	is_touch = true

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

func refresh(eco: Economy) -> void:
	for i in Economy.UPS.size():
		var u: Dictionary = Economy.UPS[i]
		var b: Button = _btn[u.id]
		if eco.maxed(u.id):
			b.text = "%d  %s\nMaximum erreicht" % [i + 1, u.name]
		else:
			b.text = "%d  %s   %s\n%s" % [i + 1, u.name, Economy.fmt(eco.cost(u.id)), eco.effect_text(u.id)]
		b.disabled = not eco.can_buy(u.id)

func _extra() -> void:
	_rival = _label(16, Color("cfe8ff"), Control.PRESET_TOP_LEFT, Rect2(26, 90, 420, 26))
	_toast = _label(28, Color("9fffb0"), Control.PRESET_CENTER_TOP, Rect2(-450, 138, 900, 40), true)
	_title = Control.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_title, Control.PRESET_FULL_RECT, Rect2())
	var a := _label(92, Color("ffd83d"), Control.PRESET_CENTER_TOP, Rect2(-600, 60, 1200, 120), true)
	a.text = "KÄSE-LAWINE"
	a.add_theme_constant_override("outline_size", 26)
	var b := _label(24, Color.WHITE, Control.PRESET_CENTER_TOP, Rect2(-600, 176, 1200, 34), true)
	b.text = "Reite den Käse. Verschone keine Kuh."
	var c := _label(19, Color.WHITE, Control.PRESET_CENTER_BOTTOM, Rect2(-600, -46, 1200, 30), true)
	c.text = "WASD laufen  ·  Maus ziehen: umsehen  ·  UMSCHALT rennen  ·  LEERTASTE springen  ·  C Bauchrutscher  ·  E benutzen"
	for l: Label in [a, b, c]:
		l.reparent(_title)
	_menu = HBoxContainer.new()
	_menu.add_theme_constant_override("separation", 8)
	_place(_menu, Control.PRESET_TOP_RIGHT, Rect2(-460, 16, 444, 46))
	_menu.alignment = BoxContainer.ALIGNMENT_END
	for m in [["Kleidung (K)", dress], ["Freunde (F)", friends], ["Ton", volume]]:
		var bt := Button.new()
		bt.text = m[0]
		bt.focus_mode = Control.FOCUS_NONE
		bt.custom_minimum_size = Vector2(90, 46)
		bt.add_theme_font_size_override("font_size", 17)
		bt.add_theme_stylebox_override("normal", style(Color(0.1, 0.1, 0.15, 0.7)))
		bt.pressed.connect(func() -> void:
			m[1].emit()
			if m[0] == "Ton": toast("Ton: %d %%" % roundi(Profile.volume * 100)))
		_menu.add_child(bt)
	_prompt = Button.new()
	_prompt.focus_mode = Control.FOCUS_NONE
	_prompt.visible = false
	_prompt.add_theme_font_size_override("font_size", 23)
	_prompt.add_theme_stylebox_override("normal", style(Color("3f8f46")))
	_prompt.add_theme_stylebox_override("hover", style(Color("4eab56")))
	_prompt.pressed.connect(func() -> void: use.emit())
	_place(_prompt, Control.PRESET_CENTER_BOTTOM, Rect2(-240, -250, 480, 58))
	_quests = _label(17, Color("fff2c8"), Control.PRESET_TOP_LEFT, Rect2(26, 58, 460, 90))
	_mates = _label(18, Color("9fe8ff"), Control.PRESET_BOTTOM_LEFT, Rect2(24, -270, 360, 170))
	_mates.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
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

func mode(st: int) -> void:       # 0 anschieben, 1 rollen, 2 Ergebnis, 3 Ende, 4 laufen, 5 anziehen
	_state = st
	var play := st <= 2
	for c: Control in [_shop, _hp, _speed, _prog, _hint, _time, _money, _combo, _rival, _msg, _msg2]:
		c.visible = play
	_earned.visible = st != 3
	_quests.visible = st == 4
	_mates.visible = play or st == 4
	_menu.visible = st == 4
	if st == 3:
		_talk_t = 0.0
		_toasts.clear()
		_toast_t = 0.0

func title(on: bool) -> void:
	_title.visible = on
	_quests.visible = not on and _state == 4

func prompt(t: String) -> void:
	_prompt.visible = t != ""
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

func flash() -> void:
	_white.color.a = 0.75
	_white.create_tween().tween_property(_white, "color:a", 0.0, 0.7)

func tick(g: Node, speed: float) -> void:
	var dt := get_process_delta_time()
	_talk_t -= dt
	_talk.visible = _talk_t > 0.0 and _state < 5
	if _mates.visible: _mates.text = g.mates_text()
	_toast_t -= dt
	if _toast_t <= 0.0:
		_toast.text = _toasts.pop_front() if _toasts.size() else ""
		_toast_t = 2.6 if _toast.text != "" else 0.0
	if _state == 4:
		_earned.position.y = 20
		var q := "Aufträge (je +1 Shiny-Käse)"
		for a in Quests.active: q += "\n%s   %s/%s   +%d" % [Quests.text(a), Economy.fmt(minf(a.p, a.goal)), Economy.fmt(a.goal), Quests.reward(a)]
		_quests.text = q
		_earned.text = "%s Käsemarken   ·   %d Shiny   ·   Geheimnisse %d/%d   ·   Rekord %s" % [Economy.fmt(Profile.marks), Profile.shinies, Profile.secrets.size(), Profile.SECRETS.size(), Economy.fmt(Profile.best)]
	_bar.visible = _state == 0
	_jump.visible = is_touch and _state in [1, 4]
	if _state > 2:
		if _state >= 5: _earned.text = ""
		return
	_earned.position.y = 64
	var eco: Economy = g.eco
	_shown = lerpf(_shown, eco.money, 0.2) if absf(_shown - eco.money) > 1.0 else eco.money
	_money.text = "%s Taler" % Economy.fmt(_shown)
	_earned.text = "Punkte: " + Economy.fmt(eco.earned)
	var t := ceili(g.time_left)
	_time.text = "%d:%02d" % [t / 60, t % 60]
	_time.modulate = Color("ff7a6a") if t <= 30 else Color.WHITE
	_rival.text = "Noch %s bis %s" % [Economy.fmt(Profile.RIVALS[g._overtaken][1] - eco.earned), Profile.RIVALS[g._overtaken][0]] if g._overtaken < Profile.RIVALS.size() else "Du bist der Käsekönig!"
	_combo.text = "KÄSERAUSCH!  x%d" % g.combo if g.rausch_t > 0.0 else "KOMBO x%d" % g.combo if g.combo >= 3 else ""
	for id: String in _btn:
		if _btn[id].disabled == eco.can_buy(id):
			refresh(eco)
			break
	_needle.position = Vector2(400.0 * (g.power() if g.charge >= 0.0 else 0.0) - 4.0, -8)
	var ok: bool = is_instance_valid(g.lead)
	_speed.text = "%d km/h" % roundi(speed * 3.6)
	_hp.value = maxf(g.lead.hp, 0.0) if ok else 0.0
	_prog.value = clampf(g.lead.s / Track.FINISH, 0, 1) if ok else 0.0
	if debug.visible and ok:
		debug.text = "FPS %d\nTempo %.1f m/s (max %.1f)\nHeil %.0f %%  Tore %d\nQuer %.1f  Laibe %d\nWoche %d  Runde Nr. %d" % [
			Engine.get_frames_per_second(), speed, g.lead.top, g.lead.hp * 100, g.lead.gates, g.lead.lat, g.cheeses.size(), g.week, g.rolls]

func end(eco: Economy, mates: Array, res: Dictionary, st: Dictionary) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(Color(0.1, 0.09, 0.12, 0.92), 22))
	_place(p, Control.PRESET_LEFT_WIDE, Rect2(24, 24, 580, -48))
	p.offset_bottom = -24
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	_line(v, "NEUER REKORD!" if res.record else "Feierabend!", 34, Color("7dff8a") if res.record else Color.WHITE)
	_line(v, Economy.fmt(eco.earned) + " Punkte", 46, Color("ffe26b"))
	_line(v, "Fahrten: %d  ·  Laibe: %d  ·  Plattgewalzt: %d  ·  Kombo: %d" % [st.rolls, st.delivered, st.smashed, st.combo], 16, Color("cfd3e0"))
	_line(v, "+%d Käsemarken" % res.marks, 20, Color("ffc24a"))
	_line(v, "Dorf-Rangliste" if mates.is_empty() else "Dorf-Rangliste mit deinen Freunden", 20, Color("9fe8ff"))
	var rows: Array = [["DU", Profile.best, true]] + mates
	for r in Profile.RIVALS:
		rows.append([r[0], r[1], false])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var mine: int = rows.find_custom(func(x): return x[0] == "DU")
	for i in rows.size():
		if rows.size() > 11 and absi(i - clampi(mine, 5, rows.size() - 6)) > 5 and rows[i][2] is bool and not rows[i].size() > 3: continue
		var h := HBoxContainer.new()
		v.add_child(h)
		for part in [["%d.  %s" % [i + 1, rows[i][0]], true], [Economy.fmt(rows[i][1]), false]]:
			var l := Label.new()
			l.text = part[0]
			l.add_theme_font_size_override("font_size", 17)
			l.add_theme_color_override("font_color", Color("7dff8a") if rows[i][2] else Color("e8e8ee"))
			if part[1]: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	for bt in [["NOCHMAL", restart, Color("3f8f46")], ["ZUR ALM", to_alm, Color("6a4bb0")]]:
		var b := Button.new()
		b.text = bt[0]
		b.custom_minimum_size = Vector2(0, 58)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_END
		b.add_theme_font_size_override("font_size", 26)
		b.add_theme_stylebox_override("normal", style(bt[2]))
		b.add_theme_stylebox_override("hover", style(bt[2].lightened(0.15)))
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: bt[1].emit())
		row.add_child(b)

func _line(v: VBoxContainer, t: String, size: int, col: Color) -> void:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	v.add_child(l)
