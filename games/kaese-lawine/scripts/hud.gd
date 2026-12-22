class_name Hud
extends CanvasLayer
## Anzeige und Laden, komplett im Code gebaut.

signal jump
signal to_alm
signal use
signal dress
signal volume
signal friends
signal shop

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
var _shop_btn: Button
var _goal: Label
var _goal_bar: ProgressBar
var _jump: Button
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
var _ride: Label
var _bank: Label
var _panel: ColorRect

func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_panel = ColorRect.new()
	_panel.color = Color(0.08, 0.08, 0.12, 0.5)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_panel, Control.PRESET_TOP_LEFT, Rect2(12, 8, 600, 126))
	_money = _label(40, Color("ffe26b"), Control.PRESET_TOP_LEFT, Rect2(24, 14, 400, 50))
	_earned = _label(18, Color.WHITE, Control.PRESET_TOP_LEFT, Rect2(26, 58, 640, 26))
	_time = _label(32, Color.WHITE, Control.PRESET_CENTER_TOP, Rect2(-150, 10, 300, 56), true)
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

func _extra() -> void:
	_rival = _label(18, Color("cfe8ff"), Control.PRESET_TOP_LEFT, Rect2(26, 106, 620, 26))
	_toast = _label(28, Color("9fffb0"), Control.PRESET_CENTER_TOP, Rect2(-450, 216, 900, 40), true)
	_ride = _label(27, Color.WHITE, Control.PRESET_CENTER_TOP, Rect2(-450, 138, 900, 72), true)
	_title = Control.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_title, Control.PRESET_FULL_RECT, Rect2())
	var a := _label(92, Color("ffd83d"), Control.PRESET_CENTER_TOP, Rect2(-600, 60, 1200, 120), true)
	a.text = "KÄSE-LAWINE"
	a.add_theme_constant_override("outline_size", 26)
	var b := _label(24, Color.WHITE, Control.PRESET_CENTER_TOP, Rect2(-600, 176, 1200, 34), true)
	b.text = "Eine Kuh. Ein Eimer. Ein Ziel: 1 Million Käse loswerden."
	var c := _label(19, Color.WHITE, Control.PRESET_CENTER_BOTTOM, Rect2(-600, -46, 1200, 30), true)
	c.text = "WASD laufen  ·  Maus ziehen: umsehen  ·  UMSCHALT rennen  ·  LEERTASTE springen  ·  C Bauchrutscher  ·  E benutzen"
	for l: Label in [a, b, c]:
		l.reparent(_title)
	_menu = HBoxContainer.new()
	_menu.add_theme_constant_override("separation", 8)
	_place(_menu, Control.PRESET_TOP_RIGHT, Rect2(-590, 16, 574, 46))
	_menu.alignment = BoxContainer.ALIGNMENT_END
	for m in [["SHOP (B)", shop], ["Kleidung (K)", dress], ["Freunde (F)", friends], ["Ton", volume]]:
		var bt := Button.new()
		bt.text = m[0]
		bt.focus_mode = Control.FOCUS_NONE
		bt.custom_minimum_size = Vector2(90, 46)
		bt.add_theme_font_size_override("font_size", 17)
		bt.add_theme_stylebox_override("normal", style(Color(0.1, 0.1, 0.15, 0.7) if m[0] != "SHOP (B)" else Color("d98a1e")))
		bt.pressed.connect(func() -> void:
			m[1].emit()
			if m[0] == "Ton": toast("Ton: %d %%" % roundi(Profile.volume * 100)))
		_menu.add_child(bt)
		if m[0] == "SHOP (B)": _shop_btn = bt
	_prompt = Button.new()
	_prompt.focus_mode = Control.FOCUS_NONE
	_prompt.visible = false
	_prompt.add_theme_font_size_override("font_size", 23)
	_prompt.add_theme_stylebox_override("normal", style(Color("3f8f46")))
	_prompt.add_theme_stylebox_override("hover", style(Color("4eab56")))
	_prompt.pressed.connect(func() -> void: use.emit())
	_place(_prompt, Control.PRESET_CENTER_BOTTOM, Rect2(-240, -250, 480, 58))
	_quests = _label(17, Color("fff2c8"), Control.PRESET_TOP_LEFT, Rect2(26, 140, 460, 90))
	_bank = _label(34, Color("ffe26b"), Control.PRESET_TOP_LEFT, Rect2(26, 12, 620, 46))
	_goal = _label(25, Color("fff2c8"), Control.PRESET_CENTER_TOP, Rect2(-420, 74, 840, 36), true)
	_goal_bar = _bar_node(Color("ffc83a"), Control.PRESET_TOP_LEFT, Rect2(26, 92, 330, 12))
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

func mode(st: int) -> void:       # 0 anschieben, 1 rollen, 2 Ergebnis, 3 Sieg, 4 laufen, 5 anziehen, 6 Käsino, 7 Fenster
	_state = st
	var play := st <= 2
	for c: Control in [_hp, _speed, _prog, _hint, _time, _money, _combo, _msg, _msg2]:
		c.visible = play
	for c: Control in [_menu, _bank, _earned, _rival, _goal, _goal_bar]:
		c.visible = st == 4
	_quests.visible = st == 4 and not _title.visible
	_mates.visible = play or st == 4
	_ride.visible = st <= 1
	_panel.visible = st == 4
	_toast.visible = st != 3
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

func ride(a: String, b: String, col: Color) -> void:
	_ride.text = a + ("\n" + b if b != "" else "")
	_ride.add_theme_color_override("font_color", col)

func flash() -> void:
	_white.color.a = 0.75
	_white.create_tween().tween_property(_white, "color:a", 0.0, 0.7)

## Was jetzt zu tun ist: führt am Anfang Schritt für Schritt
func todo() -> String:
	if Farm.sold < 1.0:
		if Farm.stock < 1.0 and Farm.milk < Farm.MILK: return "1. Melk die Kuh links im Stall (E)"
		if Farm.stock < 3.0 and Farm.milk >= Farm.MILK: return "2. Rühr im Kessel rechts Käse aus der Milch (E)"
		if Farm.stock < 3.0: return "Noch %d Käse, dann geht es los. Melk weiter!" % (3 - int(Farm.stock))
		return "3. Schieb den Käse in der Mitte an und bring ihn ins Tal (E)"
	if Farm.buyable() > 0 and Farm.LIST.keys().all(func(k): return Farm.level(k) == 0): return "4. Kauf dein erstes Upgrade: SHOP (B)"
	return ""

func tick(g: Node, speed: float) -> void:
	var dt := get_process_delta_time()
	_talk_t -= dt
	_talk.visible = _talk_t > 0.0 and _state < 5
	if _mates.visible: _mates.text = g.mates_text()
	_toast_t -= dt
	if _toast_t <= 0.0:
		_toast.text = _toasts.pop_front() if _toasts.size() else ""
		_toast_t = 2.6 if _toast.text != "" else 0.0
	_bar.visible = _state == 0
	_jump.visible = is_touch and _state in [1, 4]
	if _state == 4:
		for c: Control in [_bank, _earned, _rival, _goal_bar, _panel]: c.visible = not _title.visible
		_bank.text = "%s Taler" % Economy.fmt(Farm.bank)
		_earned.text = "Milch %s L   ·   Käse %s   ·   %s Taler pro Käse   ·   %d Shiny   ·   %s Marken" % [Economy.fmt(Farm.milk), Economy.fmt(Farm.stock), Farm.num(Farm.price()), Profile.shinies, Economy.fmt(Profile.marks)]
		var from := 0.0 if g._step == 0 else float(Farm.STEPS[g._step - 1][1])
		var to := float(Farm.STEPS[mini(g._step, Farm.STEPS.size() - 1)][1])
		_goal_bar.value = clampf((Farm.sold - from) / maxf(to - from, 1.0), 0.0, 1.0)
		_rival.text = "%s / 1.000.000 Käse verkauft   ·   " % Economy.fmt(Farm.sold) + ("noch %s bis %s" % [Economy.fmt(to - Farm.sold), Farm.STEPS[g._step][0]] if g._step < Farm.STEPS.size() else "Käsekönig!")
		_goal.text = todo()
		_goal.position.y = 226 if _title.visible else 172
		var n := Farm.buyable()
		_shop_btn.text = "SHOP (B)" + ("  %d" % n if n else "")
		_shop_btn.modulate = Color.WHITE.lerp(Color(1.5, 1.4, 1.1), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if n else Color.WHITE
		if _quests.visible:
			var q := "Aufträge (je +1 Shiny-Käse)"
			for a in Quests.active: q += "\n%s   %s/%s   +%d" % [Quests.text(a), Economy.fmt(minf(a.p, a.goal)), Economy.fmt(a.goal), Quests.reward(a)]
			_quests.text = q
	if _state > 2:
		return
	_money.text = "+%s Taler" % Economy.fmt(g.roll_money)
	_time.text = "%s Käse geladen" % Economy.fmt(g.cargo)
	_combo.text = "KÄSERAUSCH!  x%d" % g.combo if g.rausch_t > 0.0 else "KOMBO x%d" % g.combo if g.combo >= 3 else ""
	_needle.position = Vector2(400.0 * (g.power() if g.charge >= 0.0 else 0.0) - 4.0, -8)
	var ok: bool = is_instance_valid(g.lead)
	_speed.text = "%d km/h" % roundi(speed * 3.6)
	_hp.value = maxf(g.lead.hp, 0.0) if ok else 0.0
	_prog.value = clampf(g.lead.s / Track.FINISH, 0, 1) if ok else 0.0
	if debug.visible and ok:
		debug.text = "FPS %d\nTempo %.1f m/s (max %.1f)\nHeil %.0f %%  Tore %d\nQuer %.1f  Laibe %d" % [Engine.get_frames_per_second(), speed, g.lead.top, g.lead.hp * 100, g.lead.gates, g.lead.lat, g.cheeses.size()]

func use_held() -> bool:
	return _prompt.visible and _prompt.button_pressed

func win() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(Color(0.1, 0.09, 0.12, 0.92), 26))
	_place(p, Control.PRESET_CENTER_LEFT, Rect2(24, -240, 600, 480))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	_line(v, "1 MILLION KÄSE!", 52, Color("ffd83d"))
	_line(v, "Du bist der Käsekönig.", 30, Color("7dff8a"))
	_line(v, "Angefangen mit einer Kuh, einem Eimer und kalten Händen.", 19, Color("e8e8ee"))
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
