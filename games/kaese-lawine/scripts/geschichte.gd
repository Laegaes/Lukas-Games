class_name Geschichte
extends Node
## Die Geschichte: eine Wette gegen Graf Gouda in sieben Kapiteln (siehe Kapitel). Kurze Szenen nach der Fahrt, seltene Post, das Ziel oben im Bild
## und eine Seite zum Nachlesen. Nichts davon hält das Spiel an: Wer weiterläuft, hört einfach nebenbei zu.

## Wer spricht: [Name, Farbe des Namensschilds, Aussehen, Tonhöhe]
static var LEUTE := {
	"resi": ["Oma Resi", "a8485c", Looks.CHARS[2][3], 1.25],
	"graf": ["Graf Gouda", "5a3f96", Looks.CHARS[5][3], 0.6],
	"bm": ["Bürgermeisterin", "2f6f8f", _kleid(2, {"body": "mittel", "hair": "lang", "c_hair": 8, "hat": "ohne", "face": "brille", "top": "anzug", "c_top": 4, "legs": "rock", "c_legs": 4, "back": "glocke"}), 1.0],
	"baecker": ["Bäcker Semmler", "b8702a", _kleid(0, {"body": "braun", "hair": "kurz", "hat": "koch", "c_hat": 9, "face": "schnauz", "top": "schuerze", "legs": "jeans", "c_legs": 9}), 0.85],
	"musik": ["Musikverein", "3f8f46", _kleid(0, {"body": "sonnenbrand", "hat": "tirol", "face": "bart", "top": "hemd", "legs": "leder", "back": "alphorn"}), 0.75],
}
## Je Kapitel: Titel, Ziel (%s = so viele Käse) und die Szene, mit der es beginnt: [Person, Satz, Haltung]
const KAPITEL := [
	{"titel": "Ein Dorf ohne Käse", "ziel": "Bring %s Käse ins Tal. Der Bäcker wartet schon.", "szene": [
		["resi", "Gut, dass du da bist, Kind! Unterkäsingen war mal berühmt für seinen Käse.", "wave"],
		["resi", "Dann kam Graf Goudas Gummikäse. Er hüpft, quietscht und schmeckt nach Radiergummi."],
		["graf", "HA HA HA! Eine Million echte Käse wollt ihr ins Tal bringen? Mit EINER Kuh?", "dance"],
		["graf", "Die Wette gilt! Verliert ihr, wird aus der Alm ein Parkplatz. Mit Schranke."],
		["resi", "Und gewinnen wir, gehört der Berg uns. Da drüben steht die Kuh. Sie heißt Kuh.", "wave"]]},
	{"titel": "Der erste Duft", "ziel": "Bring %s Käse ins Tal, dann läuft die Rathausuhr wieder.", "szene": [
		["baecker", "Was riecht hier so? Das ist ja ... Käse! Ich hatte ganz vergessen, dass der riechen darf."],
		["baecker", "Ich sperre wieder auf! Seit dem Gummikäse kleben noch zwei Kunden an der Theke.", "wave"],
		["resi", "Die Marktfrau hat auch schon ihren Stand aufgeklappt. Und das ganz ohne Schmieröl."],
		["graf", "Ein Duft? In MEINEM Tal? Das ist bestimmt nur der Kanal."]]},
	{"titel": "Der Graf wird nervös", "ziel": "Bring %s Käse ins Tal und weck den Musikverein.", "szene": [
		["bm", "Die Rathausuhr läuft wieder! Jemand hat den Gummikäse aus dem Getriebe gekratzt.", "wave"],
		["bm", "Sie zeigt zwar das falsche Jahr. Das aber auf die Minute genau."],
		["graf", "Ich bin NICHT nervös. Mein Auge zuckt immer so. Das ist Adel."],
		["graf", "Und mein Gummikäse hat jetzt Löcher! Gebohrt! Von einem Fachmann!"],
		["resi", "Wer bohren muss, hat Angst. Liefer weiter, Kind. Und iss mal was."]]},
	{"titel": "Das Dorf wacht auf", "ziel": "Bring %s Käse ins Tal. Mal sehen, wann der Graf platzt.", "szene": [
		["musik", "Das Wirtshaus hat wieder offen! Der Musikverein hat sofort geprobt. Also bestellt.", "wave"],
		["bm", "Endlich wieder Lärmbeschwerden! Ich habe die erste eingerahmt."],
		["musik", "Heute spielen wir das Käselied. Es hat vierzehn Strophen und einen Ton.", "dance"],
		["graf", "RUHE DA UNTEN! Bei dem Krach kann mein Gummikäse nicht reifen!"],
		["resi", "Der reift nicht, Herr Graf. Der härtet aus."]]},
	{"titel": "Der Käsekrieg", "ziel": "Bring %s Käse ins Tal und gewinn den Käsekrieg.", "szene": [
		["graf", "Das ist Krieg! Gummikäse, zwei zum Preis von einem! Nein, drei! Nein, nehmt ihn mit!"],
		["baecker", "Ich habe zwei mitgenommen. Einer hält die Tür auf, der andere den Einbrecher ab."],
		["bm", "Das Dorf jubelt dir zu! Die Genehmigung dafür habe ich gestern noch gestempelt.", "dance"],
		["resi", "Er verschenkt sein Zeug, und keiner will es. Jetzt nicht bremsen. Also wie immer."]]},
	{"titel": "Das letzte Angebot", "ziel": "Mach %s Käse voll. Dann steigt das große Käsefest!", "szene": [
		["graf", "Genug! Ich kaufe die Alm. Nenn deinen Preis. Ich lege sogar mein Monokel drauf."],
		["resi", "Was soll ich mit einer halben Brille?"],
		["graf", "Und einen Ehrenplatz auf dem Parkplatz! Überdacht! Das bekommt sonst NIEMAND!"],
		["bm", "Das Dorf hat abgestimmt: Wir wollen das Käsefest zurück. Einstimmig. Auch der Esel.", "wave"],
		["resi", "Da hörst du es. Nicht verkaufen, Kind. Ausliefern!"]]},
	{"titel": "Das große Käsefest", "ziel": "Gewonnen! Der Berg gehört dir, der Graf putzt die Eimer.", "szene": [
		["bm", "Eine Million Käse! Das Fest ist eröffnet. Die Rede war länger, aber ich habe Hunger.", "wave"],
		["graf", "Na schön. EIN Stück. Nur damit ich weiß, worüber ich lache ..."],
		["graf", "Das ... das quietscht ja gar nicht. Ich weine nicht! Mein Monokel ist undicht.", "weint"],
		["resi", "Nimm noch eins, Herr Graf. Und jetzt: Wette ist Wette."],
		["graf", "Die Fabrik ist zu, der Berg gehört euch. Habt ihr zufällig ein Praktikum frei?"],
		["resi", "Bei den Mäusen. Du fängst um vier an. Morgens.", "dance"]]},
]
## Wer schon mitten in der Geschichte steckt (alter Spielstand), bekommt nur das Nötigste: zwei Sätze für alle, einen zum Stand
const KURZ := [
	["resi", "Kurz das Wichtigste: Graf Gouda überschwemmt das Tal mit Gummikäse. Wir halten dagegen.", "wave"],
	["resi", "Eine Million echte Käse ins Tal, und der Berg gehört uns. Sonst wird er ein Parkplatz."]]
const STAND := [
	["resi", "Die ersten Laibe sind schon unten. Das Dorf schnuppert. Weiter so!"],
	["baecker", "Ich backe wieder! Und das ganze Dorf riecht nach dir. Das ist ein Lob."],
	["bm", "Die Rathausuhr läuft schon wieder. Und der Graf wird nervös."],
	["musik", "Das halbe Dorf ist schon wach. Die andere Hälfte wecken wir heute Abend."],
	["graf", "Ihr seid ja immer noch da! Drei Gummikäse gratis, wenn ihr aufhört!"],
	["graf", "Mein Angebot steht: die Alm gegen mein Monokel. Überleg es dir. Bitte."]]
const DANACH := [
	["resi", "Wette gewonnen, Kind! Der Berg gehört uns, und die Gummikäsefabrik ist zu.", "wave"],
	["graf", "Ich bin jetzt Praktikant bei den Mäusen. Sie sagen, ich hätte Potenzial. Nach oben."]]
## Seltene Post: [von Kapitel, bis Kapitel, Absender, Text]. Jede kommt nur einmal.
const POST := [
	[1, 2, "Post von Graf Gouda", "Sehr geehrte Alm! Ihr Käse riecht. Meiner nicht. Denken Sie mal darüber nach."],
	[1, 3, "Post vom Bäcker", "Heute drei Käsesemmeln verkauft! Eine davon nicht an mich selbst."],
	[1, 3, "Post von Graf Gouda", "Ihre Kuh kaut zu laut. Ich höre das bis ins Schloss. Hochachtungslos, Graf Gouda."],
	[1, 4, "Post von der Marktfrau", "Bitte liefern Sie weiter so. Aber vielleicht neben den Stand, nicht hindurch."],
	[2, 3, "Post von Graf Gouda", "Ich habe Ihren Käse NICHT probiert. Der Fleck auf diesem Brief ist Tinte. Gelbe."],
	[2, 4, "Post aus dem Rathaus", "Seit die Uhr geht, kommen alle pünktlich. Das bringt hier alles durcheinander."],
	[2, 5, "Post vom Kindergarten", "Danke für den Käse! Mit dem Gummikäse spielen wir jetzt Völkerball."],
	[3, 4, "Post von Graf Gouda", "Meine eigenen Wachen essen heimlich Ihren Käse. Ich habe sie befördert. Auf den Hof."],
	[3, 5, "Post vom Musikverein", "Wir haben ein Lied über dich geschrieben. Es reimt sich Laib auf Laib. Zwölfmal."],
	[3, 5, "Post vom Wirt", "Gestern war die Hütte so voll, dass ich mich selbst nicht mehr hineingelassen habe."],
	[4, 5, "Post von Graf Gouda", "Große Rabattaktion! 100 Prozent! Kommt schon. Irgendwer. Bitte."],
	[4, 5, "Post vom Bäcker", "Der Graf war hier und hat Käse gekauft. Mit falschem Bart. Über dem echten Bart."],
	[4, 5, "Post von der Feuerwehr", "Zur Käselawine von neulich: Bitte nicht löschen lassen. Wir haben nur Löffel dabei."],
	[5, 5, "Post von Graf Gouda", "Meine Fabrik steht still. Der Gummikäse ist weggehüpft. ALLE auf einmal."],
	[5, 5, "Post aus dem Rathaus", "Für das Fest fehlen nur noch die Lampions, die Musik, der Kuchen und die Million."],
	[5, 5, "Post von Graf Gouda", "Wenn Sie zufällig verlieren, gebe ich einen aus. Einen Käse. Einen echten. Oh nein."],
]
## Nach dem Sieg schaut ab und zu der neue Praktikant vorbei
const PRAKTIKANT := ["Ich habe die Eimer poliert. Einzeln. Mit dem Umhang.", "Die Mäuse sagen, ich darf morgen vielleicht den Besen anfassen!",
	"Früher hatte ich eine Fabrik. Heute hat mich eine Kuh angelächelt. Guter Tausch.", "Um vier aufstehen! Wusstet ihr, dass es das auch morgens gibt?",
	"Ich wollte die Kuh siezen. Sie besteht auf dem Du.", "Pause? Nein danke. Ich rieche gerade nach Käse. Endlich."]

const PAUSE := 260.0          # Sekunden auf der Alm von einem Brief zum nächsten
const RUHE := 1.0             # so lange muss es auf der Alm ruhig sein, bevor jemand den Mund aufmacht
const TIPPEN := 50.0          # Zeichen pro Sekunde
const MITTE := Vector3(0, -900, 0)    # Bühne für das Bild, weit weg von der eigenen Figur, sonst dreht jeder den Kopf nach ihr um
const HOCH := 150.0           # Höhe des Gesprächsfensters

static var im_test := false   # Tests laufen ohne Speichern und sehen keine Szenen, außer sie wollen es

var g: Node3D
var zeilen: Array = []        # die laufende Szene, leer = niemand spricht
var nr := 0                   # Satz, der gerade dran ist
var art := ""                 # auf, kapitel, kurz oder fest
var nebenbei := false         # der Spieler ist weitergelaufen: keine Taste gehört mehr der Szene
var post_in := 100.0
var _danach := Callable()
var _tipp := 0.0              # sichtbare Zeichen
var _steht := 0.0             # so lange steht der Satz schon ganz da
var _seit := 0.0
var _ruhig := 0.0
var _ort := Vector3.ZERO
var _finger := {}             # Finger oder Maus -> [Ort, Zeit]: kurzes Tippen heißt weiter
var _fenster: Hud.Tap
var _name: PanelContainer
var _text: Label
var _weiter: Label
var _skip: Hud.Tap
var _bild: TextureRect
var _vp: SubViewport          # nur da, solange gesprochen wird
var _figuren := {}
var _plapper := 0.0
var _tafel: Hud.Tap
var _titel: Label
var _lesen: Label
var _balken: ProgressBar
var _zahl: Label
var _ziel: Label
var _kap := -1
var _gaeste := {}             # beim Käsefest stehen alle wirklich da
var _liste: ScrollContainer
var _spruch := 0

# --- Regeln, ohne Bild --------------------------------------------------------

static func _kleid(i: int, d: Dictionary) -> Dictionary:
	var l: Dictionary = Looks.CHARS[i][3].duplicate()
	l.merge(d, true)
	return l

static func gueltig(k: String) -> bool:
	return range(KAPITEL.size()).any(func(i): return k == "k%d" % i) or range(POST.size()).any(func(i): return k == "p%d" % i)

## Aus dem Spielstand, was auch immer darin steht
static func lesen(v) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k in v:
			if k is String and gueltig(k) and v[k] is bool and v[k]: out[k] = true
	return out

static func _menge(n: int) -> String: return "1 Million" if Kapitel.AB[n] == 1.0e6 else Economy.fmt(Kapitel.AB[n])

static func ziel(n := Kapitel.stand()) -> String:
	var t: String = KAPITEL[n].ziel
	return t % _menge(n + 1) if t.contains("%s") else t

## Was jetzt zu erzählen ist: "" nichts, auf = Eröffnung, kapitel = Szene des neuen Kapitels, kurz = Zusammenfassung für alte Spielstände
static func offen() -> String:
	var n := Kapitel.stand()
	if Profile.story.has("k%d" % n): return ""
	if n == 0: return "auf" if Farm.sold < 1.0 and Profile.rounds == 0 else "kurz"
	if n == KAPITEL.size() - 1: return "kurz" if Farm.won else ""       # das Fest beginnt mit main._win
	return "kapitel" if Profile.story.has("k%d" % (n - 1)) else "kurz"

static func kurz() -> Array:
	return DANACH if Farm.won else KURZ + [STAND[Kapitel.stand()]]

static func merken() -> void:
	for i in Kapitel.stand() + 1: Profile.story["k%d" % i] = true
	Profile.save()

## Der nächste Brief, -1 = gerade keiner
static func brief() -> int:
	var n := Kapitel.stand()
	for i in POST.size():
		if n >= POST[i][0] and n <= POST[i][1] and not Profile.story.has("p%d" % i): return i
	return -1

# --- Ablauf -------------------------------------------------------------------

func setup(main: Node3D) -> void:
	g = main
	_bauen()

func an() -> bool: return not g.bot and (Profile.write or im_test)
func laeuft() -> bool: return not zeilen.is_empty()
## Die Szene bekommt E, Leertaste und Knopf A
func fesselt() -> bool: return laeuft() and not nebenbei and _fenster.visible

func _still() -> bool:
	return g.state == g.St.WALK and g.hud._talk_t <= 0.0 and not g.hand.busy and g.empire.scene_t <= 0.0 and g.hof._card == null

func _process(dt: float) -> void:
	_tafel_takt()
	if g.panels.visible and g.panels.page == "story": _rollen(dt)
	if not an(): return
	if laeuft():
		_szene_takt(dt)
		return
	if g.state == g.St.WALK: post_in -= dt
	_ruhig = _ruhig + dt if _still() else 0.0
	if _ruhig < RUHE: return
	var o := offen()
	if o != "" and (o == "auf" or not g.hud._title.visible):
		starten(o)
	elif post_in <= 0.0 and not g.hud._title.visible: _post()

func starten(was: String) -> void:
	var n := Kapitel.stand()
	merken()
	sprechen(kurz() if was == "kurz" else KAPITEL[n].szene, was)

func sprechen(z: Array, was: String, danach := Callable()) -> void:
	zeilen = z
	art = was
	_danach = danach
	nebenbei = false
	_seit = 0.0
	_ort = g.walker.position
	_finger.clear()
	g.hud._help.visible = false        # dort steht jetzt das Gespräch
	_buehne()
	_satz(0)

func _satz(i: int) -> void:
	nr = i
	_tipp = 0.0
	_steht = 0.0
	var p: Array = LEUTE[zeilen[i][0]]
	(_name.get_child(0) as Label).text = p[0]
	_name.add_theme_stylebox_override("panel", Hud.style(Color(p[1]), 5))
	_text.text = zeilen[i][1]
	_text.visible_characters = 0
	if not _figuren.has(zeilen[i][0]):          # erst anziehen, wenn jemand dran ist: verteilt die Arbeit
		var neu := Figure.new()
		neu.dress(p[2])
		neu.position = MITTE
		_vp.add_child(neu)
		_figuren[zeilen[i][0]] = neu
	for k: String in _figuren:
		_figuren[k].visible = k == zeilen[i][0]
		_figuren[k].pose = "idle"
	var f: Figure = _figuren[zeilen[i][0]]
	f.pose = _haltung(i)
	f.bump(0.6)
	for k: String in _gaeste: _gaeste[k].pose = _haltung(i) if k == zeilen[i][0] else ("dance" if k in ["musik", "baecker"] else "idle")
	g.sfx.play("fieps", -9.0, p[3])

func _haltung(i: int) -> String: return zeilen[i][2] if zeilen[i].size() > 2 and zeilen[i][2] != "weint" else "idle"

## Erst den Satz fertig schreiben, dann der nächste
func weiter() -> void:
	if not laeuft() or _seit < 0.35: return
	if _tipp < _text.text.length():
		_tipp = _text.text.length()
		_text.visible_characters = -1
	elif nr + 1 < zeilen.size(): _satz(nr + 1)
	else: ueberspringen()

func ueberspringen() -> void:
	if not laeuft(): return
	zeilen = []
	_fenster.visible = false
	_ruhig = 0.0
	post_in = maxf(post_in, 60.0)
	g.hud._help.visible = true
	_vp.queue_free()
	_vp = null
	_figuren.clear()
	var d := _danach
	_danach = Callable()
	if d.is_valid(): d.call()

## So lange bleibt ein fertiger Satz stehen, bevor es von allein weitergeht
func _dauer(t: String) -> float:
	if nebenbei: return 1.6 + t.length() * 0.035
	return 1.0 + t.length() * 0.025 if art == "auf" else 3.0 + t.length() * 0.06

func _szene_takt(dt: float) -> void:
	if art != "fest" and g.in_round():       # losgefahren: Die Geschichte läuft niemandem hinterher
		ueberspringen()
		return
	_fenster.visible = (g.state == g.St.END) if art == "fest" else (g.state == g.St.WALK and g.hud._talk_t <= 0.0)
	if not _fenster.visible: return
	_seit += dt
	if not nebenbei:                         # eins nach dem anderen: erst zuhören, dann melken
		g.hud._goal_box.visible = false
		g.hud._down.visible = false
		g.guide.visible = false
	if zeilen[nr].size() > 2 and zeilen[nr][2] == "weint":      # schluchzt am ganzen Leib
		for f: Dictionary in [_figuren, _gaeste]:
			if f.has(zeilen[nr][0]): f[zeilen[nr][0]].wobble = 0.5
	if art != "fest":
		if not nebenbei and g.walker.position.distance_to(_ort) > 1.2: nebenbei = true
		g.hof.wait_in = maxf(g.hof.wait_in, 4.0)
		if not nebenbei: g._idle = 0.0
	var lang := _text.text.length()
	if _tipp < lang:
		_tipp = minf(_tipp + dt * TIPPEN, lang)
		_text.visible_characters = int(_tipp) if _tipp < lang else -1
		_plapper -= dt
		if _plapper <= 0.0:
			_plapper = randf_range(0.10, 0.17)
			_figuren[zeilen[nr][0]].bump(randf_range(0.12, 0.3))
			if _gaeste.has(zeilen[nr][0]): _gaeste[zeilen[nr][0]].bump(0.3)
	else:
		_steht += dt
		if _steht >= _dauer(_text.text):
			_seit = 1.0
			weiter()
			if not laeuft(): return
	_weiter.text = "%d/%d%s" % [nr + 1, zeilen.size(), "" if nebenbei else ("   tippen: weiter" if g.hud.is_touch else "   E: weiter")]
	_skip.text = "Überspringen" if g.hud.is_touch else "Überspringen (ESC)"
	_platz()

func _post() -> void:
	if Farm.won:
		post_in = PAUSE * 1.3
		g.hud.talk("Graf Gouda, Praktikant", PRAKTIKANT[_spruch % PRAKTIKANT.size()])
		_spruch += 1
		g.sfx.play("fieps", -4.0, 0.6)
		return
	var i := brief()
	post_in = PAUSE if i >= 0 else 20.0
	if i < 0: return
	Profile.story["p%d" % i] = true
	g.hud.talk(POST[i][2], POST[i][3])
	g.sfx.play("fieps", -2.0)

# --- Eingabe --------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.echo:
		if fesselt() and e.keycode in [KEY_E, KEY_ENTER, KEY_SPACE]: get_viewport().set_input_as_handled()
		return
	if not (e is InputEventKey or e is InputEventJoypadButton) or not e.pressed: return
	if laeuft() and _fenster.visible:
		var k: int = e.keycode if e is InputEventKey else -1
		var j: int = e.button_index if e is InputEventJoypadButton else -1
		if k == KEY_ESCAPE or (j == JOY_BUTTON_B and not nebenbei): ueberspringen()
		elif not nebenbei and (k in [KEY_E, KEY_ENTER, KEY_SPACE] or j in [JOY_BUTTON_A, JOY_BUTTON_X]): weiter()
		else: return
		get_viewport().set_input_as_handled()
	elif (e is InputEventKey and e.keycode == KEY_G) or (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_BACK):
		if g.state == g.St.WALK: seite()
		elif g.panels.visible and g.panels.page == "story": g.panels.close()
		else: return                      # im Namensfeld ist G ein Buchstabe
		get_viewport().set_input_as_handled()

## Kurz neben das Fenster tippen zählt auch. Ziehen dreht wie immer die Kamera.
func _unhandled_input(e: InputEvent) -> void:
	if not fesselt(): return
	var maus: bool = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION
	if not maus and not e is InputEventScreenTouch: return
	var id: int = -1 if maus else e.index
	if e.pressed: _finger[id] = [e.position, _seit]
	elif _finger.has(id):
		if e.position.distance_to(_finger[id][0]) < 14.0 and _seit - _finger[id][1] < 0.3: weiter()
		_finger.erase(id)

# --- Bild: Gespräch ---------------------------------------------------------------

func _bauen() -> void:
	_fenster = Hud.Tap.new()
	for s in ["normal", "hover", "pressed"]:
		var b := Hud.style(Color("fff6e0"), 12)
		b.set_corner_radius_all(16)
		b.border_color = Color("6b4a2c")
		b.set_border_width_all(4)
		_fenster.add_theme_stylebox_override(s, b)
	_fenster.visible = false
	_fenster.hit.connect(weiter)
	g.hud.add_child(_fenster)
	_bild = TextureRect.new()
	_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bild.position = Vector2(-4, -50)
	_bild.size = Vector2(196, 196)
	_fenster.add_child(_bild)
	_name = PanelContainer.new()
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.position = Vector2(184, -18)
	_name.add_child(Hud.text("", 20, Color.WHITE))
	_fenster.add_child(_name)
	_text = Hud.text("", 23, Color("3a2412"))
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.position = Vector2(188, 22)
	_fenster.add_child(_text)
	_weiter = Hud.text("", 16, Color("8a6a4a"))
	_weiter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fenster.add_child(_weiter)
	_skip = Hud.Tap.new()
	_skip.add_theme_font_size_override("font_size", 15)
	for s in ["normal", "hover", "pressed"]: _skip.add_theme_stylebox_override(s, Hud.style(Color("a08a6c").darkened({"normal": 0.0, "hover": 0.12, "pressed": 0.25}[s]), 8))
	_skip.hit.connect(ueberspringen)
	_fenster.add_child(_skip)
	_tafel_bauen()

func _platz() -> void:
	var full: Vector2 = g.hud._root.size
	var b := minf(780.0, full.x - 24.0)
	var x := (full.x - b) / 2.0
	var y := full.y - HOCH - 16.0
	if g.hud.is_touch and art != "fest":           # zwischen Steuerknüppel und Sprungknopf
		b = minf(b, full.x - 360.0)
		x = 172.0
	var p: Control = g.hud._panel
	if p.visible and p.get_rect().end.y > y - 30.0:      # hohe linke Spalte
		var links := p.get_rect().end.x + 10.0
		b = minf(b, full.x - (184.0 if g.hud.is_touch else 12.0) - links)
		x = maxf(x, links)
	_fenster.position = Vector2(x, y)
	_fenster.size = Vector2(b, HOCH)
	_text.size = Vector2(b - 188.0 - 18.0, HOCH - 22.0 - 30.0)
	_weiter.position = Vector2(b - 218.0, HOCH - 32.0)
	_weiter.size = Vector2(200, 22)
	_skip.size = Vector2(168 if not g.hud.is_touch else 132, 32)
	_skip.position = Vector2(b - _skip.size.x - 14.0, -20)

## Eigene kleine Welt für das Bild der Sprechenden. Wird nach der Szene wieder weggeräumt.
func _buehne() -> void:
	if _vp: _vp.queue_free()
	_figuren.clear()
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.size = Vector2i(352, 352)
	_vp.msaa_3d = Viewport.MSAA_4X if Profile.grafik > 0 else Viewport.MSAA_DISABLED
	add_child(_vp)
	var sonne := DirectionalLight3D.new()
	sonne.rotation_degrees = Vector3(-38, 150, 0)
	sonne.light_energy = 1.15
	_vp.add_child(sonne)
	var c := Camera3D.new()
	c.fov = 30
	_vp.add_child(c)
	c.look_at_from_position(MITTE + Vector3(-0.55, 1.85, -3.5), MITTE + Vector3(0, 1.68, 0))
	_bild.texture = _vp.get_texture()

# --- Das Käsefest -------------------------------------------------------------------

## Eine Million: alle stehen im Tal um den Spieler herum. Danach kommt das Siegesbild.
func fest(danach: Callable) -> void:
	merken()
	if not an():
		danach.call()
		return
	for a in [["graf", 1.25, 0.25], ["resi", -1.25, 0.3], ["bm", -2.6, -0.4], ["baecker", -5.0, -1.3], ["musik", -3.9, -0.9]]:
		var f := Figure.new()
		f.dress(LEUTE[a[0]][2])
		g.add_child(f)
		f.position = g.track.world(-g.hero.position.z - a[2], g.hero.position.x - Track.cx(-g.hero.position.z) + a[1])
		f.rotation.y = PI + a[1] * 0.12
		_gaeste[a[0]] = f
	sprechen(KAPITEL[-1].szene, "fest", danach)

# --- Bild: Ziel oben im Bild ----------------------------------------------------------

func _tafel_bauen() -> void:
	_tafel = Hud.Tap.new()
	for s in ["normal", "hover", "pressed"]: _tafel.add_theme_stylebox_override(s, Hud.style(Color(0.08, 0.08, 0.12, {"normal": 0.62, "hover": 0.8, "pressed": 0.9}[s]), 8))
	_tafel.hit.connect(seite)
	_tafel.clip_contents = true
	_tafel.visible = false
	g.hud._root.add_child(_tafel)
	_titel = Hud.text("", 17, Color("ffe26b"))
	_titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_titel.clip_text = true
	_lesen = Hud.text("", 13, Color(1, 1, 1, 0.65))
	_lesen.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_balken = ProgressBar.new()
	_balken.show_percentage = false
	_balken.max_value = 1.0
	_balken.step = 0.0
	_balken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for x in [["background", Color(0, 0, 0, 0.55)], ["fill", Color("c8703a")]]:
		var st := Hud.style(x[1], 0)
		st.set_corner_radius_all(6)
		_balken.add_theme_stylebox_override(x[0], st)
	_zahl = Hud.text("", 13, Color.WHITE)
	_zahl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ziel = Hud.text("", 14, Color("fff2c8"))
	_ziel.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ziel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for c: Control in [_titel, _lesen, _balken, _zahl, _ziel]: _tafel.add_child(c)

func _tafel_takt() -> void:
	var hud: Hud = g.hud
	_tafel.visible = not g.bot and g.state == g.St.WALK and not hud._title.visible
	if not _tafel.visible: return
	var n := Kapitel.stand()
	if n != _kap:
		if _kap >= 0:                                 # neues Kapitel: einmal kurz aufleuchten
			_tafel.modulate = Color(2.2, 2.0, 1.4)
			_tafel.create_tween().tween_property(_tafel, "modulate", Color.WHITE, 1.6)
		_kap = n
		_titel.text = "Kapitel %d: %s" % [n + 1, KAPITEL[n].titel]
		_ziel.text = ziel(n)
	_balken.value = Kapitel.teil()
	_zahl.text = "%s / %s Käse" % [Economy.fmt(Farm.sold), Economy.fmt(Kapitel.AB[n + 1])] if n + 1 < Kapitel.AB.size() else "%s Käse" % Economy.fmt(Farm.sold)
	# Platz zwischen linker Spalte und Knöpfen. Zeigt der gelbe Pfeil auf den Shop, macht die Tafel ihm Platz.
	var frei: float = hud._menu.get_rect().end.x - hud._menu.get_combined_minimum_size().x - (66.0 if hud._down.visible else 10.0)
	var at := Vector2(Hud.COL + 4.0, 10.0)
	var b := minf(frei - at.x, 420.0)
	if b < 230.0:                                     # schmales Bild: unter die linke Spalte
		at = Vector2(12.0, hud._panel.get_rect().end.y + 8.0)
		b = Hud.COL - 24.0
	var i := b - 20.0
	_titel.position = Vector2(10, 2)
	_titel.size = Vector2(i, 22)
	_lesen.visible = b > 350.0
	_titel.text = "Kapitel %d: %s" % [n + 1, KAPITEL[n].titel]
	var platz := i - (80.0 if _lesen.visible else 0.0)
	if _titel.get_theme_font("font").get_string_size(_titel.text, 0, -1, _titel.get_theme_font_size("font_size")).x > platz: _titel.text = KAPITEL[n].titel      # schmal: ohne Nummer
	_lesen.text = "Lesen" if hud.is_touch else "Lesen (G)"
	_lesen.position = Vector2(b - 90.0, 5)
	_lesen.size = Vector2(80, 18)
	_balken.position = Vector2(10, 25)
	_balken.size = Vector2(i, 15)
	_zahl.position = _balken.position
	_zahl.size = _balken.size
	_ziel.position = Vector2(10, 41)
	_ziel.size = Vector2(i, 0)
	_tafel.position = at
	var h := 41.0 + _ziel.get_line_count() * _ziel.get_line_height() + 3.0
	_ziel.visible = at.y < 20.0 or at.y + h < 418.0          # links unten liegen Steuerkreuz und Hinweis: dann nur Titel und Balken, zur Not gar nichts
	if not _ziel.visible: h = 44.0
	_tafel.size = Vector2(b, h)
	_tafel.visible = at.y < 20.0 or at.y + h < 422.0

# --- Bild: Nachlesen --------------------------------------------------------------------

func seite() -> void:
	g.open_panel("story")
	if g.state != g.St.MENU: return
	var p: Panels = g.panels
	p._begin("Die Geschichte", "story", 860.0)
	_liste = ScrollContainer.new()
	_liste.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_liste.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p._box.add_child(_liste)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	_liste.add_child(v)
	_absatz(v, "Die Wette: Bring eine Million echte Käse ins Tal, dann gehört der Berg für immer dir und Graf Gouda macht seine Gummikäsefabrik zu. Sonst wird aus der Alm ein Parkplatz.", 18, Color("fff2c8"))
	var n := Kapitel.stand()
	var jetzt: Control
	for i in KAPITEL.size():
		var k := _karte(v, Color(0.2, 0.17, 0.13, 0.95) if i == n else Color(0.15, 0.14, 0.19, 0.95))
		if i > n:
			_absatz(k, "Kapitel %d: ???   ab %s Käsen" % [i + 1, _menge(i)], 18, Color(1, 1, 1, 0.45))
			continue
		if i == n: jetzt = k.get_parent()
		_absatz(k, "Kapitel %d: %s" % [i + 1, KAPITEL[i].titel], 23, Color("ffe26b"))
		for z: Array in KAPITEL[i].szene: _rede(k, LEUTE[z[0]][0], Color(LEUTE[z[0]][1]).lightened(0.45), z[1])
		if i == n: _absatz(k, "Dein Ziel: " + ziel(n), 18, Color("7dff8a"))
	var briefe := range(POST.size()).filter(func(i): return Profile.story.has("p%d" % i))
	if briefe.size():
		var k := _karte(v, Color(0.12, 0.16, 0.2, 0.95))
		_absatz(k, "Post (%d von %d)" % [briefe.size(), POST.size()], 23, Color("9fe8ff"))
		for i: int in briefe: _rede(k, POST[i][2].trim_prefix("Post "), Color("9fe8ff"), POST[i][3])
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(jetzt) and is_instance_valid(_liste): _liste.scroll_vertical = int(jetzt.position.y) - 6      # gleich beim laufenden Kapitel

func _karte(v: VBoxContainer, col: Color) -> VBoxContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", Hud.style(col, 13))
	v.add_child(p)
	var k := VBoxContainer.new()
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.add_theme_constant_override("separation", 6)
	p.add_child(k)
	return k

func _absatz(v: Control, t: String, gross: int, col: Color) -> Label:
	var l := Hud.text(t, gross, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(l)
	return l

func _rede(v: VBoxContainer, wer: String, col: Color, t: String) -> void:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var l := Hud.text(wer, 17, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.size_flags_vertical = Control.SIZE_FILL
	l.custom_minimum_size.x = 150
	h.add_child(l)
	_absatz(h, t, 18, Color.WHITE)

## Tasten und Gamepad blättern mit. G und SELECT machen die Seite auch wieder zu.
func _rollen(dt: float) -> void:
	if not is_instance_valid(_liste): return
	var y := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y) + Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(y) < 0.25: y = 0.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN): y += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W) or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP): y -= 1.0
	if y != 0.0: _liste.scroll_vertical += roundi(clampf(y, -1.0, 1.0) * 700.0 * dt)
