# godot --headless --fixed-fps 60 --path . --script res://tests/test_fehler.gd
# Zu jedem gefundenen Fehler ein Test: Verluste, Verdoppeln, Feststecken, alte und kaputte Spielstände, Unsinn von Mitspielern.
extends SceneTree

## Echter Spielstand, geschrieben vom Spiel aus Commit 856f516 (Format in 8c0a4a9 gleich): Roboter, Mäuse und KI, noch keine Fabrik
const OLD := '{"best":5678.5,"chars":{},"empire":{"lv":{"molkerei":1,"stall":2}},"farm":{"bank":98765.4321,"gold":3,"lv":{"eimer":0,"extra":3,"helper":1,"kessel":0,"kihirn":0,"kitempo":0,"kuh":4,"rasse":0,"rezept":0,"rind":0,"robo":3,"senn":2,"size":0,"sort":2,"speed":0},"milk":33.3,"played":7200.0,"run":2500.25,"sold":3210.5,"stamp":1797936841.52072,"stock":12.75,"won":false},"feats":{"milch1":true},"look":{"back":"ohne","body":"hell","c_back":0,"c_hair":8,"c_hat":3,"c_legs":8,"c_shoes":8,"c_top":9,"face":"schnauz","hair":"kurz","hat":"tirol","legs":"leder","shoes":"stiefel","top":"traeger"},"map":1,"marks":1234,"owned":{"hat:krone":true},"pname":"Testsenn","quest_level":{"milk":2,"sold":1},"quests":[{"goal":150,"k":"milk","p":77},{"goal":25,"k":"cow","p":9},{"goal":150,"k":"score","p":12.5}],"rounds":42,"secrets":{"ente":true},"sens":1.0,"shake":true,"shinies":7,"since_epic":0,"since_legend":0,"since_shiny":0,"skin":"lava","skins":{"lava":true},"stats":{"milk":321.0},"version":1,"vol_fx":1.0,"vol_music":1.0,"volume":1.0}'
const FILES := ["", ".alt", ".neu"]
var failed := 0
var g: Node

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond: failed += 1

func wait(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	await process_frame
	Profile.write = false
	if await run() != true: ok(false, "Abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

func again(d = null) -> Dictionary: return JSON.parse_string(JSON.stringify(Profile.data() if d == null else d))
func pad(b: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = true
	g._unhandled_input(e)

func boot() -> void:
	if is_instance_valid(g): g.free()
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(5)

## Alles, was zusammen Käse ist, in Laiben
func cheese() -> float: return Farm.raw + Farm.done + Farm.hands + Farm.stock + (Farm.milk + Farm.pail + Farm.can) / Farm.MILK

func old_saves() -> void:
	Profile.read(JSON.parse_string(OLD))
	ok(Farm.bank == 98765.4321 and Farm.stock == 12.75 and Farm.milk == 33.3 and Farm.sold == 3210.5 and Farm.run == 2500.25 and Farm.gold == 3 and Farm.played == 7200.0, "alter Stand: Taler, Käse, Milch, Gold")
	ok([Farm.level("kuh"), Farm.level("robo"), Farm.level("senn"), Farm.level("helper"), Farm.level("sort"), Farm.level("extra")] == [4, 3, 2, 1, 2, 3] and Empire.lv == {"stall": 2, "molkerei": 1}, "alter Stand: Upgrades und Gebäude")
	ok(Profile.marks == 1234 and Profile.shinies == 7 and Profile.skin == "lava" and Profile.map == 1 and Profile.owned.has("hat:krone") and Profile.secrets.has("ente") and Profile.rounds == 42 and Profile.stats.milk == 321.0, "alter Stand: Marken, Kleidung, Skins, Berg")
	ok(Quests.active.map(func(q): return [q.k, q.p]) == [["milk", 77.0], ["cow", 9.0], ["score", 12.5]], "alter Stand: Aufträge samt Fortschritt")
	ok(["leitung", "presse", "band"].all(func(id): return Farm.has(id)), "alter Stand: Automatik läuft weiter")
	ok(Farm.has("hammer") and ["robo", "senn", "helper", "stall", "molkerei"].all(func(k): return Bau.all(k).size() > 0) and Bau.all("kuh").size() == 4, "alter Stand: Bauhammer geschenkt, alles steht auf der Alm")
	var d: Dictionary = JSON.parse_string(OLD)
	d.farm.lv.senn = 0
	Profile.read(d)
	ok(Farm.has("leitung") and not Farm.has("presse"), "alter Stand mit Roboter ohne Senn: Milch läuft weiter in den Kessel")
	d = again()
	d.farm.lv.leitung = 0
	Profile.read(d)
	ok(not Farm.has("leitung"), "neuer Stand: Leitung wird nicht verschenkt")

func round_trip() -> void:
	Profile.read({})
	for id in ["hammer", "robo", "leitung", "senn", "presse", "band", "helper"]: Farm.lv[id] = 1
	Quests.active = [{"k": "line", "goal": 1, "p": 0}, {"k": "cow", "goal": 25, "p": 9}, {"k": "sold", "goal": 30, "p": 4}]
	var d := again()
	Farm.reset()                                   # Spiel neu gestartet
	Profile.read(d)
	ok(Quests.active.map(func(q): return q.k) == ["line", "cow", "sold"], "Auftrag Fabrikhalle übersteht das Laden")
	d.erase("quests")
	d.erase("quest_level")
	Profile.read(d)
	ok(Quests.active.size() == 3 and Quests.active.all(func(q): return q.k is String and Quests.fits(q.k)), "Stand mit Maschinen, aber ohne Aufträge: drei machbare neue")
	d = again()
	d.farm.lv = {}
	d.farm.erase("bau")
	d.quests = [{"k": "line", "goal": 1, "p": 0}, {"k": "bau", "goal": 3, "p": 0}, {"k": "move", "goal": 1, "p": 0}]
	Profile.read(d)
	ok(Quests.active.size() == 3 and not Quests.active.any(func(q): return q.k in ["line", "bau", "move", "auto"]), "ohne Bauhammer keine Bauaufträge")
	Profile.read({})                               # jeder Handgriff einmal unterbrochen
	Farm.lv.extra = 6
	Farm.lv.kessel = 2
	var worst := 0.0
	var lost := ""
	for i in 400:
		var where := Handwork.todo()
		match Handwork.step(where):
			"milk": Farm.squeeze()
			"pour": Farm.pour()
			"fill": Farm.fill()
			"stir": Farm.cook()
			"push": Farm.press()
			"grab": Farm.grab()
			"drop": Farm.drop()
			_: lost = "fest an " + where
		var had := [cheese(), Farm.stir, Farm.push]
		Farm.read(again(Farm.data()))
		worst = maxf(worst, absf(cheese() - had[0]))
		if Farm.stir != had[1] or Farm.push != had[2]: lost = "Fortschritt weg"
	ok(worst < 1e-6 and lost == "" and Farm.stock >= 5.0, "400 Handgriffe, nach jedem geladen: %.0f Käse im Lager, nichts verloren %s" % [Farm.stock, lost])
	Farm.bank = 1.23456789e27
	Farm.read(again(Farm.data()))
	ok(is_equal_approx(Farm.bank / 1.23456789e27, 1.0), "sehr viele Taler bleiben")
	Farm.read({"bank": 1e300, "gold": 1e300, "stock": 1e300, "lv": {"helper": 5}})
	for i in 5: Farm.tick(1.0)
	ok(is_finite(Farm.bank) and Farm.gold > 0 and Farm.price() > 0.0 and Farm._f(again(Farm.data()).bank) > 0.0, "unsinnig große Zahlen: nichts wird unendlich oder negativ")

func files() -> void:
	if FILES.any(func(x): return FileAccess.file_exists(Profile.PATH + x)):
		print("      Dateien: übersprungen, hier liegt ein echter Spielstand")
		return
	Profile.read(JSON.parse_string(OLD))
	Profile.write = true
	for bad in ["", "{}", "[]", "null", "{\"marks\":", "\u0001\u0002", OLD.left(300)]:
		Profile.marks = 1234
		Profile.save()
		Profile.save()
		var f := FileAccess.open(Profile.PATH, FileAccess.WRITE)
		f.store_string(bad)
		f.close()
		Profile.loaded = false
		Profile.marks = 0
		Profile.load_file()
		ok(Profile.marks == 1234 and Farm.sold == 3210.5, "kaputte Datei %s: Sicherung geladen" % JSON.stringify(bad.left(12)))
	# Fahrt: Ein erledigter Auftrag speichert mittendrin. Danach ausgeschaltet: die Ladung ist noch da
	Profile.read({})
	Farm.stock = 9.0
	await boot()
	g.start_round()
	g.launch(0.9)
	Quests.active[0] = {"k": "cow", "goal": 1, "p": 0}
	g.quest("cow", 1)
	ok(saved().stock == 4.0 + g.cargo and g.cargo == 5.0, "Speichern mitten in der Fahrt vergisst die Ladung nicht")
	g._on_finish(g.lead)
	ok(saved().stock == 4.0 and saved().sold == 5.0, "verkaufte Ladung liegt nicht noch einmal im Lager")
	g._to_alm()
	Farm.bank = 4711.0
	g.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	ok(saved().bank == 4711.0, "Fenster schließen speichert")
	Farm.bank = 5822.0
	current_scene = g
	g.hud.to_alm.emit()
	ok(saved().bank == 5822.0, "Weiterspielen speichert zuerst, sonst zählt die Zeit seit dem letzten Speichern doppelt")
	await wait(3)
	g = current_scene
	Profile.write = false
	for x in FILES:
		if FileAccess.file_exists(Profile.PATH + x): DirAccess.remove_absolute(Profile.PATH + x)

func saved() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(Profile.PATH)).farm

func stuck() -> void:
	Profile.read({})
	Engine.time_scale = 0.08                       # Szene mitten in der Zeitlupe neu geladen
	await boot()
	ok(Engine.time_scale == 1.0, "Zeitlupe bleibt nicht hängen")
	g.open_wardrobe()
	pad(JOY_BUTTON_B)
	ok(g.state == g.St.WALK and g.walker.active, "Gamepad kommt aus dem Kleiderschrank")
	Farm.stock = 5.0
	Farm.sold = 100.0                              # das Käsino öffnet erst ab 25 Käsen
	g.start_round()
	g.launch(0.9)
	g._on_finish(g.lead)
	pad(JOY_BUTTON_X)
	var there: bool = g.state == g.St.CASINO
	pad(JOY_BUTTON_B)
	ok(there and g.state == g.St.WALK and not g.roulette.visible, "Gamepad kommt aus dem Käsino")
	var bank := Farm.bank
	g.roulette.leave()
	ok(Farm.bank == bank, "zweimal auszahlen bringt nichts")

	# Fahrt mit einem Laib, sofort loslassen: null Käse, null Taler, aber zurück auf die Alm
	Farm.stock = 1.0
	g.start_round()
	g.launch(0.9)
	g.lead.s = 31.0
	var sold := Farm.sold
	g.bail()
	g.bail()
	ok(g.state == g.St.RESULT and Farm.sold == sold and is_finite(Farm.bank), "Loslassen mit einem Laib")
	await wait(200)
	ok(g.state == g.St.WALK, "danach geht es weiter")

	# Reifekeller: Ein Doppelklick ist keine Antwort auf "Wirklich?"
	Farm.run = 8000.0
	g.open_panel("shop")
	g.panels._gold.pressed.emit()
	g.panels._gold.pressed.emit()
	ok(Farm.gold == 0 and Farm.run == 8000.0, "Doppelklick löst den Reifekeller nicht aus")
	g.panels._gold.set_meta("sure", -5000)
	g.panels._gold.pressed.emit()
	ok(Farm.gold == 4, "bewusster zweiter Klick schon")
	g.panels.jump_to("kessel")
	Farm.bank = Farm.cost("kessel") * 1.5
	for c in g.panels._cards:
		if c.id == "kessel":
			g.panels._buy(c)
			g.panels._buy(c)
	ok(Farm.level("kessel") == 1 and Farm.bank >= 0.0, "Doppelklick kauft nur, was bezahlt ist")
	g.panels.close()

	# Mitten im Verschieben gespeichert, neu geladen, verkauft oder die Zeit läuft davon: nichts verschwindet, nichts verdoppelt sich
	Farm.lv.hammer = 1
	Farm.bank = 20000.0
	var preis: float = Farm.LIST.presse.cost
	g.start_build("presse")
	var at := Vector2(g.bauen.x, g.bauen.z)
	g.bauen.act()
	g.bauen.act()
	ok(Farm.level("presse") == 1 and Farm.bank == 20000.0 - preis, "Doppelklick stellt nicht zwei hin")
	g.panels._party_end()
	g.bauen.look()
	var id: int = Bau.first("presse").uid
	g.bauen._pick(id)
	g.bauen.lift()
	g.bauen._lay(0.0, 60.0)
	var d := again()
	g.bauen.leave()
	ok(d.farm.bau.filter(func(i): return i.k == "presse" and Vector2(i.x, i.z) == at).size() == 1, "Speichern beim Verschieben: Das Ding steht noch am alten Platz")
	g.start_build("")
	g.bauen._pick(id)
	g.bauen.sell()
	g.bauen._sure -= 1000
	g.bauen.sell()
	g.bauen.sell()
	g.bauen._sure = Time.get_ticks_msec() - 1000
	g.bauen.sell()
	ok(Farm.bank == 20000.0 - preis * 0.25 and not Farm.has("presse") and Bau.by(id).is_empty(), "einmal verkauft, einmal bezahlt")
	g.bauen.lift()
	g.bauen.up()
	g.bauen._pick(-1)
	g.bauen.lift()
	ok(g.bauen.what == "look" and Bau.lifted == -1, "Verkauftes lässt sich nicht mehr anfassen")
	g.bauen.start("laterne")
	g.bauen._lay(NAN, 1e30)
	ok(is_finite(g.bauen.x + g.bauen.z) and Bau.place("laterne", NAN, 1.0, 0.0).is_empty() and Bau.place("laterne", 1.0, 1e30, INF).is_empty(), "unsinnige Lage: nichts gebaut")
	g.bauen._lay(1e30, -1e30)
	g.bauen.act()
	ok(Bau.all("laterne").is_empty() and Farm.bank == 20000.0 - preis * 0.25, "weit draußen: nichts gebaut, nichts bezahlt")
	g.bauen.start("robo")
	var sold_there := Farm.sold
	Farm.stock = 5.0
	Farm.lv.helper = 1
	Bau.sync()
	await wait(400)
	ok(g.state == g.St.BAU and Farm.sold > sold_there, "beim Bauen läuft die Alm weiter")
	g.bauen.leave()

	# Die KI fährt den millionsten Käse, während man auf der Alm steht und gerade etwas in der Hand hat
	g.start_build("")
	g.bauen._pick(Bau.first("rampe").uid)
	g.bauen.lift()
	Farm.sold = Farm.GOAL
	await wait(3)
	ok(g.state == g.St.BAU, "das Siegerbild wartet, bis man fertig gebaut hat")
	g.bauen.leave()
	await wait(3)
	ok(g.state == g.St.END and Farm.won and g.bauen.what == "" and Bau.lifted == -1, "Sieg auch ohne eigene Fahrt")
	current_scene = g
	pad(JOY_BUTTON_B)
	await wait(3)
	g = current_scene
	ok(g != null and g.state == g.St.WALK, "Weiterspielen nach dem Sieg geht mit Gamepad")
	await wait(5)

## Gespeicherter Berg: Himmel und Luft gehören zu ihm
func mountain() -> void:
	for m in [1, 3, 0]:
		Maps.cur = 0 if m else 2                   # so steht es im Speicher, bevor der Spielstand gelesen ist
		Profile.read({})
		Profile.map = m
		if is_instance_valid(g): g.free()
		var fresh := Maps.cur
		g = load("res://main.tscn").instantiate()
		root.add_child(g)
		await wait(3)
		ok(fresh != m and Maps.cur == m and g.stimmung.sky.get_shader_parameter("art") == m and g.stimmung._luft.multimesh.instance_count == Stimmung.LUFT[m][4], "Neustart auf Berg %d: Himmel und Luft passen dazu" % m)

## Fenster zu, während die Kugel rollt: Das Ergebnis steht schon im Spielstand, live wird aber nichts verraten
func casino() -> void:
	Profile.read({})
	await boot()
	Farm.sold = 100.0
	for v in [[1, 1000.0], [2, 0.0]]:              # Rot gewinnt, dann verliert es
		Farm.bank = 1000.0
		var c: Mesh = Meshes.cheese(Economy.SORTS[0])
		g.state = g.St.CASINO
		g.roulette.open(500.0, c, Meshes.mat())
		g.roulette.place("rot", v[0])
		var want := 1500.0 if v[0] == 1 else 500.0
		ok(Farm.bank == 1000.0 and Farm.data().bank == want, "Schließen während der Drehung ändert das Ergebnis nicht (%s)" % Farm.data().bank)
		g.roulette._settle()
		ok(Farm.bank == want and Farm.data().bank == want, "nach der Drehung genau einmal gezählt")
		g.roulette.leave()
	g.state = g.St.CASINO
	Farm.bank = 1000.0
	g.roulette.open(500.0, Meshes.cheese(Economy.SORTS[0]), Meshes.mat())
	for i in 2:                                    # erster Druck wählt aus, zweiter setzt
		for down in [true, false]:
			var e := InputEventJoypadButton.new()
			e.button_index = JOY_BUTTON_A
			e.pressed = down
			root.push_input(e)
			await wait(2)
		ok(g.roulette.spinning == (i == 1), "Gamepad setzt beim %d. Druck: %s" % [i + 1, g.roulette.spinning])
	g.roulette.spinning = false
	Farm.bet = 0.0
	g.roulette.leave()
	Farm.bank = 1e6                                # Shop: ein Kauf nur mit dem Gamepad
	g.state = g.St.WALK
	g.open_panel("shop")
	var had: int = Farm.lv.values().reduce(func(x, y): return x + y, 0)
	for b: JoyButton in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A]:
		for down in [true, false]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			e.pressed = down
			root.push_input(e)
			await wait(2)
	ok(Farm.lv.values().reduce(func(x, y): return x + y, 0) > had, "im Shop kaufen geht nur mit dem Gamepad")
	g.panels.pad = false
	g.panels.close()

func friends() -> void:
	var asked: Array = []
	var q := Party.new()
	q.map_asked.connect(func(i: int) -> void: asked.append(i))
	var home: int = Profile.map
	Profile.map = 0
	Maps.cur = 2
	Net.id = 1
	q.event({"ev": "leave", "id": 0})
	ok(asked == [0], "Gastgeber weg: zurück auf den eigenen Berg %s" % [asked])
	Maps.cur = 0
	q.home()
	ok(asked == [0], "auf dem eigenen Berg passiert nichts")
	Profile.map = home
	Net.id = -1
	q.free()
	var p := Party.new()
	var said: Array = []
	p.told.connect(func(t): said.append(t))
	p.start_asked.connect(func(_d): said.append("go"))
	p.called.connect(func(_p): said.append("j"))
	Party.mates.clear()
	Net.testing = true
	Net.id = 2
	for i in 200: p.message(0, {"t": "l", "who": i + 10, "name": "Geist"})
	p.message(0, {"t": "l", "who": -7})
	ok(Party.mates.size() <= 8 and not Party.mates.has(-7), "Gastgeber kann keine Geisterarmee einladen (%d)" % Party.mates.size())
	said.clear()
	for i in 200:
		p.message(10, {"t": "go"})
		p.message(10, {"t": "j"})
		p.message(4000, {"t": "j"})
	ok(said.size() == 2, "Dauerfeuer von Mitspielern wird gebremst (%d Meldungen)" % said.size())
	root.add_child(p)
	p.set_process(false)
	p.message(10, {"t": "p", "p": [1e30, -1e30, 1], "v": [1e30, 0, 0], "r": 1e30, "s": -5, "y": 1e30, "c": -1e30, "o": {"a": 1}})
	ok(p._n[10].pos.is_finite() and p._n[10].r <= 5.0 and Party.mates[10].score == 0.0, "unsinnige Lage wird begrenzt")
	p.event({"ev": "ready", "id": 3})
	ok(p._n.is_empty() and Party.mates.is_empty(), "neue Gruppe: keine Figuren aus der alten")
	Net.id = -1
	Net.testing = false
	p.free()

## Bei wenigen Bildern je Sekunde schaukelten sich die Beinfedern auf, danach blieb die Figur unsichtbar
func slow_frames() -> void:
	for fps: int in [60, 15, 10, 5, 2]:
		var f := Figure.new()
		root.add_child(f)
		f.set_process(false)
		f.dress(Profile.look)
		var weit := 0.0
		for i in 400:
			f.pose = ["run", "ride", "push", "air"][(i / 20) % 4]
			f.speed = 40.0
			f._process(1.0 / fps)
			for x: Vector3 in f._x: weit = maxf(weit, x.length()) if x.is_finite() else INF
		ok(weit < 12.0, "Figur bleibt heil bei %d Bildern je Sekunde (%.1f)" % [fps, weit])
		f.free()

func run() -> bool:
	slow_frames()
	old_saves()
	round_trip()
	await files()
	await stuck()
	await mountain()
	await casino()
	friends()
	return true
