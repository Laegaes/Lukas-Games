class_name Calc
extends RefCounted
## Rechenhilfen für Anzeige und Shop: Einkommen, Engpass, Mengenkauf, Wartezeit. Ändert nichts am Spiel außer buy().

## Was die Automatik pro Sekunde schafft, alles in Käse: [Milch reicht für, Käserei, KI-Fahrer]
static func flow() -> Array:
	return [Farm.milk_rate() / Farm.MILK, Farm.cook_rate(), Farm.ship_rate()]

## Taler pro Sekunde ohne eigenes Zutun. Volle Vorräte (über 1 Minute) zählen mit.
static func income() -> float:
	var f := flow()
	var made: float = f[1] if Farm.milk > f[1] * Farm.MILK * 60.0 else minf(f[0], f[1])
	var out: float = f[2] if Farm.stock > f[2] * 60.0 else minf(f[2], made)
	return out * Farm.price() * Farm.ki_share()

## Engpass: [Text, Upgrades die helfen, Stelle in flow() oder -1]
static func jam() -> Array:
	var f := flow()
	var out := ["", [], -1]
	if f[0] > 0.0 and f[1] <= 0.0: out = ["Milch staut sich: kauf einen Mäuse-Senn", ["senn"], 1]
	elif f[1] > 0.0 and f[0] <= 0.0: out = ["Zu wenig Milch: kauf Melkroboter", ["robo"], 0]
	elif f[0] > 0.0 and f[2] <= 0.0: out = ["Niemand fährt von allein: kauf KI-Fahrer", ["helper"], 2]
	elif f[0] > 0.0:
		var lo: float = f.min()
		if f.max() < lo * 1.3: out = ["Läuft rund! Mach den Käse teurer", ["rezept", "sort"], -1]
		elif lo == f[0]: out = ["Zu wenig Milch: kauf Kühe", ["kuh", "eimer", "robo", "rasse"], 0]
		elif lo == f[1]: out = ["Käserei zu langsam: Kessel oder Mäuse", ["kessel", "senn"], 1]
		else: out = ["Zu wenig Fahrer: kauf KI-Fahrer", ["helper", "kitempo", "extra"], 2]
	elif Farm.stock >= Farm.load_max(): out = ["Ladung voll: ab ins Tal damit!", [], -1]
	out[1] = out[1].filter(func(id): return id in Farm.LIST and not Farm.maxed(id))
	return out

## Das billigste Upgrade, das den Engpass löst
static func tip() -> String:
	var best := ""
	for id: String in jam()[1]:
		if best == "" or Farm.cost(id) < Farm.cost(best): best = id
	return best

# --- Mengenkauf: src ist Farm oder Empire --------------------------------
static func top(emp: bool, id: String) -> int: return Empire.MAX if emp else int(Farm.LIST[id].max)
static func lvl(emp: bool, id: String) -> int: return Empire.level(id) if emp else Farm.level(id)
static func open(emp: bool, id: String) -> bool: return not emp or Empire.unlocked(id)

## amount: 1, 10 oder 0 = so viel wie geht. Gibt [Anzahl, Preis] zurück, Anzahl 0 = voll ausgebaut
static func offer(emp: bool, id: String, amount: int) -> Array:
	var d: Dictionary = Empire.LIST[id] if emp else Farm.LIST[id]
	var n := lvl(emp, id)
	var room := top(emp, id) - n
	var want := room if amount < 1 else mini(amount, room)
	var sum := 0.0
	for i in want:
		var c := roundf(d.cost * pow(d.grow, n + i))
		if amount < 1 and i > 0 and sum + c > Farm.bank: return [i, sum]
		sum += c
	return [want, sum]

static func buy(emp: bool, id: String, amount: int) -> int:
	var o := offer(emp, id, amount)
	if o[0] < 1 or not open(emp, id) or Farm.bank < o[1]: return 0
	var keep := Profile.write
	Profile.write = false            # nur einmal speichern, nicht pro Stufe
	var got := 0
	for i in int(o[0]):
		if not (Empire.buy(id) if emp else Farm.buy(id)): break
		got += 1
	Profile.write = keep
	Profile.save()
	return got

## [jetzt, danach] als Text für n Stufen auf einmal; danach ist "" wenn voll
static func effect(emp: bool, id: String, n: int) -> Array:
	var a := (Empire.effect(id) if emp else Farm.effect(id)).split("  >  ")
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

## Kaufbare Dinge in einem Reiter
static func ready(tab: String) -> int:
	if tab == "imperium": return Empire.buyable()
	return Farm.LIST.keys().filter(func(id): return Farm.LIST[id].tab == tab and Farm.can_buy(id)).size()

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
