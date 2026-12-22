class_name Riders
extends Node3D
## Die KI-Fahrer als echte Figuren: Schlange am Start, anschieben, Abfahrt, Jubel im Tal, Heimflug mit Propeller.
## Reine Darstellung: Geld kommt nur aus Farm.tick. Während deiner Fahrt lassen sie alle Hindernisse stehen.

enum M { QUEUE, PREP, RIDE, CHEER, FALL, FLY }
const CREW := 12               # mehr Figuren gibt es nicht, danach fahren sie nur öfter
const MAX_ROLLING := 6
const START := Vector2(2.0, 8.3)    # (s, lat) der eigenen Startrampe, zwischen Käsomat und Bergkarte
const LANE := 20.0             # Heimflug am rechten Rand
## Wesen: tempo, schlenker (m), wie gern hüpfen (pro Sekunde)
const KINDS := {"vorsichtig": [0.86, 3.5, 0.0], "wild": [1.12, 7.5, 0.25], "verpeilt": [0.97, 8.5, 0.05], "angeber": [1.06, 5.0, 0.4], "müde": [0.9, 5.5, 0.0], "tanzwütig": [1.0, 6.5, 0.3]}
## [Name, Wesen, Farbe, Kopfschmuck]
const CAST := [
	["Robo-Rudi", "vorsichtig", "5aa0e0", "helm"], ["Blitz-Beate", "wild", "ee5040", "blitz"], ["Schrauben-Schorsch", "verpeilt", "58b868", "trichter"],
	["Gräfin Gigabyte", "angeber", "a868d8", "krone"], ["Akku-Anton", "müde", "7884a8", "muetze"], ["Disco-Doris", "tanzwütig", "f070b8", "kugel"],
	["Toaster-Toni", "verpeilt", "d8a058", "toast"], ["Turbo-Trudi", "wild", "f09030", "brille"], ["Oma Ohm", "vorsichtig", "b0a0c8", "dutt"],
	["Käpt'n Kurbel", "angeber", "405878", "pirat"], ["Pixel-Paul", "müde", "48b8b0", "antenne"], ["Mambo-Modem", "tanzwütig", "c8d048", "trichter"]]
const SAY := {
	"los": {"vorsichtig": ["Helm sitzt. Zweiter Helm auch.", "Ich fahre, aber ich bin dagegen."], "wild": ["Bremsen? Hab ich verkauft!", "AUS DEM WEEEG!"],
		"verpeilt": ["Wo ist vorne?", "Ist das der Bus?"], "angeber": ["Schaut alle her!", "Autogramme gibt es unten."],
		"müde": ["Weck mich im Tal.", "Akku bei 3 %. Reicht."], "tanzwütig": ["Und eins und zwei und Käse!", "Das wird eine Rollparty!"]},
	"rums": {"vorsichtig": ["Ich hab es gesagt!", "Das kommt ins Formular."], "wild": ["Nochmal!", "Der Zaun hat angefangen!"],
		"verpeilt": ["Verzeihung, Frau Baum.", "War das schon das Ziel?"], "angeber": ["Das war Absicht!", "Stunt. Alles Stunt."],
		"müde": ["Hm? Was?", "Noch fünf Minuten ..."], "tanzwütig": ["Neuer Tanzschritt!", "Rumms ist auch Rhythmus!"]},
	"ziel": {"vorsichtig": ["Alle Schrauben noch dran.", "Nie wieder. Bis gleich."], "wild": ["Zu langsam! Nochmal!", "Mein Käse qualmt!"],
		"verpeilt": ["Oh, ich war das?", "Schön hier. Wo ist hier?"], "angeber": ["Wo ist mein Pokal?", "Zehn von zehn Punkten."],
		"müde": ["Bett. Jetzt.", "Gähn ... geliefert."], "tanzwütig": ["Zugabe!", "Käse geliefert, Hüfte läuft!"]},
	"warte": {"vorsichtig": ["Nach Ihnen. Wirklich.", "Hat jemand den Berg geprüft?"], "wild": ["Schneller, Schlange!", "Mein Motor juckt!"],
		"verpeilt": ["Stehe ich hier für Eis an?", "Bin ich dran? War ich schon?"], "angeber": ["Ich bin auch im Stehen schnell.", "Foto kostet extra."],
		"müde": ["Zzz ... piep ... zzz", "Standby ist auch Arbeit."], "tanzwütig": ["Warten im Takt!", "Hier fehlt Musik!"]},
	"hallo": {"vorsichtig": ["Abstand bitte, frisch geölt."], "wild": ["Wettrennen? Trau dich!"], "verpeilt": ["Chef! Oder Kuh? Chef!"],
		"angeber": ["Ja, ich bin es wirklich."], "müde": ["Chef ... leiser ..."], "tanzwütig": ["Chef! Tanz mit!"]},
	"bruch": {"": ["Streukäse! Frischer Streukäse!", "Der Käse war schon so!", "Fahrschule wäre auch schön."]}}

var g: Node3D                  # main.gd
var track: Track
var crew: Array[Bot] = []
var queue: Array[Bot] = []
var hits := 0                  # Rempler insgesamt, für Tests
var launched := 0
var arrived := 0
var crashed := 0
var broken: Array = []         # [Obj, Sekunden bis er wieder steht]
var _next := 1.0
var _quiet := 4.0
var _names: Array[Label3D] = []
var _bubble: Label3D
var _speaker: Bot
var _bubble_t := 0.0

class Bot:
	extends Node3D
	var id := 0
	var nick := ""
	var kind := ""
	var mode := M.QUEUE
	var t := 0.0               # Sekunden in diesem Zustand
	var cheese: Cheese
	var s := 0.0
	var lat := 0.0
	var up := 0.0
	var vel := Vector3.ZERO
	var target := 0.0          # angepeilte Spur
	var think_in := 0.0
	var hop_at := 0.0
	var bump := 0.0            # wackelt nach einem Rempler
	var last_hit: Track.Obj
	var greeted := false
	var pose := "steh"
	var walk := 0.0
	var clock := 0.0
	var look := 0.0            # Kopfdrehung
	var p := {}

	func part(k: String, parts: Array, pos: Vector3, parent: Node3D, ink := true) -> void:
		var m := MeshInstance3D.new()
		m.mesh = Meshes.merge(parts)
		m.material_override = Meshes.inked() if ink else Meshes.mat()
		m.position = pos
		m.visibility_range_end = 170.0
		if k != "rumpf": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(m)
		p[k] = m

	func build(i: int) -> void:
		physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
		id = i
		nick = CAST[i][0]
		kind = CAST[i][1]
		clock = i * 1.7
		var c := Color(CAST[i][2])
		var dark := Color("4a5262")
		var steel := Color("b4bfcf")
		part("rumpf", [[Meshes.cyl(0.3, 0.4, 0.62, 12), Meshes.at(0, 0, 0), c], [Meshes.ball(0.4, 12), Meshes.xf(Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1, 0.4, 1)), c.lightened(0.15)], [Meshes.cyl(0.33, 0.33, 0.1, 12), Meshes.at(0, -0.3, 0), dark],
			[Meshes.cyl(0.19, 0.19, 0.06, 14), Meshes.xf(Vector3(0, 0.08, -0.35), Vector3(90, 0, 0)), Color("fff4d8")], [Meshes.box(0.05, 0.17, 0.05), Meshes.xf(Vector3(0.03, 0.12, -0.39), Vector3(0, 0, -35)), Color("e04030")]], Vector3(0, 0.92, 0), self)
		var eye := Color(0.35, 1.0, 1.0, 0.6) if kind != "wild" else Color(1.0, 0.8, 0.25, 0.6)
		var lid := 0.055 if kind == "müde" else 0.15
		var head := [[Meshes.box(0.7, 0.5, 0.5), Meshes.at(0, 0.28, 0), steel], [Meshes.box(0.6, 0.34, 0.05), Meshes.at(0, 0.3, -0.26), Color("20283a")], [Meshes.cyl(0.13, 0.13, 0.1, 8), Meshes.at(0, 0, 0), dark],
			[Meshes.cyl(0.1, 0.1, 0.82, 10), Meshes.xf(Vector3(0, 0.28, 0), Vector3(0, 0, 90)), c]]
		for x in [-1.0, 1.0]:
			var big := 1.35 if kind == "verpeilt" and x > 0.0 else 1.0
			head.append([Meshes.ball(1.0, 10), Meshes.xf(Vector3(x * 0.15, 0.34, -0.285), Vector3.ZERO, Vector3(0.085 * big, lid * 0.65 * big, 0.03)), eye])
		head.append([Meshes.box(0.2, 0.035, 0.03), Meshes.xf(Vector3(0, 0.185, -0.29), Vector3(0, 0, 12 if kind == "angeber" else 0)), eye])
		part("kopf", head + _hat(CAST[i][3], c), Vector3(0, 0.42, 0), p.rumpf)
		for k in ["armL", "armR"]:
			var x := -1.0 if k == "armL" else 1.0
			part(k, [[Meshes.ball(0.11, 8), Meshes.at(0, 0, 0), dark], [Meshes.cyl(0.055, 0.055, 0.42, 7), Meshes.at(0, -0.22, 0), steel], [Meshes.ball(0.12, 8), Meshes.at(0, -0.47, 0), c.darkened(0.15)]], Vector3(x * 0.42, 0.2, 0), p.rumpf)
		for k in ["beinL", "beinR"]:
			var x := -1.0 if k == "beinL" else 1.0
			part(k, [[Meshes.cyl(0.07, 0.07, 0.5, 7), Meshes.at(0, -0.24, 0), steel], [Meshes.box(0.22, 0.14, 0.36), Meshes.at(0, -0.5, -0.05), c.darkened(0.25)]], Vector3(x * 0.17, -0.33, 0), p.rumpf)
		part("rotor", [[Meshes.cyl(0.03, 0.03, 0.4, 5), Meshes.at(0, 0.0, 0), dark], [Meshes.box(1.7, 0.03, 0.17), Meshes.xf(Vector3(0, 0.2, 0), Vector3(8, 0, 0)), Color("ffd84a")]], Vector3(0, 0.95, 0), p.kopf)
		p.rotor.visible = false
		part("motor", [[Meshes.cyl(0.14, 0.12, 0.5, 9), Meshes.at(-0.16, 0, 0), Color("e8ecf2")], [Meshes.cyl(0.14, 0.12, 0.5, 9), Meshes.at(0.16, 0, 0), Color("e8ecf2")], [Meshes.cyl(0.12, 0.0, 0.2, 9), Meshes.at(-0.16, 0.34, 0), Color("e04030")], [Meshes.cyl(0.12, 0.0, 0.2, 9), Meshes.at(0.16, 0.34, 0), Color("e04030")]], Vector3(0, 0.05, 0.42), p.rumpf)
		part("feuer", [[Meshes.cyl(0.02, 0.13, 0.6, 7), Meshes.at(-0.16, -0.3, 0), Color(1.0, 0.55, 0.12, 0.5)], [Meshes.cyl(0.02, 0.13, 0.6, 7), Meshes.at(0.16, -0.3, 0), Color(1.0, 0.55, 0.12, 0.5)], [Meshes.cyl(0.02, 0.07, 0.35, 6), Meshes.at(-0.16, -0.2, 0.08), Color(1.0, 0.95, 0.5, 0.5)], [Meshes.cyl(0.02, 0.07, 0.35, 6), Meshes.at(0.16, -0.2, 0.08), Color(1.0, 0.95, 0.5, 0.5)]], Vector3(0, -0.24, 0), p.motor, false)
		p.feuer.visible = false

	func _hat(h: String, c: Color) -> Array:
		var y := 0.53
		match h:
			"helm": return [[Meshes.ball(0.4, 12), Meshes.xf(Vector3(0, y - 0.02, 0), Vector3.ZERO, Vector3(1, 0.7, 0.9)), Color("ffc82a")], [Meshes.cyl(0.48, 0.48, 0.05, 14), Meshes.at(0, y, -0.04), Color("ffc82a")]]
			"blitz": return [[Meshes.box(0.16, 0.34, 0.06), Meshes.xf(Vector3(-0.05, y + 0.14, 0), Vector3(0, 0, -28)), Color(1, 0.85, 0.1, 0.7)], [Meshes.box(0.16, 0.34, 0.06), Meshes.xf(Vector3(0.05, y + 0.38, 0), Vector3(0, 0, -28)), Color(1, 0.85, 0.1, 0.7)]]
			"trichter": return [[Meshes.cyl(0.32, 0.05, 0.34, 12), Meshes.xf(Vector3(0.05, y + 0.16, 0), Vector3(0, 0, -10)), Color("98a4b4")], [Meshes.cyl(0.05, 0.05, 0.22, 8), Meshes.xf(Vector3(0.1, y + 0.4, 0), Vector3(0, 0, -10)), Color("98a4b4")]]
			"krone":
				var k := [[Meshes.cyl(0.26, 0.29, 0.16, 12), Meshes.at(0, y + 0.07, 0), Color("ffd030")]]
				for j in 6: k.append([Meshes.cyl(0.07, 0.0, 0.2, 4), Meshes.at(cos(j * 1.047) * 0.25, y + 0.24, sin(j * 1.047) * 0.25), Color("ffd030")])
				return k
			"muetze": return [[Meshes.cyl(0.33, 0.12, 0.42, 10), Meshes.xf(Vector3(0.08, y + 0.17, 0), Vector3(0, 0, -20)), Color("e8e4f8")], [Meshes.cyl(0.12, 0.02, 0.36, 8), Meshes.xf(Vector3(0.32, y + 0.3, 0), Vector3(0, 0, -110)), Color("8a90d8")], [Meshes.ball(0.1, 8), Meshes.at(0.5, y + 0.22, 0), Color("ffffff")]]
			"kugel": return [[Meshes.cyl(0.03, 0.03, 0.3, 5), Meshes.at(0, y + 0.1, 0), Color("4a5262")], [Meshes.ball(0.23, 7), Meshes.at(0, y + 0.38, 0), Color(0.85, 0.75, 1.0, 0.7)], [Meshes.torus(0.2, 0.25), Meshes.at(0, y + 0.38, 0), Color("f070b8")]]
			"toast": return [[Meshes.box(0.5, 0.06, 0.34), Meshes.at(0, y + 0.02, 0), Color("3a404c")], [Meshes.box(0.34, 0.3, 0.07), Meshes.xf(Vector3(0, y + 0.16, -0.08), Vector3(0, 0, 5)), Color("e0a050")], [Meshes.box(0.34, 0.3, 0.07), Meshes.xf(Vector3(0.02, y + 0.12, 0.09), Vector3(0, 0, -6)), Color("c88438")]]
			"brille": return [[Meshes.box(0.76, 0.1, 0.54), Meshes.at(0, y - 0.02, 0), Color("5a3820")], [Meshes.cyl(0.15, 0.15, 0.09, 12), Meshes.xf(Vector3(-0.17, y + 0.05, -0.27), Vector3(65, 0, 0)), Color("bfe8ff")], [Meshes.cyl(0.15, 0.15, 0.09, 12), Meshes.xf(Vector3(0.17, y + 0.05, -0.27), Vector3(65, 0, 0)), Color("bfe8ff")]]
			"dutt": return [[Meshes.ball(0.38, 10), Meshes.xf(Vector3(0, y - 0.02, 0.04), Vector3.ZERO, Vector3(1, 0.45, 0.8)), Color("f0eef4")], [Meshes.ball(0.2, 10), Meshes.at(0, y + 0.24, 0.06), Color("f0eef4")], [Meshes.cyl(0.02, 0.02, 0.6, 5), Meshes.xf(Vector3(0, y + 0.26, 0.06), Vector3(0, 0, 70)), Color("e05070")]]
			"pirat": return [[Meshes.cyl(0.5, 0.3, 0.3, 10), Meshes.xf(Vector3(0, y + 0.14, 0), Vector3.ZERO, Vector3(1.1, 1, 0.5)), Color("2a2c38")], [Meshes.ball(0.1, 8), Meshes.xf(Vector3(0, y + 0.15, -0.23), Vector3.ZERO, Vector3(1, 1, 0.4)), Color("ffffff")], [Meshes.box(0.2, 0.17, 0.03), Meshes.at(0.15, 0.34, -0.31), Color("15161c")]]
		return [[Meshes.cyl(0.02, 0.02, 0.42, 5), Meshes.at(-0.18, y + 0.15, 0), Color("4a5262")], [Meshes.cyl(0.02, 0.02, 0.42, 5), Meshes.at(0.18, y + 0.15, 0), Color("4a5262")], [Meshes.ball(0.09, 8), Meshes.at(-0.18, y + 0.4, 0), Color(1, 0.35, 0.3, 0.6)], [Meshes.ball(0.09, 8), Meshes.at(0.18, y + 0.4, 0), Color(0.4, 1, 0.5, 0.6)]]

	func to(m: int) -> void:
		mode = m
		t = 0.0

	func anim(dt: float, speed: float) -> void:
		clock += dt
		walk += dt * clampf(5.0 + speed * 1.1, 5.0, 24.0)
		bump = maxf(bump - dt, 0.0)
		var c := clock
		var w := sin(walk)
		var body := Vector3.ZERO
		var hd := Vector3(0, look, 0)
		var al := Vector3(0, 0, -0.18)
		var ar := Vector3(0, 0, 0.18)
		var bl := 0.0
		var br := 0.0
		var y := 0.92
		match pose:
			"steh":
				y += sin(c * 2.2) * 0.012
				match kind:
					"wild":
						y += absf(sin(c * 6.0)) * 0.07
						al.x = sin(c * 12.0) * 0.4
						ar.x = -al.x
					"müde":
						hd.x = -0.35 + sin(c * 1.4) * 0.12
						body.x = -0.12
					"angeber":
						al = Vector3(0, 0, -0.95)
						ar = Vector3(0, 0, 2.5 + sin(c * 5.0) * 0.25) if fmod(c, 7.0) < 2.0 else Vector3(0, 0, 0.95)
					"verpeilt": hd.y += sin(c * 0.9) * 1.1
					"tanzwütig":
						body.z = sin(c * 7.0) * 0.16
						al.z = -1.3 - sin(c * 7.0) * 0.8
						ar.z = 1.3 - sin(c * 7.0) * 0.8
						y += absf(sin(c * 7.0)) * 0.06
					_: hd.y += sin(c * 1.6) * 0.4
			"lauf", "schieb":
				bl = w * 0.75
				br = -bl
				body.x = -0.1 if pose == "lauf" else -0.5
				al.x = -w * 0.7 if pose == "lauf" else 1.9
				ar.x = w * 0.7 if pose == "lauf" else 1.9
				y += absf(cos(walk)) * 0.05
			"fahr":            # tippelt oben auf dem Laib
				bl = w * 0.6
				br = -bl
				body = Vector3(-0.15, 0, sin(c * 6.0) * 0.06 + sin(c * 24.0) * bump * 0.5)
				al.z = -1.4 + sin(c * 8.0) * 0.25
				ar.z = 1.4 + sin(c * 8.0 + 1.0) * 0.25
				match kind:
					"wild":
						al = Vector3(0, 0, -2.7 + sin(c * 15.0) * 0.3)
						ar = Vector3(0, 0, 2.7 + sin(c * 15.0) * 0.3)
						body.x = -0.4
					"vorsichtig":
						al = Vector3(1.0, 0, 0.5)
						ar = Vector3(1.0, 0, -0.5)
						body.x = -0.3
						y -= 0.06
					"angeber":
						ar = Vector3(0, 0, 2.7)
						al = Vector3(0, 0, -0.95)
						body.x = 0.12
					"müde":
						al.z = -0.2
						ar.z = 0.2
						hd.x = -0.4 + sin(c * 1.5) * 0.15
						body.z += sin(c * 1.5) * 0.22
					"tanzwütig":
						body.y = sin(c * 5.0) * 0.8
						al.z = -1.6 - sin(c * 9.0) * 1.0
						ar.z = 1.6 - sin(c * 9.0) * 1.0
					"verpeilt": hd.y = sin(c * 1.3) * 1.4
			"jubel":
				y += absf(sin(c * 9.0)) * 0.3
				al.z = -2.6 + sin(c * 9.0) * 0.3
				ar.z = 2.6 - sin(c * 9.0) * 0.3
				body.y = sin(c * 4.5) * 0.4
			"flug":
				body.x = -0.55
				bl = -0.5 + sin(c * 5.0) * 0.25
				br = -0.5 - sin(c * 5.0) * 0.25
				al.x = 0.5
				ar.x = 0.5
				hd.x = 0.45
			"sturz":
				al = Vector3(sin(c * 19.0), 0, -2.0)
				ar = Vector3(cos(c * 17.0), 0, 2.0)
				bl = sin(c * 18.0) * 0.9
				br = cos(c * 16.0) * 0.9
			"platt":
				body.x = -PI / 2
				al.z = -1.6
				ar.z = 1.6
				y = 0.42
		var k := minf(dt * 14.0, 1.0)
		var goal := {"rumpf": body, "kopf": hd, "armL": al, "armR": ar, "beinL": Vector3(bl, 0, 0), "beinR": Vector3(br, 0, 0)}
		for n: String in goal: p[n].quaternion = p[n].quaternion.slerp(Quaternion.from_euler(goal[n]), k).normalized()
		p.rumpf.position.y = lerpf(p.rumpf.position.y, y, k)
		p.rotor.visible = mode == M.FLY
		if mode == M.FLY: p.rotor.rotation.y += dt * 26.0
		var n := Farm.level("kitempo")
		p.motor.visible = n > 0
		p.motor.scale = Vector3.ONE * (0.8 + 0.05 * mini(n, 12))
		p.feuer.visible = mode == M.RIDE
		if mode == M.RIDE: p.feuer.scale = Vector3(1, 0.6 + 0.09 * mini(n, 12) + sin(c * 40.0) * 0.2, 1)

func setup(main: Node3D) -> void:
	g = main
	track = g.track
	for b in track.find_children("*", "StaticBody3D", false, false): b.collision_layer |= 2     # Laibe der KI berühren nur den Boden
	for i in 2:
		var l := Label3D.new()
		l.font_size = 56
		l.outline_size = 16
		l.pixel_size = 0.005
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
		l.outline_modulate = Color(0.13, 0.1, 0.08)
		l.visible = false
		add_child(l)
		if i < 1: _names.append(l)
		else: _bubble = l
	_bubble.font_size = 64
	_bubble.pixel_size = 0.0085
	_bubble.modulate = Color("fff0b0")
	_bubble.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.width = 560.0
	_bubble.no_depth_test = true
	_bubble.render_priority = 2
	_bubble.outline_render_priority = 1
	for i in mini(Farm.level("helper"), CREW): _join(i < 5)

func _join(standing: bool) -> void:
	var b := Bot.new()
	b.build(crew.size())
	add_child(b)
	crew.append(b)
	if standing:
		queue.append(b)
		var p := _slot(queue.size() - 1)
		b.s = p.x
		b.lat = p.y
	else:                          # kommt angeflogen
		b.s = randf_range(35.0, 60.0) if g.is_node_ready() else randf_range(60.0, 500.0)
		b.lat = LANE
		b.up = 11.0
		b.to(M.FLY)
	b.position = track.world(b.s, b.lat, b.up)

func _leave() -> void:             # z. B. nach dem Reifekeller
	var b: Bot = crew.pop_back()
	queue.erase(b)
	if is_instance_valid(b.cheese): g._remove(b.cheese)
	if _speaker == b: _speaker = null
	b.queue_free()

static func _slot(i: int) -> Vector2:
	return Vector2(-0.9 - 1.75 * i, 8.0) if i < 6 else Vector2(-4.4 - 1.75 * ((i - 6) % 4), 6.3 if i < 10 else 9.9)

static func skill() -> float: return Farm.level("kihirn") / 10.0
static func motor() -> float: return minf(1.0 + 0.06 * Farm.level("kitempo"), 1.6)

func rolling() -> int: return g.cheeses.filter(func(c: Cheese) -> bool: return c.role == "helper").size()

# --- Takt -------------------------------------------------------------------

func _physics_process(dt: float) -> void:
	var own: bool = g.in_round()
	for i in range(broken.size() - 1, -1, -1):      # Zäune und Kühe stehen wieder auf, spätestens wenn du losfährst
		var e: Array = broken[i]
		e[1] -= dt
		if e[1] > 0.0 and not own: continue
		if is_instance_valid(e[0].node) and not e[0].node.is_queued_for_deletion(): track._reset(e[0])
		broken.remove_at(i)
	var want := mini(Farm.level("helper"), CREW)
	if crew.size() < want: _join(false)
	while crew.size() > want: _leave()
	_next -= dt
	if _next <= 0.0 and not queue.is_empty() and rolling() < MAX_ROLLING and not g.state in [g.St.END, g.St.CASINO]:
		var b := queue[0]
		if Vector2(b.s, b.lat).distance_to(_slot(0)) < 0.6 and not crew.any(func(o: Bot) -> bool: return o.mode == M.PREP):
			_next = maxf(9.0 / Farm.level("helper"), 2.5)
			_prepare(b)
	for b in crew:
		if b.mode == M.RIDE and b.t > 100.0: _fall(b)       # hängt fest: ab nach Hause

func _prepare(b: Bot) -> void:
	queue.erase(b)
	b.to(M.PREP)
	var c := Cheese.new()
	var full: float = g.eco.radius() * 0.7
	c.grow = clampf(full, 0.62, 1.05) / full
	c.setup(track, g.eco, "helper", g.mesh)
	c.size_level = 0               # Bäume und Felsen bleiben für alle KI-Laibe hart
	c.top *= KINDS[b.kind][0] * motor()
	c.dmg *= 0.55 - 0.3 * skill()
	c.collision_layer = 0          # stößt weder dich noch andere Laibe an
	c.collision_mask = 2
	c.freeze = true
	c.brain = _think.bind(b)
	c.position = track.world(START.x, START.y, c.r + 0.03)
	c.smashed.connect(_on_smash.bind(b))
	c.hurt.connect(_on_hurt.bind(b))
	c.crumbled.connect(_on_crumble.bind(b))
	c.finished.connect(_on_finish.bind(b))
	g.add_child(c)
	c.reset_physics_interpolation()
	g.cheeses.append(c)
	b.cheese = c
	b.target = START.y
	b.last_hit = null

func _launch(b: Bot) -> void:
	launched += 1
	b.to(M.RIDE)
	b.hop_at = 0.0
	b.cheese.freeze = false
	b.cheese.linear_velocity = Vector3(0, 0, -8.0 - 3.0 * motor())
	talk(b, "los", 0.5)
	_sound(b, "whoosh", -9.0)

## Lenkung eines KI-Laibs. Ohne Fahrschule schlingert er blind die Piste runter, mit Fahrschule sieht er weit voraus.
func _think(c: Cheese, fwd: float, dt: float, b: Bot) -> float:
	b.think_in -= dt
	if b.think_in <= 0.0:
		b.think_in = 0.08
		_plan(c, fwd, b)
	return clampf((b.target - c.lat) * 0.3, -1.0, 1.0)

func _plan(c: Cheese, fwd: float, b: Bot) -> void:
	var s := c.s
	if s < 12.0:                   # gerade zwischen Käsomat und Bergkarte durch
		b.target = START.y
		return
	if s > Track.FINISH - 25.0:    # im Tal nebeneinander einparken
		b.target = (3.5 + (b.id % 3) * 2.8) * (1.0 if b.id % 2 else -1.0)
		return
	var k := skill()
	var wild: float = KINDS[b.kind][1] * (1.0 - 0.9 * k)
	var base := clampf(track.line_at(s + 6.0 + fwd * 0.3) + sin(b.clock * (0.7 + b.id * 0.05) + b.id) * wild, -13.0, 13.0)
	if c.grounded and randf() < KINDS[b.kind][2] * 0.08: c.hop()
	var seen: Array = []
	var far := fwd * (0.5 + 1.4 * k) + 4.0
	for i in range(int(s / 10.0), mini(int((s + far) / 10.0) + 1, track.buckets.size())):
		for o: Track.Obj in track.buckets[i]:
			if o.alive and o.s > s and o.s < s + far and not o.kind in ["coin", "gate", "boost", "ring", "flagge", "trampolin", "pfeil_gut", "pfeil_boese"]:
				if fposmod(sin(o.s * 12.99 + o.lat * 4.1 + b.id * 78.2) * 43758.5, 1.0) < k * 1.01: seen.append(o)
	var others: Array = g.cheeses.filter(func(x: Cheese) -> bool: return x != c and not x.done and absf(x.s - s) < 9.0)
	if seen.is_empty() and others.is_empty():
		b.target = base
		return
	var best := INF
	var first: Track.Obj           # erstes Hindernis auf der besten Spur
	for j in 21:
		var x := -13.0 + j * 1.3
		var cost := absf(x - base) * 0.2 + absf(x - c.lat) * 0.06
		var block: Track.Obj = null
		for o: Track.Obj in seen:
			var at := move_toward(c.lat, x, 10.0 * maxf(o.s - s, 0.0) / maxf(fwd, 8.0))
			var gap: float = absf(o.lat - at) - c.r * 0.9 - Track.RAD[o.kind]
			if gap < 0.7:
				cost += (24.0 if Track.HARD.has(o.kind) else 7.0) * (1.0 if gap < 0.15 else 0.4)
				if gap < 0.15 and (block == null or o.s < block.s): block = o
		for x2: Cheese in others:
			if absf(x2.lat - x) < c.r + x2.r + 0.6: cost += 9.0 if x2.role == "lead" else 1.5
		if cost < best:
			best = cost
			b.target = x
			first = block
	if first and not first.kind in Track.TALL:     # kein Weg vorbei: drüberhüpfen
		var tt := (first.s - s) / maxf(fwd, 8.0)
		if tt > 0.3 and tt < 0.58: c.hop()

func _on_smash(c: Cheese, o: Track.Obj, b: Bot) -> void:
	if o == b.last_hit: return
	b.last_hit = o
	c.linear_velocity *= 0.9
	c.hp = maxf(c.hp - 0.03 * c.dmg, 0.05)     # Kleinkram macht mürbe, den Rest erledigt ein Baum
	_rums(b)
	if g.in_round(): return        # während deiner Fahrt bleibt alles stehen
	o.alive = false
	o.node.visible = false
	broken.append([o, 7.0])
	if _near(b, 60.0):
		g.burst(o.pos + Vector3.UP, {"fence": Color("c98d52"), "hay": Color("e8c04a"), "can": Color("cfd6de")}.get(o.kind, Color.WHITE), 10)
		_sound(b, "moo" if o.kind == "cow" else "smash", -6.0)

func _on_hurt(c: Cheese, _amount: float, _o: Track.Obj, b: Bot) -> void:
	_rums(b)
	if not g.in_round() and _near(b, 60.0):
		g.burst(c.global_position, g.eco.sort_def().col, 8)
		_sound(b, "thud", -4.0)

func _rums(b: Bot) -> void:
	hits += 1
	b.bump = 0.9
	talk(b, "rums", 0.45)

func _on_crumble(_c: Cheese, b: Bot) -> void:
	crashed += 1
	if not g.in_round() and _near(b, 80.0): g.burst(b.position, g.eco.sort_def().col, 24)
	_fall(b)

func _fall(b: Bot) -> void:
	b.vel = Vector3(randf_range(-3, 3), 10, 0)
	if is_instance_valid(b.cheese):
		b.vel += b.cheese.linear_velocity * 0.5
		g._remove.call_deferred(b.cheese)
	b.cheese = null
	b.visible = true
	b.to(M.FALL)

func _on_finish(_c: Cheese, b: Bot) -> void:
	arrived += 1
	b.to(M.CHEER)
	talk(b, "ziel", 0.8)

# --- Bild -------------------------------------------------------------------

func _process(dt: float) -> void:
	var hero: Vector3 = g.hero.position
	for b in crew:
		b.t += dt
		var speed := 0.0
		b.look = 0.0
		var yaw := b.rotation.y
		match b.mode:
			M.QUEUE:
				var want := _slot(queue.find(b))
				var d := want - Vector2(b.s, b.lat)
				if d.length() > 0.08:
					speed = 4.5
					d = d.limit_length(speed * dt)
					b.s += d.x
					b.lat += d.y
					yaw = atan2(-d.y, d.x)
					b.pose = "lauf"
				else:
					b.pose = "steh"
					yaw = -0.35
				b.position = track.world(b.s, b.lat)
				var to := hero - b.position
				if g.state == g.St.WALK and to.length() < 6.0 and b.pose == "steh":
					b.look = clampf(angle_difference(b.rotation.y, atan2(-to.x, -to.z)), -1.3, 1.3)
					if not b.greeted and to.length() < 4.0:
						b.greeted = true
						talk(b, "hallo", 1.0)
				elif to.length() > 15.0: b.greeted = false
			M.PREP:                # hinter den Laib laufen, dann anschieben
				var want := Vector2(START.x - b.cheese.r - 0.55, START.y)
				var d := want - Vector2(b.s, b.lat)
				speed = 5.0
				if d.length() > 0.1:
					d = d.limit_length(speed * dt)
					b.s += d.x
					b.lat += d.y
					b.pose = "lauf"
					b.t = 0.0
				else: b.pose = "schieb"
				yaw = 0.0
				b.position = track.world(b.s, b.lat)
				if b.t > 0.7: _launch(b)
			M.RIDE, M.CHEER:
				var c := b.cheese
				if is_instance_valid(c):
					speed = c.linear_velocity.length()
					var top := c.get_global_transform_interpolated().origin + c.up * c.r * 0.97
					var hop := minf(b.t * 3.0, 1.0) if b.mode == M.RIDE else 1.0
					b.position = top if hop >= 1.0 else b.position.lerp(top, hop) + Vector3.UP * sin(hop * PI) * 0.5
					b.s = c.s
					b.lat = c.lat
					yaw = atan2(-c.dir.x, -c.dir.z)
					if b.id == 2: yaw += PI       # Schrauben-Schorsch fährt rückwärts
					if b.mode == M.CHEER and speed < 3.0: yaw = PI
					_hide_from_view(b)
				b.pose = "fahr" if b.mode == M.RIDE else "jubel"
				if b.mode == M.CHEER and b.t > 3.4:
					if is_instance_valid(c):
						g._stack()
						g._remove(c)
					b.cheese = null
					_home(b)
			M.FALL:
				b.vel.y -= 20.0 * dt
				b.position += b.vel * dt
				b.s = -b.position.z
				b.lat = b.position.x - Track.cx(b.s)
				var floor_y := track.height(b.s, b.lat)
				b.pose = "sturz"
				if b.position.y <= floor_y:
					b.position.y = floor_y
					b.vel = Vector3(b.vel.x, 0, b.vel.z).move_toward(Vector3.ZERO, 25.0 * dt)
					b.pose = "platt"
				if b.t > 3.0:
					talk(b, "bruch", 0.8)
					_home(b)
			M.FLY:
				speed = lerpf(9.0, 45.0, smoothstep(-10.0, 80.0, b.s)) * minf(0.15 + b.t * 0.5, 1.0)
				b.s -= speed * dt
				var side := lerpf(8.0, LANE, smoothstep(12.0, 70.0, b.s))
				var turn := (side - b.lat) * minf(dt * 1.6, 1.0)
				b.lat += turn
				b.up = minf(b.up + 5.0 * dt, 11.5 * smoothstep(-13.0, 45.0, b.s))
				b.position = track.world(b.s, b.lat, b.up)
				yaw = PI
				b.pose = "flug"
				if b.s < -11.5:
					b.up = 0.0
					queue.append(b)
					b.to(M.QUEUE)
		b.rotation.y = lerp_angle(b.rotation.y, yaw, minf(dt * 9.0, 1.0))
		b.anim(dt, speed)
	_labels(dt)

func _home(b: Bot) -> void:
	b.visible = true
	b.up = 0.0
	b.to(M.FLY)

## Wer genau zwischen Kamera und deinem Laib fährt, wird kurz unsichtbar
func _hide_from_view(b: Bot) -> void:
	var free := true
	if g.riding():
		var cs: float = -g.cam.position.z
		free = b.s < cs - 2.0 or b.s > g.lead.s - 1.0 or absf(b.lat - g.lead.lat) > g.lead.r + 2.4
	b.visible = free
	b.cheese.visible = free

func _near(b: Bot, d: float) -> bool: return b.position.distance_squared_to(g.cam.position) < d * d

func _sound(b: Bot, id: String, db: float) -> void:
	if g.state == g.St.WALK and _near(b, 35.0): g.sfx.play(id, db, 1.3)

## Immer nur einer redet, nicht zu oft, nie während deiner Fahrt
func talk(b: Bot, what: String, chance: float) -> void:
	if g.state != g.St.WALK or _quiet > 0.0 or _bubble_t > 0.0 or randf() > chance or not _near(b, 38.0): return
	_speaker = b
	_bubble.text = SAY[what].get(b.kind, SAY[what].get("", [""])).pick_random()
	_bubble_t = 2.8
	_quiet = 7.0
	_sound(b, "fieps", -8.0)

func _labels(dt: float) -> void:
	_quiet -= dt
	_bubble_t -= dt
	if _quiet < -6.0 and not queue.is_empty(): talk(queue.pick_random(), "warte", dt * 0.25)
	var show: bool = _speaker != null and is_instance_valid(_speaker) and _bubble_t > 0.0 and g.state == g.St.WALK
	_bubble.visible = show
	if show:
		_bubble.position = _speaker.position + Vector3.UP * 2.95
		_bubble.scale = Vector3.ONE * minf((2.8 - _bubble_t) * 8.0 + 0.1, 1.0)
	var list: Array = []
	if g.state in [g.St.WALK, g.St.ROLL]:
		var next: Array = []          # aus der Schlange nur der Nächste, sonst liegen die Schilder übereinander
		for b in crew:
			var d := b.position.distance_to(g.hero.position)
			if b.mode == M.QUEUE:
				if d < 9.0 and (next.is_empty() or d < next[0]): next = [d, b]
			elif d < 24.0 and b.visible: list.append([d, b])
		if not next.is_empty(): list.append(next)
		list.sort_custom(func(a: Array, z: Array) -> bool: return a[0] < z[0])
	for i in _names.size():
		var l := _names[i]
		l.visible = i < list.size()
		if l.visible:
			var b: Bot = list[i][1]
			l.text = b.nick
			l.modulate = Color(CAST[b.id][2]).lightened(0.55)
			l.position = b.position + Vector3.UP * (2.45 if b.id != 1 else 2.65)
