class_name Empire
extends RefCounted
## Das Käse-Imperium auf der Alm: Gebäude, die Milch, Käserei, Preis, Ladung und Lieferdienst vervielfachen.
## Nur Daten und Rechnung. Geld kommt aus Farm.bank. Gebäude überleben das Reifen (Farm.prestige).

const MAX := 10
const KINDS := {"milk": "Milch", "cook": "Käse pro Rühren", "price": "Verkaufspreis", "load": "Ladung pro Fahrt", "ship": "KI-Lieferung"}
## unlock = verkaufte Käse, step = Zuwachs pro Stufe (0.2 = +20 %).
## pos = Mitte des Bauplatzes in Metern (x quer, y Tiefe hinter der Hütte), size = Grundfläche. x -6..6 ist Hauptstrasse.
const LIST := {
	"stall": {"name": "Großer Kuhstall", "joke": "Fünf Sterne, Heu inklusive. Die Kühe haben schon bewertet.",
		"cost": 1000.0, "grow": 2.5, "unlock": 15, "kind": "milk", "step": 0.15, "pos": Vector2(-20, 24), "size": Vector2(24, 16)},
	"molkerei": {"name": "Molkerei", "joke": "Hier wird nichts verschüttet. Außer montags.",
		"cost": 2500.0, "grow": 2.5, "unlock": 40, "kind": "cook", "step": 0.15, "pos": Vector2(19, 24), "size": Vector2(22, 16)},
	"windrad": {"name": "Windrad", "joke": "Dreht sich auch ohne Wind. Dann pustet Oma Resi.",
		"cost": 6000.0, "grow": 2.6, "unlock": 150, "kind": "milk", "step": 0.15, "pos": Vector2(-47, 24), "size": Vector2(14, 14)},
	"fahrschule": {"name": "Fahrschule für KI", "joke": "Lektion 1: Der Baum weicht nicht aus.",
		"cost": 15000.0, "grow": 2.6, "unlock": 400, "kind": "ship", "step": 0.2, "pos": Vector2(49, 25), "size": Vector2(26, 18)},
	"keller": {"name": "Reifekeller-Halle", "joke": "Riecht man bis Italien. Italien hat sich beschwert.",
		"cost": 30000.0, "grow": 2.8, "unlock": 1000, "kind": "price", "step": 0.15, "pos": Vector2(-21, 50), "size": Vector2(26, 22)},
	"seilbahn": {"name": "Seilbahn", "joke": "Käse fährt erste Klasse. Mäuse stehen.",
		"cost": 1.0e5, "grow": 2.8, "unlock": 2500, "kind": "load", "step": 0.1, "pos": Vector2(16, 54), "size": Vector2(16, 26)},
	"fabrik": {"name": "Käsefabrik", "joke": "Vorne Milch rein, hinten Käse raus. Dazwischen: Betriebsgeheimnis.",
		"cost": 3.5e5, "grow": 2.9, "unlock": 6000, "kind": "cook", "step": 0.15, "pos": Vector2(-54, 51), "size": Vector2(28, 24)},
	"boerse": {"name": "Käse-Börse", "joke": "Der Gouda steigt! Der Camembert läuft davon.",
		"cost": 1.4e6, "grow": 2.9, "unlock": 14000, "kind": "price", "step": 0.15, "pos": Vector2(46, 53), "size": Vector2(28, 24)},
	"wellness": {"name": "Kuh-Wellness", "joke": "Schlammbad, Gurkenmaske, Gurkenmaske aufgegessen.",
		"cost": 6.0e6, "grow": 3.0, "unlock": 28000, "kind": "milk", "step": 0.2, "pos": Vector2(38, 85), "size": Vector2(56, 22)},
	"bahnhof": {"name": "Käse-Bahnhof", "joke": "Der Zug ist pünktlich. Also doch ein Märchen.",
		"cost": 2.8e7, "grow": 3.0, "unlock": 50000, "kind": "load", "step": 0.1, "pos": Vector2(-39, 80), "size": Vector2(60, 20)},
	"labor": {"name": "Forschungslabor", "joke": "Forscht seit Jahren an der Frage: Wem gehören die Löcher?",
		"cost": 1.4e8, "grow": 3.1, "unlock": 90000, "kind": "price", "step": 0.2, "pos": Vector2(-20, 109), "size": Vector2(24, 24)},
	"roboter": {"name": "Roboterwerk", "joke": "Roboter bauen Roboter, die Käse rühren. Was soll schon passieren.",
		"cost": 7.0e8, "grow": 3.1, "unlock": 160000, "kind": "cook", "step": 0.2, "pos": Vector2(-52, 109), "size": Vector2(28, 24)},
	"tempel": {"name": "Käse-Tempel", "joke": "Bitte leise. Der Große Laib meditiert.",
		"cost": 3.0e9, "grow": 3.2, "unlock": 280000, "kind": "price", "step": 0.25, "pos": Vector2(-34, 138), "size": Vector2(50, 22)},
	"rakete": {"name": "Raketenrampe", "joke": "Der Mond ist gar nicht aus Käse. Noch nicht.",
		"cost": 1.1e10, "grow": 3.2, "unlock": 450000, "kind": "ship", "step": 0.3, "pos": Vector2(38, 126), "size": Vector2(50, 46)},
}

static var lv := {}

static func reset() -> void: lv = {}

static func level(id: String) -> int: return int(lv.get(id, 0))
static func cost(id: String) -> float: return roundf(LIST[id].cost * pow(LIST[id].grow, level(id)))
static func maxed(id: String) -> bool: return level(id) >= MAX
static func unlocked(id: String) -> bool: return level(id) > 0 or Farm.sold >= LIST[id].unlock
static func can_buy(id: String) -> bool: return Farm.has("hammer") and unlocked(id) and not maxed(id) and Farm.bank >= cost(id)
static func buyable() -> int: return LIST.keys().filter(can_buy).size()

static func buy(id: String) -> bool:
	if not can_buy(id): return false
	Farm.bank -= cost(id)
	lv[id] = level(id) + 1
	Bau.sync()
	Profile.save()
	return true

## Faktor eines Gebäudes auf Stufe n
static func factor(id: String, n: int) -> float: return 1.0 + LIST[id].step * n

## Alle Gebäude einer Art zusammen (milk, cook, price, load, ship), ohne Gebäude genau 1
static func mult(kind: String) -> float:
	var m := 1.0
	for id: String in lv:
		if LIST[id].kind == kind: m *= factor(id, level(id))
	return m

## Text für das Bauschild: "jetzt > danach", auf der letzten Stufe nur "jetzt"
static func effect(id: String) -> String:
	var n := level(id)
	var now := "%s: x%s" % [KINDS[LIST[id].kind], _x(factor(id, n))]
	return now if maxed(id) else now + "  >  x" + _x(factor(id, n + 1))

static func _x(v: float) -> String: return ("%.2f" % v).replace(".", ",")

static func data() -> Dictionary: return {"lv": lv.duplicate()}

## Nimmt alles an, auch null oder Unsinn aus einem kaputten Spielstand
static func read(d) -> void:
	reset()
	if not d is Dictionary or not d.get("lv") is Dictionary: return
	for id: String in LIST:
		var n := int(minf(Farm._f(d.lv.get(id)), MAX))
		if n > 0: lv[id] = n
