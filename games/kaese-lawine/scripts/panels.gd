class_name Panels
extends Control
## Fenster auf der Alm: Käsomat (Skins ziehen), Bergkarte, Freunde.

signal closed
signal bought
signal sound(id: String, pitch: float)
signal skin_changed
signal map_chosen(i: int)
signal host_asked
signal join_asked(code: String)
signal leave_asked
signal building_bought(id: String)
signal wiped
signal graphics
signal counted(k: String, n: float)      # Zähler für Aufträge und Erfolge

const CELL := 118.0
const STOP := 40

var page := ""
var shop_tab := "melken"
var amount := 1               # Kaufmenge: 1, 10 oder 0 = Max
var feat_tab := "feats"
var pad := false              # Gamepad in der Hand: Knöpfe bekommen einen Rahmen
var pulling := false
var last := {}
var _box: VBoxContainer
var _reel: Control
var _strip: Control
var _info: Label
var _pull: Button
var _grid: GridContainer
var _have: Label
var _status: Label
var _name: LineEdit
var _tw: Tween
var _cell := 0
var _cards: Array = []        # Shop: {id, emp, b, ...}
var _list: ScrollContainer
var _tabs := {}
var _chain: Array = []
var _amounts: Array = []
var _gold: Button
var _party: Control           # Jubel nach einer neuen Maschine
var _party_t := 0.0
var _row_buys := 0            # Käufe in Folge: der Kling wird höher
var _row_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false

func _begin(title: String, id: String, w := 940.0) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	page = id
	visible = true
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Hud.style(Color(0.1, 0.09, 0.13, 0.96), 14))
	add_child(p)
	p.set_anchors_preset(PRESET_VCENTER_WIDE)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.0
	p.anchor_bottom = 1.0
	w = minf(w, get_viewport_rect().size.x - 24.0)
	p.offset_left = -w / 2
	p.offset_right = w / 2
	p.offset_top = 10
	p.offset_bottom = -10
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	p.add_child(_box)
	var h := HBoxContainer.new()
	_box.add_child(h)
	var t := Hud.text(title, 32, Color("ffe26b"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(t)
	_have = Hud.text("", 20, Color("9fe8ff"))
	h.add_child(_have)
	var x := Hud.button("Fertig", 18, Vector2(110, 44), Color("3f8f46"))
	x.pressed.connect(close)
	h.add_child(x)
	_focus.call_deferred()

## Gamepad: erst beim ersten Knopfdruck bekommen die Knöpfe einen Rahmen
func _input(e: InputEvent) -> void:
	if not visible: return
	if e is InputEventJoypadButton and e.pressed and is_instance_valid(_party):
		if _party_t < 4.6: _party_end()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton and not pad:
		pad = true
		_focus()
	elif e is InputEventMouseButton or e is InputEventScreenTouch: pad = false

func _focus() -> void:
	if not pad or not visible: return
	var sb := Hud.style(Color.TRANSPARENT, 8)
	sb.draw_center = false
	sb.set_border_width_all(4)
	sb.border_color = Color("fff2a0")
	var first: Control = null
	for b in find_children("*", "Button", true, false) + find_children("*", "HSlider", true, false):
		b.focus_mode = FOCUS_ALL
		if b is Button: b.add_theme_stylebox_override("focus", sb)
		if first == null and not (b is Button and b.text == "Fertig"): first = b
	if first and get_viewport().gui_get_focus_owner() == null: first.grab_focus()

func close() -> void:
	if pulling or not visible:
		return
	visible = false
	page = ""
	_party_end()
	if _name != null and is_instance_valid(_name):
		_store_name()
	closed.emit()

# --- Käsomat -------------------------------------------------------------

func open_slot() -> void:
	_begin("Käsomat 3000", "slot")
	_reel = Control.new()
	_reel.custom_minimum_size = Vector2(0, 138)
	_reel.clip_contents = true
	_box.add_child(_reel)
	var bg := ColorRect.new()
	bg.color = Color("1a1626")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	_reel.add_child(bg)
	_fill_reel("")
	var mark := ColorRect.new()
	mark.color = Color("ffe26b")
	mark.anchor_left = 0.5
	mark.anchor_right = 0.5
	mark.anchor_bottom = 1.0
	mark.offset_left = -2
	mark.offset_right = 2
	_reel.add_child(mark)
	_info = Hud.text("Wirf einen Shiny-Käse ein und zieh einen Käse-Skin.", 21, Color.WHITE)
	_box.add_child(_info)
	_pull = Hud.button("", 23, Vector2(0, 56), Color("d98a1e"))
	_pull.pressed.connect(pull)
	_box.add_child(_pull)
	var odds: Array = []
	for r in Skins.RARITY: odds.append("%s %d %%" % [r[0], r[2]])
	_box.add_child(Hud.text("   ".join(odds), 15, Color("b9b4c8")))
	_box.add_child(Hud.text("Spätestens jeder %d. Zug ist episch, jeder %d. legendär. Doppelte bringen Marken. Kein Echtgeld, nie." % [Skins.EPIC_PITY, Skins.LEGEND_PITY], 15, Color("b9b4c8")))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(sc)
	_grid = GridContainer.new()
	_grid.columns = 8
	_grid.size_flags_horizontal = SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	sc.add_child(_grid)
	_refresh_slot()

func _fill_reel(win: String) -> void:
	if _strip != null and is_instance_valid(_strip):
		_strip.queue_free()
	_strip = Control.new()
	_reel.add_child(_strip)
	_reel.move_child(_strip, 1)
	for i in STOP + 6:
		var id: String = win if i == STOP and win != "" else ""
		if id == "":
			var rar := Skins.pick_rarity(randf() * 100.0, 0, 0)
			id = Skins.LIST.keys().filter(func(k): return Skins.LIST[k][1] == rar).pick_random()
		var c := ColorRect.new()
		c.color = Skins.color(Skins.LIST[id][1]).darkened(0.45)
		c.position = Vector2(i * CELL + 3, 6)
		c.size = Vector2(CELL - 6, 126)
		_strip.add_child(c)
		var foot := ColorRect.new()
		foot.color = Skins.color(Skins.LIST[id][1])
		foot.position = Vector2(0, 118)
		foot.size = Vector2(CELL - 6, 8)
		c.add_child(foot)
		var ic := Skins.icon(id, 96)
		ic.position = Vector2(8, 11)
		c.add_child(ic)
	_cell = 0

func pull() -> void:
	if pulling:
		return
	last = Skins.pull()
	if last.is_empty():
		_info.text = "Kein Shiny da! Bring glitzernde Laibe heil ins Tal oder erledige Aufträge."
		sound.emit("quak", 1.0)
		return
	pulling = true
	_fill_reel(last.id)
	_pull.disabled = true
	_info.text = "Klonk ... der Käsomat rattert ..."
	sound.emit("klopf", 1.0)
	_refresh_have()
	var w := _reel.size.x
	_tw = create_tween()
	_tw.tween_method(func(k: float) -> void:
		_strip.position.x = -k
		var n := int((k + w / 2) / CELL)
		if n != _cell:
			_cell = n
			sound.emit("coin", 0.7), 0.0, (STOP + randf_range(0.2, 0.8)) * CELL - w / 2, 4.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	_tw.tween_interval(0.35)
	_tw.tween_callback(_reveal)

func _reveal() -> void:
	pulling = false
	var r: Array = Skins.RARITY[last.rarity]
	_info.text = "%s: %s%s" % [r[0].to_upper(), Skins.LIST[last.id][0], "  (doppelt: +%d Marken)" % last.marks if last.dup else "  NEU! Direkt angelegt."]
	_info.add_theme_color_override("font_color", Color(r[1]))
	if not last.dup: equip(last.id, false)
	sound.emit(["buy", "gate", "geheim", "fanfare", "jodel"][last.rarity], 1.0)
	if last.rarity >= 3:
		sound.emit("juhu", 1.0)
		_confetti(Color(r[1]))
	_refresh_slot()

func _confetti(col: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(size.x / 2, 150)
	p.amount = 140
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 2.2
	p.spread = 180
	p.initial_velocity_min = 180
	p.initial_velocity_max = 620
	p.gravity = Vector2(0, 700)
	p.scale_amount_min = 5
	p.scale_amount_max = 12
	p.color = col
	p.hue_variation_min = -0.12
	p.hue_variation_max = 0.12
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

func equip(id: String, loud := true) -> void:
	if id != "" and not Profile.skins.has(id):
		_info.text = "%s: noch nicht gezogen (%s)" % [Skins.LIST[id][0], Skins.RARITY[Skins.LIST[id][1]][0]]
		return
	Profile.skin = id
	Profile.save()
	if loud:
		sound.emit("buy", 1.0)
		_info.text = "Angelegt: " + (Skins.LIST[id][0] if id != "" else "Käse natur")
	skin_changed.emit()
	_refresh_slot()

func _refresh_have() -> void:
	_have.text = "Shiny-Käse: %d    Skins %d/%d   " % [Profile.shinies, Profile.skins.size(), Skins.LIST.size()]

func _refresh_slot() -> void:
	_refresh_have()
	_pull.disabled = pulling
	_pull.text = "Shiny-Käse einwerfen (du hast %d)" % Profile.shinies
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	for id: String in [""] + Skins.LIST.keys():
		var own: bool = id == "" or Profile.skins.has(id)
		var col := Color("8a7a50") if id == "" else Skins.color(Skins.LIST[id][1])
		var b := Hud.button("", 12, Vector2(100, 104), col.darkened(0.5 if own else 0.8))
		if Profile.skin == id:
			for st in ["normal", "hover"]:
				var sb: StyleBoxFlat = b.get_theme_stylebox(st)
				sb.set_border_width_all(4)
				sb.border_color = Color("fff2a0")
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(equip.bind(id))
		if id != "":
			var ic := Skins.icon(id, 66)
			(ic.material as ShaderMaterial).set_shader_parameter("dim", 0.0 if own else 0.82)
			ic.anchor_left = 0.5
			ic.anchor_right = 0.5
			ic.offset_left = -33
			ic.offset_right = 33
			ic.offset_top = 6
			ic.offset_bottom = 72
			b.add_child(ic)
		var l := Hud.text("Natur" if id == "" else Skins.LIST[id][0], 12, Color.WHITE if own else Color(1, 1, 1, 0.45))
		l.set_anchors_preset(PRESET_BOTTOM_WIDE)
		l.offset_top = -26
		b.add_child(l)
		_grid.add_child(b)

# --- Shop ----------------------------------------------------------------

func open_shop() -> void:
	if shop_tab != "imperium" and not shop_tab in Farm.TABS: shop_tab = "melken"
	_begin("Shop", "shop", 980.0)
	_cards.clear()
	_tabs.clear()
	_chain.clear()
	_amounts.clear()
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	_box.add_child(tabs)
	var all := Farm.TABS.duplicate()
	all["imperium"] = "Imperium"
	for t: String in all:
		var b := Hud.button(all[t], 18, Vector2(0, 48), Color("d98a1e") if t == shop_tab else Color("3a3d4d"))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for st in ["normal", "hover", "pressed"]: b.get_theme_stylebox(st).content_margin_left = 32
		var pic := Icon.make({"stall": "kuh", "kueche": "kessel", "auto": "band", "fahrt": "speed", "ki": "helper", "imperium": "fabrik"}.get(t, "star"), 24)
		pic.position = Vector2(7, 12)
		b.add_child(pic)
		b.pressed.connect(func() -> void:
			shop_tab = t
			open_shop())
		b.set_meta("tab", t)
		var l := Hud.text("", 16, Color.WHITE)
		l.add_theme_stylebox_override("normal", Hud.style(Color("d8362a"), 4))
		b.add_child(l)
		l.set_anchors_preset(PRESET_TOP_RIGHT)
		l.offset_left = -30
		l.offset_right = -4
		l.offset_top = 4
		l.offset_bottom = 30
		_tabs[t] = l
		tabs.add_child(b)
	_box.add_child(_chain_row())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_box.add_child(row)
	_info = Hud.text("", 17, Color("d8d4e4"))
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(_info)
	for a in [[1, "x1"], [10, "x10"], [0, "Max"]]:
		var b := Hud.button(a[1], 19, Vector2(68, 44), Color("3a3d4d"))
		b.pressed.connect(func() -> void:
			amount = a[0]
			sound.emit("coin", 1.0)
			_refresh_shop())
		b.set_meta("amount", a[0])
		row.add_child(b)
		_amounts.append(b)
	_list = ScrollContainer.new()
	_list.size_flags_vertical = SIZE_EXPAND_FILL
	_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.follow_focus = true
	_box.add_child(_list)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 7)
	_list.add_child(v)
	_gold = null
	if shop_tab == "imperium":
		var later := 0
		for id: String in Empire.LIST:
			if not Empire.unlocked(id): later += 1
			if later <= 3 or Empire.unlocked(id): v.add_child(_card(id, true))
		if later > 3: v.add_child(Hud.text("... und %d weitere Bauplätze. Noch streng geheim." % (later - 3), 17, Color("b9b4c8")))
	else:
		for id: String in Farm.LIST:
			if Farm.LIST[id].tab == shop_tab: v.add_child(_card(id, false))
		v.add_child(_gold_button())
	_refresh_shop()

## Die ganze Kette auf einen Blick: Hand = noch von Hand, Zahnrad = automatisch, der Engpass ist orange.
## Antippen springt zum passenden Upgrade.
func _chain_row() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for i in Calc.CHAIN.size():
		var c: Dictionary = Calc.CHAIN[i]
		var b := Hud.button("", 16, Vector2(0, 54), Color("26242f"))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.set_meta("id", "chain" + str(i))
		b.pressed.connect(func() -> void:
			sound.emit("coin", 1.2)
			jump_to(Calc.goal(i)))
		h.add_child(b)
		var ic := Icon.make(c.icon, 32)
		ic.position = Vector2(6, 11)
		b.add_child(ic)
		var how := Icon.make("hand", 20)         # Hand oder Zahnrad
		b.add_child(how)
		how.set_anchors_preset(PRESET_TOP_RIGHT)
		how.offset_left = -23
		how.offset_right = -3
		how.offset_top = 4
		how.offset_bottom = 24
		var out := {"b": b, "how": how, "on": null}
		for x in [["name", 16, 6], ["rate", 14, 28]]:
			var l := Hud.text("", x[1], Color.WHITE)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_child(l)
			l.set_anchors_preset(PRESET_TOP_WIDE)
			l.offset_left = 43
			l.offset_right = -2
			l.offset_top = x[2]
			out[x[0]] = l
		out.name.text = c.name
		_chain.append(out)
	return h

## Öffnet den Reiter eines Upgrades, rollt hin und lässt die Karte blinken
func jump_to(id: String) -> void:
	shop_tab = Farm.LIST[id].tab
	open_shop()
	for c in _cards:
		if c.id != id or c.emp: continue
		c.b.modulate = Color(1.9, 1.7, 1.0)
		c.b.create_tween().tween_property(c.b, "modulate", Color.WHITE, 0.9)
		await get_tree().process_frame
		if is_instance_valid(c.b) and is_instance_valid(_list): _list.ensure_control_visible(c.b)
		return

func _show_chain() -> void:
	var f := Calc.flow()
	var jam: int = Calc.jam()[2]
	for i in _chain.size():
		var c: Dictionary = _chain[i]
		var has := Farm.has(Calc.CHAIN[i].id)
		c.rate.text = "von Hand" if not has else {0: Farm.num(f[0]) + "/s", 2: Farm.num(f[1]) + "/s", 5: Farm.num(f[2]) + "/s"}.get(i, "läuft")
		if c.on == [has, i == jam]: continue
		c.on = [has, i == jam]
		c.how.id = "auto" if has else "hand"
		c.how.queue_redraw()
		c.rate.add_theme_color_override("font_color", Color("a8ffc0") if has else Color("ffe0b8"))
		var col := Color("b8581a") if i == jam else Color("23482f") if has else Color("35323f")
		for st in [["normal", col], ["hover", col.lightened(0.15)], ["pressed", col.darkened(0.2)]]: c.b.add_theme_stylebox_override(st[0], Hud.style(st[1], 6))

func _card(id: String, emp: bool) -> Button:
	var b := Hud.button("", 18, Vector2(0, 84), Color("35513a"))
	b.mouse_filter = MOUSE_FILTER_PASS           # Wischen scrollt die Liste
	b.set_meta("id", id)
	var tile := ColorRect.new()
	tile.color = Color(1, 1, 1, 0.1)
	tile.mouse_filter = MOUSE_FILTER_IGNORE
	tile.position = Vector2(8, 8)
	tile.size = Vector2(68, 68)
	b.add_child(tile)
	var ic := Icon.make(id, 56)
	ic.position = Vector2(14, 14)
	b.add_child(ic)
	var c := {"id": id, "emp": emp, "b": b, "icon": ic}
	var top := HBoxContainer.new()               # Name, Stufe, Tipp
	top.add_theme_constant_override("separation", 12)
	var mid := HBoxContainer.new()               # jetzt > danach
	mid.add_theme_constant_override("separation", 8)
	for h: HBoxContainer in [top, mid]:
		h.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(h)
		h.set_anchors_preset(PRESET_TOP_WIDE)
		h.offset_left = 88
		h.offset_right = -218
	top.offset_top = 7
	mid.offset_top = 33 if emp else 42
	c.name = _bit(top, 21, Color.WHITE)
	c.lvl = _bit(top, 16, Color("c9d8ff"))
	c.tip = _bit(top, 15, Color("ffd83d"))
	c.now = _bit(mid, 18, Color("dcd8e6"))
	c.sign = _bit(mid, 18, Color("ffb347"))
	c.next = _bit(mid, 19, Color("8dff9a"))
	if emp:
		var j := Hud.text(Empire.LIST[id].joke, 14, Color("b9b4c8"))
		j.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		j.clip_text = true
		b.add_child(j)
		j.set_anchors_preset(PRESET_TOP_WIDE)
		j.offset_left = 88
		j.offset_right = -218
		j.offset_top = 59
	for x in [["cost", 22, 14], ["wait", 15, 47]]:
		var l := Hud.text("", x[1], Color.WHITE)
		b.add_child(l)
		l.set_anchors_preset(PRESET_TOP_RIGHT)
		l.offset_left = -212
		l.offset_right = -10
		l.offset_top = x[2]
		c[x[0]] = l
	b.pressed.connect(_buy.bind(c))
	_cards.append(c)
	return b

func _bit(h: HBoxContainer, size: int, col: Color) -> Label:
	var l := Hud.text("", size, col)
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(l)
	return l

func _buy(c: Dictionary) -> void:
	var n := Calc.buy(c.emp, c.id, amount)
	if n < 1:
		sound.emit("quak", 1.0)
		return
	Feats.count("buys", n)
	var fresh := Calc.index(c.id) if not c.emp and Farm.level(c.id) == n else -1      # neue Maschine?
	if fresh >= 0: counted.emit("auto", 1)
	if c.id == "linien" and not c.emp: counted.emit("line", n)
	Quests.fill()                # was jetzt eine Maschine macht, ist kein Auftrag mehr
	_row_buys = mini(_row_buys + 1, 12) if _row_t > 0.0 else 0
	_row_t = 1.5
	sound.emit("cash", 1.0 + 0.06 * _row_buys)
	if c.emp: sound.emit("thud", 0.8)
	_cheer(c, n)
	bought.emit()
	if c.emp: building_bought.emit(c.id)
	_refresh_shop()
	if fresh >= 0: _machine_party(fresh)

## Aufblitzen, hüpfendes Bild und "+3" zum Mitfreuen
func _cheer(c: Dictionary, n: int) -> void:
	var b: Button = c.b
	b.modulate = Color(1.8, 1.8, 1.3)
	b.create_tween().tween_property(b, "modulate", Color.WHITE, 0.35)
	var ic: Icon = c.icon
	ic.scale = Vector2.ONE * 1.45
	ic.create_tween().tween_property(ic, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var l := Hud.text("+%d" % n, 34, Color("ffe26b"))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.09, 0.06))
	l.add_theme_constant_override("outline_size", 10)
	l.top_level = true
	b.add_child(l)
	l.position = b.global_position + Vector2(36, 4)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 46.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.25).set_delay(0.4)
	t.tween_callback(l.queue_free)
	var now := Calc.lvl(c.emp, c.id)
	if now / 10 > (now - n) / 10 or (c.emp and now == n):       # jede 10. Stufe und jedes neue Gebäude wird gefeiert
		_confetti(Color("ffd23a"))
		sound.emit("fanfare", 1.0)

## Großer Jubel nach jeder neuen Maschine, mit Vorher und Nachher. Antippen oder warten schließt ihn.
func _machine_party(i: int) -> void:
	_party_end()
	var c: Dictionary = Calc.CHAIN[i]
	var all := Calc.autos() == Calc.CHAIN.size()
	_party = Button.new()
	_party.focus_mode = FOCUS_NONE
	for st in ["normal", "hover", "pressed"]: _party.add_theme_stylebox_override(st, Hud.style(Color(0.03, 0.02, 0.06, 0.82)))
	add_child(_party)
	_party.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_party.pressed.connect(func() -> void:
		if _party_t < 4.6: _party_end())           # der Doppelklick vom Kaufen soll ihn nicht gleich wegwischen
	_party_t = 5.0
	var mid := CenterContainer.new()
	mid.mouse_filter = MOUSE_FILTER_IGNORE
	_party.add_child(mid)
	mid.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 16)
	mid.add_child(v)
	var t := Hud.text(c.cheer, 60, Color("ffd83d"))
	t.add_theme_color_override("font_outline_color", Color("5a2a08"))
	t.add_theme_constant_override("outline_size", 18)
	v.add_child(t)
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	for x in [["VORHER", [c.icon, "hand"], c.old, Color("4a2a2a"), Color("ffb0a0")], [], ["NACHHER", [c.id, "auto"], c.new, Color("1f4a2e"), Color("a8ffc0")]]:
		if x.is_empty():
			var arrow := Icon.make("down", 56)
			arrow.rotation = -PI / 2
			var hold := Control.new()              # Behälter setzen die Drehung sonst zurück
			hold.custom_minimum_size = Vector2(56, 56)
			hold.size_flags_vertical = SIZE_SHRINK_CENTER
			hold.mouse_filter = MOUSE_FILTER_IGNORE
			hold.add_child(arrow)
			h.add_child(hold)
			continue
		var p := PanelContainer.new()
		p.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", Hud.style(x[3], 14))
		h.add_child(p)
		var w := VBoxContainer.new()
		w.mouse_filter = MOUSE_FILTER_IGNORE
		w.custom_minimum_size.x = 300
		p.add_child(w)
		w.add_child(Hud.text(x[0], 20, x[4]))
		var pics := HBoxContainer.new()
		pics.mouse_filter = MOUSE_FILTER_IGNORE
		pics.alignment = BoxContainer.ALIGNMENT_CENTER
		w.add_child(pics)
		pics.add_child(Icon.make(x[1][0], 104))
		pics.add_child(Icon.make(x[1][1], 48))
		var l := Hud.text(x[2], 20, Color.WHITE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.y = 56
		w.add_child(l)
	v.add_child(Hud.text("ALLES LÄUFT VON ALLEIN! Füße hoch, Chef." if all else "Automatisiert %d/%d" % [Calc.autos(), Calc.CHAIN.size()], 30, Color("7dffb0")))
	var tip := Calc.next()
	v.add_child(Hud.text("Jetzt nur noch: größer, schneller, mehr Käse" if all else "Als Nächstes: %s" % Farm.LIST[tip].name, 19, Color("d8d4e4")))
	_confetti(Color("ffd23a"))
	sound.emit("etappe" if all else "fanfare", 1.0)
	sound.emit("juhu", 1.0)
	await get_tree().process_frame               # erst jetzt steht die Größe fest
	if not is_instance_valid(v) or not v.is_inside_tree(): return
	v.pivot_offset = v.size / 2
	v.scale = Vector2.ONE * 0.4
	v.create_tween().tween_property(v, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _party_end() -> void:
	if is_instance_valid(_party): _party.queue_free()
	_party = null

func _gold_button() -> Button:
	var p := Hud.button("", 17, Vector2(0, 56), Color("b0801a"))
	p.mouse_filter = MOUSE_FILTER_PASS
	p.set_meta("id", "gold")
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.pressed.connect(func() -> void:
		if not p.has_meta("sure"):
			p.set_meta("sure", Time.get_ticks_msec())
			p.text = "Wirklich? Taler, Lager und Upgrades gehen auf null, Gebäude bleiben. Nochmal klicken."
			return
		if Time.get_ticks_msec() - int(p.get_meta("sure")) < 600: return      # ein Doppelklick ist noch keine Antwort
		sound.emit("fanfare", 1.0)
		Farm.prestige()
		bought.emit()
		open_shop()
		_confetti(Color("ffd23a")))
	_gold = p
	return p

func _refresh_shop() -> void:
	_info.text = {"stall": "Mehr Milch. Mit Robotern melkt sich die Kuh von allein.", "kueche": "Mehr und teurerer Käse. Mäuse rühren von allein.", "auto": "Maschinen, die dir das Schuften abnehmen. Einmal kaufen, nie wieder schleppen.", "fahrt": "Für deine eigenen Fahrten ins Tal.", "ki": "Liefern ohne dich, auch wenn das Spiel zu ist (bis 8 Stunden).",
		"imperium": "Gebäude verstärken alles und bleiben für immer."}.get(shop_tab, "")
	for b: Button in _amounts:
		for st in ["normal", "hover"]: b.add_theme_stylebox_override(st, Hud.style(Color("d98a1e") if b.get_meta("amount") == amount else Color("3a3d4d"), 8))
	if _gold != null and not _gold.has_meta("sure"):
		_gold.disabled = Farm.ripe() < 1
		_gold.text = "REIFEKELLER: neu anfangen für +%d goldene Laibe (jeder +5 %% auf Milch und Preis, Gebäude bleiben, du hast %d)" % [Farm.ripe(), Farm.gold] if Farm.ripe() else "REIFEKELLER: ab %s verkauften Käsen (bisher %s)" % [Economy.fmt(Farm.GOLD_BASE), Economy.fmt(Farm.run)]
	_process(0.0)

func _process(dt: float) -> void:
	_row_t -= dt
	if is_instance_valid(_party):
		_party_t -= dt
		if _party_t <= 0.0: _party_end()
	if page != "shop": return
	var inc := Calc.income()
	_have.text = "%s Taler   +%s/s   " % [Economy.fmt(Farm.bank), Farm.num(inc)] if inc > 0.0 else "%s Taler   " % Economy.fmt(Farm.bank)
	for t: String in _tabs:
		var n := Calc.ready(t)
		_tabs[t].visible = n > 0
		_tabs[t].text = str(n)
	_show_chain()
	var tip := Calc.tip()
	for c in _cards: _show_card(c, tip)

func _show_card(c: Dictionary, tip: String) -> void:
	var emp: bool = c.emp
	var id: String = c.id
	var o := Calc.offer(emp, id, amount)
	var n := Calc.lvl(emp, id)
	var open := Calc.open(emp, id)
	var can: bool = open and o[0] > 0 and Farm.bank >= o[1]
	var d: Dictionary = Empire.LIST[id] if emp else Farm.LIST[id]
	c.b.disabled = not can
	c.icon.dim = not open
	c.name.text = d.name
	c.lvl.text = "" if not open else "noch nicht gebaut" if emp and n == 0 else "" if Calc.once(emp, id) else "noch von Hand" if n == 0 and not emp and Calc.index(id) >= 0 else "Stufe %d" % n
	c.tip.text = "TIPP" if id == tip and not emp else ""
	var e := Calc.effect(emp, id, o[0])
	c.now.text = e[0] if open else "Geheimer Bauplatz"
	c.sign.text = ">" if open and e[1] != "" else ""
	c.next.text = e[1] if open else ""
	if not open:
		c.cost.text = "ab %s Käse" % Economy.fmt(d.unlock)
		c.wait.text = "noch %s verkaufen" % Economy.fmt(ceilf(d.unlock - Farm.sold))
	elif o[0] < 1 and Calc.once(emp, id):
		c.cost.text = "GEKAUFT"
		c.wait.text = "läuft von allein"
	elif o[0] < 1:
		c.cost.text = "MAX"
		c.wait.text = "voll ausgebaut"
	else:
		c.cost.text = Economy.fmt(o[1]) + " Taler"
		c.wait.text = ("KAUFEN" if o[0] == 1 else "KAUFEN  +%d" % o[0]) if can else Calc.wait(o[1])
	c.cost.modulate = Color("8dff9a") if c.cost.text == "GEKAUFT" else Color("ffe26b") if can else Color(1, 1, 1, 0.65)

# --- Erfolge und Statistik -------------------------------------------------

func open_feats() -> void:
	_begin("Erfolge" if feat_tab == "feats" else "Statistik", "feats")
	_have.text = "%d / %d geschafft   " % [Profile.feats.size(), Feats.LIST.size()]
	var tabs := HBoxContainer.new()
	_box.add_child(tabs)
	for t in [["feats", "Erfolge"], ["stats", "Statistik"]]:
		var b := Hud.button(t[1], 20, Vector2(0, 48), Color("d98a1e") if t[0] == feat_tab else Color("3a3d4d"))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			feat_tab = t[0]
			open_feats())
		tabs.add_child(b)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box.add_child(sc)
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	sc.add_child(g)
	if feat_tab == "stats":
		for x in Feats.PAGE:
			var h := HBoxContainer.new()
			_plate(g, Color("26242f")).add_child(h)
			var a := _bit(h, 19, Color("d8d4e4"))
			a.text = x[0]
			a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			a.size_flags_horizontal = SIZE_EXPAND_FILL
			_bit(h, 21, Color("ffe26b")).text = Feats.show(x[1])
		return
	var part := func(id: String) -> float: return -1.0 if Profile.feats.has(id) else minf(Feats.value(Feats.LIST[id][2]) / Feats.LIST[id][3], 1.0)
	var ids: Array = Feats.LIST.keys()
	ids.sort_custom(func(a, b): return part.call(a) > part.call(b))      # fast Geschafftes zuerst, Fertiges ans Ende
	for id: String in ids:
		var f: Array = Feats.LIST[id]
		var done: bool = Profile.feats.has(id)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		_plate(g, Color("4a3f1c") if done else Color("26242f")).add_child(h)
		h.add_child(Icon.make("trophy" if done else "lock", 44))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 1)
		h.add_child(v)
		var third := "geschafft" if done else "%s / %s     +%d Marken" % [Economy.fmt(minf(Feats.value(f[2]), f[3])), Economy.fmt(f[3]), f[4]]
		for x in [[f[0], 19, Color("ffe26b") if done else Color.WHITE], [f[1], 15, Color("c9c4d6")], [third, 15, Color("8dff9a") if done else Color("9fe8ff")]]:
			var l := Hud.text(x[0], x[1], x[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			v.add_child(l)

func _plate(g: Control, col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Hud.style(col, 9))
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.mouse_filter = MOUSE_FILTER_PASS
	g.add_child(p)
	return p

# --- Einstellungen ---------------------------------------------------------

func open_options() -> void:
	_begin("Einstellungen", "options", 760.0)
	for x in [["Alles laut", "volume", 0.0, 1.0], ["Musik", "vol_music", 0.0, 1.0], ["Effekte", "vol_fx", 0.0, 1.0], ["Kamera-Tempo", "sens", 0.3, 2.5]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		_box.add_child(h)
		var l := Hud.text(x[0], 21, Color.WHITE)
		l.custom_minimum_size.x = 170
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
		var s := HSlider.new()
		s.name = x[1]
		s.min_value = x[2]
		s.max_value = x[3]
		s.step = 0.05
		s.value = {"volume": Profile.volume, "vol_music": Profile.vol_music, "vol_fx": Profile.vol_fx, "sens": Profile.sens}[x[1]]
		s.focus_mode = FOCUS_NONE
		s.custom_minimum_size.y = 46
		s.size_flags_horizontal = SIZE_EXPAND_FILL
		for part in [["slider", Color(0, 0, 0, 0.6)], ["grabber_area", Color("d98a1e")], ["grabber_area_highlight", Color("f0a838")]]:
			s.add_theme_stylebox_override(part[0], Hud.style(part[1], 6))
		h.add_child(s)
		var n := Hud.text("%d %%" % roundi(s.value * 100), 20, Color("ffe26b"))
		n.custom_minimum_size.x = 76
		h.add_child(n)
		s.value_changed.connect(func(v: float) -> void:
			match x[1]:
				"volume": Profile.volume = v
				"vol_music": Profile.vol_music = v
				"vol_fx": Profile.vol_fx = v
				"sens": Profile.sens = v
			n.text = "%d %%" % roundi(v * 100)
			Settings.apply())
		s.drag_ended.connect(func(_c: bool) -> void:
			if x[1] in ["volume", "vol_fx"]: sound.emit("coin", 1.0)
			Profile.save())
	_switch("Kamera-Wackeln", func(): return Profile.shake, func() -> void: Profile.shake = not Profile.shake)
	_switch("Vollbild (F11)", Settings.full, Settings.toggle_full)
	_grafik()
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	_box.add_child(gap)
	var step := [0]
	var w := Hud.button("Spielstand löschen", 17, Vector2(0, 54), Color("a03a34"))
	w.size_flags_horizontal = SIZE_EXPAND_FILL
	var reihe := HBoxContainer.new()               # nebeneinander, damit es auf Handys nicht zu hoch wird
	reihe.add_theme_constant_override("separation", 8)
	_box.add_child(reihe)
	w.name = "wipe"
	w.pressed.connect(func() -> void:
		step[0] += 1
		sound.emit("quak", 1.0)
		if step[0] == 1: w.text = "Wirklich? Kühe, Käse, Imperium: alles futsch!"
		elif step[0] == 2: w.text = "Ganz, ganz sicher? Das geht nie wieder zurück!"
		else:
			Profile.wipe()
			visible = false
			page = ""
			wiped.emit())
	reihe.add_child(w)
	if not OS.has_feature("web"):
		var q := Hud.button("Speichern und beenden", 17, Vector2(0, 54), Color("3a3d4d"))
		q.pressed.connect(func() -> void:
			Profile.save()
			get_tree().quit())
		reihe.add_child(q)

func _grafik() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_box.add_child(h)
	var l := Hud.text("Grafik", 21, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	var all: Array = []
	var look := func() -> void:
		for i in 3:
			for st in ["normal", "hover"]: all[i].add_theme_stylebox_override(st, Hud.style(Color("3f8f46") if i == Profile.grafik else Color("5a5563"), 8))
	for i in 3:
		var b := Hud.button(Settings.STUFEN[i], 20, Vector2(110, 46), Color("3a3d4d"))
		b.name = "grafik%d" % i
		b.pressed.connect(func() -> void:
			Profile.grafik = i
			look.call()
			graphics.emit()
			sound.emit("coin", 1.0)
			Profile.save())
		all.append(b)
		h.add_child(b)
	look.call()

func _switch(t: String, on: Callable, flip: Callable) -> void:
	var h := HBoxContainer.new()
	_box.add_child(h)
	var l := Hud.text(t, 21, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	var b := Hud.button("", 20, Vector2(110, 46), Color("3a3d4d"))
	var look := func() -> void:
		b.text = "AN" if on.call() else "AUS"
		for st in ["normal", "hover"]: b.add_theme_stylebox_override(st, Hud.style(Color("3f8f46") if on.call() else Color("5a5563"), 8))
	b.pressed.connect(func() -> void:
		flip.call()
		sound.emit("coin", 1.0)
		look.call()
		Profile.save())
	look.call()
	h.add_child(b)

# --- Bergkarte -----------------------------------------------------------

func open_maps() -> void:
	_begin("Bergkarte", "maps")
	_have.text = "Verkauft: %s Käse   " % Economy.fmt(Farm.sold)
	for i in Maps.LIST.size():
		var m: Dictionary = Maps.LIST[i]
		var open := Maps.open(i)
		var b := Hud.button("", 18, Vector2(0, 104), Color(m.g1).darkened(0.35) if open else Color("2a2a32"))
		b.size_flags_vertical = SIZE_EXPAND_FILL
		b.disabled = not open
		if i == Maps.cur:
			for st in ["normal", "hover"]:
				var sb: StyleBoxFlat = b.get_theme_stylebox(st)
				sb.set_border_width_all(4)
				sb.border_color = Color("fff2a0")
		b.pressed.connect(func() -> void:
			sound.emit("jodel", 1.0)
			map_chosen.emit(i))
		_box.add_child(b)
		var a := Hud.text(m.name + ("   (hier bist du)" if i == Maps.cur else ""), 27, Color.WHITE if open else Color("8a8a96"))
		a.set_anchors_preset(PRESET_TOP_WIDE)
		a.offset_top = 14
		b.add_child(a)
		var d := Hud.text("%s   Geld x%s" % [m.text, str(m.pay).replace(".", ",")] if open else "Ab %s verkauften Käsen" % Economy.fmt(m.need), 18, Color("f0ead8") if open else Color("8a8a96"))
		d.set_anchors_preset(PRESET_TOP_WIDE)
		d.offset_top = 56
		b.add_child(d)

# --- Freunde -------------------------------------------------------------

func open_friends() -> void:
	_begin("Mit Freunden rollen", "friends", 760.0)
	_box.add_child(Hud.text("Bis zu 6 Spieler, jeder an seinem eigenen Gerät. Einer lädt ein, die anderen geben den Code ein.", 18, Color("d8d4e4")))
	_box.add_child(Hud.text("Dein Name", 18, Color("9fe8ff")))
	_name = _field(Profile.pname, "Name", 14)
	_name.text_changed.connect(func(_t: String) -> void: _store_name())
	for l in _box.get_children():
		if l is Label: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status = Hud.text("", 22, Color("ffe26b"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if Net.on():
		_box.add_child(Hud.text("Dein Code", 18, Color("9fe8ff")))
		_box.add_child(Hud.text(Net.code, 64, Color("7dff8a")))
		var out := Hud.button("Gruppe verlassen", 20, Vector2(0, 54), Color("a03a34"))
		out.pressed.connect(func() -> void:
			leave_asked.emit()
			open_friends())
		_box.add_child(out)
	else:
		var h := Hud.button("Freunde einladen", 24, Vector2(0, 62), Color("3f8f46"))
		h.pressed.connect(func() -> void: host_asked.emit())
		_box.add_child(h)
		_box.add_child(Hud.text("oder Code eingeben", 18, Color("9fe8ff")))
		var f := _field("", "ABCDE", 5)
		f.add_theme_font_size_override("font_size", 36)
		var j := Hud.button("Beitreten", 24, Vector2(0, 62), Color("2f6fb0"))
		var go := func(_x = null) -> void:
			if f.text.strip_edges().length() == 5: join_asked.emit(f.text.strip_edges().to_upper())
			else: status("Der Code hat 5 Buchstaben.")
		j.pressed.connect(go)
		f.text_submitted.connect(go)
		_box.add_child(j)
	_box.add_child(_status)
	_box.add_child(Hud.text("Zusammen rollen bringt +25 % Geld, wenn ihr nah beieinander seid. Käserausch ist ansteckend!\nDie Verbindung läuft direkt zwischen euren Geräten. Spiel nur mit Leuten, die du kennst.", 15, Color("b9b4c8")))
	(_box.get_child(-1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func status(t: String) -> void:
	if _status != null and is_instance_valid(_status): _status.text = t

func _store_name() -> void:
	Profile.pname = _name.text.strip_edges().left(14) if _name.text.strip_edges() != "" else "Senn"
	Profile.save()

func _field(t: String, hint: String, n: int) -> LineEdit:
	var f := LineEdit.new()
	f.text = t
	f.placeholder_text = hint
	f.max_length = n
	f.alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.custom_minimum_size.y = 50
	f.add_theme_font_size_override("font_size", 24)
	_box.add_child(f)
	return f
