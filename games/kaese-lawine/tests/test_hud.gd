# godot --headless --fixed-fps 60 --path . --script res://tests/test_hud.gd
# Bedienung: nichts ragt aus dem Bild oder überdeckt sich (alle Auflösungen), Mengenkauf, Einstieg, Erfolge, Speichern.
extends SceneTree

const SIZES := [[1280, 720, false], [1920, 1080, false], [3440, 1440, false], [2340, 1080, true], [1334, 750, true], [2048, 1536, true]]
var failed := 0
var g: Node

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond: failed += 1

func wait(n: int) -> void:
	for i in n: await physics_frame
	await process_frame

func _initialize() -> void:
	await process_frame
	Profile.write = false
	if await run() != true: ok(false, "Abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

## Rechteck des sichtbaren Inhalts (bei Text nur die Schrift, nicht der leere Kasten)
func rect(c: Control) -> Rect2:
	var r: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size)      # stimmt auch für gedrehte Pfeile
	if c is Label and c.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var w := 0.0
		for line in c.text.split("\n"): w = maxf(w, c.get_theme_font("font").get_string_size(line, 0, -1, c.get_theme_font_size("font_size")).x)
		var h: float = c.get_line_count() * c.get_line_height()
		r.position.x += {0: 0.0, 1: (r.size.x - w) / 2, 2: r.size.x - w}.get(c.horizontal_alignment, 0.0)
		r.size = Vector2(w, h)
	return r

func parts() -> Array:
	var out: Array = []
	for c in g.hud._root.get_children() + g.hud._title.get_children() + g.hud._mid.get_children():
		if not c is Control or not c.is_visible_in_tree() or c in [g.hud._title, g.hud._white, g.hud._mid, g.hud._ptr]: continue
		if c is Label and c.text == "": continue
		if rect(c).size.x > 1.0: out.append(c)
	return out

func clean(label: String) -> void:
	await wait(4)
	var full: Rect2 = Rect2(Vector2.ZERO, g.hud._root.size)
	var list := parts()
	var bad := ""
	for i in list.size():
		if not full.grow(1).encloses(rect(list[i])): bad += "\n      Rand: %s %s" % [name_of(list[i]), rect(list[i])]
		for j in range(i + 1, list.size()):
			if rect(list[i]).grow(-3).intersects(rect(list[j]).grow(-3)): bad += "\n      Überdeckt: %s %s  mit  %s %s" % [name_of(list[i]), rect(list[i]), name_of(list[j]), rect(list[j])]
	ok(bad == "", "%s (%d Teile)%s" % [label, list.size(), bad])

func name_of(c: Control) -> String:
	if "text" in c: return c.text.left(24)
	return "links" if c == g.hud._panel else "Menü" if c == g.hud._menu else c.get_class()

## Fenster: Rahmen im Bild, alles außerhalb von Rolllisten im Rahmen, Knopftexte passen
func window(label: String) -> void:
	await wait(3)
	var full := Rect2(Vector2.ZERO, g.hud._root.size)
	var bad := ""
	for c in g.panels.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c.top_level: continue
		var up: Node = c.get_parent()
		var rolls := false
		while up != g.panels:
			if up is ScrollContainer or up == g.panels._reel: rolls = true
			up = up.get_parent()
		var r: Rect2 = c.get_global_rect()
		if not rolls and not full.grow(1).encloses(r): bad += "\n      Rand: %s %s" % [name_of(c), r]
		if rolls and (r.position.x < -1.0 or r.end.x > full.end.x + 1.0) and not g.panels.page == "slot": bad += "\n      Breite: %s %s" % [name_of(c), r]
		if c is Label and c.autowrap_mode == TextServer.AUTOWRAP_OFF and not c.clip_text and c.get_parent() is Button and rect(c).size.x > c.size.x + 1: bad += "\n      Text zu lang: " + c.text
	if g.panels.page == "shop":
		for c in g.panels._cards:
			var end: float = (c.next if c.next.text != "" else c.now).get_global_rect().end.x
			var top: float = (c.tip if c.tip.text != "" else c.lvl).get_global_rect().end.x
			if maxf(end, top) > minf(rect(c.cost).position.x, rect(c.wait).position.x): bad += "\n      Karte zu voll: %s %s" % [c.id, c.now.text + " > " + c.next.text]
	ok(bad == "", label + bad)

func run() -> bool:
	Farm.reset()
	Farm.sold = 0.0
	Empire.reset()
	Quests.level = {}
	Quests.active = []
	Quests.fill()
	Profile.stats = {}
	Profile.feats = {}

	# Mengenkauf
	Farm.bank = 1000.0
	var o := Calc.offer(false, "kuh", 10)
	var sum := 0.0
	for i in 10: sum += roundf(Farm.LIST.kuh.cost * pow(Farm.LIST.kuh.grow, i))
	ok(o == [10, sum], "x10 kostet genau die zehn Stufen (%s)" % Economy.fmt(sum))
	ok(Calc.buy(false, "kuh", 10) == 0 and Farm.level("kuh") == 0 and Farm.bank == 1000.0, "x10 ohne genug Geld kauft nichts")
	o = Calc.offer(false, "kuh", 0)
	var e := Calc.effect(false, "kuh", o[0])
	ok(e == ["Kühe: 1", str(1 + o[0])] and Farm.level("kuh") == 0, "Max zeigt %s > %s, ohne etwas zu ändern" % e)
	ok(Calc.buy(false, "kuh", 0) == o[0] and Farm.level("kuh") == o[0] and is_equal_approx(Farm.bank, 1000.0 - o[1]) and not Farm.can_buy("kuh"), "Max kauft %d Kühe, danach reicht es für keine mehr" % o[0])
	Farm.lv.kuh = Farm.LIST.kuh.max
	Farm.bank = 1e30
	ok(Calc.offer(false, "kuh", 0)[0] == 0 and Calc.buy(false, "kuh", 0) == 0 and Calc.effect(false, "kuh", 0)[1] == "", "voll ausgebaut: nichts mehr zu kaufen")
	Farm.sold = 0.0
	ok(Calc.buy(true, "stall", 1) == 0, "gesperrtes Gebäude lässt sich nicht kaufen")
	Farm.sold = 1e6
	ok(Calc.buy(true, "stall", 0) == Empire.MAX and Empire.maxed("stall"), "Gebäude auf Max")
	for id: String in Farm.LIST: Calc.effect(false, id, 3)
	Empire.reset()

	# Einkommen und Wartezeit stimmen mit der echten Automatik überein
	Farm.reset()
	for id in ["robo", "senn", "helper"]: Farm.lv[id] = 3
	for i in 300: Farm.tick(1.0)
	Farm.bank = 0.0
	for i in 100: Farm.tick(1.0)
	ok(absf(Farm.bank / 100.0 / Calc.income() - 1.0) < 0.1, "Taler/s stimmt: %.2f gezeigt, %.2f echt" % [Calc.income(), Farm.bank / 100.0])
	ok(Calc.jam()[0] != "" and Calc.tip() in Farm.LIST, "Engpass: %s" % Calc.jam()[0])

	# Einstieg: Schritt für Schritt bis zur Automatik
	Farm.reset()
	Farm.sold = 0.0
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(20)
	ok(g.hud.todo().begins_with("1.") and Guide.step().at == "cow", g.hud.todo())
	g.hud.title(false)
	g.walker.place(-4.0, -4.0)
	await wait(10)
	ok(g.guide.visible and g.guide.position.distance_to(g.track.world(1.0, -7.0)) < 6.0, "Pfeil steht über der Kuh")
	Farm.milk = 25.0
	ok(Guide.step().at == "kettle" and g.hud.todo().begins_with("2."), g.hud.todo())
	Farm.stock = 5.0
	ok(Guide.step().at == "start" and g.hud.todo().begins_with("3."), g.hud.todo())
	Farm.sold = 5.0
	Farm.bank = 20.0
	ok(g.hud.todo().begins_with("4. Noch 5 Taler"), g.hud.todo().replace("\n", " / "))
	Farm.bank = 30.0
	await wait(5)
	ok(Guide.step().at == "shop:stall" and g.hud._down.visible and g.hud._badge.visible, g.hud.todo().replace("\n", " / "))
	g.panels.shop_tab = "ki"
	g.open_panel("shop")
	ok(g.panels.shop_tab == "stall", "Shop öffnet gleich den richtigen Reiter")
	var heard: Array = []
	g.panels.building_bought.connect(func(id: String) -> void: heard.append(id))
	g.panels._cards[0].b.pressed.emit()
	ok(Farm.level("kuh") == 1 and g._cows.size() == 2 and heard.is_empty(), "Klick im Shop kauft die zweite Kuh, sie steht da")
	g.panels.close()
	ok(g.hud.todo().begins_with("5."), g.hud.todo().replace("\n", " / "))
	Farm.sold = 20.0
	Farm.bank = 200.0
	ok(Guide.step().at == "shop:imperium" and g.hud.todo().begins_with("6."), g.hud.todo().replace("\n", " / "))
	g.open_panel("shop")
	g.panels._cards[0].b.pressed.emit()
	ok(Empire.level("stall") == 1 and heard == ["stall"], "erstes Gebäude gekauft, Signal building_bought kommt")
	g.panels.close()
	for id in ["robo", "senn", "helper"]:
		ok(g.hud.todo().contains(Farm.LIST[id].name), g.hud.todo().replace("\n", " / "))
		Farm.lv[id] = 1
	ok(g.hud.todo() == "", "danach ist der Einstieg vorbei")

	# Knöpfe mit dem Finger, auch mit dem zweiten
	Farm.stock = 5.0
	g.start_round()
	g.charge = 0.3
	var t := InputEventScreenTouch.new()
	t.pressed = true
	t.index = 1
	g.hud._go._gui_input(t)
	ok(g.state == 1, "LOS!-Knopf schiebt den Käse an")
	g.lead.global_position = g.track.world(300.0, 0.0, g.lead.r + 0.2)
	await wait(3)
	ok(g.hud._drop.visible, "Loslassen-Knopf ist da: " + g.hud._drop.text.replace("\n", " "))
	g.hud._drop._gui_input(t)
	ok(g.state == 2 and Feats.value("bail") == 1.0, "Loslassen-Knopf springt ab")
	g._to_alm()

	# Auflösungen
	Farm.lv = {}
	for id: String in Farm.LIST: Farm.lv[id] = mini(12, Farm.LIST[id].max - 1)
	for s in SIZES:
		root.size = Vector2i(s[0], s[1])
		if s[2]: g.hud.set_touch()
		await wait(3)
		var tag := "%dx%d%s" % [s[0], s[1], " Touch" if s[2] else ""]
		var want := Vector2(s[0], s[1]) / minf(s[0] / 1280.0, s[1] / 720.0) / (1.2 if s[2] else 1.0)
		if not g.hud._root.size.is_equal_approx(want.round()) and g.hud._root.size.distance_to(want) > 3.0: ok(false, "Bildgröße %s statt %s" % [g.hud._root.size, want])
		g._to_alm()
		Farm.sold = 0.0
		Farm.stock = 0.0
		Farm.milk = 0.0
		g.walker.place(0.0, -5.0)
		g.hud.title(true)
		g.hud.toast("Während du weg warst: 123.456 Käse verkauft, +12,34 Mio. Taler")
		await clean(tag + " Titel")
		g.hud.title(false)
		Farm.sold = 987654.0
		Farm.bank = 1.23e13
		Farm.stock = 3.2e5
		Empire.reset()
		for id in ["robo", "senn", "helper"]: Farm.lv[id] = 0
		g.hud.talk("Kessel", "Zu wenig Milch! Ein Käse braucht 5 Liter. Ab zur Kuh. Und zwar ein bisschen flott, bitte!")
		await clean(tag + " Alm mit Aufgabe, Meldung, Gespräch")
		for id in ["robo", "senn", "helper"]: Farm.lv[id] = 12
		Empire.lv = {"stall": 3}
		await clean(tag + " Alm spät")
		g.open_panel("shop")
		for bank in [0.0, 1.0e14]:
			for tab in Farm.TABS.keys() + ["imperium"]:
				for a in [1, 10, 0]:
					Farm.bank = bank
					g.panels.shop_tab = tab
					g.panels.amount = a
					g.panels.open_shop()
					if a == 0 or tab == "fahrt": await window("%s Shop %s Menge %d, Konto %s" % [tag, tab, a, Economy.fmt(bank)])
		g.panels.amount = 1
		for page in ["open_feats", "open_options", "open_maps", "open_slot", "open_friends"]:
			g.panels.call(page)
			await window("%s %s" % [tag, page])
		g.panels.feat_tab = "stats"
		g.panels.open_feats()
		await window(tag + " Statistik")
		g.panels.feat_tab = "feats"
		g.panels.close()
		Farm.stock = 1e6
		g.start_round()
		g._set_ride("stampede")
		await clean(tag + " Anschieben")
		g.launch(0.95)
		g.lead.global_position = g.track.world(320.0, 0.0, g.lead.r + 0.2)
		g.combo = 12
		g.combo_t = 9.0
		g.hud.toast("SHINY-KÄSE! Bring ihn heil ins Tal")
		await clean(tag + " Fahrt")
		g._on_finish(g.lead)
		await clean(tag + " Ergebnis")
	g._to_alm()

	# Erfolge
	Profile.feats = {}
	Profile.stats = {}
	Farm.sold = 0.0
	Farm.reset()
	Empire.reset()
	Quests.level = {}
	Profile.secrets = {}
	Profile.rounds = 0
	Farm.gold = 0
	ok(Feats.LIST.size() >= 25 and Feats.check().is_empty(), "%d Erfolge, am Anfang keiner geschafft" % Feats.LIST.size())
	var m := Profile.marks
	for i in 10: g.quest("milk", 1)
	ok(Feats.check() == ["milch1"] and Profile.marks == m + 20 and Feats.check().is_empty(), "Erfolg gibt genau einmal Marken")
	Feats.count("combo", 60)
	Feats.count("combo", 10)
	ok(Feats.value("combo") == 60.0 and "kombo" in Feats.check(), "Bestwerte werden nicht kleiner")
	for id: String in Feats.LIST:
		if Feats.value(Feats.LIST[id][2]) < 0.0: ok(false, "Zähler " + id)

	# Gamepad: der erste Knopfdruck gibt einem Knopf den Fokus
	g.open_panel("shop")
	var j := InputEventJoypadButton.new()
	j.button_index = JOY_BUTTON_DPAD_DOWN
	j.pressed = true
	g.panels._input(j)
	await wait(2)
	ok(root.gui_get_focus_owner() is Button and g.panels.is_ancestor_of(root.gui_get_focus_owner()), "Shop geht auch mit Gamepad")
	g.panels.pad = false
	g.panels.close()

	# Einstellungen
	g.open_panel("options")
	g.panels.find_child("vol_music", true, false).value = 0.5
	ok(is_equal_approx(Profile.vol_music, 0.5) and absf(AudioServer.get_bus_volume_db(Settings.bus("Musik")) + 6.02) < 0.1, "Musikregler wirkt nur auf die Musik")
	ok(g.sfx._music.alm.bus == &"Musik" and g.sfx.roll.bus == &"Effekte", "Musik und Effekte getrennt")
	g.panels.find_child("sens", true, false).value = 2.0
	var y: float = g.yaw
	g._look(Vector2(100, 0))
	ok(is_equal_approx(y - g.yaw, 1.0), "Kamera-Tempo wirkt")

	# Speichern: neue Felder, alte und kaputte Stände
	Empire.lv = {"stall": 4}
	Profile.shake = false
	var d = JSON.parse_string(JSON.stringify(Profile.data()))
	Profile.read({})
	ok(Empire.level("stall") == 0 and Profile.shake and Profile.feats.is_empty() and Profile.sens == 1.0, "alter Stand ohne neue Felder: Grundwerte")
	var junk := {}
	for k: String in d: junk[k] = [1, {"x": null}]
	Profile.read(junk)
	for k: String in d: junk[k] = {"q": []}
	junk.quests = [{"k": "milk", "goal": "viel", "p": []}]
	Profile.read(junk)
	ok(Quests.active.size() == 3 and Profile.marks == 0, "kaputter Stand stürzt nicht ab")
	Profile.read(d)
	ok(Empire.level("stall") == 4 and not Profile.shake and Profile.feats.has("milch1") and Feats.value("combo") == 60.0 and is_equal_approx(Profile.vol_music, 0.5), "alles kommt gleich zurück")

	# Löschen braucht drei Klicks
	Farm.sold = 777.0
	g.panels.open_options()
	var w: Button = g.panels.find_child("wipe", true, false)
	w.pressed.emit()
	w.pressed.emit()
	ok(Farm.sold == 777.0, "zweimal klicken löscht noch nichts")
	g.panels.wiped.disconnect(g.panels.wiped.get_connections()[0].callable)
	w.pressed.emit()
	ok(Farm.sold == 0.0 and Empire.lv.is_empty() and Profile.feats.is_empty() and is_equal_approx(Profile.vol_music, 0.5), "dritter Klick löscht alles, Einstellungen bleiben")

	# Datei: Sicherung greift, wenn die Hauptdatei kaputt ist (nur wenn hier kein echter Stand liegt)
	if not FileAccess.file_exists(Profile.PATH):
		Profile.write = true
		Profile.marks = 11
		Profile.save()
		Profile.marks = 22
		Profile.save()
		var f := FileAccess.open(Profile.PATH, FileAccess.WRITE)
		f.store_string("{kaputt")
		f.close()
		Profile.loaded = false
		Profile.marks = 0
		Profile.load_file()
		ok(Profile.marks == 11, "kaputte Datei: Sicherung geladen")
		Profile.write = false
		for x in [Profile.PATH, Profile.PATH + ".alt"]: DirAccess.remove_absolute(x)
	return true
