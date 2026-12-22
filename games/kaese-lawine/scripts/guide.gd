class_name Guide
extends Node3D
## Führt durch die ersten Minuten: sagt den nächsten Schritt und zeigt mit einem Pfeil in der Welt darauf.

const SPOTS := {"cow": [1.0, -7.0, 4.6], "kettle": [0.5, 5.0, 4.4], "start": [0.0, 0.0, 3.4]}   # s, quer, Höhe
const AUTO := [["robo", "7. ", "einen Melkroboter: dann melkt es von allein"], ["senn", "8. ", "einen Mäuse-Senn: der rührt von allein"], ["helper", "9. ", "KI-Fahrer: die liefern von allein"]]
static var touch := false
var track: Track

func _ready() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ffd21e")
	m.no_depth_test = true
	m.disable_fog = true
	m.render_priority = 10
	var tip := CylinderMesh.new()
	tip.top_radius = 0.75
	tip.bottom_radius = 0.0
	tip.height = 0.95
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.3
	shaft.bottom_radius = 0.3
	shaft.height = 0.8
	for a in [[tip, 0.0], [shaft, 0.85]]:
		var mi := MeshInstance3D.new()
		mi.mesh = a[0]
		mi.material_override = m
		mi.position.y = a[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	visible = false

func _process(_dt: float) -> void:
	if visible: rotation.y = Time.get_ticks_msec() * 0.002

## Stellt den Pfeil auf, gibt das Ziel zurück oder INF
func point(on: bool) -> Vector3:
	var at: String = step().at
	visible = on and at in SPOTS
	if not visible: return Vector3.INF
	var p: Array = SPOTS[at]
	position = track.world(p[0], p[1], p[2] + 0.35 * sin(Time.get_ticks_msec() * 0.006))
	return position

## Der Handgriff, der gerade dran ist: [Ort, Text]
static func work() -> Array:
	var need := maxf(Farm.load_max() - floorf(Farm.stock), 0.0)
	if need < 1.0: return ["start", "Schieb den Käse an und bring ihn ins Tal" + (" (E)" if not touch else "")]
	var hold := " (E halten)" if not touch else " (Knopf halten)"
	if Farm.milk >= Farm.MILK * need: return ["kettle", "Rühr im Kessel Käse%s   %s / %s" % [hold, Economy.fmt(Farm.stock), Economy.fmt(Farm.load_max())]]
	return ["cow", "Melk die Kuh im Stall%s   %s / %s Liter" % [hold, Economy.fmt(Farm.milk), Economy.fmt(Farm.MILK * need)]]

## {text, at}: at ist cow, kettle, start, shop:<Reiter> oder ""
static func step() -> Dictionary:
	if Farm.gold > 0 or Farm.won: return {"text": "", "at": ""}
	var w := work()
	if Farm.sold < 1.0: return {"text": {"cow": "1. ", "kettle": "2. ", "start": "3. "}[w[0]] + w[1], "at": w[0]}
	if Farm.LIST.keys().all(func(k): return Farm.level(k) == 0):
		if Farm.buyable() > 0: return _shop("4. Kauf dein erstes Upgrade", "stall")
		return _save("4. Noch %s Taler bis zur zweiten Kuh" % Economy.fmt(ceilf(Farm.cost("kuh") - Farm.bank)), w)
	if Empire.lv.is_empty():
		var need: int = Empire.LIST.stall.unlock
		if Empire.buyable() > 0: return _shop("6. Bau dein erstes Gebäude", "imperium")
		if Farm.sold < need: return _save("5. Noch %d Käse verkaufen, dann darfst du bauen" % ceili(need - Farm.sold), w)
		return _save("6. Spar auf den Kuhstall: %s / %s Taler" % [Economy.fmt(Farm.bank), Economy.fmt(Empire.cost("stall"))], w)
	for a in AUTO:
		if Farm.level(a[0]) > 0: continue
		if Farm.can_buy(a[0]): return _shop(a[1] + "Kauf " + a[2], Farm.LIST[a[0]].tab)
		return _save("%sSpar auf %s: %s / %s Taler" % [a[1], Farm.LIST[a[0]].name, Economy.fmt(Farm.bank), Economy.fmt(Farm.cost(a[0]))], w)
	return {"text": "", "at": ""}

static func _shop(t: String, tab: String) -> Dictionary: return {"text": t + ("" if touch else "\nTaste B oder Knopf SHOP"), "at": "shop:" + tab}
static func _save(t: String, w: Array) -> Dictionary: return {"text": t + "\n" + w[1], "at": w[0]}
