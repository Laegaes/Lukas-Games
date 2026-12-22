class_name Economy
extends RefCounted
## Zahlen der Abfahrt. Stufen und Geld liegen in Farm.

const TREE_LEVEL := 3   # ab dieser Größe fallen Bäume
const ROCK_LEVEL := 6   # ab dieser Größe zerbröseln Felsen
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
var lv: Dictionary:
	get: return Farm.lv

func sort_def() -> Dictionary: return SORTS[mini(lv.sort, SORTS.size() - 1)]
func radius() -> float: return 0.8 + 0.26 * lv.size
func top_speed() -> float: return 26.0 + 1.9 * lv.speed
func damage_mult() -> float: return pow(0.8, lv.rind)

func sale(n: float, hp: float, gates: int) -> float:
	return n * Farm.price() * (0.25 + 0.75 * clampf(hp, 0.0, 1.0)) * pow(1.4, gates) * pay * bonus

## Plattwalzen: hängt an Preis und Ladung, damit es nie bedeutungslos wird
func smash(base: float, combo: int, cargo: float) -> float:
	return base * 0.05 * Farm.price() * maxf(sqrt(cargo), 1.0) * (1.0 + 0.05 * mini(combo, 60)) * pay * bonus

static func fmt(v: float) -> String:
	for u in [[1e24, "Quadr."], [1e21, "Trd."], [1e18, "Tri."], [1e15, "Brd."], [1e12, "Bio."], [1e9, "Mrd."], [1e6, "Mio."]]:
		if v >= u[0]: return ("%.2f" % (v / u[0])).replace(".", ",") + " " + u[1]
	var s := str(int(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(-3)
	return s + out
