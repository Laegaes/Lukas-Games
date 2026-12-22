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

const CELL := 118.0
const STOP := 40

var page := ""
var shop_tab := "stall"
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
	p.add_theme_stylebox_override("panel", Hud.style(Color(0.1, 0.09, 0.13, 0.94), 20))
	add_child(p)
	p.set_anchors_preset(PRESET_VCENTER_WIDE)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.0
	p.anchor_bottom = 1.0
	p.offset_left = -w / 2
	p.offset_right = w / 2
	p.offset_top = 18
	p.offset_bottom = -18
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

func close() -> void:
	if pulling or not visible:
		return
	visible = false
	page = ""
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

# --- Käserei: dauerhafte Upgrades ----------------------------------------

func open_shop() -> void:
	_begin("Shop", "shop")
	_info = Hud.text("", 18, Color("d8d4e4"))
	_box.add_child(_info)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_box.add_child(tabs)
	for t: String in Farm.TABS:
		var b := Hud.button(Farm.TABS[t], 21, Vector2(0, 50), Color("d98a1e") if t == shop_tab else Color("3a3d4d"))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			shop_tab = t
			open_shop())
		tabs.add_child(b)
	for id: String in Farm.LIST:
		if Farm.LIST[id].tab != shop_tab: continue
		var b := Hud.button("", 18, Vector2(0, 72), Color("3f8f46"))
		b.set_meta("id", id)
		b.pressed.connect(func() -> void:
			var ok := Farm.buy(id)
			sound.emit("cash" if ok else "quak", 1.0)
			if ok: bought.emit()
			_refresh_shop())
		for part in [["name", HORIZONTAL_ALIGNMENT_LEFT, 20], ["cost", HORIZONTAL_ALIGNMENT_RIGHT, 22]]:
			var l := Hud.text("", part[2], Color.WHITE)
			l.name = part[0]
			l.horizontal_alignment = part[1]
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			b.add_child(l)
			l.set_anchors_preset(PRESET_FULL_RECT)
			l.offset_left = 16
			l.offset_right = -16
		_box.add_child(b)
	var gap := Control.new()
	gap.size_flags_vertical = SIZE_EXPAND_FILL
	_box.add_child(gap)
	var p := Hud.button("", 18, Vector2(0, 60), Color("b0801a"))
	p.set_meta("id", "gold")
	var sure := [false]
	p.pressed.connect(func() -> void:
		if not sure[0]:
			sure[0] = true
			p.text = "Wirklich? Taler, Lager und Upgrades gehen auf null. Nochmal klicken zum Reifen."
			return
		sound.emit("fanfare", 1.0)
		Farm.prestige()
		bought.emit()
		open_shop()
		_confetti(Color("ffd23a")))
	_box.add_child(p)
	_refresh_shop()

func _refresh_shop() -> void:
	_info.text = {"stall": "Mehr Milch. Mit Robotern melkt sich die Kuh von allein.", "kueche": "Mehr und teurerer Käse. Mäuse rühren von allein.", "fahrt": "Für deine eigenen Fahrten ins Tal.", "ki": "Fahren den Käse ohne dich ins Tal, auch wenn das Spiel zu ist (bis 8 Stunden)."}[shop_tab]
	for b in _box.get_children():
		if not b.has_meta("id"): continue
		var id: String = b.get_meta("id")
		if id == "gold":
			b.disabled = Farm.ripe() < 1
			b.text = "REIFEKELLER: neu anfangen für +%d goldene Laibe (jeder +5 %% auf Milch und Preis, Gebäude bleiben, du hast %d)" % [Farm.ripe(), Farm.gold] if Farm.ripe() else "REIFEKELLER: ab %s verkauften Käsen (bisher %s)" % [Economy.fmt(Farm.GOLD_BASE), Economy.fmt(Farm.run)]
		else:
			b.get_node("name").text = "%s   Stufe %d\n%s" % [Farm.LIST[id].name, Farm.level(id), Farm.effect(id)]
	_process(0.0)

func _process(_dt: float) -> void:
	if page != "shop": return
	_have.text = "%s Taler   " % Economy.fmt(Farm.bank)
	for b in _box.get_children():
		if b.has_meta("id") and b.get_meta("id") != "gold":
			var id: String = b.get_meta("id")
			b.disabled = not Farm.can_buy(id)
			b.get_node("cost").text = "MAX" if Farm.maxed(id) else Economy.fmt(Farm.cost(id)) + " Taler"

# --- Bergkarte -----------------------------------------------------------

func open_maps() -> void:
	_begin("Bergkarte", "maps")
	_have.text = "Verkauft: %s Käse   " % Economy.fmt(Farm.sold)
	for i in Maps.LIST.size():
		var m: Dictionary = Maps.LIST[i]
		var open := Maps.open(i)
		var b := Hud.button("", 18, Vector2(0, 112), Color(m.g1).darkened(0.35) if open else Color("2a2a32"))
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
