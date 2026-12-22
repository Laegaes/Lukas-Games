class_name Rides
extends RefCounted
## Jede Fahrt ist anders: [Name, Erklärung, Farbe, Wert-Faktor]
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
}
static func pick(last: String) -> String:
	return LIST.keys().filter(func(k): return k != last).pick_random()
