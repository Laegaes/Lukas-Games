class_name Wardrobe
extends Control
## Kleiderschrank: Figuren, Kleidung, Farben, Zufall. Anprobieren ist immer erlaubt.

signal changed(look: Dictionary)
signal closed
signal sound(id: String)

var look: Dictionary
var tab := "chars"
var _want := ["", ""]         # anprobiert, aber nicht gekauft: [slot, id]
var _want_char := -1
var _tabs: HFlowContainer
var _grid: GridContainer
var _colors: HBoxContainer
var _marks: Label
var _info: Label
var _buy: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Hud.style(Color(0.1, 0.09, 0.12, 0.9), 18))
	add_child(p)
	p.set_anchors_preset(PRESET_LEFT_WIDE)
	p.offset_left = 16
	p.offset_top = 16
	p.offset_bottom = -16
	p.offset_right = 636
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var t := Label.new()
	t.text = "Kleiderschrank"
	t.add_theme_font_size_override("font_size", 30)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(t)
	_marks = Label.new()
	_marks.add_theme_font_size_override("font_size", 22)
	_marks.add_theme_color_override("font_color", Color("ffe26b"))
	h.add_child(_marks)
	_tabs = HFlowContainer.new()
	v.add_child(_tabs)
	for s in [["chars", "Figuren"]] + Looks.SLOTS:
		var b := _button(s[1], 15, Vector2(0, 38))
		b.set_meta("tab", s[0])
		b.pressed.connect(func() -> void:
			tab = s[0]
			_rebuild())
		_tabs.add_child(b)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_grid = GridContainer.new()
	_grid.size_flags_horizontal = SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(_grid)
	_colors = HBoxContainer.new()
	v.add_child(_colors)
	for i in Looks.PALETTE.size():
		var b := _button("", 10, Vector2(40, 40))
		b.add_theme_stylebox_override("normal", Hud.style(Color(Looks.PALETTE[i]), 4))
		b.add_theme_stylebox_override("hover", Hud.style(Color(Looks.PALETTE[i]).lightened(0.25), 4))
		b.pressed.connect(func() -> void:
			look["c_" + tab] = i
			sound.emit("fieps")
			_apply())
		_colors.add_child(b)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_theme_font_size_override("font_size", 16)
	_info.custom_minimum_size.y = 46
	v.add_child(_info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_buy = _button("", 19, Vector2(0, 52), Color("d98a1e"))
	_buy.size_flags_horizontal = SIZE_EXPAND_FILL
	_buy.pressed.connect(buy)
	row.add_child(_buy)
	var z := _button("Zufall", 19, Vector2(110, 52), Color("6a4bb0"))
	z.pressed.connect(randomize_look)
	row.add_child(z)
	var f := _button("Fertig", 19, Vector2(130, 52), Color("3f8f46"))
	f.pressed.connect(close)
	row.add_child(f)
	visible = false

func _button(t: String, size: int, minimum: Vector2, col := Color("3a3d4d")) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = minimum
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", Hud.style(col, 8))
	b.add_theme_stylebox_override("hover", Hud.style(col.lightened(0.15), 8))
	b.add_theme_stylebox_override("pressed", Hud.style(col.darkened(0.2), 8))
	b.add_theme_stylebox_override("disabled", Hud.style(Color(0.2, 0.2, 0.24, 0.7), 8))
	return b

func open() -> void:
	look = Profile.look.duplicate()
	_want = ["", ""]
	_want_char = -1
	visible = true
	_info.text = "Alles darf anprobiert werden. Ziehen dreht die Figur."
	_rebuild()

func close() -> void:
	_revert()
	visible = false
	Profile.save()
	closed.emit()

func _revert() -> void:           # nicht Gekauftes wieder ausziehen
	if _want[0] != "" or _want_char >= 0:
		look = Profile.look.duplicate()
		_want = ["", ""]
		_want_char = -1
		changed.emit(look)

func _apply() -> void:
	if _want[0] == "" and _want_char < 0:
		Profile.look = look.duplicate()
	changed.emit(look)
	_rebuild()

func pick(id: String) -> void:
	var slot := tab
	_revert()
	if Looks.ITEMS[slot][id][1] < 0 and not Profile.has(slot, id):
		_info.text = "Geheim! Das gibt es nur für ein gefundenes Geheimnis. Frag Oma Resi."
		sound.emit("quak")
		_rebuild()
		return
	look[slot] = id
	_info.text = Looks.ITEMS[slot][id][0]
	if not Profile.has(slot, id):
		_want = [slot, id]
	sound.emit("buy")
	_apply()

func pick_char(i: int) -> void:
	_revert()
	look = (Looks.CHARS[i][3] as Dictionary).duplicate()
	_info.text = Looks.CHARS[i][2]
	if not Profile.has_char(i):
		_want_char = i
	sound.emit("buy")
	_apply()

func buy() -> void:
	var ok: bool = Profile.buy_char(_want_char) if _want_char >= 0 else (_want[0] != "" and Profile.buy(_want[0], _want[1]))
	sound.emit("cash" if ok else "quak")
	if ok:
		_want = ["", ""]
		_want_char = -1
		_info.text = "Steht dir ausgezeichnet!"
		_apply()
	else:
		_info.text = "Dafür fehlen dir noch Käsemarken. Die gibt es für jede Runde und jedes Geheimnis."

func randomize_look() -> void:
	_revert()
	for s: String in Looks.ITEMS:
		look[s] = Looks.ITEMS[s].keys().filter(func(id): return Profile.has(s, id)).pick_random()
	for s: String in Looks.COLORED:
		look["c_" + s] = randi() % Looks.PALETTE.size()
	_info.text = ["Mutig.", "Das ist jetzt Mode.", "Deine Mutter wäre stolz.", "Dazu passt nichts. Perfekt.", "Kühe werden weinen."].pick_random()
	sound.emit("fieps")
	_apply()

func _rebuild() -> void:
	_marks.text = "%s Käsemarken" % Economy.fmt(Profile.marks)
	for b: Button in _tabs.get_children():
		b.add_theme_stylebox_override("normal", Hud.style(Color("d98a1e") if b.get_meta("tab") == tab else Color("3a3d4d"), 8))
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_colors.visible = tab in Looks.COLORED
	_grid.columns = 2 if tab == "chars" else 3
	if tab == "chars":
		for i in Looks.CHARS.size():
			var ch: Array = Looks.CHARS[i]
			_cell(ch[0], ch[1], Profile.has_char(i), look == ch[3], pick_char.bind(i))
	else:
		for id: String in Looks.ITEMS[tab]:
			var it: Array = Looks.ITEMS[tab][id]
			_cell(it[0], it[1], Profile.has(tab, id), look[tab] == id, pick.bind(id))
	var price := 0
	if _want_char >= 0: price = Looks.CHARS[_want_char][1]
	elif _want[0] != "": price = Looks.ITEMS[_want[0]][_want[1]][1]
	_buy.text = "Kaufen für %s" % Economy.fmt(price) if price > 0 else "Gehört dir"
	_buy.disabled = price == 0

func _cell(title: String, price: int, has: bool, on: bool, go: Callable) -> void:
	var secret := price < 0 and not has
	var b := _button("???\nGeheim" if secret else title + ("" if has else "\n%s Marken" % Economy.fmt(price)), 16, Vector2(0, 58),
		Color("3f8f46") if on else (Color("3a3d4d") if has else Color("26262f")))
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.pressed.connect(go)
	_grid.add_child(b)
