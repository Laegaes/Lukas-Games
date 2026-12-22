class_name Settings
extends RefCounted
## Lautstärke, Kamera und Vollbild. Werte liegen in Profile.

const MUSIC := "Musik"
const FX := "Effekte"

static func bus(name: String) -> int:
	var i := AudioServer.get_bus_index(name)
	if i < 0:
		i = AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, name)
	return i

## Legt alle Abspieler, die noch am Hauptausgang hängen, auf Musik oder Effekte
static func wire(sfx: Sfx) -> void:
	bus(MUSIC)
	bus(FX)
	for p in sfx.find_children("*", "AudioStreamPlayer", true, false):
		if p.bus == &"Master": p.bus = MUSIC if p in sfx._music.values() else FX
	apply()

static func apply() -> void:
	for a in [[0, Profile.volume], [bus(MUSIC), Profile.vol_music], [bus(FX), Profile.vol_fx]]:
		AudioServer.set_bus_volume_db(a[0], linear_to_db(maxf(a[1], 0.0001)))

static func full() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

static func toggle_full() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full() else DisplayServer.WINDOW_MODE_FULLSCREEN)
