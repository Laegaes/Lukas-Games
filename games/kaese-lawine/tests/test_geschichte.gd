# godot --headless --fixed-fps 60 --path . --script res://tests/test_geschichte.gd
# Die Geschichte: alle Kapitel, Überspringen, Nebenbei, Speichern und Laden, alter Spielstand, falsche Zustände, Post, Käsefest, Texte passen in ihr Feld.
extends SceneTree

var failed := 0
var g: Node
var s: Geschichte

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond: failed += 1

func wait(n: int) -> void:
	for i in n: await physics_frame
	await process_frame

func press(e: InputEvent) -> void:
	e.pressed = true
	root.push_input(e)

func key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	press(e)

func pad(b: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	press(e)

func seen(n: int) -> Dictionary:       # Kapitel 0 bis n-1 gesehen
	var d := {}
	for i in n: d["k%d" % i] = true
	return d

func boot(sold: float, story: Dictionary, rounds := 5) -> void:
	if is_instance_valid(g): g.free()
	Profile.read({})
	Farm.reset()
	Empire.reset()
	Farm.sold = sold
	Profile.rounds = rounds
	Profile.story = story
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	s = g.geschichte
	await wait(3)
	if rounds > 0: g.hud.title(false)

func talk() -> void:                    # Ruhe abwarten, bis jemand spricht
	for i in 40:
		if s.laeuft(): break
		await wait(4)
	await wait(24)

func _initialize() -> void:
	await process_frame
	Profile.write = false
	Geschichte.im_test = true
	if await run() != true: ok(false, "Abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

func run() -> bool:
	texte()
	regeln()
	await eroeffnung()
	await kapitel()
	await zustaende()
	await speichern()
	await post()
	await anzeige()
	await fest()
	return true

func texte() -> void:
	ok(Geschichte.KAPITEL.size() == Kapitel.AB.size() and Geschichte.STAND.size() == Kapitel.AB.size() - 1, "7 Kapitel, passend zu den Dorfstufen")
	var bad := ""
	for k in Geschichte.KAPITEL:
		if k.szene.size() < 3 or k.szene.size() > 6: bad += k.titel
	for z in Geschichte.KAPITEL.reduce(func(a, k): return a + k.szene, []) + Geschichte.KURZ + Geschichte.STAND + Geschichte.DANACH:
		if z[1].length() > 90 or not Geschichte.LEUTE.has(z[0]): bad += "\n  %d %s" % [z[1].length(), z[1]]
	ok(bad == "", "Szenen: 3 bis 6 Sätze, höchstens 90 Zeichen, nur bekannte Leute" + bad)
	ok(Geschichte.POST.size() >= 12 and Geschichte.POST.size() <= 20 and Geschichte.POST.all(func(p): return p[3].length() <= 110 and p[0] <= p[1] and p[1] < 6), "%d Briefe, kurz genug" % Geschichte.POST.size())
	ok(range(1, 6).all(func(n): return Geschichte.POST.any(func(p): return p[0] <= n and p[1] >= n)), "Post in jedem Kapitel")

func regeln() -> void:
	Profile.read({})
	Farm.reset()
	var out := []
	for x in [[0.0, 0, 0], [3.0, 1, 0], [25.0, 1, 1], [25.0, 0, 1], [25.0, 2, 1], [1500.0, 1, 9], [999999.0, 6, 9], [1.0e6, 6, 9]]:
		Farm.sold = x[0]
		Profile.story = seen(x[1])
		Profile.rounds = x[2]
		out.append(Geschichte.offen())
	ok(out == ["auf", "", "kapitel", "kurz", "", "kurz", "", ""], "was gerade zu erzählen ist: %s" % [out])
	Profile.story = {}
	Farm.sold = 5.0
	ok(Geschichte.offen() == "kurz", "alter Spielstand am Anfang: keine Eröffnung mehr")
	Farm.sold = 2.0e6
	Farm.won = true
	ok(Geschichte.offen() == "kurz" and Geschichte.kurz() == Geschichte.DANACH, "alter Spielstand nach dem Sieg: der Graf ist schon Praktikant")
	ok(Geschichte.lesen({"k0": true, "k9": true, "k1": 1.0, "k2": false, "p0": true, "p99": true, "x": true}) == {"k0": true, "p0": true}, "aus dem Spielstand nur Bekanntes")
	ok([null, 5.0, "k0", [], ["k0"], {"k0": {}}].all(func(v): return Geschichte.lesen(v) == {}), "kaputte Werte stören nicht")
	Farm.reset()

func eroeffnung() -> void:
	await boot(0.0, {}, 0)
	await talk()
	ok(s.laeuft() and s.art == "auf" and s.zeilen == Geschichte.KAPITEL[0].szene and g.hud._title.visible, "neuer Spieler: Oma Resi erklärt die Wette")
	ok(s.zeilen.any(func(z): return z[0] == "graf"), "der Graf schaut vorbei")
	var t := 0.0
	for z in s.zeilen: t += z[1].length() / Geschichte.TIPPEN + s._dauer(z[1])
	ok(t < 25.0, "ohne Tastendruck dauert sie %.1f s" % t)
	g._near = {}
	key(KEY_E)
	ok(s.nr == 0 and s._text.visible_characters == -1, "E schreibt den Satz fertig")
	key(KEY_SPACE)
	ok(s.nr == 1 and g.walker.is_on_floor(), "Leertaste: nächster Satz, kein Sprung")
	await wait(3)
	pad(JOY_BUTTON_A)
	pad(JOY_BUTTON_A)
	ok(s.nr == 2 and s._figuren.graf.visible and not s._figuren.resi.visible, "Knopf A: weiter, und jetzt ist der Graf im Bild")
	ok(g.hud._prompt.visible == false and not g.guide.visible, "solange zeigt nichts anderes auf E")
	await wait(2)
	key(KEY_ESCAPE)
	ok(not s.laeuft() and g.state == g.St.WALK and not s._fenster.visible and s._vp == null, "ESC überspringt, das Spiel ist sofort da")
	await wait(80)
	ok(not s.laeuft() and Profile.story == {"k0": true}, "sie kommt nicht wieder")
	ok(Guide.step().at == "cow" and g.hud._goal_box.visible, "die Anleitung übernimmt")
	# Tippen daneben
	await boot(0.0, {}, 0)
	await talk()
	for down in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = Vector2(900, 300)
		e.pressed = down
		s._unhandled_input(e)
	ok(s._text.visible_characters == -1, "ein kurzer Tipp irgendwohin zählt auch")
	s.weiter()
	ok(s.nr == 1, "und geht weiter")
	# Weiterlaufen
	g.walker.place(1.0, -5.0)
	await wait(4)
	ok(s.nebenbei and s.laeuft() and not s.fesselt(), "wer weiterläuft, hört nebenbei zu")
	ok(g._near.get("rep", "") == "cow", "und kann schon melken")
	var vor := s.nr
	key(KEY_E)
	ok(s.nr == vor and g.hand.busy, "E gehört wieder der Kuh")
	await wait(60 * 25)
	ok(not s.laeuft(), "die Szene endet von allein")

func kapitel() -> void:
	for n in range(1, 6):
		await boot(Kapitel.AB[n], seen(n))
		await talk()
		var gut: bool = s.laeuft() and s.art == "kapitel" and s.zeilen == Geschichte.KAPITEL[n].szene
		var passt := ""
		for w: Vector2i in [Vector2i(1280, 720), Vector2i(844, 390)]:
			root.size = w
			for i in s.zeilen.size():
				s._satz(i)
				s._platz()
				if s._text.get_line_count() * s._text.get_line_height() > s._text.size.y: passt += "\n  %s %s" % [w, s._text.text]
				if s._name.get_combined_minimum_size().x + s._name.position.x > s._skip.position.x: passt += "\n  Name " + s.zeilen[i][0]
				if not Rect2(Vector2.ZERO, g.hud._root.size).encloses(s._fenster.get_rect()): passt += "\n  Rand"
		root.size = Vector2i(1280, 720)
		ok(gut and passt == "", "Kapitel %d: %s, %d Sätze passen ins Feld%s" % [n + 1, Geschichte.KAPITEL[n].titel, s.zeilen.size(), passt])
		s._satz(s.zeilen.size() - 1)
		s.weiter()
		s.weiter()
		ok(not s.laeuft() and Profile.story.has("k%d" % n), "zu Ende und gemerkt")

func zustaende() -> void:
	await boot(30.0, seen(1))
	for st in ["READY", "ROLL", "RESULT", "DRESS", "CASINO", "MENU", "BAU", "END"]:
		g.state = g.St[st]
		g.set_physics_process(false)
		g.set_process(false)
		for i in 100: s._process(0.05)
		if s.laeuft(): ok(false, "beginnt in " + st)
	g.set_process(true)
	g.set_physics_process(true)
	ok(not s.laeuft(), "keine Szene bei Fahrt, Shop, Umziehen, Käsino, Bauen")
	g.state = g.St.WALK
	g.hud.talk("Ente", "Quak")
	g.hud._talk_t = 3.0
	for i in 30: s._process(0.05)
	ok(not s.laeuft(), "niemand redet dazwischen")
	g.hud._talk_t = 0.0
	g.bot = true
	for i in 60: s._process(0.05)
	ok(not s.laeuft() and not s._tafel.visible, "Bot: keine Szene, keine Anzeige")
	g.bot = false
	Geschichte.im_test = false
	for i in 60: s._process(0.05)
	ok(not s.laeuft(), "andere Tests: keine Szene")
	Geschichte.im_test = true
	await talk()
	ok(s.laeuft(), "zurück auf der Alm beginnt sie")
	g.open_panel("shop")
	await wait(3)
	var steht := s._seit
	await wait(30)
	ok(s.laeuft() and not s._fenster.visible and s._seit == steht, "im Shop wartet sie")
	g.panels.close()
	await wait(3)
	ok(s._fenster.visible, "danach geht sie weiter")
	Farm.stock = 5.0
	g.start_round()
	await wait(3)
	ok(not s.laeuft() and g.state == g.St.READY and not s._tafel.visible, "losfahren beendet sie")

func speichern() -> void:
	await boot(1600.0, {})
	await talk()
	ok(s.art == "kurz" and s.zeilen.size() == 3 and s.zeilen[2] == Geschichte.STAND[3], "alter Spielstand: nur eine kurze Zusammenfassung")
	ok(Profile.story == seen(4), "alle Kapitel bis hierher gelten als gesehen")
	Profile.story["p2"] = true
	var d: Dictionary = JSON.parse_string(JSON.stringify(Profile.data()))
	Profile.read({})
	ok(Profile.story == {}, "leerer Stand: nichts gesehen")
	Profile.read(d)
	ok(Profile.story.size() == 5 and Profile.story.has("p2") and Geschichte.offen() == "", "gespeichert und geladen")
	d.story = [1, "kaputt"]
	Profile.read(d)
	ok(Profile.story == {} and Geschichte.offen() == "kurz", "kaputtes Feld: Zusammenfassung statt Absturz")
	Profile.wipe()
	ok(Profile.story == {} and Geschichte.offen() == "auf", "Spielstand gelöscht: alles von vorn")

func post() -> void:
	await boot(30.0, seen(2))
	s.post_in = 0.0
	await wait(80)
	ok(g.hud._talk_t > 0.0 and g.hud._talk_text.text == Geschichte.POST[0][3] and Profile.story.has("p0"), "Post: " + g.hud._talk_text.text)
	ok(s.post_in > 200.0, "die nächste frühestens in %d s" % s.post_in)
	var da := []
	for n in range(1, 6):
		Farm.sold = Kapitel.AB[n]
		while Geschichte.brief() >= 0:
			da.append(Geschichte.brief())
			Profile.story["p%d" % Geschichte.brief()] = true
	ok(da.size() == Geschichte.POST.size() - 1, "jeder Brief kommt genau einmal")
	Farm.sold = 2.0e6
	Farm.won = true
	Profile.story = seen(7)
	g.hud._talk_t = 0.0
	s.post_in = 0.0
	await wait(80)
	ok(g.hud._talk_who.text.contains("Praktikant") and g.hud._talk_t > 0.0, "nach dem Sieg: " + g.hud._talk_text.text)

func anzeige() -> void:
	for x in [[Vector2i(1280, 720), false], [Vector2i(844, 390), true]]:
		root.size = x[0]
		var bad := ""
		for n in Kapitel.AB.size():
			await boot(Kapitel.AB[mini(n + 1, 6)] - 1.0, seen(n + 1))
			Farm.won = n == 6
			if n == 6: Farm.sold = 1.0e6
			if x[1]: g.hud.set_touch()
			await wait(4)
			var r: Rect2 = s._tafel.get_rect()
			if not s._tafel.visible: bad += "\n  fehlt"
			for c: Control in [g.hud._panel, g.hud._goal_box]:
				if c.is_visible_in_tree() and Rect2(g.hud._root.get_global_transform().affine_inverse() * c.global_position, c.size).grow(-2).intersects(r): bad += "\n  Kapitel %d über %s" % [n + 1, c.get_class()]
			for c: Control in g.hud._menu.get_children():
				if Rect2(c.global_position, c.size).intersects(r): bad += "\n  Kapitel %d über einem Knopf" % (n + 1)
			for l: Label in [s._titel, s._zahl]:
				if l.get_theme_font("font").get_string_size(l.text, 0, -1, l.get_theme_font_size("font_size")).x > l.size.x: bad += "\n  zu lang: " + l.text
			if s._ziel.position.y + s._ziel.get_line_count() * s._ziel.get_line_height() > r.size.y: bad += "\n  Ziel ragt hinaus"
		ok(bad == "", "Anzeige %s: alle Kapitel lesbar, nichts überdeckt%s" % [x[0], bad])
		root.size = Vector2i(1280, 720)
		if x[1]:
			root.content_scale_factor = 1.0
			Guide.touch = false
	# Nachlesen
	await boot(300.0, {"k0": true, "k1": true, "k2": true, "p0": true})
	await wait(3)
	s._tafel.hit.emit()
	await wait(4)
	var t := " ".join(g.panels.find_children("*", "Label", true, false).map(func(l): return l.text))
	ok(g.state == g.St.MENU and g.panels.page == "story" and t.contains(Geschichte.KAPITEL[2].szene[0][1]) and t.contains(Geschichte.POST[0][3]), "Tippen auf die Anzeige: alles zum Nachlesen")
	ok(not t.contains(Geschichte.KAPITEL[3].titel) and t.contains("Kapitel 4: ???"), "was kommt, bleibt geheim")
	key(KEY_ESCAPE)
	await wait(2)
	ok(g.state == g.St.WALK and not g.panels.visible, "ESC: zurück auf die Alm")
	key(KEY_G)
	await wait(4)
	ok(g.panels.page == "story", "Taste G öffnet sie auch")
	key(KEY_G)
	await wait(2)
	ok(g.state == g.St.WALK and not g.panels.visible, "und schließt sie")

func fest() -> void:
	await boot(999999.0, seen(6))
	Farm.sold = 1.0e6
	await wait(30)
	ok(g.state == g.St.END and Farm.won and s.laeuft() and s.art == "fest" and s._gaeste.size() == 5, "eine Million: alle kommen zum Käsefest")
	ok(not siegesbild() and s.fesselt(), "das Siegesbild wartet")
	ok(s.zeilen.any(func(z): return z[0] == "graf" and z[1].contains("Praktikum")), "der Graf fragt nach einem Praktikum")
	for i in s.zeilen.size() * 2:
		await wait(24)
		key(KEY_E)
	await wait(3)
	ok(not s.laeuft() and siegesbild() and g.state == g.St.END, "danach das Siegesbild")
	ok(Profile.story.has("k6") and Geschichte.offen() == "", "gemerkt, kommt nicht wieder")
	await boot(999999.0, seen(6))
	Farm.sold = 1.0e6
	await wait(30)
	key(KEY_ESCAPE)
	await wait(2)
	ok(siegesbild() and g.state == g.St.END, "ESC im Fest: gleich zum Siegesbild")
	await boot(999999.0, seen(6))
	g.bot = true
	Farm.sold = 1.0e6
	g._win()
	ok(siegesbild() and not s.laeuft(), "Bot: ohne Szene")

func siegesbild() -> bool: return g.hud.find_children("*", "Button", true, false).any(func(b): return b.text == "WEITERSPIELEN" and b.is_visible_in_tree())
