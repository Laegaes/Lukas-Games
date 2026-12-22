class_name Economy
extends RefCounted
## Geld, Upgrades und alle Balance-Zahlen. Kennt weder Physik noch Grafik.

const ROUND_TIME := 300.0
const SALE_BASE := 22.0
const HELPER_SHARE := 0.45
const TREE_LEVEL := 3   # ab dieser Größe fallen Bäume
const ROCK_LEVEL := 6   # ab dieser Größe zerbröseln Felsen

const UPS := [
	{"id": "size", "name": "Größerer Laib", "cost": 30.0, "grow": 2.3, "max": 10},
	{"id": "speed", "name": "Mehr Schwung", "cost": 25.0, "grow": 2.25, "max": 8},
	{"id": "rind", "name": "Dickere Rinde", "cost": 20.0, "grow": 2.2, "max": 8},
	{"id": "extra", "name": "Lawine: +1 Laib", "cost": 60.0, "grow": 2.2, "max": 12},
	{"id": "helper", "name": "Lehrling", "cost": 90.0, "grow": 3.0, "max": 6},
	{"id": "sort", "name": "Bessere Sorte", "cost": 140.0, "grow": 6.0, "max": 5},
]
const SORTS := [
	{"name": "Frischkäse", "col": Color("fbf3d9"), "rind": Color("d8b98a")},
	{"name": "Gouda", "col": Color("ffd25a"), "rind": Color("e0412f")},
	{"name": "Emmentaler", "col": Color("ffe07a"), "rind": Color("d99a2b")},
	{"name": "Blauschimmel", "col": Color("dfe6e0"), "rind": Color("4f74b8")},
	{"name": "Chili-Cheddar", "col": Color("ff9a2e"), "rind": Color("a81f1f")},
	{"name": "Goldkäse", "col": Color("ffd700"), "rind": Color("fff2a0")},
]

var pay := 1.0                # Geldfaktor des Bergs
var bonus := 1.0              # Freunde in der Nähe
var money := 0.0
var earned := 0.0
var lv := {"size": 0, "speed": 0, "rind": 0, "extra": 0, "helper": 0, "sort": 0}

func earn(v: float) -> void:
	money += v
	earned += v

func up(id: String) -> Dictionary:
	for u in UPS:
		if u.id == id:
			return u
	return {}

func maxed(id: String) -> bool:
	return lv[id] >= up(id).max

func cost(id: String) -> float:
	var u := up(id)
	return roundf(u.cost * pow(u.grow, lv[id]))

func can_buy(id: String) -> bool:
	return not maxed(id) and money >= cost(id)

func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	money -= cost(id)
	lv[id] += 1
	return true

func effect_text(id: String) -> String:
	var n: int = lv[id]
	match id:
		"size":
			if n + 1 == TREE_LEVEL: return "Walzt dann Bäume nieder!"
			if n + 1 == ROCK_LEVEL: return "Zerlegt dann Felsen!"
			return "+30 % Wert, mehr Wucht"
		"speed": return "Schneller, mehr Geld"
		"rind": return "Weniger Schaden"
		"extra": return "Rollen mit dir mit"
		"helper": return "Rollt selbst alle %d s" % int(helper_interval(n + 1))
		"sort": return "x2 Wert: " + SORTS[mini(n + 1, 5)].name
	return ""

func radius() -> float: return 0.8 + 0.26 * lv.size
func top_speed() -> float: return 26.0 + 1.9 * lv.speed
func damage_mult() -> float: return pow(0.8, lv.rind)
func sort_mult() -> float: return pow(2.0, lv.sort)
func helper_interval(n: int) -> float: return 14.0 / maxf(n, 1)

func sale(hp: float, gates: int, share := 1.0) -> float:
	return SALE_BASE * pow(1.3, lv.size) * (1.0 + 0.12 * lv.speed) * sort_mult() \
		* (0.25 + 0.75 * hp) * pow(1.4, gates) * share * pay * bonus

func smash(base: float, combo: int) -> float:
	return base * (1.0 + 0.25 * lv.size) * sort_mult() * (1.0 + 0.1 * mini(combo, 40)) * pay * bonus

static func fmt(v: float) -> String:
	if v >= 1e6:
		return ("%.2f Mio." % (v / 1e6)).replace(".", ",").replace("Mio,", "Mio.")
	var s := str(int(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return s + out
