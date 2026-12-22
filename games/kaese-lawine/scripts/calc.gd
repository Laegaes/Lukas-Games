class_name Calc
extends RefCounted
## Rechenhilfen für Anzeige, Shop und Baumenü: Einkommen, Engpass, Mengenkauf, Wartezeit. Ändert nichts am Spiel außer buy().

## Die sechs Handgriffe in der Reihenfolge der Arbeit. Jede Maschine nimmt genau einen ab.
const CHAIN := [
	{"id": "robo", "name": "Melken", "icon": "kuh", "gone": "melken", "cheer": "NIE WIEDER MELKEN!", "old": "Kalte Finger, beleidigte Kuh", "new": "Der Roboter hat beheizte Hände"},
	{"id": "leitung", "name": "Schleppen", "icon": "eimer", "gone": "schleppen", "cheer": "NIE WIEDER SCHLEPPEN!", "old": "Eimer voll, Schuhe auch", "new": "Die Milch läuft. Du nicht."},
	{"id": "senn", "name": "Rühren", "icon": "kessel", "gone": "rühren", "cheer": "NIE WIEDER RÜHREN!", "old": "Arme wie Pudding", "new": "Mäuse mit Muckis"},
	{"id": "presse", "name": "Pressen", "icon": "hebel", "gone": "pressen", "cheer": "NIE WIEDER PRESSEN!", "old": "Ziehen, ächzen, ziehen", "new": "Zisch! Bumm! Käse!"},
	{"id": "band", "name": "Tragen", "icon": "tragen", "gone": "tragen", "cheer": "NIE WIEDER TRAGEN!", "old": "Laib für Laib zur Rampe", "new": "Der Käse fährt Rolltreppe"},
	{"id": "helper", "name": "Fahren", "icon": "speed", "gone": "fahren", "cheer": "ER FÄHRT OHNE DICH!", "old": "Jede Fuhre selbst ins Tal", "new": "Die KI liefert. Du darfst, musst aber nicht."}]
const SOON := 60.0            # so viele Sekunden vorausschauen: Vorräte zählen mit, solange sie reichen

static func autos() -> int: return CHAIN.filter(func(c): return Farm.has(c.id)).size()
static func index(id: String) -> int: return CHAIN.map(func(c): return c.id).find(id)
static func once(emp: bool, id: String) -> bool: return not emp and int(Farm.LIST[id].max) == 1
static func cheapest(ids: Array) -> String:
	var best := ""
	for id: String in ids:
		if id in Farm.LIST and not Farm.maxed(id) and (best == "" or Farm.cost(id) < Farm.cost(best)): best = id
	return best

## Das nächste große Ziel: erst der Bauhammer, dann die billigste Maschine, die noch fehlt. "" = alles läuft von allein
static func next() -> String:
	var id := cheapest(CHAIN.map(func(c): return c.id).filter(func(x): return not Farm.has(x)))
	return "hammer" if id != "" and not Farm.has("hammer") else id

## Handarbeit, die für den Hammer noch zu selten verbessert ist: Reiter aus Farm.NEED, am wenigsten Geübtes zuerst
static func lazy() -> Array:
	var out: Array = Farm.NEED.keys().filter(func(t): return Farm.effort(t) < Farm.NEED[t])
	out.sort_custom(func(a, b): return Farm.effort(a) < Farm.effort(b))
	return out

static func of(tab: String) -> Array: return Farm.LIST.keys().filter(func(id): return Farm.LIST[id].tab == tab)
static func hand(id: String) -> bool: return id in Farm.LIST and Farm.LIST[id].tab in Farm.TABS

## Kleiner Kauf, der sich lohnt, während man auf das große Ziel spart: [Name, Reiter], leer = nichts Passendes.
## Höchstens halb so teuer wie das Ziel, sonst rückt es zu weit weg.
static func snack() -> Array:
	var big := next()
	if big == "": return []
	var top := minf(Farm.bank, Farm.cost(big) * 0.5)
	var id := cheapest(Farm.LIST.keys().filter(func(k): return hand(k)))
	var out := [Farm.LIST[id].name, Farm.LIST[id].tab] if id != "" and Farm.cost(id) <= top else []
	if out.size(): top = Farm.cost(id)
	for b: String in Empire.LIST:
		if Empire.can_buy(b) and Empire.cost(b) <= top:
			out = [Empire.LIST[b].name, "haeuser"]
			top = Empire.cost(b)
	return out

## Was jede Maschine pro Sekunde schaffen könnte, alles in Käse: [Milch reicht für, Käserei, KI-Fahrer]
static func flow() -> Array:
	return [Farm.milk_rate() / Farm.MILK, Farm.cook_rate(), Farm.ship_rate()]

## Käse pro Sekunde, der wirklich ohne eigenes Zutun im Tal landet (Schnitt der nächsten Minute).
## Fehlt ein Handgriff, fließt nur noch, was dahinter schon auf Vorrat liegt.
static func alone() -> float:
	var f := flow()
	var made: float = minf(f[1], (f[0] if Farm.has("leitung") else 0.0) + Farm.milk / Farm.MILK / SOON)
	var pressed: float = made + Farm.raw / SOON if Farm.has("presse") else 0.0
	var brought: float = pressed + (Farm.done + Farm.hands) / SOON if Farm.has("band") else 0.0
	return minf(f[2], brought + Farm.stock / SOON)

static func income() -> float: return alone() * Farm.price() * Farm.ki_share()

## Engpass: [Text, Upgrades die helfen, Stelle in CHAIN oder -1]
static func jam() -> Array:
	var id := next()
	if id == "hammer":
		var l := lazy()
		if l.is_empty(): return ["Kauf den Bauhammer im Shop", ["hammer"], -1]
		return ["Für den Bauhammer: %s verbessern (%d/%d)" % [Farm.TABS[l[0]], Farm.effort(l[0]), Farm.NEED[l[0]]], of(l[0]).filter(func(x): return not Farm.maxed(x)), -1]
	if id != "":
		return ["Du %s noch selbst: bau %s" % [{"robo": "melkst", "leitung": "schleppst", "senn": "rührst", "presse": "presst", "band": "trägst", "helper": "fährst"}[id], thing(id)], [id], index(id)]
	var f := flow()
	var lo: float = f.min()
	var out := ["Zu wenig Fahrer", ["helper", "kitempo", "extra"], 5]
	if f.max() < lo * 1.3: out = ["Läuft rund", ["rezept", "sort"], -1]
	elif lo == f[0]: out = ["Zu wenig Milch", ["kuh", "eimer", "robo", "rasse", "linien"], 0]
	elif lo == f[1]: out = ["Käserei zu langsam", ["kessel", "senn", "linien"], 2]
	out[1] = out[1].filter(func(x): return Farm.open(x) and not Farm.maxed(x))
	if out[1].size(): out[0] += "! Tipp: " + Farm.LIST[cheapest(out[1])].name
	return out

## Mit Artikel, für ganze Sätze
static func thing(id: String) -> String:
	return {"robo": "den Melkroboter", "leitung": "den Milchtank mit Pumpe", "senn": "das Mäuse-Rührwerk", "presse": "die Dampfpresse", "band": "das Förderband", "helper": "die KI-Startrampe", "hammer": "den Bauhammer", "linien": "eine Fabrikhalle"}.get(id, Farm.LIST[id].name)

## Das billigste Upgrade, das den Engpass löst
static func tip() -> String: return cheapest(jam()[1])

## Wohin ein Tipp auf die Kette springt: fehlende Maschine oder das, was diese Stelle schneller macht
static func goal(i: int) -> String:
	var id: String = CHAIN[i].id
	if not Farm.has(id): return id if Farm.has("hammer") else "hammer"
	var up := cheapest([["robo", "kuh", "eimer", "rasse"], ["linien"], ["senn", "kessel"], ["linien"], ["linien"], ["helper", "kitempo", "extra"]][i])
	return up if up != "" else id

# --- Mengenkauf: src ist Farm oder Empire --------------------------------
static func top(emp: bool, id: String) -> int: return Empire.MAX if emp else int(Farm.LIST[id].max)
static func lvl(emp: bool, id: String) -> int: return Empire.level(id) if emp else Farm.level(id)
static func open(emp: bool, id: String) -> bool: return (Farm.has("hammer") and Empire.unlocked(id)) if emp else Farm.open(id)
## Muss der nächste Kauf selbst hingestellt werden? Nein, wenn alle Plätze voll sind (dann wird ausgebaut) oder es nichts zum Anfassen ist
static func puts(id: String) -> bool: return (id in Bau.KINDS or id in Empire.LIST) and Bau.room(id)
## Hier kommt die nächste Stufe drauf, wenn alle Plätze voll sind: auf das Ding mit den wenigsten Stufen
static func low(id: String) -> int:
	return Bau.all(id).reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return b if b.n < a.n else a).uid

## amount: 1, 10 oder 0 = so viel wie geht. Gibt [Anzahl, Preis] zurück, Anzahl 0 = voll ausgebaut
static func offer(emp: bool, id: String, amount: int) -> Array:
	var d: Dictionary = Empire.LIST[id] if emp else Farm.LIST[id]
	if puts(id): amount = 1          # hingestellt wird einzeln
	var n := lvl(emp, id)
	var room := top(emp, id) - n
	var want := room if amount < 1 else mini(amount, room)
	var sum := 0.0
	for i in want:
		var c := roundf(d.cost * pow(d.grow, n + i))
		if amount < 1 and i > 0 and sum + c > Farm.bank: return [i, sum]
		sum += c
	return [want, sum]

## Kauf ohne Hinstellen: Handverbesserungen, KI-Wissen und Ausbau, wenn alle Plätze voll sind. Gibt die Zahl der Stufen zurück.
static func buy(emp: bool, id: String, amount: int) -> int:
	var o := offer(emp, id, amount)
	if puts(id) or o[0] < 1 or not open(emp, id) or Farm.bank < o[1]: return 0
	var keep := Profile.write
	Profile.write = false            # nur einmal speichern, nicht pro Stufe
	var got := 0
	for i in int(o[0]):
		if not (Bau.up(low(id)) if emp or id in Bau.KINDS else Farm.buy(id)): break
		got += 1
	Profile.write = keep
	Profile.save()
	return got

## [jetzt, danach] als Text für n Stufen auf einmal; danach ist "" wenn voll
static func effect(emp: bool, id: String, n: int) -> Array:
	var a := (Empire.effect(id) if emp else Farm.effect(id)).split("  >  ")
	if once(emp, id) and Farm.has(id): return [a[0].get_slice(":", 0) + ": " + a[-1], ""]
	if id == "linien" and not emp: return ["Tempo der ganzen Fabrik: x" + Empire._x(Farm.lines()), "x" + Empire._x(Farm.lines(Farm.level(id) + n)) if n > 0 else ""]
	if n < 1 or a.size() < 2: return [a[0], ""]
	if n == 1: return [a[0], a[1]]
	var lv: Dictionary = Empire.lv if emp else Farm.lv
	var had: bool = lv.has(id)
	var old: int = int(lv.get(id, 0))
	lv[id] = old + n - 1
	var b := (Empire.effect(id) if emp else Farm.effect(id)).split("  >  ")
	if had: lv[id] = old
	else: lv.erase(id)
	return [a[0], b[-1].replace("x1,6", "x" + Farm.num(pow(1.6, n))) if id == "rasse" else b[-1]]

## Kaufbare Dinge in einem Reiter von Shop oder Baumenü. Deko drängelt sich nicht auf.
static func ready(tab: String) -> int:
	if tab == "deko": return 0
	return Empire.buyable() if tab == "haeuser" else of(tab).filter(Farm.can_buy).size()
static func ready_shop() -> int: return Farm.TABS.keys().reduce(func(n, t): return n + ready(t), ready("hammer"))
static func ready_bau() -> int: return Farm.BUILD.keys().reduce(func(n, t): return n + ready(t), 0) if Farm.has("hammer") else 0

static func wait(price: float) -> String:
	if Farm.bank >= price: return ""
	var inc := income()
	if inc <= 0.0: return "fehlen " + Economy.fmt(ceilf(price - Farm.bank))
	return "in " + time((price - Farm.bank) / inc)

static func time(s: float) -> String:
	if s < 60.0: return "%d s" % ceili(s)
	if s < 3600.0: return "%d Min." % ceili(s / 60.0)
	if s < 360000.0: return "%d Std. %d Min." % [int(s / 3600.0), int(s / 60.0) % 60]
	return "einer Ewigkeit"
