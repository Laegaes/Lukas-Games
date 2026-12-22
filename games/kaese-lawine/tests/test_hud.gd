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

## Zahl auf der Kette, Chip oder Karte
func card(id: String) -> Dictionary:
	for c in g.panels._cards:
		if c.id == id: return c
	return {}

func chips() -> Array: return g.hud._chips.keys().filter(func(k): return g.hud._chips[k].visible)

func say(at: String, text: String) -> void:
	ok(Guide.step().at == at and g.hud.todo().contains(text), g.hud.todo().replace("\n", " / "))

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
		for b: Button in g.panels.find_children("*", "Button", true, false).filter(func(x): return x.has_meta("tab")):
			var room: float = b.size.x - b.get_theme_stylebox("normal").content_margin_left - 8 - (28 if g.panels._tabs[b.get_meta("tab")].visible else 0)
			var need: float = b.get_theme_font("font").get_string_size(b.text, 0, -1, 18).x
			if need > room: bad += "\n      Reiter zu eng: %s braucht %d, hat %d" % [b.text, need, room]
		for c in g.panels._chain:
			if rect(c.name).intersects(c.how.get_global_rect()): bad += "\n      Kette: %s unter dem Zeichen" % c.name.text
			for l in [c.name, c.rate]:
				if rect(l).size.x > l.size.x: bad += "\n      Kette zu eng: " + l.text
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

	# Einkommen gegen die echte Automatik: 60 Sekunden, alle 64 Kombinationen der Maschinen, leer und mit Vorrat
	var worst := 0.0
	var where := ""
	for bits in 64:
		for store in [0.0, 37.0, 5000.0]:
			Farm.reset()
			for i in 6:
				if bits & (1 << i): Farm.lv[Calc.CHAIN[i].id] = 1 if Farm.LIST[Calc.CHAIN[i].id].max == 1 else 3
			Farm.lv.linien = bits % 3
			Farm.milk = store * 5.0
			Farm.stock = store
			Farm.raw = store
			Farm.done = store
			Farm.tick(0.0)
			var say_inc := Calc.income()
			var before := Farm.bank
			for i in 600: Farm.tick(0.1)
			var real := (Farm.bank - before) / 60.0
			var off := absf(real - say_inc) / maxf(real, 0.01)
			if off > worst:
				worst = off
				where = "Maschinen %s, Vorrat %d: %.3f gezeigt, %.3f echt" % [String.num_int64(bits, 2), store, say_inc, real]
			if store == 0.0 and bits != 63 and say_inc > 0.0: ok(false, "ohne alle sechs Maschinen fließt nichts (%d)" % bits)
	ok(worst < 0.03, "Taler/s stimmt über 60 Sekunden, größte Abweichung %.1f %%   %s" % [worst * 100, where])
	Farm.reset()
	for x in Calc.CHAIN: Farm.lv[x.id] = 1
	ok(Calc.income() > 0.0 and Calc.wait(Farm.bank + Calc.income() * 90.0) == "in 2 Min.", "Wartezeit: " + Calc.wait(Farm.bank + Calc.income() * 90.0))
	for x in Calc.CHAIN:
		Farm.reset()
		for y in Calc.CHAIN: Farm.lv[y.id] = 0 if x == y else 1
		var jam := Calc.jam()
		ok(jam[2] == Calc.index(x.id) and Calc.tip() == x.id and Calc.autos() == 5 and Calc.income() == 0.0, "nur %s fehlt: %s" % [x.name, jam[0]])
	Farm.reset()
	for x in Calc.CHAIN: Farm.lv[x.id] = 1
	Farm.lv.robo = 30
	Farm.lv.senn = 20
	ok(Calc.jam()[2] == 5, "alles automatisch, Fahrer bremsen: " + Calc.jam()[0])
	Farm.lv.helper = 40
	Farm.lv.senn = 1
	ok(Calc.jam()[2] == 2, "alles automatisch, Käserei bremst: " + Calc.jam()[0])
	Farm.lv.senn = 40
	Farm.lv.robo = 1
	ok(Calc.jam()[2] == 0, "alles automatisch, Milch bremst: " + Calc.jam()[0])
	ok(Calc.goal(1) == "linien" and Calc.goal(3) == "linien", "Tipp auf eine fertige Maschine führt zur Fertigungsstraße")

	# Einmalige Käufe: nur ein Stück, egal welche Menge
	Farm.reset()
	Farm.bank = 1e9
	for a in [1, 10, 0]: ok(Calc.offer(false, "leitung", a) == [1, Farm.cost("leitung")], "Milchleitung gibt es nur einmal (Menge %d)" % a)
	ok(Calc.buy(false, "leitung", 0) == 1 and Calc.buy(false, "leitung", 0) == 0 and Calc.effect(false, "leitung", 0) == ["Eimer schleppen: nie wieder", ""], "danach: Eimer schleppen: nie wieder")

	# Einstieg: Schritt für Schritt bis zur Automatik
	Farm.reset()
	Farm.sold = 0.0
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(20)
	say("cow", "1. Melk die Kuh")
	g.hud.title(false)
	g.walker.place(-4.0, -4.0)
	await wait(10)
	ok(g.guide.visible and Vector2(g.guide.position.x, g.guide.position.z).distance_to(Vector2(g.track.world(1.0, -7.0).x, g.track.world(1.0, -7.0).z)) < 0.5, "Pfeil steht über der Kuh")
	ok(chips() == ["pail"] and not g.hud._auto.visible, "links nur der Eimer")
	# Die ganze Kette mit den echten Handgriffen, bis der erste Käse auf der Rampe liegt
	var tries := 0
	while Guide.step().at == "cow" and tries < 500:
		Farm.squeeze()
		tries += 1
	ok(tries > 5 and tries < 500, "%d Mal gemolken, Eimer voll" % tries)
	say("kettle", "2. Leer den Eimer")
	Farm.pour()
	say("kettle", "3. Rühr")
	for i in Farm.STIRS - 1: Farm.cook()
	await wait(3)
	ok(g.hud._chips.milk.get_child(1).text.begins_with("Rühren"), "links: " + g.hud._chips.milk.get_child(1).text)
	say("kettle", "%d / %d" % [Farm.STIRS - 1, Farm.STIRS])
	Farm.cook()
	say("press", "4. Zieh")
	await wait(3)
	ok(g.guide.position.distance_to(g.track.world(-9.0, -3.0)) < 6.0 and "raw" in chips(), "Pfeil steht über der Presse")
	for i in Farm.PUSHES: Farm.press()
	say("press", "5. Hol")
	Farm.grab()
	say("start", "5. Trag")
	await wait(3)
	ok(chips().has("hands") and not chips().has("done"), "links: Käse in der Hand")
	Farm.drop()
	say("start", "6. Schieb")
	Farm.take_load()
	Farm.sold = 1.0
	Farm.bank = 4.0
	say("cow", "7. Spar auf dein erstes Upgrade: 4 / %s Taler" % Economy.fmt(Farm.cost("kuh")))
	Farm.bank = Farm.cost("kuh")
	await wait(5)
	ok(Guide.step().at == "shop:stall" and g.hud._down.visible and g.hud._badge.visible, g.hud.todo().replace("\n", " / "))
	g.panels.shop_tab = "ki"
	g.open_panel("shop")
	ok(g.panels.shop_tab == "stall", "Shop öffnet gleich den richtigen Reiter")
	var heard: Array = []
	g.panels.building_bought.connect(func(id: String) -> void: heard.append(id))
	card("kuh").b.pressed.emit()
	ok(Farm.level("kuh") == 1 and g._cows.size() == 2 and heard.is_empty(), "Klick im Shop kauft die zweite Kuh, sie steht da")
	ok(not is_instance_valid(g.panels._party), "Kuh ist keine Maschine: kein großer Jubel")
	g.panels.close()

	# Von Maschine zu Maschine: jede einzeln, billigste zuerst, mit Jubel
	Farm.sold = 20.0
	Quests.level = {"milk": 1}
	Profile.stats = {"pour": 1.0, "press": 1.0, "carry": 1.0}
	Quests.active = [{"k": "pour", "goal": 9, "p": 0}, {"k": "press", "goal": 9, "p": 0}, {"k": "carry", "goal": 9, "p": 0}]
	for nr in 6:
		Farm.bank = 0.0
		var id := Calc.next()
		if id == "" or Farm.LIST.keys().any(func(k): return Calc.index(k) >= 0 and not Farm.has(k) and Farm.cost(k) < Farm.cost(id)): ok(false, "nächste Maschine ist nicht die billigste")
		if Empire.lv.is_empty() and Empire.cost("stall") < Farm.cost(id):
			say(Guide.work()[0], "Spar auf dein erstes Gebäude")
			Farm.bank = Empire.cost("stall")
			ok(Guide.step().at == "shop:imperium", g.hud.todo().replace("\n", " / "))
			g.open_panel("shop")
			card("stall").b.pressed.emit()
			ok(Empire.level("stall") == 1 and heard == ["stall"], "erstes Gebäude gekauft, Signal building_bought kommt")
			g.panels.close()
			Farm.bank = 0.0
		say(Guide.work()[0], "Maschine %d/6: Spar auf %s" % [nr + 1, Calc.thing(id)])
		Farm.bank = Farm.cost(id)
		say("shop:" + Farm.LIST[id].tab, "Maschine %d/6: Kauf %s" % [nr + 1, Calc.thing(id)])
		g.open_panel("shop")
		var i := Calc.index(id)
		ok(g.panels._chain[i].how.id == "hand" and g.panels._chain[i].rate.text == "von Hand", "Kette zeigt die Hand bei " + Calc.CHAIN[i].name)
		card(id).b.pressed.emit()
		await wait(3)
		ok(Farm.has(id) and is_instance_valid(g.panels._party) and g.panels._chain[i].how.id == "auto", "%s gekauft: %s" % [Farm.LIST[id].name, Calc.CHAIN[i].cheer])
		if Calc.once(false, id): ok(card(id).cost.text == "GEKAUFT" and card(id).b.disabled and card(id).lvl.text == "", "Karte sagt GEKAUFT")
		ok(not Quests.active.any(func(q): return Quests.HAND.get(q.k, "") == id and q.k in ["pour", "press", "carry"]) and Quests.active.size() == 3, "kein unmöglicher Auftrag")
		g.panels.close()
		await wait(3)
		ok(g.hud._auto_text.text == ("Automatisiert %d/6" % (nr + 1) if nr < 5 else "Alles automatisch!"), g.hud._auto_text.text)
	ok(not Empire.lv.is_empty() and g.hud.todo() == "", "danach ist der Einstieg vorbei")
	Farm.tick(1.0)
	await wait(3)
	ok(chips().all(func(k): return k == "milk") and g.hud._jam.visible, "links steht nur noch der Kessel, Engpass: " + g.hud._jam.text)
	g.open_panel("shop")
	for i in 6:
		g.panels._chain[i].b.pressed.emit()
		await wait(2)
		ok(not card(Calc.goal(i)).is_empty(), "Tipp auf %s zeigt %s" % [Calc.CHAIN[i].name, Farm.LIST[Calc.goal(i)].name])
	Farm.bank = Farm.cost("linien")
	Quests.active[0] = {"k": "line", "goal": 1, "p": 0}
	g.panels.jump_to("linien")
	card("linien").b.pressed.emit()
	ok(Farm.level("linien") == 1 and Quests.level.get("line", 0) == 1, "Auftrag Fertigungsstraße erledigt")
	ok(["masch1", "masch3", "masch6", "linie1"].all(func(x): return x in Feats.check() or Profile.feats.has(x)), "Erfolge für Maschinen und Fertigungsstraße")
	g.panels.close()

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
		# Schlimmster Fall links: alles gleichzeitig unterwegs
		for id in ["leitung", "presse", "band"]: Farm.lv[id] = 0
		Farm.lv.robo = 1
		Farm.pail = 123.4
		Farm.can = 12345.0
		Farm.milk = 54321.0
		Farm.stir = 7
		Farm.raw = 1234.0
		Farm.push = 3
		Farm.done = 2345.0
		Farm.hands = 12.0
		await clean(tag + " Alm mit vollen Händen")
		Farm.pail = 0.0
		Farm.can = 0.0
		Farm.milk = 0.0
		Farm.raw = 0.0
		Farm.done = 0.0
		Farm.hands = 0.0
		Farm.stir = 0
		Farm.push = 0
		Farm.lv.robo = 0
		await clean(tag + " Alm mit Aufgabe, Meldung, Gespräch")
		for id in ["robo", "senn", "helper"]: Farm.lv[id] = 12
		for id in ["leitung", "presse", "band"]: Farm.lv[id] = 1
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
		for i in 6:
			g.panels._machine_party(i)
			await window("%s Jubel %s" % [tag, Calc.CHAIN[i].cheer])
		g.panels._party_end()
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

	# Grafikstufen: drei Knöpfe, wirken sofort und bleiben gespeichert
	g.panels.open_options()
	var weit := {}
	for i in 3:
		(g.panels.find_child("grafik%d" % i, true, false) as Button).pressed.emit()
		weit[i] = g.track.objs[0].node.visibility_range_end
		ok(Profile.grafik == i and Profile.data().get("grafik") == i and is_equal_approx(root.scaling_3d_scale, [0.6, 0.8, 1.0][i]), "Grafik %s wirkt" % Settings.STUFEN[i])
	ok(weit[0] < weit[1] and weit[1] < weit[2], "höhere Stufe sieht weiter")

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
