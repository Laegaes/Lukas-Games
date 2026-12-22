class_name Quests
extends RefCounted
## Endlose Aufträge: immer drei offen, erledigte werden sofort durch neue, größere ersetzt.

## Zähler: [Text, Startziel, Wachstum]
const LIST := {
	"cow": ["Schubse %s Kühe um", 25, 1.5], "fence": ["Zerlege %s Zäune", 40, 1.5], "tree": ["Walze %s Bäume nieder", 20, 1.6], "coin": ["Sammle %s Münzen", 60, 1.5],
	"sold": ["Bring %s Käse ins Tal", 30, 2.2], "gate": ["Rolle durch %s Werttore", 8, 1.4], "perfect": ["Schaffe %s perfekte Starts", 3, 1.4], "rausch": ["Hol dir %s Mal Käserausch", 4, 1.5],
	"flight": ["Mach %s weite Sprünge", 8, 1.4], "combo": ["Erreiche eine %ser-Kombo", 40, 1.25], "crash": ["Stürze %s Mal spektakulär", 3, 1.3], "casino": ["Gewinne %s Mal beim Roulette", 1, 1.5], "score": ["Verdiene %s Taler in einer Fahrt", 150, 3.0], "milk": ["Melke %s Mal von Hand", 80, 1.4], "cook": ["Rühre %s Mal im Kessel", 20, 1.4],
	"pour": ["Leere %s Eimer in den Kessel", 5, 1.3], "press": ["Zieh %s Mal am Presshebel", 30, 1.4], "carry": ["Trag %s Laibe zur Rampe", 8, 1.6],
	"auto": ["Kauf eine neue Maschine", 1, 1.0], "line": ["Bau noch eine Fertigungsstraße", 1, 1.0]}
const HAND := {"milk": "robo", "pour": "leitung", "cook": "senn", "press": "presse", "carry": "band"}      # Handgriff -> Maschine
const BEST := ["combo", "score"]     # Bestwert statt Summe
static var active: Array = []         # [{k, goal, p}]
static var level := {}                # Zähler -> wie oft schon geschafft

## Geht der Auftrag gerade überhaupt? Handgriffe nur, solange keine Maschine sie macht
static func fits(k: String) -> bool:
	match k:
		"auto": return Calc.next() != ""
		"casino": return Roulette.open_yet()
		"line": return Calc.next() == "" and not Farm.maxed("linien")
		"pour", "press", "carry": return not Farm.has(HAND[k]) and Farm._f(Profile.stats.get(k)) > 0.0      # erst, wenn man es schon kennt
	return k not in HAND or not Farm.has(HAND[k])

static func fill() -> void:
	active = active.filter(func(q): return q is Dictionary and q.get("k", "") in LIST and Farm._f(q.get("goal")) >= 1.0 and (q.get("p") is float or q.get("p") is int))
	active = active.filter(func(q): return q.k in ["milk", "cook"] or fits(q.k))      # Unmögliches fliegt raus, melken und rühren geht immer
	for k in level.keys(): level[k] = int(Farm._f(level[k]))
	while active.size() > 3: active.pop_back()
	while active.size() < 3:
		var free: Array = LIST.keys().filter(func(k): return fits(k) and not active.any(func(q): return q.k == k))
		var first: Array = ["milk", "sold"].filter(func(k): return k in free)
		if active.size() < 2 and level.is_empty() and first.size(): free = first      # leer, wenn schon ein Roboter melkt
		var k: String = free.pick_random()
		active.append({"k": k, "goal": goal(k), "p": 0})

static func goal(k: String) -> int:
	var g: float = LIST[k][1] * pow(LIST[k][2], mini(int(level.get(k, 0)), 12))
	return int(g) if g < 100.0 else int(snappedf(g, pow(10.0, floorf(log(g) / log(10.0)) - 1.0)))

static func text(q: Dictionary) -> String:
	return LIST[q.k][0].replace("%s", Economy.fmt(q.goal))

static func reward(q: Dictionary) -> int:
	return 40 + 15 * mini(int(level.get(q.k, 0)), 8)

## Gibt die gerade erledigten Aufträge zurück: [Text, Marken]
static func count(k: String, n: float) -> Array:
	var done: Array = []
	for q in active.duplicate():
		if q.k != k:
			continue
		q.p = maxf(q.p, n) if k in BEST else q.p + n
		if q.p >= q.goal:
			var m := reward(q)
			done.append([text(q), m])
			active.erase(q)
			level[k] = int(level.get(k, 0)) + 1
			Profile.marks += m
			Profile.shinies += 1
			fill()
			Profile.save()
	return done
