class_name Profile
extends RefCounted
## Dauerhafter Fortschritt: Käsemarken, Kleidung, Geheimnisse, Bestwerte.

const PATH := "user://profil.json"
## Geheimnisse: [Name, Hinweis, Belohnung [slot, id] oder []]
const SECRETS := {
	"yeti": ["Der Yeti", "Im Wald links oben, wo die erste Schanze lange hinter dir liegt, wohnt jemand mit viel Fell.", ["body", "yeti"]],
	"ufo": ["Entführt!", "Auf der rechten Bergseite leuchtet nachts ... und tags ... etwas Grünes.", ["body", "alien"]],
	"klo": ["Besetzt!", "Klopf ruhig mehrmals an. Höflichkeit wird überschätzt.", ["hat", "klorolle"]],
	"mafia": ["Die Mäuse-Mafia", "Hinter der Hütte werden Geschäfte gemacht. Kleine Geschäfte.", ["hat", "fedora"]],
	"disco": ["Kuh-Disco", "Kühe mögen Streicheln. Sehr. Fünfmal ist die magische Zahl.", ["face", "disco"]],
	"ente": ["Quak", "Im Brunnen schwimmt jemand, der gern gedrückt wird.", ["hat", "ente"]],
	"zwerg": ["Zwergenaufstand", "Drei Gartenzwerge sind vom Hof abgehauen, den ganzen Berg hinunter verteilt.", ["hat", "zwerg"]],
	"schild": ["Ende der Welt", "Geh mal bergauf statt bergab.", []],
	"konami": ["Dickschädel", "Hoch, hoch, runter, runter ... den Rest kennt jeder über 30.", []],
	"schlaf": ["Mittagsschlaf", "Mach einfach mal gar nichts.", ["face", "schlaf"]],
	"kuhregen": ["Es regnet Kühe", "Schaffe eine 100er-Kombo.", ["body", "kuh"]],
	"zeit": ["1,21 Gigakäse", "Bei 141 km/h passiert etwas Seltsames mit der Zeit.", ["top", "zeit"]],
}
## Dorf-Rangliste: erfundene Gegner, an denen man sich hocharbeitet
const RIVALS := [["Maus Mimi", 1500], ["Mo der Praktikant", 8000], ["Oma Resi", 30000], ["Baustellen-Beat", 90000], ["Vreni", 160000],
	["Graf Gouda", 300000], ["Captain Cheddar", 500000], ["Senn-o-Mat", 800000], ["Der Käsekönig", 1200000], ["Mondmann", 3000000], ["Die Kuh", 10000000]]

static var marks := 0
static var best := 0.0
static var look := Looks.default_look()
static var owned := {}        # "slot:id" -> true
static var chars := {}        # Figurenname -> true
static var secrets := {}
static var rounds := 0
static var volume := 1.0
static var shinies := 1       # Startgeschenk: ein Zug am Käsomaten
static var skins := {}
static var skin := ""         # "" = natur
static var since_epic := 0
static var since_legend := 0
static var since_shiny := 0
static var map := 0
static var pname: String = ["Gouda-Gustl", "Brie-Gitte", "Emmen-Tim", "Rolf Rolle", "Camem-Bert", "Raclett-Anne"].pick_random()
static var write := true
static var loaded := false
static var quick := false     # nächste Runde direkt starten

static func load_file() -> void:
	if loaded:
		return
	loaded = true
	if not write or not FileAccess.file_exists(PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if d is Dictionary:
		read(d)

static func read(d: Dictionary) -> void:
	marks = int(d.get("marks", 0))
	best = float(d.get("best", 0))
	rounds = int(d.get("rounds", 0))
	volume = float(d.get("volume", 1.0))
	owned = d.get("owned", {}) if d.get("owned") is Dictionary else {}
	chars = d.get("chars", {}) if d.get("chars") is Dictionary else {}
	secrets = d.get("secrets", {}) if d.get("secrets") is Dictionary else {}
	shinies = maxi(int(d.get("shinies", 1)), 0)
	skins = {}
	if d.get("skins") is Dictionary:
		for k in d.skins:
			if k in Skins.LIST: skins[k] = true
	skin = str(d.get("skin", "")) if skins.has(str(d.get("skin", ""))) else ""
	since_epic = int(d.get("since_epic", 0))
	since_legend = int(d.get("since_legend", 0))
	since_shiny = int(d.get("since_shiny", 0))
	map = clampi(int(d.get("map", 0)), 0, Maps.LIST.size() - 1)
	if not Maps.open(map): map = 0
	pname = str(d.get("pname", pname)).left(14)
	Quests.level = d.get("quest_level", {}) if d.get("quest_level") is Dictionary else {}
	Quests.active = d.get("quests", []) if d.get("quests") is Array else []
	Quests.fill()
	var l = d.get("look", {})
	look = Looks.default_look()
	if l is Dictionary:           # nur gültige Teile übernehmen, nie abstürzen
		for k: String in look:
			if k.begins_with("c_"):
				look[k] = clampi(int(l.get(k, look[k])), 0, Looks.PALETTE.size() - 1)
			elif str(l.get(k, "")) in Looks.ITEMS[k]:
				look[k] = str(l[k])

static func data() -> Dictionary:
	return {"version": 1, "marks": marks, "best": best, "rounds": rounds, "volume": volume, "owned": owned, "chars": chars, "secrets": secrets, "look": look,
		"shinies": shinies, "skins": skins, "skin": skin, "since_epic": since_epic, "since_legend": since_legend, "since_shiny": since_shiny, "map": map, "pname": pname,
		"quests": Quests.active, "quest_level": Quests.level}

static func save() -> void:
	if not write:
		return
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data()))

static func has(slot: String, id: String) -> bool:
	return Looks.ITEMS[slot][id][1] == 0 or owned.has(slot + ":" + id)

static func buy(slot: String, id: String) -> bool:
	var price: int = Looks.ITEMS[slot][id][1]
	if has(slot, id) or price < 0 or marks < price:
		return false
	marks -= price
	owned[slot + ":" + id] = true
	save()
	return true

static func has_char(i: int) -> bool:
	return Looks.CHARS[i][1] == 0 or chars.has(Looks.CHARS[i][0])

static func buy_char(i: int) -> bool:
	if has_char(i) or marks < Looks.CHARS[i][1]:
		return false
	marks -= Looks.CHARS[i][1]
	chars[Looks.CHARS[i][0]] = true
	for s: String in Looks.ITEMS:     # Outfit gehört dann dir
		owned[s + ":" + Looks.CHARS[i][3][s]] = true
	save()
	return true

static func find(id: String) -> bool:
	if secrets.has(id):
		return false
	secrets[id] = true
	marks += 60
	var r: Array = SECRETS[id][2]
	if r.size():
		owned[r[0] + ":" + r[1]] = true
	if id == "ufo":
		owned["hat:antenne"] = true
	save()
	return true

## Marken für eine Runde: Leistung + Bonus für jeden neu überholten Gegner
static func round_done(score: float) -> Dictionary:
	var beaten: Array = []
	for r in RIVALS:
		if score > r[1] and best <= r[1]:
			beaten.append(r[0])
	var m := 10 + int(sqrt(score) * 0.4) + beaten.size() * 40
	marks += m
	rounds += 1
	var record := score > best
	best = maxf(best, score)
	save()
	return {"marks": m, "beaten": beaten, "record": record}
