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
static var stats := {}        # Zähler für Erfolge und Statistik, siehe Feats
static var feats := {}        # Erfolg -> true
static var story := {}        # gesehene Szenen und Briefe, siehe Geschichte
static var vol_music := 1.0
static var vol_fx := 1.0
static var sens := 1.0        # Kamera-Empfindlichkeit
static var shake := true
static var grafik := 2         # 0 niedrig, 1 mittel, 2 hoch
static var write := true
static var loaded := false

static func load_file() -> void:
	if loaded:
		return
	loaded = true
	if Farm.lv.is_empty(): Farm.reset()
	if not write:
		return
	for p: String in [PATH, PATH + ".alt"]:      # kaputte Datei: die Sicherung nehmen
		if not FileAccess.file_exists(p): continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary and not j.data.is_empty():
			read(j.data)
			return

static func read(d: Dictionary) -> void:
	marks = _i(d, "marks")
	best = Farm._f(d.get("best"))
	rounds = _i(d, "rounds")
	volume = _part(d, "volume", 1.0)
	vol_music = _part(d, "vol_music", 1.0)
	vol_fx = _part(d, "vol_fx", 1.0)
	sens = clampf(Farm._f(d.get("sens", 1.0)), 0.2, 3.0) if d.get("sens", 1.0) is float else 1.0
	shake = d.shake if d.get("shake") is bool else true
	grafik = clampi(_i(d, "grafik", 2), 0, 2)
	stats = {}
	if d.get("stats") is Dictionary:
		for k in d.stats: stats[str(k)] = Farm._f(d.stats[k])
	feats = {}
	if d.get("feats") is Dictionary:
		for k in d.feats:
			if k in Feats.LIST: feats[k] = true
	story = Geschichte.lesen(d.get("story"))
	owned = d.get("owned", {}) if d.get("owned") is Dictionary else {}
	chars = d.get("chars", {}) if d.get("chars") is Dictionary else {}
	secrets = d.get("secrets", {}) if d.get("secrets") is Dictionary else {}
	shinies = _i(d, "shinies", 1)
	skins = {}
	if d.get("skins") is Dictionary:
		for k in d.skins:
			if k in Skins.LIST: skins[k] = true
	skin = str(d.get("skin", "")) if skins.has(str(d.get("skin", ""))) else ""
	since_epic = _i(d, "since_epic")
	since_legend = _i(d, "since_legend")
	since_shiny = _i(d, "since_shiny")
	map = clampi(_i(d, "map"), 0, Maps.LIST.size() - 1)
	pname = str(d.get("pname", pname)).left(14)
	Quests.level = d.get("quest_level", {}) if d.get("quest_level") is Dictionary else {}
	Quests.active = d.get("quests", []) if d.get("quests") is Array else []
	Empire.read(d.get("empire"))          # vor Farm: der Hof stellt danach alles an seinen Platz
	Farm.read(d.get("farm") if d.get("farm") is Dictionary else {})
	Quests.fill()                         # erst jetzt ist bekannt, welche Maschinen stehen
	if not Maps.open(map): map = 0        # erst jetzt sind die verkauften Käse bekannt
	var l = d.get("look", {})
	look = Looks.default_look()
	if l is Dictionary:           # nur gültige Teile übernehmen, nie abstürzen
		for k: String in look:
			if k.begins_with("c_"):
				look[k] = clampi(int(Farm._f(l.get(k, look[k]))), 0, Looks.PALETTE.size() - 1)
			elif str(l.get(k, "")) in Looks.ITEMS[k]:
				look[k] = str(l[k])

static func _i(d: Dictionary, k: String, normal := 0) -> int:
	return int(minf(Farm._f(d[k]), 1.0e15)) if d.has(k) else normal

static func _part(d: Dictionary, k: String, normal: float) -> float:      # 0..1
	return clampf(Farm._f(d[k]), 0.0, 1.0) if d.get(k) is float or d.get(k) is int else normal

## Spielstand löschen. Einstellungen und Name bleiben.
static func wipe() -> void:
	var keep := {"volume": volume, "vol_music": vol_music, "vol_fx": vol_fx, "sens": sens, "shake": shake, "grafik": grafik}
	read(keep)
	save()

static func data() -> Dictionary:
	return {"version": 2, "marks": marks, "best": best, "rounds": rounds, "volume": volume, "owned": owned, "chars": chars, "secrets": secrets, "look": look, "farm": Farm.data(),
		"shinies": shinies, "skins": skins, "skin": skin, "since_epic": since_epic, "since_legend": since_legend, "since_shiny": since_shiny, "map": map, "pname": pname,
		"quests": Quests.active, "quest_level": Quests.level,
		"empire": Empire.data(), "stats": stats, "feats": feats, "story": story, "vol_music": vol_music, "vol_fx": vol_fx, "sens": sens, "shake": shake, "grafik": grafik}

static func save() -> void:
	if not write:
		return
	var f := FileAccess.open(PATH + ".neu", FileAccess.WRITE)
	if f == null: return
	var whole := f.store_string(JSON.stringify(data()))
	f.flush()
	whole = whole and f.get_error() == OK
	f.close()
	if not whole: return          # Platte voll: lieber den alten Stand behalten
	if FileAccess.file_exists(PATH): DirAccess.rename_absolute(PATH, PATH + ".alt")     # Sicherung, falls mal der Strom ausfällt
	DirAccess.rename_absolute(PATH + ".neu", PATH)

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

## Marken für eine Lieferfahrt. Gibt zurück, ob es ein Rekord war.
static func ride_done(value: float) -> bool:
	marks += 3 + int(2.0 * log(maxf(value, 1.0)) / log(10.0))
	rounds += 1
	var record := value > best and rounds > 1
	best = maxf(best, value)
	save()
	return record
