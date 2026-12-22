class_name Farm
extends RefCounted
## Der Kern. Ziel: 1 Million Käse loswerden. Alles hier bleibt für immer.
## Weg von Hand: melken (pail) -> Eimer zum Kessel (milk) -> rühren (raw) -> pressen (done) -> tragen (hands) -> Lager (stock) -> Tal.
## Jede Maschine nimmt genau einen Handgriff ab: robo melkt, leitung schleppt Milch, senn rührt, presse presst, band trägt, helper fährt.

const GOAL := 1.0e6
const MILK := 5.0             # Liter pro Käse
const OFFLINE_MAX := 8.0 * 3600.0
const GOLD_BASE := 2000.0     # verkaufte Käse seit dem letzten Reifen
const TABS := {"melken": "Melken", "kaese": "Käse machen", "tragen": "Tragen", "fahrt": "Abfahrt"}      # Shop: alles, was deine Hände schneller macht
const BUILD := {"maschinen": "Maschinen", "fabrik": "Fabrik", "ki": "KI-Fahrer", "haeuser": "Gebäude", "deko": "Deko"}      # Bauhammer-Menü
const LIST := {
	"griff": {"tab": "melken", "name": "Flinke Finger", "cost": 30.0, "grow": 2.6, "max": 6},
	"eimer": {"tab": "melken", "name": "Größerer Eimer", "cost": 40.0, "grow": 4.0, "max": 40},
	"kuh": {"tab": "melken", "name": "Noch eine Kuh", "cost": 60.0, "grow": 2.8, "max": 60},
	"rasse": {"tab": "melken", "name": "Bessere Kühe", "cost": 400.0, "grow": 6.7, "max": 30},
	"loeffel": {"tab": "kaese", "name": "Größerer Löffel", "cost": 35.0, "grow": 2.6, "max": 6},
	"hebel": {"tab": "kaese", "name": "Längerer Hebel", "cost": 35.0, "grow": 3.2, "max": 4},
	"kessel": {"tab": "kaese", "name": "Größerer Kessel", "cost": 45.0, "grow": 6.5, "max": 40},
	"rezept": {"tab": "kaese", "name": "Geheimrezept", "cost": 90.0, "grow": 4.5, "max": 50},
	"sort": {"tab": "kaese", "name": "Teurere Käsesorte", "cost": 250.0, "grow": 12.0, "max": 25},
	"trage": {"tab": "tragen", "name": "Käsekorb für den Kopf", "cost": 30.0, "grow": 3.0, "max": 30},
	"stiefel": {"tab": "tragen", "name": "Bergstiefel", "cost": 40.0, "grow": 2.8, "max": 6},
	"polster": {"tab": "tragen", "name": "Schulterpolster", "cost": 45.0, "grow": 3.0, "max": 5},
	"extra": {"tab": "fahrt", "name": "Größere Lawine", "cost": 60.0, "grow": 6.5, "max": 40},
	"size": {"tab": "fahrt", "name": "Dickerer Laib", "cost": 80.0, "grow": 3.4, "max": 10},
	"speed": {"tab": "fahrt", "name": "Mehr Schwung", "cost": 90.0, "grow": 3.4, "max": 8},
	"rind": {"tab": "fahrt", "name": "Harte Rinde", "cost": 70.0, "grow": 3.2, "max": 8},
	"hammer": {"tab": "hammer", "name": "Bauhammer", "cost": 1000.0, "grow": 1.0, "max": 1},
	"leitung": {"tab": "maschinen", "name": "Milchtank mit Pumpe", "cost": 1800.0, "grow": 1.0, "max": 1},
	"presse": {"tab": "maschinen", "name": "Dampfpresse", "cost": 6000.0, "grow": 1.0, "max": 1},
	"robo": {"tab": "maschinen", "name": "Melkroboter", "cost": 14000.0, "grow": 4.2, "max": 40},
	"band": {"tab": "maschinen", "name": "Förderband", "cost": 30000.0, "grow": 1.0, "max": 1},
	"senn": {"tab": "maschinen", "name": "Mäuse-Rührwerk", "cost": 60000.0, "grow": 6.5, "max": 40},
	"linien": {"tab": "fabrik", "name": "Fabrikhalle", "cost": 250000.0, "grow": 5.5, "max": 20},
	"helper": {"tab": "ki", "name": "KI-Fahrer", "cost": 120000.0, "grow": 7.0, "max": 40},
	"kitempo": {"tab": "ki", "name": "KI-Rennmotor", "cost": 60000.0, "grow": 8.6, "max": 25},
	"kihirn": {"tab": "ki", "name": "KI-Fahrschule", "cost": 40000.0, "grow": 8.0, "max": 10},
}
## Der Bauhammer ist verdient, wenn jede Handarbeit so oft verbessert wurde: Reiter -> Käufe
const NEED := {"melken": 4, "kaese": 4, "tragen": 4}
const AUTO := ["leitung", "presse", "robo", "band", "senn", "linien", "helper", "kitempo", "kihirn"]      # nur mit Bauhammer
const STIRS := 10             # Umdrehungen pro Kessel
const PUSHES := 6             # Hebelzüge pro Pressgang
const BREEDS := ["Hauskuh", "Bergkuh", "Turbokuh", "Edelkuh", "Discokuh", "Goldkuh", "Weltraumkuh", "Legendenkuh"]
## Etappen auf dem Weg zur Million: [Name, verkaufte Käse]
const STEPS := [["Nachbars Kater", 5], ["Maus Mimi", 25], ["Paketbote Paul", 50], ["Mo der Praktikant", 100], ["Der Skilift-Kiosk", 200], ["Oma Resi", 400], ["Baustellen-Beat", 1500], ["Vreni", 5000], ["Graf Gouda", 20000],
	["Captain Cheddar", 70000], ["Senn-o-Mat", 200000], ["Don Camembert", 500000], ["Der Käsekönig", 1000000]]

static var pail := 0.0        # Milch im Eimer, den man trägt
static var can := 0.0         # Milch der Roboter, die im Stall auf den Eimer wartet (ohne Leitung)
static var milk := 0.0        # Milch im Kessel
static var stir := 0          # Umdrehungen für den laufenden Kessel
static var raw := 0.0         # Rohkäse vor der Presse
static var push := 0
static var done := 0.0        # gepresst, wartet auf den Transport
static var hands := 0.0       # Laibe, die man gerade trägt
static var stock := 0.0
static var away := 0.0        # Ladung der laufenden Fahrt. Im Spielstand zählt sie zum Lager, bis sie verkauft ist
static var bet := 0.0          # Roulette dreht noch: Gewinn oder Verlust, der schon feststeht
static var bank := 0.0
static var sold := 0.0        # insgesamt, zählt zum Ziel
static var run := 0.0         # seit dem letzten Reifen
static var gold := 0
static var lv := {}
static var stamp := 0.0
static var played := 0.0
static var won := false

static func reset() -> void:
	bet = 0.0
	pail = 0.0
	can = 0.0
	stir = 0
	raw = 0.0
	push = 0
	done = 0.0
	hands = 0.0
	milk = 0.0
	stock = 0.0
	away = 0.0
	bank = 0.0
	run = 0.0
	lv = {}
	Bau.reset()
	for id: String in LIST: lv[id] = 0

static func level(id: String) -> int: return int(lv.get(id, 0))
static func cost(id: String) -> float: return roundf(LIST[id].cost * pow(LIST[id].grow, level(id)))
static func maxed(id: String) -> bool: return level(id) >= LIST[id].max
static func can_buy(id: String) -> bool: return open(id) and not maxed(id) and bank >= cost(id)
## So viele Käufe stecken schon in einem Reiter
static func effort(tab: String) -> int:
	var n := 0
	for id: String in LIST:
		if LIST[id].tab == tab: n += level(id)
	return n
static func earned() -> bool: return NEED.keys().all(func(t: String) -> bool: return effort(t) >= NEED[t])
static func open(id: String) -> bool: return why(id) == ""
## Warum man etwas noch nicht kaufen darf, "" = frei
static func why(id: String) -> String:
	if level(id) > 0: return ""
	if id == "hammer":
		for t: String in NEED:
			if effort(t) < NEED[t]: return "Erst %s verbessern: %d von %d" % [TABS[t], effort(t), NEED[t]]
	if id in AUTO and not has("hammer"): return "Dafür brauchst du den Bauhammer"
	if id in ["kitempo", "kihirn"] and not has("helper"): return "Erst ein KI-Fahrer"
	if id == "linien" and not (has("band") and has("senn")): return "Erst Rührwerk und Förderband"
	return ""
static func buyable() -> int: return LIST.keys().filter(can_buy).size()

static func buy(id: String) -> bool:
	if not can_buy(id): return false
	bank -= cost(id)
	lv[id] = level(id) + 1
	Bau.sync()                  # Shop und Baumenü stellen über Bau.place hin, hier landen nur Bot und Tests
	Profile.save()
	return true

# --- Zahlen (n = Stufe, damit der Shop vorher und nachher zeigen kann) -----
static func boost() -> float: return 1.0 + 0.05 * gold
static func cows(n := level("kuh")) -> int: return 1 + n
static func has(id: String) -> bool: return level(id) > 0
static func lines(n := level("linien")) -> float: return pow(1.25, n)
static func pail_max(e := level("eimer")) -> float: return maxf(5.0 * pow(1.6, e), squirt(level("kuh"), e) * 8.0)
static func hands_max(n := level("trage")) -> float: return floorf(pow(1.35, n) + n * 0.7)
static func stirs(n := level("loeffel")) -> int: return STIRS - n              # Umdrehungen pro Kessel
static func pushes(n := level("hebel")) -> int: return PUSHES - n             # Hebelzüge pro Pressgang
static func grip(n := level("griff")) -> float: return pow(0.88, n)           # Zeit pro Zug am Euter
static func walk(n := level("stiefel")) -> float: return 1.0 + 0.07 * n       # Laufen und Rennen auf der Alm
static func burden(n := level("polster")) -> float: return 1.0 - 0.17 * n     # so stark bremst eine Last noch
static func squirt(k := level("kuh"), e := level("eimer")) -> float: return 0.25 * cows(k) * pow(1.25, e) * pow(1.6, level("rasse")) * boost() * Empire.mult("milk")   # Liter pro Handgriff
static func milk_rate(k := level("kuh"), e := level("eimer"), r := level("robo")) -> float: return squirt(k, e) * 1.4 * r * lines()
static func batch(n := level("kessel")) -> float: return floorf((pow(1.3, n) + n * 0.7) * Empire.mult("cook"))      # Käse pro Rühren
static func cook_rate(n := level("senn"), k := level("kessel")) -> float: return 0.2 * n * batch(k) * lines()
static func load_max(n := level("extra")) -> float: return floorf((5.0 * pow(1.25, n) + n) * Empire.mult("load"))
static func ship_rate(n := level("helper"), t := level("kitempo")) -> float: return 0.01 * n * load_max() * pow(1.2, t) * Empire.mult("ship")
static func ki_share(n := level("kihirn")) -> float: return minf(0.4 + 0.06 * n, 1.0)    # Anteil am vollen Preis
static func price(s := level("sort"), z := level("size"), r := level("rezept")) -> float: return 4.0 * pow(2.0, s) * pow(1.15, z) * pow(1.2, r) * boost() * Empire.mult("price")

static func effect(id: String) -> String:
	var n := level(id)
	match id:
		"kuh": return _to("Kühe", cows(), cows(n + 1))
		"griff": return "Ein Zug dauert: %d %%  >  %d %%" % [roundi(grip() * 100), roundi(grip(n + 1) * 100)]
		"loeffel": return "Umdrehungen pro Kessel: %d  >  %d" % [stirs(), stirs(n + 1)]
		"hebel": return "Hebelzüge pro Pressgang: %d  >  %d" % [pushes(), pushes(n + 1)]
		"trage": return _to("Laibe auf einmal tragen", hands_max(), hands_max(n + 1))
		"stiefel": return "Laufen: +%d %%  >  +%d %%" % [roundi(walk() * 100 - 100), roundi(walk(n + 1) * 100 - 100)]
		"polster": return "Last bremst: %d %%  >  %d %%" % [roundi(burden() * 100), roundi(burden(n + 1) * 100)]
		"hammer": return "Maschinen und Gebäude: gesperrt  >  selbst bauen, wo du willst"
		"eimer": return _to("Liter pro Griff", squirt(), squirt(level("kuh"), n + 1))
		"robo": return _to("Milch pro Sekunde", milk_rate(), milk_rate(level("kuh"), level("eimer"), n + 1))
		"kessel": return _to("Käse pro Rühren", batch(), batch(n + 1))
		"senn": return _to("Käse pro Sekunde, von allein", cook_rate(), cook_rate(n + 1))
		"leitung": return "Eimer schleppen: von Hand  >  nie wieder"
		"presse": return "Käse pressen: von Hand  >  von allein"
		"band": return "Laibe tragen: von Hand  >  Förderband"
		"linien": return _to("Tempo der ganzen Fabrik: x", lines(), lines(n + 1))
		"sort": return _to("Taler pro Käse", price(), price(n + 1))
		"rezept": return _to("Taler pro Käse", price(), price(level("sort"), level("size"), n + 1))
		"extra": return _to("Käse pro Fahrt", load_max(), load_max(n + 1))
		"rasse": return "%s  >  %s: Milch x1,6" % [breed(n), breed(n + 1)]
		"helper": return _to("Fahren selbst ins Tal, Käse pro Sekunde", ship_rate(), ship_rate(n + 1))
		"kitempo": return _to("KI-Käse pro Sekunde", ship_rate(), ship_rate(level("helper"), n + 1))
		"kihirn": return "KI bekommt %d %%  >  %d %% vom Preis (weniger Bruch)" % [roundi(ki_share() * 100), roundi(ki_share(n + 1) * 100)]
		"size": return _to("Taler pro Käse", price(), price(level("sort"), n + 1)) + ("   Walzt dann Bäume nieder!" if n + 1 == Economy.TREE_LEVEL else "   Zerlegt dann Felsen!" if n + 1 == Economy.ROCK_LEVEL else "")
		"speed": return "Tempo: %d  >  %d km/h" % [roundi((26.0 + 1.9 * n) * 3.6), roundi((27.9 + 1.9 * n) * 3.6)]
		"rind": return "Schaden: -%d %%  >  -%d %%" % [roundi(100 - 100 * pow(0.8, n)), roundi(100 - 100 * pow(0.8, n + 1))]
	return ""

static func breed(n: int) -> String: return BREEDS[mini(n, 7)] + (" %d" % (n - 6) if n > 7 else "")

static func _to(what: String, a: float, b: float) -> String: return "%s: %s  >  %s" % [what, num(a), num(b)]

static func num(v: float) -> String:
	return Economy.fmt(v) if v >= 100.0 or v == floorf(v) else ("%.1f" % v if v >= 1.0 else "%.2f" % v).replace(".", ",")

# --- Handgriffe ------------------------------------------------------------
## Ein Zug am Euter. 0 = Eimer voll. Mit Milchleitung geht es direkt in den Kessel.
static func squeeze(crit := false) -> float:
	var v := squirt() * (5.0 if crit else 1.0)
	if has("leitung"):
		milk += v
		return v
	var got := minf(v, pail_max() - pail)
	var more := minf(can, pail_max() - pail - got)      # der Rest kommt aus der Kanne des Roboters
	can -= more
	pail += got + more
	if pail_max() - pail < 1e-6: pail = pail_max()      # sonst fehlt am Ende ein Rundungstropfen zum ganzen Käse
	return got + more

## Robotermilch aus der Kanne in den Eimer, ohne einen Zug am Euter
static func fill() -> float:
	var v := minf(can, pail_max() - pail)
	can -= v
	pail += v
	if pail_max() - pail < 1e-6: pail = pail_max()
	return v

## Eimer in den Kessel leeren
static func pour() -> float:
	var v := pail
	milk += v
	pail = 0.0
	return v

## Einmal rühren. Gibt den Rohkäse zurück, der dabei fertig wird (0 = weiterrühren), -1 = zu wenig Milch.
static func cook() -> float:
	if milk < MILK:
		stir = 0
		return -1.0
	stir += 1
	if stir < stirs(): return 0.0
	stir = 0
	var n := minf(batch(), floorf(milk / MILK))
	milk -= n * MILK
	raw += n
	_flow()
	return n

## Einmal am Presshebel ziehen. Rückgabe wie cook()
static func press() -> float:
	if raw < 1.0:
		push = 0
		return -1.0
	push += 1
	if push < pushes(): return 0.0
	push = 0
	var n := minf(batch(), floorf(raw))
	raw -= n
	done += n
	_flow()
	return n

## Laibe an der Presse aufheben und an der Rampe ablegen
static func grab() -> float:
	var n := minf(hands_max() - hands, floorf(done))
	done -= n
	hands += n
	return n

static func drop() -> float:
	var n := hands
	stock += n
	hands = 0.0
	return n

## Presse und Förderband schaffen immer alles, was ankommt
static func _flow() -> void:
	if has("presse"):
		done += raw
		raw = 0.0
	if has("band"):
		stock += done + hands
		done = 0.0
		hands = 0.0

static func take_load() -> float:
	var n := minf(load_max(), floorf(stock))
	stock -= n
	return n

static func sell(n: float, value: float) -> void:
	sold += n
	run += n
	bank += value

## Alles, was von allein läuft. Gibt [Käse, Taler] zurück, die der Lieferdienst verkauft hat.
static func tick(dt: float) -> Array:
	if has("leitung"):
		milk += milk_rate() * dt + can + pail
		can = 0.0
		pail = 0.0
	else: can = maxf(can, minf(can + milk_rate() * dt, pail_max() * 3.0))
	var c := minf(cook_rate() * dt, milk / MILK)
	milk = maxf(milk - c * MILK, 0.0)
	raw += c
	_flow()
	var n := minf(ship_rate() * dt, stock)
	stock -= n
	var v := n * price() * ki_share()        # KI fährt schlechter als du: selber fahren lohnt sich
	sell(n, v)
	played += dt
	return [n, v]

static func offline(now: float) -> Array:
	var left := clampf(now - stamp, 0.0, OFFLINE_MAX) if stamp > 0.0 else 0.0
	stamp = now
	var out := [0.0, 0.0]
	var keep := played
	for i in 200:
		var r := tick(left / 200.0)
		out[0] += r[0]
		out[1] += r[1]
	played = keep
	return out

# --- Reifekeller -----------------------------------------------------------
static func ripe() -> int: return int(pow(run / GOLD_BASE, 0.5) * 2.0) if run >= GOLD_BASE else 0

static func prestige() -> int:
	var g := ripe()
	if g < 1: return 0
	gold += g
	var keep := Bau.items.filter(func(i: Dictionary) -> bool: return Bau.src(i.k) != "farm")
	var tool := level("hammer")
	reset()
	lv.hammer = tool              # den Hammer behält man, Gebäude und Hof auch
	Bau.items.assign(keep)
	Profile.save()
	return g

static func data() -> Dictionary:
	stamp = Time.get_unix_time_from_system()
	return {"stir": stir, "push": push, "pail": pail, "can": can, "raw": raw, "done": done, "hands": hands, "milk": milk, "stock": stock + away, "bank": maxf(bank + bet, 0.0), "sold": sold, "run": run, "gold": gold, "lv": lv, "bau": Bau.data(), "stamp": stamp, "played": played, "won": won}

static func read(d: Dictionary) -> void:
	reset()
	stir = clampi(int(_f(d.get("stir"))), 0, STIRS - 1)
	push = clampi(int(_f(d.get("push"))), 0, PUSHES - 1)
	pail = _f(d.get("pail"))
	can = _f(d.get("can"))
	raw = _f(d.get("raw"))
	done = _f(d.get("done"))
	hands = _f(d.get("hands"))
	milk = _f(d.get("milk"))
	stock = _f(d.get("stock"))
	bank = _f(d.get("bank"))
	sold = _f(d.get("sold"))
	run = _f(d.get("run"))
	gold = int(minf(_f(d.get("gold")), 1.0e15))
	stamp = _f(d.get("stamp"))
	played = _f(d.get("played"))
	won = d.get("won", false) == true
	if d.get("lv") is Dictionary:
		for id: String in LIST: lv[id] = clampi(int(_f(d.lv.get(id, 0))), 0, LIST[id].max)
		if not d.lv.has("band") and level("senn") > 0:      # Spielstand von vor der Fabrik: Automatik behalten
			for id: String in ["leitung", "presse", "band"]: lv[id] = 1
		elif not d.lv.has("leitung") and level("robo") > 0: lv.leitung = 1      # der alte Roboter molk direkt in den Kessel
		if not d.lv.has("hammer"):                           # Spielstand von vor dem Bauhammer: nichts geht verloren
			lv.trage = clampi(level("extra") + 1, 0, 30) if level("extra") > 0 else 0
			if AUTO.any(has) or Empire.lv.size(): lv.hammer = 1
	stir = mini(stir, stirs() - 1)
	push = mini(push, pushes() - 1)
	Bau.read(d.get("bau"))

static func _f(v) -> float:
	return clampf(float(v), 0.0, 1.0e60) if (v is float or v is int) and is_finite(float(v)) else 0.0
