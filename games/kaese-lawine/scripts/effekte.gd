class_name Effekte
extends Node3D
## Teilchen der Abfahrt: Splitter, Staub hinter dem Laib, Tempostreifen, Konfetti. Netze aus models/teilchen.glb.

## Netz: [Größe min, max, Tempo min, max, Schwerkraft, Lebensdauer, Streuung]
const ART := {
	"krume": [0.22, 0.62, 7.0, 18.0, -24.0, 0.95, 55.0], "ecke": [0.45, 1.0, 8.0, 17.0, -24.0, 1.3, 65.0], "holz": [0.3, 0.8, 7.0, 18.0, -22.0, 1.0, 55.0], "blatt": [0.35, 0.8, 4.0, 13.0, -7.0, 1.4, 70.0],
	"gras": [0.35, 0.8, 5.0, 13.0, -16.0, 0.9, 65.0], "flocke": [0.2, 0.55, 5.0, 15.0, -9.0, 1.2, 65.0], "kristall": [0.3, 0.9, 8.0, 19.0, -24.0, 1.0, 60.0], "tropfen": [0.25, 0.7, 6.0, 15.0, -24.0, 0.9, 50.0],
	"konfetti": [0.28, 0.6, 8.0, 19.0, -9.0, 1.6, 60.0], "stern": [0.3, 0.75, 7.0, 16.0, -14.0, 0.9, 80.0], "wolke": [0.5, 1.5, 3.0, 8.0, 1.5, 0.75, 85.0], "funke": [0.35, 0.9, 12.0, 26.0, -20.0, 0.5, 80.0],
	"flamme": [0.5, 1.3, 5.0, 14.0, 3.0, 0.7, 80.0], "stein": [0.3, 0.95, 7.0, 18.0, -28.0, 1.0, 55.0], "muenze": [0.4, 0.7, 7.0, 15.0, -20.0, 0.9, 60.0], "feder": [0.18, 0.42, 4.0, 11.0, -4.0, 1.6, 75.0]}
const BUNT := ["ff5a5a", "ffd23a", "4ac8ff", "6ad86a", "ff7ad0", "fff4d8", "ff9a3a"]
const STAUB := [["f0f2d0", "wolke", "5fa347", "gras"], ["ffffff", "wolke", "ffffff", "flocke"], ["d8a89c", "wolke", "ff8a3a", "stein"], ["fff6d0", "wolke", "ffe07a", "krume"]]     # je Berg: Wolke und Fetzen

var _parts: Array[CPUParticles3D] = []
var _pi := 0
var _dust: CPUParticles3D
var _bits: CPUParticles3D
var _speed: CPUParticles3D
var _konf: CPUParticles3D
var _pow: MeshInstance3D
var _pow_tw: Tween

static var _dunst: StandardMaterial3D

static func netz(id: String) -> ArrayMesh: return Teile.raw("teilchen", id)

static func stoff(id: String) -> Material:     # Staub ist halb durchsichtig, alles andere Comic
	if id != "wolke": return null
	if _dunst == null:
		_dunst = StandardMaterial3D.new()
		_dunst.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_dunst.vertex_color_use_as_albedo = true
		_dunst.vertex_color_is_srgb = true
		_dunst.albedo_color = Color(1, 1, 1, 0.55)
		_dunst.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	return _dunst

static func leer(id: String, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = netz(id)
	p.material_override = stoff(id)
	p.emitting = false
	p.lifetime = life
	p.angular_velocity_min = -400
	p.angular_velocity_max = 400
	p.particle_flag_rotate_y = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var c := Curve.new()                       # aufploppen, dann wegschrumpfen
	for v in [Vector2(0, 0.35), Vector2(0.12, 1.0), Vector2(0.55, 0.85), Vector2(1, 0)]: c.add_point(v)
	p.scale_amount_curve = c
	var g := Gradient.new()                    # jedes Stück ein wenig anders hell
	g.set_color(0, Color(0.76, 0.76, 0.76))
	g.set_color(1, Color(1.12, 1.12, 1.12))
	p.color_initial_ramp = g
	return p

func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	for i in 12:
		var p := leer("krume", 0.9)
		p.one_shot = true
		p.explosiveness = 0.96
		p.direction = Vector3(0, 0.7, -1)
		add_child(p)
		_parts.append(p)
	var art: Array = STAUB[Maps.cur]
	_dust = leer(art[1], 0.7)
	_dust.amount = 22
	_dust.color = Color(art[0])
	_dust.direction = Vector3(0, 0.7, 1)
	_dust.spread = 35
	_dust.gravity = Vector3(0, 1.0, 0)
	_dust.initial_velocity_min = 1.0
	_dust.initial_velocity_max = 4.0
	_bits = leer(art[3], 0.65)
	_bits.amount = 16
	_bits.color = Color(art[2])
	_bits.direction = Vector3(0, 1.1, 0.6)
	_bits.spread = 38
	_bits.gravity = Vector3(0, -18, 0)
	_bits.initial_velocity_min = 4.0
	_bits.initial_velocity_max = 9.0
	_speed = leer("strich", 0.32)
	_speed.amount = 26
	_speed.local_coords = true
	_speed.particle_flag_rotate_y = false
	_speed.angular_velocity_min = 0.0
	_speed.angular_velocity_max = 0.0
	_speed.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_speed.emission_ring_axis = Vector3.BACK
	_speed.emission_ring_radius = 9.0
	_speed.emission_ring_inner_radius = 5.0
	_speed.emission_ring_height = 5.0
	_speed.direction = Vector3.BACK
	_speed.spread = 0.0
	_speed.gravity = Vector3.ZERO
	_speed.initial_velocity_min = 45.0
	_speed.initial_velocity_max = 65.0
	_speed.scale_amount_min = 1.5
	_speed.scale_amount_max = 3.2
	_speed.color = Color(0.95, 0.97, 1.0)
	_konf = leer("konfetti", 3.2)
	_konf.amount = 110
	_konf.one_shot = true
	_konf.explosiveness = 0.85
	_konf.direction = Vector3.UP
	_konf.spread = 48
	_konf.gravity = Vector3(0, -7, 0)
	_konf.initial_velocity_min = 8.0
	_konf.initial_velocity_max = 19.0
	_konf.damping_min = 2.0
	_konf.damping_max = 4.0
	_konf.scale_amount_min = 0.4
	_konf.scale_amount_max = 0.8
	_konf.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_konf.emission_box_extents = Vector3(8, 0.5, 2)
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array(range(BUNT.size()).map(func(i: int) -> float: return float(i) / BUNT.size()))
	g.colors = PackedColorArray(BUNT.map(func(c: String) -> Color: return Color(c)))
	_konf.color_initial_ramp = g
	for p in [_dust, _bits, _speed, _konf]: add_child(p)
	_pow = MeshInstance3D.new()                # Comic-Stern beim Aufprall
	_pow.mesh = netz("knall")
	_pow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pow.visible = false
	add_child(_pow)

func burst(pos: Vector3, col: Color, n: int, art := "krume", gross := 1.0) -> void:
	var p := _parts[_pi]
	_pi = (_pi + 1) % _parts.size()
	var a: Array = ART[art]
	p.mesh = netz(art)
	p.material_override = stoff(art)
	p.scale_amount_min = a[0] * gross
	p.scale_amount_max = a[1] * gross
	p.initial_velocity_min = a[2]
	p.initial_velocity_max = a[3]
	p.gravity = Vector3(0, a[4], 0)
	p.lifetime = a[5]
	p.spread = a[6]
	p.direction = Vector3(0, 0.7, -1) if art != "wolke" else Vector3(0, 0.45, -0.2)
	p.position = pos
	p.color = col
	p.amount = n
	p.restart()

## Zackiger Stern, der kurz aufblitzt
func knall(pos: Vector3, gross: float) -> void:
	if _pow_tw: _pow_tw.kill()
	_pow.position = pos
	_pow.rotation = Vector3(-0.2, 0, randf() * TAU)
	_pow.visible = true
	_pow.scale = Vector3.ONE * gross * 0.3
	_pow_tw = _pow.create_tween()
	_pow_tw.tween_property(_pow, "scale", Vector3.ONE * gross, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pow_tw.tween_interval(0.03)
	_pow_tw.tween_property(_pow, "scale", Vector3.ONE * 0.05, 0.12).set_ease(Tween.EASE_IN)
	_pow_tw.tween_callback(_pow.hide)

func konfetti(pos: Vector3) -> void:
	_konf.position = pos
	_konf.restart()

## Jedes Bild: Staub, Fetzen und Tempostreifen passend zur Fahrt. c = null: Pause
func fahrt(c: Cheese, cam: Camera3D, schnell: float, streifen: bool) -> void:
	var an := c != null and c.grounded and schnell > 8.0
	_dust.emitting = an
	_bits.emitting = an and schnell > 14.0
	_speed.emitting = streifen and schnell > 30.0
	if an:
		var k := clampf((schnell - 8.0) / 30.0, 0.0, 1.0)
		var p := c.get_global_transform_interpolated().origin - Vector3.UP * c.r * 0.85 - c.dir * c.r * 0.6
		_dust.position = p
		_bits.position = p
		_dust.scale_amount_min = (0.25 + 0.3 * k) * c.r
		_dust.scale_amount_max = (0.5 + 0.8 * k + 0.5 * absf(c.steer)) * c.r
		_bits.scale_amount_min = 0.2 * c.r
		_bits.scale_amount_max = (0.35 + 0.3 * k) * c.r
	if _speed.emitting: _speed.transform = cam.global_transform.translated_local(Vector3(0, 0, -24))
