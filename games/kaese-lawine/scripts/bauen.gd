class_name Bauen
extends Node3D
## Der Bauhammer in Aktion: Blick von oben, Vorschau am Zeiger, hinstellen, verschieben, drehen, ausbauen, verkaufen.

signal closed
var g: Node3D

func setup(main: Node3D) -> void: g = main
## Hinstellen starten (k = Art aus Bau.KINDS oder Empire.LIST)
func start(_k: String) -> void: pass
## Umsehen ohne Vorschau: Dinge anklicken
func look() -> void: pass
func leave() -> void: closed.emit()
