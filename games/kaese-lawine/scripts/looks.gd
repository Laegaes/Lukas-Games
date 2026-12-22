class_name Looks
extends RefCounted
## Katalog aller Figuren und Kleidungsstücke und ihr Aussehen (aus einfachen Formen gebaut).

const SLOTS := [
	["body", "Körper"], ["hair", "Haare"], ["hat", "Hut"], ["face", "Gesicht"],
	["top", "Oberteil"], ["legs", "Hose"], ["shoes", "Schuhe"], ["back", "Extras"],
]
## id: [Name, Preis]. Preis 0 = von Anfang an, -1 = nur durch ein Geheimnis
const ITEMS := {
	"body": {"hell": ["Hell", 0], "mittel": ["Mittel", 0], "braun": ["Braun", 0], "dunkel": ["Dunkel", 0],
		"sonnenbrand": ["Sonnenbrand", 40], "robo": ["Blech", 350], "zombie": ["Schimmelig", 200], "gold": ["Pures Gold", 900],
		"yeti": ["Yeti-Fell", -1], "alien": ["Marsmensch", -1], "kuh": ["Halb Kuh", -1]},
	"hair": {"glatze": ["Glatze", 0], "kurz": ["Kurz", 0], "zopf": ["Zöpfe", 0], "dutt": ["Dutt", 0], "lang": ["Lang", 0],
		"afro": ["Afro", 80], "iro": ["Irokese", 120], "vokuhila": ["Vokuhila", 150]},
	"hat": {"ohne": ["Ohne", 0], "tirol": ["Sennenhut", 0], "stroh": ["Strohhut", 0], "eimer": ["Eimer", 40], "koch": ["Kochmütze", 60],
		"party": ["Partyhut", 60], "kaese": ["Käse-Ecke", 100], "helm": ["Bauhelm", 80], "propeller": ["Propellerkappe", 150],
		"wikinger": ["Wikinger", 180], "zylinder": ["Zylinder", 200], "kaktus": ["Kaktus", 220], "krone": ["Krone", 600],
		"fedora": ["Mafia-Hut", -1], "antenne": ["Antennen", -1], "klorolle": ["Klorolle", -1], "ente": ["Badeente", -1], "zwerg": ["Zipfelmütze", -1]},
	"face": {"ohne": ["Ohne", 0], "schnauz": ["Schnauzer", 0], "bart": ["Vollbart", 0], "brille": ["Brille", 0], "sonne": ["Sonnenbrille", 60],
		"clown": ["Clownsnase", 50], "monokel": ["Monokel", 120], "klappe": ["Augenklappe", 90], "skibrille": ["Skibrille", 110],
		"disco": ["Disco-Brille", -1], "schlaf": ["Schlafmaske", -1]},
	"top": {"shirt": ["T-Shirt", 0], "hemd": ["Karohemd", 0], "traeger": ["Hosenträger", 0], "ringel": ["Ringelshirt", 40], "schuerze": ["Käseschürze", 60],
		"weste": ["Warnweste", 80], "pulli": ["Oma-Pulli", 90], "anzug": ["Anzug", 200], "held": ["Superheld", 250], "skelett": ["Skelett", 220],
		"muskel": ["Muskelpaket", 300], "zeit": ["Zeitreise-Weste", -1]},
	"legs": {"leder": ["Lederhose", 0], "jeans": ["Lange Hose", 0], "rock": ["Rock", 0], "bade": ["Badehose", 40], "schlaf": ["Pyjama", 60],
		"tutu": ["Tutu", 150], "schlag": ["Schlaghose", 130], "gold": ["Goldhose", 500]},
	"shoes": {"stiefel": ["Wanderschuhe", 0], "sneaker": ["Turnschuhe", 0], "gummi": ["Gummistiefel", 40], "latschen": ["Socken in Latschen", 60],
		"clown": ["Clownschuhe", 140], "hase": ["Hasenpantoffeln", 180], "flossen": ["Taucherflossen", 160], "ski": ["Mini-Ski", 200]},
	"back": {"ohne": ["Ohne", 0], "glocke": ["Kuhglocke", 0], "rucksack": ["Rucksack", 50], "umhang": ["Umhang", 120], "brot": ["Baguette", 90],
		"alphorn": ["Alphorn", 200], "fluegel": ["Engelsflügel", 350], "jetpack": ["Raketenrucksack", 400], "ring": ["Schwimmring", 100],
		"schluessel": ["Aufziehschlüssel", 160]},
}
const PALETTE := ["d8402f", "ef8a2e", "f4c93a", "58a846", "2f8f8a", "3d78c9", "6a4bb0", "e277ac", "7a4f2c", "f4f1e8", "8a8f99", "2b2c33"]
const COLORED := ["hair", "hat", "top", "legs", "shoes", "back"]
## Fertige Figuren: [Name, Preis, Beschreibung, Aussehen]
const CHARS := [
	["Alois", 0, "Senner. Redet mehr mit Kühen als mit Menschen.", {"body": "hell", "hair": "kurz", "hat": "tirol", "face": "schnauz", "top": "traeger", "legs": "leder", "shoes": "stiefel", "back": "ohne", "c_hair": 8, "c_hat": 3, "c_top": 9, "c_legs": 8, "c_shoes": 8, "c_back": 0}],
	["Vreni", 0, "Schnellste Käserin im Tal. Bremst nie.", {"body": "mittel", "hair": "zopf", "hat": "ohne", "face": "ohne", "top": "hemd", "legs": "rock", "shoes": "stiefel", "back": "glocke", "c_hair": 2, "c_hat": 0, "c_top": 0, "c_legs": 5, "c_shoes": 8, "c_back": 2}],
	["Oma Resi", 0, "82 Jahre. Kennt jedes Geheimnis am Berg.", {"body": "hell", "hair": "dutt", "hat": "ohne", "face": "brille", "top": "shirt", "legs": "rock", "shoes": "sneaker", "back": "ohne", "c_hair": 9, "c_hat": 0, "c_top": 6, "c_legs": 7, "c_shoes": 0, "c_back": 0}],
	["Mo", 0, "Praktikant. Weiß bis heute nicht, wofür.", {"body": "dunkel", "hair": "kurz", "hat": "ohne", "face": "ohne", "top": "shirt", "legs": "jeans", "shoes": "sneaker", "back": "ohne", "c_hair": 11, "c_hat": 1, "c_top": 1, "c_legs": 5, "c_shoes": 9, "c_back": 0}],
	["Baustellen-Beat", 200, "Hat den Berg angeblich selbst gebaut.", {"body": "sonnenbrand", "hair": "vokuhila", "hat": "helm", "face": "bart", "top": "weste", "legs": "jeans", "shoes": "gummi", "back": "brot", "c_hair": 8, "c_hat": 2, "c_top": 1, "c_legs": 10, "c_shoes": 3, "c_back": 2}],
	["Graf Gouda", 450, "Adelig, reif und leicht nussig im Abgang.", {"body": "hell", "hair": "lang", "hat": "zylinder", "face": "monokel", "top": "anzug", "legs": "jeans", "shoes": "stiefel", "back": "umhang", "c_hair": 11, "c_hat": 11, "c_top": 6, "c_legs": 11, "c_shoes": 11, "c_back": 0}],
	["Captain Cheddar", 600, "Superkraft: riecht auf 3 km Entfernung.", {"body": "braun", "hair": "iro", "hat": "ohne", "face": "klappe", "top": "held", "legs": "bade", "shoes": "gummi", "back": "umhang", "c_hair": 2, "c_hat": 0, "c_top": 5, "c_legs": 0, "c_shoes": 0, "c_back": 0}],
	["Senn-o-Mat", 800, "Melkt, käst und versteht keine Witze.", {"body": "robo", "hair": "glatze", "hat": "propeller", "face": "skibrille", "top": "muskel", "legs": "gold", "shoes": "ski", "back": "schluessel", "c_hair": 10, "c_hat": 0, "c_top": 10, "c_legs": 2, "c_shoes": 0, "c_back": 2}],
]
const SKIN := {"hell": "f3c7a2", "mittel": "dca276", "braun": "a86f47", "dunkel": "6f4630", "sonnenbrand": "f0705a", "robo": "b4bdc8",
	"zombie": "9db97a", "gold": "ffcf33", "yeti": "eef4fb", "alien": "7be07a", "kuh": "fbfaf5"}

static func default_look() -> Dictionary:
	return (CHARS[0][3] as Dictionary).duplicate()

## Ergibt {gelenk: [[Mesh, Transform3D, Color], ...]}. Blickrichtung ist -Z.
static func build(l: Dictionary) -> Dictionary:
	var P := {"torso": [], "head": [], "armL": [], "armR": [], "foreL": [], "foreR": [], "legL": [], "legR": [], "shinL": [], "shinR": []}
	var skin := Color(SKIN[l.body])
	var c := {}
	for s: String in COLORED:
		c[s] = Color(PALETTE[l["c_" + s]])
	var white := Color("f7f5ee")
	var dark := Color("2b2622")
	var gold := Color("ffcc33")
	var add := func(j: String, m: Mesh, p: Vector3, col: Color, deg := Vector3.ZERO, sc := Vector3.ONE) -> void:
		P[j].append([m, Meshes.xf(p, deg, sc), col])

	# --- Körper und Oberteil ---
	var top: Color = c.top
	if l.top == "skelett": top = Color("23242a")
	if l.top == "muskel": top = skin
	if l.top == "zeit": top = Color("c8412f")
	var fat := 1.18 if l.top == "muskel" else 1.0
	add.call("torso", Meshes.cap(0.27, 0.74, 14), Vector3(0, 0.32, 0), top, Vector3.ZERO, Vector3(1.08 * fat, 1, 0.84))
	var sleeve: Color = top
	var long: bool = l.top in ["hemd", "anzug", "pulli", "skelett", "held", "ringel"]
	for sd in [-1.0, 1.0]:
		var a := "armL" if sd < 0 else "armR"
		var f := "foreL" if sd < 0 else "foreR"
		add.call(a, Meshes.cap(0.095 * fat, 0.36), Vector3(0, -0.13, 0), sleeve if l.top != "schuerze" else white)
		add.call(f, Meshes.cap(0.08 * fat, 0.33), Vector3(0, -0.12, 0), sleeve if long else skin)
		add.call(f, Meshes.ball(0.1, 10), Vector3(0, -0.31, 0), white if l.top == "held" else skin)
	match l.top:
		"traeger":
			for x in [-0.13, 0.13]:
				for z in [-0.235, 0.235]:
					add.call("torso", Meshes.box(0.055, 0.5, 0.03), Vector3(x, 0.36, z), Color("7a4f2c"))
			add.call("torso", Meshes.box(0.3, 0.06, 0.03), Vector3(0, 0.38, -0.245), Color("7a4f2c"))
		"hemd":
			for y in [0.12, 0.28, 0.44]:
				add.call("torso", Meshes.cyl(0.285, 0.285, 0.05, 14), Vector3(0, y, 0), white, Vector3.ZERO, Vector3(1.05, 1, 0.83))
			for x in [-0.14, 0.0, 0.14]:
				add.call("torso", Meshes.box(0.04, 0.42, 0.03), Vector3(x, 0.3, -0.225), top.darkened(0.35))
		"ringel":
			for y in [0.08, 0.22, 0.36, 0.5]:
				add.call("torso", Meshes.cyl(0.284 if y < 0.45 else 0.255, 0.284 if y < 0.45 else 0.235, 0.07, 14), Vector3(0, y, 0), white, Vector3.ZERO, Vector3(1.06, 1, 0.84))
		"schuerze":
			add.call("torso", Meshes.box(0.38, 0.62, 0.04), Vector3(0, 0.2, -0.235), white)
			add.call("torso", Meshes.cyl(0.1, 0.1, 0.03, 3), Vector3(0, 0.26, -0.265), Color("ffd25a"), Vector3(90, 0, 0))
		"weste":
			for y in [0.18, 0.36]:
				add.call("torso", Meshes.cyl(0.287, 0.287, 0.06, 14), Vector3(0, y, 0), Color("eef27a"), Vector3.ZERO, Vector3(1.07, 1, 0.85))
		"pulli":
			add.call("torso", Meshes.torus(0.1, 0.2), Vector3(0, 0.62, 0), top.lightened(0.2))
			for i in 5:
				add.call("torso", Meshes.ball(0.045, 6), Vector3(-0.18 + i * 0.09, 0.34 + (i % 2) * 0.07, -0.225), [white, gold][i % 2])
		"anzug":
			add.call("torso", Meshes.cyl(0.13, 0.02, 0.36, 3), Vector3(0, 0.42, -0.19), white, Vector3(188, 0, 0), Vector3(1, 1, 0.5))
			add.call("torso", Meshes.box(0.06, 0.32, 0.03), Vector3(0, 0.38, -0.25), Color("d8402f"))
			for y in [0.08, 0.17]:
				add.call("torso", Meshes.ball(0.025, 6), Vector3(0.06, y, -0.235), gold)
		"held":
			add.call("torso", Meshes.cyl(0.15, 0.15, 0.03, 3), Vector3(0, 0.4, -0.24), gold, Vector3(90, 180, 0))
			add.call("torso", Meshes.ball(0.03, 6), Vector3(-0.03, 0.4, -0.26), Color("d99a2b"))
			add.call("torso", Meshes.cyl(0.28, 0.28, 0.07, 14), Vector3(0, 0.04, 0), gold, Vector3.ZERO, Vector3(1.05, 1, 0.85))
		"skelett":
			for y in [0.2, 0.31, 0.42]:
				add.call("torso", Meshes.box(0.34, 0.05, 0.03), Vector3(0, y, -0.235), white)
			add.call("torso", Meshes.box(0.05, 0.42, 0.03), Vector3(0, 0.28, -0.24), white)
			for a in ["armL", "armR"]:
				add.call(a, Meshes.box(0.05, 0.26, 0.02), Vector3(0, -0.13, -0.095), white)
		"muskel":
			for x in [-0.12, 0.12]:
				add.call("torso", Meshes.ball(0.14, 10), Vector3(x, 0.45, -0.16), skin.lightened(0.06))
				for y in [0.1, 0.22]:
					add.call("torso", Meshes.ball(0.06, 8), Vector3(x * 0.55, y, -0.215), skin.lightened(0.06))
			for a in ["armL", "armR"]:
				add.call(a, Meshes.ball(0.145, 10), Vector3(0, -0.12, -0.02), skin)
		"zeit":
			for y in [0.12, 0.24, 0.36, 0.48]:
				add.call("torso", Meshes.torus(0.24, 0.32), Vector3(0, y, 0), top.lightened(0.08), Vector3.ZERO, Vector3(1.0, 0.8, 0.82))
			add.call("torso", Meshes.box(0.12, 0.55, 0.03), Vector3(0, 0.3, -0.265), Color("3d78c9"))

	# --- Hose ---
	var legc: Color = c.legs
	if l.legs == "gold": legc = gold
	var short: bool = l.legs in ["leder", "rock", "bade", "tutu"]
	add.call("torso", Meshes.cap(0.25, 0.5, 14), Vector3(0, 0.03, 0), legc, Vector3.ZERO, Vector3(1.08, 0.72, 0.86))
	for j in ["legL", "legR"]:
		add.call(j, Meshes.cap(0.12, 0.44), Vector3(0, -0.18, 0), skin if l.legs in ["rock", "bade", "tutu"] else legc)
	for j in ["shinL", "shinR"]:
		add.call(j, Meshes.cap(0.095, 0.42), Vector3(0, -0.17, 0), skin if short else legc)
	match l.legs:
		"leder":
			for j in ["legL", "legR"]:
				add.call(j, Meshes.cyl(0.145, 0.13, 0.08, 10), Vector3(0, -0.34, 0), legc.lightened(0.25))
			for j in ["shinL", "shinR"]:
				add.call(j, Meshes.cyl(0.11, 0.115, 0.17, 10), Vector3(0, -0.2, 0), white)
			add.call("torso", Meshes.box(0.2, 0.16, 0.03), Vector3(0, 0.03, -0.22), legc.lightened(0.18))
		"rock":
			add.call("torso", Meshes.cyl(0.42, 0.24, 0.48, 14), Vector3(0, -0.13, 0), legc)
			add.call("torso", Meshes.cyl(0.43, 0.415, 0.06, 14), Vector3(0, -0.34, 0), white)
		"tutu":
			for i in 3:
				add.call("torso", Meshes.cyl(0.56 - i * 0.07, 0.28, 0.07, 16), Vector3(0, -0.06 + i * 0.045, 0), legc.lightened(0.15 * i), Vector3(4 * (i - 1), 0, 0))
		"bade":
			for i in 4:
				add.call("torso", Meshes.ball(0.045, 6), Vector3(-0.15 + i * 0.1, 0.0 + (i % 2) * 0.08, -0.215), white)
		"schlaf":
			for j in ["legL", "legR", "shinL", "shinR"]:
				for i in 3:
					add.call(j, Meshes.ball(0.035, 6), Vector3(0.04 * (i - 1), -0.05 - i * 0.12, -0.1), white)
		"schlag":
			for j in ["shinL", "shinR"]:
				add.call(j, Meshes.cyl(0.21, 0.1, 0.28, 12), Vector3(0, -0.24, 0), legc)
		"gold", "jeans":
			add.call("torso", Meshes.cyl(0.275, 0.275, 0.06, 14), Vector3(0, 0.13, 0), dark, Vector3.ZERO, Vector3(1.06, 1, 0.86))
			add.call("torso", Meshes.box(0.1, 0.08, 0.03), Vector3(0, 0.13, -0.245), gold)

	# --- Schuhe ---
	var sh: Color = c.shoes
	for j in ["shinL", "shinR"]:
		match l.shoes:
			"stiefel":
				add.call(j, Meshes.cap(0.11, 0.34), Vector3(0, -0.4, -0.07), sh, Vector3(90, 0, 0))
				add.call(j, Meshes.cyl(0.12, 0.125, 0.14, 10), Vector3(0, -0.31, 0), sh.darkened(0.15))
			"sneaker":
				add.call(j, Meshes.cap(0.105, 0.34), Vector3(0, -0.4, -0.07), sh, Vector3(90, 0, 0))
				add.call(j, Meshes.box(0.2, 0.05, 0.36), Vector3(0, -0.47, -0.07), white)
			"gummi":
				add.call(j, Meshes.cap(0.115, 0.36), Vector3(0, -0.4, -0.07), sh, Vector3(90, 0, 0))
				add.call(j, Meshes.cyl(0.115, 0.135, 0.3, 12), Vector3(0, -0.24, 0), sh)
			"latschen":
				add.call(j, Meshes.cap(0.1, 0.32), Vector3(0, -0.4, -0.06), white, Vector3(90, 0, 0))
				add.call(j, Meshes.cyl(0.1, 0.1, 0.2, 10), Vector3(0, -0.26, 0), white)
				add.call(j, Meshes.box(0.22, 0.05, 0.4), Vector3(0, -0.48, -0.08), sh)
				add.call(j, Meshes.box(0.23, 0.05, 0.1), Vector3(0, -0.32, -0.12), sh, Vector3(20, 0, 0))
			"clown":
				add.call(j, Meshes.ball(0.17, 12), Vector3(0, -0.4, -0.32), sh, Vector3.ZERO, Vector3(1, 0.7, 1.2))
				add.call(j, Meshes.cap(0.11, 0.5), Vector3(0, -0.41, -0.12), gold, Vector3(90, 0, 0))
			"hase":
				add.call(j, Meshes.ball(0.15, 12), Vector3(0, -0.4, -0.12), sh.lightened(0.35), Vector3.ZERO, Vector3(1, 0.8, 1.35))
				for x in [-0.06, 0.06]:
					add.call(j, Meshes.cap(0.035, 0.24), Vector3(x, -0.22, -0.16), sh.lightened(0.35), Vector3(-15, 0, x * 200))
					add.call(j, Meshes.ball(0.022, 6), Vector3(x, -0.36, -0.29), dark)
			"flossen":
				add.call(j, Meshes.cap(0.1, 0.3), Vector3(0, -0.4, -0.05), sh, Vector3(90, 0, 0))
				add.call(j, Meshes.box(0.36, 0.04, 0.5), Vector3(0, -0.46, -0.32), sh)
			"ski":
				add.call(j, Meshes.cap(0.115, 0.34), Vector3(0, -0.38, -0.05), dark, Vector3(90, 0, 0))
				add.call(j, Meshes.box(0.13, 0.04, 1.3), Vector3(0, -0.48, -0.15), sh)
				add.call(j, Meshes.box(0.13, 0.04, 0.22), Vector3(0, -0.42, -0.88), sh, Vector3(35, 0, 0))

	# --- Kopf ---
	add.call("head", Meshes.cyl(0.1, 0.1, 0.12, 10), Vector3(0, 0.02, 0), skin)
	add.call("head", Meshes.ball(0.3, 18), Vector3(0, 0.3, 0), skin, Vector3.ZERO, Vector3(1, 1.04, 0.96))
	for x in [-1.0, 1.0]:
		add.call("head", Meshes.ball(0.085, 10), Vector3(x * 0.115, 0.35, -0.235), white)
		add.call("head", Meshes.ball(0.042, 8), Vector3(x * 0.105, 0.35, -0.302), dark)
		add.call("head", Meshes.ball(0.07, 8), Vector3(x * 0.295, 0.29, 0), skin.darkened(0.06))
		add.call("head", Meshes.box(0.13, 0.03, 0.04), Vector3(x * 0.12, 0.475, -0.255), (c.hair as Color).darkened(0.25), Vector3(0, 0, -x * 9))
	if l.body != "robo":
		add.call("head", Meshes.ball(0.06, 8), Vector3(0, 0.27, -0.305), skin.darkened(0.1))
	match l.body:
		"robo":
			add.call("head", Meshes.box(0.1, 0.1, 0.06), Vector3(0, 0.26, -0.29), Color("ff5a4a"))
			for x in [-0.32, 0.32]:
				add.call("head", Meshes.cyl(0.06, 0.06, 0.1, 8), Vector3(x, 0.3, 0), Color("6d7580"), Vector3(0, 0, 90))
		"yeti":
			for i in 9:
				var a := i * TAU / 9
				add.call("head", Meshes.cyl(0.09, 0.0, 0.2, 5), Vector3(cos(a) * 0.27, 0.1 + 0.05 * sin(i * 3.0), sin(a) * 0.25 + 0.03), skin.darkened(0.05), Vector3(180, 0, 0))
			for x in [-0.07, 0.07]:
				add.call("head", Meshes.cyl(0.025, 0.0, 0.09, 5), Vector3(x, 0.14, -0.27), white)
		"alien":
			for x in [-1.0, 1.0]:
				add.call("head", Meshes.ball(0.13, 12), Vector3(x * 0.13, 0.36, -0.22), Color("15151c"), Vector3(0, 0, x * 25), Vector3(0.75, 1.15, 0.7))
		"kuh":
			add.call("head", Meshes.ball(0.16, 10), Vector3(0, 0.2, -0.24), Color("f2a7a0"), Vector3.ZERO, Vector3(1.2, 0.8, 0.8))
			add.call("head", Meshes.ball(0.13, 8), Vector3(0.14, 0.42, -0.16), Color("3a2f2c"))
			for x in [-1.0, 1.0]:
				add.call("head", Meshes.cyl(0.05, 0.0, 0.2, 6), Vector3(x * 0.2, 0.6, 0), Color("e8dcc0"), Vector3(0, 0, -x * 25))
				add.call("head", Meshes.ball(0.035, 6), Vector3(x * 0.07, 0.2, -0.365), dark)

	# --- Haare (Hüte drücken hohe Frisuren platt) ---
	var h: Color = c.hair
	var flat: bool = l.hat not in ["ohne", "antenne", "ente", "krone"]
	if l.hair != "glatze" and l.hair != "iro":
		add.call("head", Meshes.ball(0.315, 16), Vector3(0, 0.36, 0.045), h, Vector3.ZERO, Vector3(1.02, 0.96, 0.98))
	match l.hair:
		"zopf":
			for x in [-1.0, 1.0]:
				for i in 4:
					add.call("head", Meshes.ball(0.075 - i * 0.008, 8), Vector3(x * (0.31 + i * 0.015), 0.2 - i * 0.1, 0.03), h)
				add.call("head", Meshes.ball(0.045, 6), Vector3(x * 0.36, -0.19, 0.03), Color("d8402f"))
		"dutt":
			add.call("head", Meshes.ball(0.15, 10), Vector3(0, 0.62 if not flat else 0.42, 0.14 if not flat else 0.34), h)
		"lang":
			add.call("head", Meshes.cap(0.25, 0.75, 12), Vector3(0, 0.12, 0.17), h, Vector3.ZERO, Vector3(1.12, 1, 0.6))
		"afro":
			add.call("head", Meshes.ball(0.5 if not flat else 0.42, 14), Vector3(0, 0.5 if not flat else 0.36, 0.14), h, Vector3.ZERO, Vector3(1, 0.95, 0.9))
		"iro":
			for i in 7:
				var a := -0.9 + i * 0.42
				add.call("head", Meshes.cyl(0.07, 0.01, 0.3 if not flat else 0.1, 5), Vector3(0, 0.3 + cos(a) * 0.38, sin(a) * 0.36), h, Vector3(rad_to_deg(a), 0, 0))
		"vokuhila":
			add.call("head", Meshes.cap(0.2, 0.6, 10), Vector3(0, 0.08, 0.22), h, Vector3(-12, 0, 0), Vector3(1.2, 1, 0.55))

	# --- Gesicht ---
	match l.face:
		"schnauz":
			for x in [-1.0, 1.0]:
				add.call("head", Meshes.cap(0.045, 0.2), Vector3(x * 0.08, 0.205, -0.29), h.darkened(0.1), Vector3(0, 0, x * 68))
		"bart":
			add.call("head", Meshes.ball(0.24, 12), Vector3(0, 0.1, -0.11), h, Vector3.ZERO, Vector3(1.1, 0.95, 0.85))
			add.call("head", Meshes.cap(0.05, 0.3), Vector3(0, 0.21, -0.285), h, Vector3(0, 0, 90))
		"brille", "sonne", "disco":
			var g := {"brille": Color("a5d4ea"), "sonne": Color("17181d"), "disco": Color("ff4fd0")}
			for x in [-1.0, 1.0]:
				var gc: Color = g[l.face] if l.face != "disco" or x < 0 else Color("3df0ff")
				if l.face == "brille":
					add.call("head", Meshes.torus(0.085, 0.115), Vector3(x * 0.12, 0.35, -0.3), dark, Vector3(90, 0, 0))
				else:
					add.call("head", Meshes.cyl(0.12, 0.12, 0.04, 12 if l.face == "sonne" else 5), Vector3(x * 0.125, 0.35, -0.315), gc, Vector3(90, 0, 0))
				add.call("head", Meshes.box(0.02, 0.03, 0.3), Vector3(x * 0.27, 0.36, -0.15), dark)
			add.call("head", Meshes.box(0.08, 0.025, 0.03), Vector3(0, 0.37, -0.325), dark)
		"clown":
			add.call("head", Meshes.ball(0.095, 12), Vector3(0, 0.27, -0.34), Color("ff2a2a"))
		"monokel":
			add.call("head", Meshes.torus(0.09, 0.12), Vector3(0.12, 0.35, -0.3), gold, Vector3(90, 0, 0))
			add.call("head", Meshes.box(0.012, 0.3, 0.012), Vector3(0.21, 0.2, -0.27), gold)
			add.call("head", Meshes.cap(0.03, 0.14), Vector3(0.07, 0.2, -0.29), h, Vector3(0, 0, 65))
			add.call("head", Meshes.cap(0.03, 0.14), Vector3(-0.07, 0.2, -0.29), h, Vector3(0, 0, -65))
		"klappe":
			add.call("head", Meshes.cyl(0.11, 0.11, 0.04, 10), Vector3(-0.12, 0.35, -0.305), dark, Vector3(90, 0, 0))
			add.call("head", Meshes.torus(0.29, 0.32), Vector3(0, 0.4, 0), dark, Vector3(0, 0, 16))
		"skibrille", "schlaf":
			var sc := Color("ff9a2e") if l.face == "skibrille" else Color("6a4bb0")
			add.call("head", Meshes.cap(0.11, 0.48), Vector3(0, 0.36, -0.25), sc, Vector3(0, 0, 90), Vector3(1, 1, 0.75))
			add.call("head", Meshes.torus(0.29, 0.33), Vector3(0, 0.37, 0), dark)

	# --- Hut ---
	var hc: Color = c.hat
	match l.hat:
		"tirol":
			add.call("head", Meshes.cyl(0.44, 0.42, 0.04, 16), Vector3(0, 0.52, 0), hc)
			add.call("head", Meshes.cyl(0.3, 0.19, 0.27, 14), Vector3(0, 0.66, 0), hc)
			add.call("head", Meshes.cyl(0.31, 0.29, 0.06, 14), Vector3(0, 0.57, 0), dark)
			add.call("head", Meshes.cyl(0.05, 0.01, 0.42, 5), Vector3(0.27, 0.78, 0.04), white, Vector3(15, 0, -18))
		"stroh":
			add.call("head", Meshes.cyl(0.58, 0.54, 0.04, 18), Vector3(0, 0.51, 0), Color("ecc862"))
			add.call("head", Meshes.ball(0.31, 14), Vector3(0, 0.53, 0), Color("e2b94e"), Vector3.ZERO, Vector3(1, 0.8, 1))
			add.call("head", Meshes.cyl(0.325, 0.32, 0.07, 14), Vector3(0, 0.56, 0), hc)
		"eimer":
			add.call("head", Meshes.cyl(0.36, 0.27, 0.42, 14), Vector3(0, 0.66, 0), Color("aeb8c2"))
			add.call("head", Meshes.torus(0.33, 0.38), Vector3(0, 0.46, 0), hc)
		"koch":
			add.call("head", Meshes.cyl(0.29, 0.29, 0.22, 14), Vector3(0, 0.6, 0), white)
			for i in 6:
				var a := i * TAU / 6
				add.call("head", Meshes.ball(0.19, 10), Vector3(cos(a) * 0.2, 0.8, sin(a) * 0.2), white)
		"party":
			add.call("head", Meshes.cyl(0.24, 0.0, 0.55, 12), Vector3(0, 0.82, 0), hc)
			add.call("head", Meshes.ball(0.08, 8), Vector3(0, 1.1, 0), gold)
			for i in 6:
				add.call("head", Meshes.ball(0.035, 6), Vector3(cos(i * 2.2) * (0.2 - i * 0.022), 0.62 + i * 0.06, sin(i * 2.2) * (0.2 - i * 0.022)), white)
		"kaese":
			var pr := PrismMesh.new()
			pr.size = Vector3(0.75, 0.75, 0.32)
			add.call("head", pr, Vector3(0, 0.68, -0.05), Color("ffd040"), Vector3(-90, 0, 0))
			for p in [[-0.12, 0.05], [0.14, 0.12], [0.02, -0.12]]:
				add.call("head", Meshes.ball(0.07, 8), Vector3(p[0], 0.84, p[1]), Color("dd9f1e"), Vector3.ZERO, Vector3(1, 0.4, 1))
		"helm":
			add.call("head", Meshes.ball(0.35, 16), Vector3(0, 0.47, 0), hc, Vector3.ZERO, Vector3(1, 0.85, 1.05))
			add.call("head", Meshes.cyl(0.39, 0.37, 0.04, 16), Vector3(0, 0.46, -0.06), hc)
			add.call("head", Meshes.box(0.08, 0.06, 0.62), Vector3(0, 0.755, 0), hc.lightened(0.25))
		"propeller":
			add.call("head", Meshes.ball(0.33, 16), Vector3(0, 0.45, 0), hc, Vector3.ZERO, Vector3(1, 0.85, 1))
			add.call("head", Meshes.box(0.3, 0.04, 0.24), Vector3(0, 0.46, -0.36), Color("3d78c9"))
			add.call("head", Meshes.cyl(0.02, 0.02, 0.2, 6), Vector3(0, 0.8, 0), dark)
			add.call("head", Meshes.box(0.62, 0.03, 0.09), Vector3(0, 0.89, 0), gold, Vector3(12, 35, 0))
		"wikinger":
			add.call("head", Meshes.ball(0.34, 14), Vector3(0, 0.46, 0), Color("9aa3ad"), Vector3.ZERO, Vector3(1, 0.88, 1))
			add.call("head", Meshes.cyl(0.35, 0.35, 0.07, 14), Vector3(0, 0.47, 0), Color("b98a3a"))
			for x in [-1.0, 1.0]:
				add.call("head", Meshes.cyl(0.09, 0.05, 0.22, 8), Vector3(x * 0.4, 0.56, 0), white, Vector3(0, 0, -x * 65))
				add.call("head", Meshes.cyl(0.055, 0.0, 0.3, 8), Vector3(x * 0.53, 0.74, 0), white, Vector3(0, 0, -x * 8))
		"zylinder", "fedora":
			var tall := 0.5 if l.hat == "zylinder" else 0.25
			add.call("head", Meshes.cyl(0.45, 0.45, 0.04, 16), Vector3(0, 0.52, 0), hc)
			add.call("head", Meshes.cyl(0.28, 0.3 if tall > 0.3 else 0.24, tall, 16), Vector3(0, 0.53 + tall / 2, 0), hc)
			add.call("head", Meshes.cyl(0.29, 0.29, 0.08, 16), Vector3(0, 0.58, 0), Color("d8402f") if tall > 0.3 else white)
		"kaktus":
			add.call("head", Meshes.cyl(0.18, 0.24, 0.2, 10), Vector3(0, 0.66, 0), Color("c46a3a"))
			add.call("head", Meshes.cap(0.13, 0.55), Vector3(0, 0.98, 0), Color("4a9a4e"))
			add.call("head", Meshes.cap(0.06, 0.26), Vector3(0.2, 1.05, 0), Color("4a9a4e"))
			add.call("head", Meshes.cap(0.06, 0.2), Vector3(0.14, 0.95, 0), Color("4a9a4e"), Vector3(0, 0, 90))
			add.call("head", Meshes.ball(0.07, 6), Vector3(0, 1.28, 0), Color("ff6fb0"))
		"krone":
			add.call("head", Meshes.cyl(0.27, 0.3, 0.14, 12), Vector3(0, 0.62, 0), gold)
			for i in 6:
				var a := i * TAU / 6
				add.call("head", Meshes.cyl(0.08, 0.0, 0.2, 4), Vector3(cos(a) * 0.27, 0.77, sin(a) * 0.27), gold)
				add.call("head", Meshes.ball(0.04, 6), Vector3(cos(a + 0.5) * 0.3, 0.62, sin(a + 0.5) * 0.3), Color("e02850"))
		"antenne":
			for x in [-1.0, 1.0]:
				add.call("head", Meshes.cyl(0.015, 0.015, 0.4, 5), Vector3(x * 0.16, 0.75, 0), dark, Vector3(0, 0, -x * 18))
				add.call("head", Meshes.ball(0.08, 10), Vector3(x * 0.23, 0.96, 0), Color("a6ff5a"))
		"klorolle":
			add.call("head", Meshes.cyl(0.24, 0.24, 0.34, 16), Vector3(0, 0.76, 0), white)
			add.call("head", Meshes.cyl(0.09, 0.09, 0.35, 10), Vector3(0, 0.765, 0), Color("a98560"))
			add.call("head", Meshes.box(0.3, 0.75, 0.02), Vector3(0, 0.5, 0.36), white, Vector3(12, 0, 0))
		"ente":
			add.call("head", Meshes.ball(0.2, 12), Vector3(0, 0.72, 0.05), Color("ffd62e"), Vector3.ZERO, Vector3(1, 0.75, 1.3))
			add.call("head", Meshes.ball(0.14, 12), Vector3(0, 0.94, -0.1), Color("ffd62e"))
			add.call("head", Meshes.box(0.12, 0.04, 0.13), Vector3(0, 0.92, -0.27), Color("ff7a1e"))
			for x in [-0.07, 0.07]:
				add.call("head", Meshes.ball(0.025, 6), Vector3(x, 0.98, -0.21), dark)
		"zwerg":
			add.call("head", Meshes.cyl(0.32, 0.0, 0.8, 14), Vector3(0, 0.86, 0.06), Color("d8302f"), Vector3(10, 0, 0))
			add.call("head", Meshes.torus(0.27, 0.36), Vector3(0, 0.49, 0), white)

	# --- Extras ---
	var bc: Color = c.back
	match l.back:
		"glocke":
			add.call("torso", Meshes.torus(0.13, 0.17), Vector3(0, 0.6, -0.02), Color("7a4f2c"), Vector3(-20, 0, 0))
			add.call("torso", Meshes.cyl(0.13, 0.08, 0.18, 10), Vector3(0, 0.42, -0.31), gold)
			add.call("torso", Meshes.ball(0.04, 6), Vector3(0, 0.32, -0.31), dark)
		"rucksack":
			add.call("torso", Meshes.cap(0.2, 0.55), Vector3(0, 0.36, 0.33), bc, Vector3.ZERO, Vector3(1.15, 1, 0.8))
			add.call("torso", Meshes.cap(0.08, 0.5), Vector3(0, 0.68, 0.33), Color("c9b48a"), Vector3(0, 0, 90))
		"umhang":
			add.call("torso", Meshes.flat(0.8, 0.5, 0.98), Vector3(0, 0.12, 0.36), bc, Vector3(-11, 0, 0), Vector3(1, 1, 0.09))
			add.call("torso", Meshes.torus(0.17, 0.25), Vector3(0, 0.58, 0.02), bc.darkened(0.12), Vector3(-8, 0, 0))
		"brot":
			add.call("torso", Meshes.cap(0.08, 1.1), Vector3(0.02, 0.45, 0.32), Color("d99a4a"), Vector3(0, 0, 35))
			for i in 4:
				add.call("torso", Meshes.box(0.12, 0.03, 0.03), Vector3(0.2 - i * 0.13, 0.2 + i * 0.19, 0.4), Color("f3d08c"), Vector3(0, 0, 60))
		"alphorn":
			add.call("torso", Meshes.cyl(0.07, 0.035, 1.6, 10), Vector3(-0.05, 0.55, 0.32), Color("b97a48"), Vector3(0, 0, -28))
			add.call("torso", Meshes.cyl(0.17, 0.07, 0.3, 12), Vector3(-0.46, -0.2, 0.36), Color("c98d52"), Vector3(25, 0, -45))
		"fluegel":
			for x in [-1.0, 1.0]:
				for i in 4:
					add.call("torso", Meshes.cap(0.09 - i * 0.008, 0.75 - i * 0.13), Vector3(x * (0.36 + i * 0.05), 0.62 - i * 0.14, 0.3), white, Vector3(0, 0, -x * (48 + i * 16)), Vector3(1, 1, 0.5))
		"jetpack":
			for x in [-0.14, 0.14]:
				add.call("torso", Meshes.cap(0.13, 0.6), Vector3(x, 0.38, 0.34), Color("cfd6de"))
				add.call("torso", Meshes.cyl(0.0, 0.13, 0.18, 10), Vector3(x, 0.74, 0.34), bc, Vector3(180, 0, 0))
				add.call("torso", Meshes.cyl(0.13, 0.07, 0.12, 10), Vector3(x, 0.03, 0.34), dark)
				add.call("torso", Meshes.cyl(0.0, 0.08, 0.24, 8), Vector3(x, -0.14, 0.34), Color("ff8a1e"))
		"ring":
			add.call("torso", Meshes.torus(0.27, 0.5), Vector3(0, 0.1, 0), bc)
			for i in 6:
				var a := i * TAU / 6
				add.call("torso", Meshes.ball(0.06, 6), Vector3(cos(a) * 0.4, 0.19, sin(a) * 0.4), white)
		"schluessel":
			add.call("torso", Meshes.cyl(0.03, 0.03, 0.3, 8), Vector3(0, 0.38, 0.35), gold, Vector3(90, 0, 0))
			for x in [-0.13, 0.13]:
				add.call("torso", Meshes.torus(0.07, 0.15), Vector3(x, 0.38, 0.5), gold, Vector3(90, 0, 0))
	return P

static func mouse(mafia := false) -> ArrayMesh:
	var g := Color("8d8894")
	var parts := [
		[Meshes.ball(0.3, 10), Meshes.xf(Vector3(0, 0.3, 0.05), Vector3.ZERO, Vector3(1, 1.05, 1.15)), g],
		[Meshes.ball(0.2, 10), Meshes.xf(Vector3(0, 0.62, -0.16)), g],
		[Meshes.cyl(0.13, 0.03, 0.2, 8), Meshes.xf(Vector3(0, 0.59, -0.36), Vector3(-90, 0, 0)), g.lightened(0.1)],
		[Meshes.ball(0.04, 6), Meshes.xf(Vector3(0, 0.59, -0.47)), Color("ff8fa0")],
		[Meshes.cap(0.025, 0.7), Meshes.xf(Vector3(0, 0.22, 0.6), Vector3(75, 0, 0)), Color("e8a0a8")],
	]
	for x in [-1.0, 1.0]:
		parts.append([Meshes.cyl(0.16, 0.16, 0.05, 10), Meshes.xf(Vector3(x * 0.2, 0.82, -0.08), Vector3(80, 0, x * 15)), g])
		parts.append([Meshes.cyl(0.1, 0.1, 0.055, 10), Meshes.xf(Vector3(x * 0.2, 0.82, -0.09), Vector3(80, 0, x * 15)), Color("f2a7b4")])
		parts.append([Meshes.ball(0.09 if mafia else 0.045, 8), Meshes.xf(Vector3(x * 0.1, 0.68, -0.3), Vector3.ZERO, Vector3(1, 0.8, 0.5)), Color("15151a")])
	if mafia:
		parts.append([Meshes.cyl(0.32, 0.32, 0.03, 12), Meshes.xf(Vector3(0, 0.82, -0.12)), Color("2b2c33")])
		parts.append([Meshes.cyl(0.2, 0.17, 0.2, 12), Meshes.xf(Vector3(0, 0.92, -0.12)), Color("2b2c33")])
		parts.append([Meshes.box(0.07, 0.3, 0.03), Meshes.xf(Vector3(0, 0.33, -0.3)), Color("d8402f")])
	return Meshes.merge(parts)
