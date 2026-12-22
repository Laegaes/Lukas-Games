class_name Hofdinge
extends Node3D
## Bilder aller Dinge auf dem Hof, die weder Maschine noch Gebäude sind: Hütte, Garten, Wäsche, Bienen, Stationen, KI-Rampe, Deko und der feste Shop.
## Stellt sich nach Bau.items auf und baut neu, sobald Bau.rev sich ändert.

var g: Node3D
var _rev := -1

func setup(main: Node3D) -> void: g = main

## Ein Ding als Vorschau: Mitte im Ursprung, Vorderseite nach -z
static func bild(_k: String) -> Node3D: return Node3D.new()

## Was man hier anfassen kann (Taste E), wie bei hand.spots()
func spots() -> Array: return []
