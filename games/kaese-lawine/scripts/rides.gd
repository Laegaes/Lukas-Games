class_name Rides
extends RefCounted
## Jede Fahrt ist anders: [Name, Erklärung, Farbe, Wert-Faktor]. Faktor 1 heißt: der Gewinn steckt in der Regel selbst.
const LIST := {
	"riese": ["RIESENKÄSE", "Walzt alles platt!", "ff9a2e", 1.5],
	"turbo": ["TURBOKÄSE", "Viel schneller, schwerer zu lenken", "ff5a4a", 2.0],
	"glas": ["GLASKÄSE", "Ein Treffer und er zerspringt", "9fe8ff", 4.0],
	"bombe": ["BOMBENKÄSE", "Ins Tal, bevor er platzt!", "ff4a3a", 3.0],
	"stampede": ["KUH-STAMPEDE", "Die Kühe rennen! Jede zählt 4-fach", "ffffff", 1.0],
	"muenzen": ["MÜNZFIEBER", "Münzen zählen 8-fach", "ffd83d", 1.0],
	"rennen": ["WETTRENNEN", "Schlag Graf Gouda ins Tal", "c89aff", 3.0],
	"nacht": ["NACHTFAHRT", "Kaum Licht, doppelter Wert", "8a9cff", 2.0],
	"feder": ["FEDERKÄSE", "Springt riesig weit, Flüge zählen 6-fach", "b8ffb0", 1.0],
	"lawine": ["KÄSELAWINE", "Sie ist hinter dir. Nicht umdrehen!", "ffe07a", 3.0],
	"torlauf": ["TORLAUF", "10 blaue Tore, jedes bringt +30 % Wert", "5ab4ff", 1.0],
	"wachs": ["VIELFRASS", "Frisst alles und wird fetter: bis zu 3-facher Wert", "ffb03a", 1.0],
	"schmelz": ["FONDUEKÄSE", "Er schmilzt! Münzen kühlen ihn", "ff8a3e", 3.0],
	"magnet": ["MAGNETKÄSE", "Zieht Münzen an, jede zählt 3-fach", "ff6ab0", 1.5],
	"dreh": ["DREHWURM", "Links ist rechts und rechts ist links", "c8ff5a", 2.5],
}
const TORE := 10
## Erst ab dieser Fahrt dabei: Wer noch lenken lernt, soll nicht gleich zerspringen, verkehrt herum fahren oder im Dunkeln tappen.
const WILD_FROM := 6
const WILD := ["dreh", "glas", "bombe", "schmelz", "nacht", "lawine"]
static var _recent: Array = []

## Nie eine der letzten sechs Arten noch einmal
static func pick(last: String, rounds := WILD_FROM) -> String:
	var k: String = LIST.keys().filter(func(x): return x != last and not x in _recent and (rounds >= WILD_FROM or not x in WILD)).pick_random()
	_recent.append(k)
	if _recent.size() > 6: _recent.pop_front()
	return k
