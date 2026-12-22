class_name Guide
extends Node3D
## Führt durch die ersten Minuten: sagt den nächsten Schritt und zeigt mit einem Pfeil in der Welt darauf.

const SPOTS := {"cow": [1.0, -7.0, 3.3], "kettle": [0.5, 5.0, 3.9], "press": [-9.0, -3.0, 3.9], "start": [0.0, 0.0, 3.4]}   # s, quer, Höhe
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

## Der Handgriff, der gerade dran ist: [Ort, Text, Nummer]. Immer das, was am nächsten an der Rampe liegt.
static func work() -> Array:
	var need := 1.0 if Farm.sold < 1.0 else Farm.load_max()      # beim ersten Mal reicht ein einziger Käse
	var e := " (Knopf)" if touch else " (E)"
	var hold := " (Knopf halten)" if touch else " (E halten)"
	if Farm.hands >= 1.0: return ["start", "Trag %s zur Rampe" % ("den Laib" if Farm.hands < 2.0 else "die %s Laibe" % Economy.fmt(Farm.hands)) + e, 5]
	if Farm.stock >= need: return ["start", "Schieb den Käse an, ab ins Tal" + e, 6]
	if Farm.done >= 1.0 and not Farm.has("band"): return ["press", "Hol den fertigen Käse an der Presse" + e, 5]
	if Farm.raw >= 1.0 and not Farm.has("presse"): return ["press", "Zieh am Presshebel%s   %d / %d" % [hold, Farm.push, Farm.PUSHES], 4]
	var liter := Farm.MILK * clampf(minf(Farm.batch(), ceilf(need - Farm.stock)), 1.0, 1.0e9)
	if Farm.milk >= liter or (Farm.stir > 0 and Farm.milk >= Farm.MILK): return ["kettle", "Rühr im Kessel%s   %d / %d" % [hold, Farm.stir, Farm.STIRS], 3]
	if not Farm.has("leitung"):
		if Farm.pail > 0.0 and (Farm.pail >= Farm.pail_max() - 0.01 or Farm.milk + Farm.pail >= liter): return ["kettle", "Leer den Eimer in den Kessel" + e, 2]
		if Farm.has("robo") and Farm.can > 0.0: return ["cow", "Hol die Robotermilch im Stall" + e, 1]
		return ["cow", "Melk die Kuh%s   %s / %s Liter" % [hold, Farm.num(snappedf(Farm.pail, 0.01)), Farm.num(Farm.pail_max())], 1]
	return ["cow", ("Melk mit, dann geht es schneller" if Farm.has("robo") else "Melk die Kuh") + "%s   %s / %s Liter" % [hold, Economy.fmt(Farm.milk), Economy.fmt(liter)], 1]

## {text, at}: at ist cow, kettle, press, start, shop:<Reiter>, bau:<Reiter> oder ""
## Der rote Faden: erster Käse, erste Fahrt, je eine Handverbesserung, sparen auf den Bauhammer, erste Maschine, verschieben, dann Maschinen, Gebäude und Halle.
static func step() -> Dictionary:
	if Farm.gold > 0 or Farm.won: return {"text": "", "at": ""}
	var w := work()
	if Farm.sold < 1.0: return {"text": "%d. %s" % [w[2], w[1]], "at": w[0]}
	if not Farm.has("hammer"): return _hands(w)
	var id := Calc.next()
	if not Farm.AUTO.any(Farm.has):
		if Farm.can_buy(id): return _bau("Bau deine erste Maschine: %s. Du bestimmst den Platz!" % Calc.thing(id), Farm.LIST[id].tab)
		return _save("Spar auf deine erste Maschine, %s: %s / %s Taler" % [Calc.thing(id), Economy.fmt(Farm.bank), Economy.fmt(Farm.cost(id))], w)
	if Feats.value("move") < 1.0 and Calc.autos() < 3: return _bau("Steht was im Weg? Drück im Baumenü auf UMBAUEN, tipp ein Ding an und verschieb es", "")
	# Das erste Gebäude und die erste Halle kommen dran, sobald sie frei und billiger als die nächste Maschine sind
	if Empire.lv.is_empty() and Empire.unlocked("stall") and (id == "" or Empire.cost("stall") < Farm.cost(id)):
		if Empire.can_buy("stall"): return _bau("Bau dein erstes Gebäude: " + Empire.LIST.stall.name, "haeuser")
		return _save("Spar auf dein erstes Gebäude: %s / %s Taler" % [Economy.fmt(Farm.bank), Economy.fmt(Empire.cost("stall"))], w)
	if not Farm.has("linien") and Farm.open("linien") and (id == "" or Farm.cost("linien") < Farm.cost(id)):
		if Farm.can_buy("linien"): return _bau("Bau deine erste Fabrikhalle, dann läuft alles schneller", "fabrik")
		return _save("Spar auf deine erste Fabrikhalle: %s / %s Taler" % [Economy.fmt(Farm.bank), Economy.fmt(Farm.cost("linien"))], w)
	if id == "": return {"text": "", "at": ""}
	var nr := "Maschine %d/%d: " % [Calc.autos() + 1, Calc.CHAIN.size()]
	if Farm.can_buy(id): return _bau("%sBau %s, dann musst du nie wieder %s" % [nr, Calc.thing(id), Calc.CHAIN[Calc.index(id)].gone], Farm.LIST[id].tab)
	return _save("%sSpar auf %s: %s / %s Taler" % [nr, Calc.thing(id), Economy.fmt(Farm.bank), Economy.fmt(Farm.cost(id))], w)

## Bis zum Bauhammer: erstes Upgrade, dann jede Handarbeit einmal, dann alle oft genug, dann der Hammer
static func _hands(w: Array) -> Dictionary:
	var done := Farm.NEED.keys().reduce(func(n, t): return n + mini(Farm.effort(t), Farm.NEED[t]), 0) as int
	var lazy := Calc.lazy()
	if lazy.is_empty():
		if Farm.can_buy("hammer"): return _shop("Kauf den BAUHAMMER! Damit baust du Maschinen, die für dich schuften", "hammer")
		return _save("Spar auf den Bauhammer: %s / %s Taler" % [Economy.fmt(Farm.bank), Economy.fmt(Farm.cost("hammer"))], w)
	var id := Calc.cheapest(lazy.reduce(func(l, t): return l + Calc.of(t), []) if done == 0 else Calc.of(lazy[0]))
	var name: String = Farm.LIST[id].name
	var tab: String = Farm.LIST[id].tab
	var what: String = {"melken": "beim Melken", "kaese": "beim Käsemachen", "tragen": "beim Tragen"}[tab]
	if done == 0:
		if Farm.can_buy(id): return _shop("7. Hol dir am Shop dein erstes Upgrade: " + name, tab)
		return _save("7. Spar auf dein erstes Upgrade: %s / %s Taler" % [Economy.fmt(Farm.bank), Economy.fmt(Farm.cost(id))], w)
	if Farm.effort(tab) == 0:
		if Farm.can_buy(id): return _shop("Werd auch %s besser: %s" % [what, name], tab)
		return _save("Werd auch %s besser: %s / %s Taler" % [what, Economy.fmt(Farm.bank), Economy.fmt(Farm.cost(id))], w)
	var t := "Bauhammer verdienen %d/%d: %s " % [done, Farm.NEED.values().reduce(func(a, b): return a + b, 0), name]
	if Farm.can_buy(id): return _shop(t + "kaufen", tab)
	return _save(t + "für %s Taler" % Economy.fmt(Farm.cost(id)), w)

static func _shop(t: String, tab: String) -> Dictionary: return {"text": t + ("" if touch else "\nTaste B oder Knopf SHOP"), "at": "shop:" + tab}
static func _bau(t: String, tab: String) -> Dictionary: return {"text": t + ("" if touch else "\nTaste H oder Knopf BAUEN"), "at": "bau:" + tab}
static func _save(t: String, w: Array) -> Dictionary:
	var s := Calc.snack()
	return {"text": t + "\n" + w[1] + ("\nReicht schon für: %s%s" % [s[0], "" if touch else " (Taste %s)" % ("B" if s[1] in Farm.TABS else "H")] if s.size() else ""), "at": w[0]}

## Der Reiter in Shop oder Baumenü, in dem es gerade etwas Sinnvolles gibt, "" = egal
static func tab() -> String:
	var at: String = step().at
	if ":" in at: return at.get_slice(":", 1)
	return Calc.snack()[1] if Calc.snack().size() else ""
