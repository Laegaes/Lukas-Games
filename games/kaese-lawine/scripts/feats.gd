class_name Feats
extends RefCounted
## Erfolge und Zähler. Zähler liegen in Profile.stats, geschaffte Erfolge in Profile.feats.

## id: [Name, Text, Zähler, Ziel, Marken]
const LIST := {
	"milch1": ["Erste Tropfen", "Melke 10 Mal von Hand", "milk", 10, 20],
	"milch2": ["Eiserner Griff", "Melke 1.000 Mal von Hand", "milk", 1000, 100],
	"koch1": ["Rührstück", "Rühre 100 Mal im Kessel", "cook", 100, 40],
	"schlepp": ["Eimerweise Muskeln", "Leere 25 Eimer in den Kessel", "pour", 25, 40],
	"press1": ["Presswurst", "Zieh 100 Mal am Presshebel", "press", 100, 40],
	"trag1": ["Käse-Kellner", "Trag 40 Laibe zur Rampe", "carry", 40, 40],
	"hammer1": ["Hammerhart", "Kauf dir den Bauhammer", "hammer", 1, 60],
	"umzug1": ["Möbelpacker", "Verschieb etwas mit dem Bauhammer", "move", 1, 30],
	"umzug2": ["Feng-Schi-Käse", "Verschieb 25 Dinge", "move", 25, 60],
	"weg1": ["Alles muss raus", "Verkauf etwas, das du gebaut hast", "sell", 1, 30],
	"masch1": ["Ein Hoch auf den Strom", "Bau deine erste Maschine", "autos", 1, 40],
	"masch3": ["Halbautomatisch", "Automatisiere 3 Handgriffe", "autos", 3, 60],
	"masch6": ["Chef, was machen Sie da?", "Automatisiere alle 6 Handgriffe", "autos", 6, 150],
	"linie1": ["Fließbandarbeit", "Bau die erste Fabrikhalle", "lines", 1, 80],
	"linie5": ["Käse vom laufenden Meter", "Bau 5 Fabrikhallen", "lines", 5, 200],
	"tal1": ["Einmal Tal, bitte", "Schließ eine Fahrt ab", "rides", 1, 20],
	"tal2": ["Stammgast im Tal", "Schließ 50 Fahrten ab", "rides", 50, 100],
	"kauf1": ["Investor", "Kauf 1 Upgrade", "buys", 1, 20],
	"kauf2": ["Kaufrausch", "Kauf 100 Upgrades", "buys", 100, 100],
	"kuh1": ["Muh-Tterschiff", "Besitze 10 Kühe", "cows", 10, 60],
	"haus1": ["Spatenstich", "Bau dein erstes Gebäude", "houses", 1, 40],
	"haus2": ["Käse-Imperium", "Bau 14 verschiedene Gebäude", "houses", 14, 300],
	"haus3": ["Bauwahn", "Kauf 50 Gebäude-Stufen", "floors", 50, 150],
	"auto": ["Füße hoch", "Verdien 100 Taler/s von allein", "income", 100, 60],
	"tempo": ["Blitzer-Foto", "Rolle 150 km/h schnell", "tempo", 150, 60],
	"perfekt": ["Grüner Daumen", "Schaffe 25 perfekte Starts", "perfect", 25, 60],
	"kombo": ["Kombi-Käse", "Erreiche eine 50er-Kombo", "combo", 50, 60],
	"rausch": ["Berauscht", "Hol dir 20 Mal Käserausch", "rausch", 20, 60],
	"kuhflug": ["Flugkühe", "Schubse 200 Kühe um", "cow", 200, 80],
	"holz": ["Holzweg", "Walze 200 Bäume nieder", "tree", 200, 80],
	"zaun": ["Zaungast", "Zerlege 300 Zäune", "fence", 300, 80],
	"crash": ["Streukäse", "Stürze 10 Mal spektakulär", "crash", 10, 40],
	"los": ["Loslassen können", "Spring 5 Mal mitten in der Fahrt ab", "bail", 5, 40],
	"casino": ["Glückspilz", "Gewinne 5 Mal beim Roulette", "casino", 5, 60],
	"auftrag": ["Fleißiges Mäuschen", "Erledige 25 Aufträge", "quests", 25, 100],
	"geheim": ["Spürnase", "Finde 6 Geheimnisse", "secrets", 6, 100],
	"gold": ["Gut gereift", "Besitze 1 goldenen Laib", "gold", 1, 100],
	"k1000": ["Tausend und ein Käse", "Verkaufe 1.000 Käse", "sold", 1000, 60],
	"k100k": ["Käse-Tycoon", "Verkaufe 100.000 Käse", "sold", 100000, 200],
	"million": ["Käsekönig", "Verkaufe 1 Million Käse", "sold", 1000000, 500],
}
## Statistikseite: [Text, Zähler]
const PAGE := [["Käse verkauft", "sold"], ["Fahrten", "rides"], ["Beste Fahrt (Taler)", "best"], ["Höchsttempo (km/h)", "tempo"], ["Beste Kombo", "combo"], ["Von Hand gemolken", "milk"], ["Eimer geschleppt", "pour"], ["Im Kessel gerührt", "cook"],
	["Hebel gezogen", "press"], ["Laibe getragen", "carry"], ["Handgriffe automatisiert", "autos"], ["Fabrikhallen", "lines"],
	["Dinge verschoben", "move"], ["Dinge verkauft", "sell"], ["Upgrades gekauft", "buys"], ["Gebäude-Stufen", "floors"], ["Taler pro Sekunde", "income"], ["Goldene Laibe", "gold"], ["Spielzeit", "played"],
	["Umgeschubste Kühe", "cow"], ["Zerlegte Zäune", "fence"], ["Gefällte Bäume", "tree"], ["Münzen", "coin"], ["Werttore", "gate"], ["Perfekte Starts", "perfect"], ["Käserausch", "rausch"], ["Abstürze", "crash"],
	["Abgesprungen", "bail"], ["Roulette gewonnen", "casino"], ["Aufträge erledigt", "quests"], ["Geheimnisse", "secrets"]]
const BEST := ["combo", "score", "tempo"]

static func count(k: String, n: float) -> void:
	var old: float = Farm._f(Profile.stats.get(k))
	Profile.stats[k] = maxf(old, n) if k in BEST else old + n

static func value(k: String) -> float:
	match k:
		"sold": return Farm.sold
		"rides": return Profile.rounds
		"best": return Profile.best
		"autos": return Calc.autos()
		"hammer": return Farm.level("hammer")
		"lines": return Farm.level("linien")
		"cows": return Farm.cows()
		"houses": return Empire.LIST.keys().filter(func(id): return Empire.level(id) > 0).size()
		"floors": return Empire.LIST.keys().reduce(func(a, id): return a + Empire.level(id), 0)
		"income": return Calc.income()
		"quests": return Quests.level.values().reduce(func(a, b): return a + int(Farm._f(b)), 0)
		"secrets": return Profile.secrets.size()
		"gold": return Farm.gold
		"played": return Farm.played
	return Farm._f(Profile.stats.get(k))

## Neu geschaffte Erfolge, Marken sind dann schon gutgeschrieben
static func check() -> Array:
	var out: Array = []
	for id: String in LIST:
		if not Profile.feats.has(id) and value(LIST[id][2]) >= LIST[id][3]:
			Profile.feats[id] = true
			Profile.marks += LIST[id][4]
			out.append(id)
	if out.size(): Profile.save()
	return out

static func show(k: String) -> String:
	if k == "played": return "%d Std. %d Min." % [int(Farm.played / 3600.0), int(Farm.played / 60.0) % 60]
	if k == "secrets": return "%d / %d" % [Profile.secrets.size(), Profile.SECRETS.size()]
	return Farm.num(value(k)) if k == "income" else Economy.fmt(value(k))
