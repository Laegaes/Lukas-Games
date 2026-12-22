class_name Maps
extends RefCounted
## Die Berge. need = verkaufte Käse, die ihn freischalten.

const LIST := [
	{"name": "Sommeralm", "text": "Sonne, Kühe, Gemütlichkeit.", "need": 0, "g1": "62933f", "g2": "78a54a", "side": "548a40", "rock": "a39c90", "peak": "eef3f7", "goal": "dcc48c", "ramp1": "a8743c", "ramp2": "cfb27e",
		"top": "2f86dc", "hor": "cfeaf8", "fog": "cfe6f3", "fogd": 0.0022, "sun": "fff0d0", "sunE": 0.74, "amb": "c8dcff", "ambE": 0.42, "grav": 16.0, "grip": 1.0, "a1": 14.0, "a2": 5.0, "ramps": [150.0, 318.0, 475.0],
		"leaf": ["2f7a43", "388a4c", "43995a"], "trunk": "7a4f2c", "stone": "8b8f98", "tuft": "5fa347", "pay": 1.0, "weather": ""},
	{"name": "Eiszapfenberg", "text": "Rutschig! Schneemänner haben hier Vorfahrt. Eigentlich.", "need": 100, "g1": "b9cde2", "g2": "c9daeb", "side": "a3bad4", "rock": "7d8ea4", "peak": "ffffff", "goal": "cfdcea", "ramp1": "6fa8dc", "ramp2": "b8daf4",
		"top": "4a86d2", "hor": "ffdcd6", "fog": "dbe4f6", "fogd": 0.0032, "sun": "ffdfc4", "sunE": 0.57, "amb": "bccdff", "ambE": 0.52, "grav": 16.0, "grip": 0.5, "a1": 10.0, "a2": 7.0, "ramps": [120.0, 250.0, 380.0, 500.0],
		"leaf": ["3a6f6a", "a8c8d4", "f2f8ff"], "trunk": "5e4634", "stone": "9ab4cc", "tuft": "b8d0e0", "pay": 1.25, "weather": "schnee"},
	{"name": "Fondue-Vulkan", "text": "Heiß und fettig. Bitte nicht reintunken.", "need": 4000, "g1": "70616f", "g2": "7f6e7a", "side": "574856", "rock": "4a3a42", "peak": "ff7a1e", "goal": "8a5a34", "ramp1": "d8601e", "ramp2": "ffb84a",
		"top": "2a1430", "hor": "ff8a3e", "fog": "b0705e", "fogd": 0.0022, "sun": "ffbe8c", "sunE": 0.82, "amb": "d8b4cc", "ambE": 0.55, "grav": 17.5, "grip": 1.0, "a1": 18.0, "a2": 6.0, "ramps": [130.0, 290.0, 430.0, 540.0],
		"leaf": ["5a3038", "9a4428", "e0702a"], "trunk": "2a1c1c", "stone": "4c3a40", "tuft": "a8481e", "pay": 1.5, "weather": "funken"},
	{"name": "Der Mond", "text": "Er ist wirklich aus Käse. Alle hatten recht.", "need": 60000, "g1": "dcc67e", "g2": "e8d696", "side": "c8b27c", "rock": "c2ac78", "peak": "fff0a8", "goal": "fbe9a8", "ramp1": "c88a2a", "ramp2": "ffe48a",
		"top": "05060f", "hor": "1c1c48", "fog": "2a2858", "fogd": 0.0014, "sun": "ffffff", "sunE": 0.76, "amb": "9aa4e8", "ambE": 0.44, "grav": 7.5, "grip": 0.85, "a1": 12.0, "a2": 8.0, "ramps": [110.0, 230.0, 350.0, 460.0, 550.0],
		"leaf": ["6a4bd8", "8a6af0", "b8a0ff"], "trunk": "4a3a8a", "stone": "c89a3a", "tuft": "f8e48a", "pay": 2.0, "weather": "sterne"},
]
static var cur := 0

static func m() -> Dictionary:
	return LIST[cur]

static func col(k: String) -> Color:
	return Color(m()[k])

static func open(i: int) -> bool:
	return Farm.sold >= LIST[i].need

## Tagesstimmung einer Fahrt: [Himmel oben, Horizont, Stärke, Sonne, Helligkeit, Nebel-Faktor, Sonnenhöhe, Sonnenrichtung (-42 = hinter dem Spieler links, -170 = vorn)]
const MOODS := [
	[],
	["6a86d8", "ffc8a8", 0.55, "ffd0b0", 0.9, 1.3, -26.0, -112.0],     # Morgenrot
	["4a4a98", "ff9a5c", 0.65, "ffb878", 0.95, 1.1, -15.0, -171.0],    # Abendrot
	["8898a8", "c4ccd2", 0.75, "e8ecf4", 0.75, 2.2, -60.0, -42.0],    # Nebelsuppe
	["1f6ad0", "a8e0ff", 0.6, "fff6e0", 1.08, 0.6, -52.0, -60.0],     # Kaiserwetter
]

## Licht und Himmel. n = Nummer der Stimmung (0 = normal), nachts wird alles dunkel
static func sky(n: int, night: bool) -> Dictionary:
	var c := m()
	if night:
		return {"top": Color("04060f"), "hor": Color("141c3c"), "fog": Color("0a0f22"), "fogd": maxf(c.fogd, 0.003) * 1.6, "sun": Color("8aa4ff"), "sunE": 0.10, "amb": Color("5a6cc0"), "ambE": 0.27, "tilt": -48.0, "night": 1.0}
	var d := {"top": col("top"), "hor": col("hor"), "fog": col("fog"), "fogd": c.fogd, "sun": col("sun"), "sunE": c.sunE, "amb": col("amb"), "ambE": c.ambE, "tilt": -48.0, "yaw": -42.0, "night": 0.0}
	var o: Array = MOODS[n % MOODS.size()]
	if o.is_empty() or cur == 3:                   # auf dem Mond gibt es kein Wetter
		return d
	var k: float = o[2] * (0.45 if cur == 2 else 1.0)
	d.top = d.top.lerp(Color(o[0]), k)
	d.hor = d.hor.lerp(Color(o[1]), k)
	d.fog = d.fog.lerp(Color(o[1]), k)
	d.sun = d.sun.lerp(Color(o[3]), k)
	d.sunE *= o[4]
	d.fogd = minf(d.fogd * o[5], 0.0075)
	d.tilt = o[6]
	d.yaw = o[7]
	return d
