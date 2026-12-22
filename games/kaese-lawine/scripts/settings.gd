class_name Settings
extends RefCounted
## Lautstärke, Kamera, Vollbild und Grafikstufe. Werte liegen in Profile.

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

## Grafikstufe aus Profile.grafik auf das laufende Spiel anwenden: Auflösung, Kantenglättung, Schatten, Teilchen, Sichtweite
const STUFEN := ["Niedrig", "Mittel", "Hoch"]
static func grafik(g: Node) -> void:
	var n := Profile.grafik
	var w := g.get_viewport()
	w.scaling_3d_scale = [0.6, 0.8, 1.0][n]
	w.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X][n]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][n], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW][n])
	w.mesh_lod_threshold = [4.0, 2.0, 1.0][n]
	g.stimmung.stufe(n)
	g.track.sicht([0.5, 0.75, 1.0][n])
	_weit = [0.6, 0.8, 1.0][n]
	for m in g.find_children("*", "MeshInstance3D", true, false): _sparen(m)
	if not g.get_tree().node_added.is_connected(_neu): g.get_tree().node_added.connect(_neu)

## Jedes Einzelteil verschwindet erst, wenn es keine zwei Bildpunkte mehr gross ist, und Kleinkram wirft keinen Schatten.
## Gilt auch für alles, was später dazukommt. Dinge auf der Strecke regelt Track selbst.
static var _weit := 1.0
static func _neu(n: Node) -> void:
	if n is MeshInstance3D: _spaeter.call_deferred(n.get_instance_id())      # als Nummer, falls es bis dahin schon wieder weg ist

static func _spaeter(id: int) -> void:
	var m := instance_from_id(id) as MeshInstance3D
	if m: _sparen(m)

static func _sparen(m: MeshInstance3D) -> void:
	if m.has_meta("art") or m.mesh == null or not m.is_inside_tree(): return
	if m.visibility_range_end > 0.0 and not m.has_meta("spar"): return      # hat schon eine eigene Regel
	var d := m.mesh.get_aabb().size.length() * maxf(m.global_basis.get_scale().x, 1.0)
	m.set_meta("spar", true)
	m.visibility_range_end = clampf(d * 400.0, 60.0, 1500.0) * _weit
	if d < 0.45: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func full() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

static func toggle_full() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full() else DisplayServer.WINDOW_MODE_FULLSCREEN)
