class_name Stimmung
extends Node3D
## Licht, Himmel, Nebel und alles, was in der Luft ist. Werte je Berg und Fahrt: Maps.sky. Grafikstufe: Profile.grafik (0 niedrig, 1 mittel, 2 hoch).

## Je Berg: Himmelslicht (färbt Schatten), Bodenlicht, Randlicht, ferne Berge, ihre Kuppen, ihre Schattenseite, Wolkenmenge, Wolkenschatten
const FARBEN := [
	["8fb4ff", "7f9a4a", "ffe9b8", "5f8a4c", "ffffff", "4f6ea8", 1.0, 0.42],
	["86a4f2", "a8c4ea", "ffd2c2", "8fb6e4", "ffffff", "5470bc", 0.9, 0.26],
	["a070a8", "c25a34", "ff9a4a", "4a2c34", "ff6a14", "2c1428", 1.0, 0.30],
	["7c80e0", "c49a4a", "fff0c0", "c89a48", "ffe08a", "2a2456", 0.0, 0.0],
]
## Luft: Farbe 1, Farbe 2, Zug (m/s), Größe, Anzahl
const LUFT := [
	["fff6c0", "ffffff", Vector3(0.5, 0.06, 0.2), 0.022, 70],
	["ffffff", "e4f0ff", Vector3(1.4, -2.2, 0.6), 0.045, 420],
	["ffa63a", "ff5a1a", Vector3(0.7, 1.3, 0.3), 0.040, 170],
	["fff0b0", "b8c4ff", Vector3(0.12, 0.10, 0.05), 0.026, 120],
]
const TAL := [["5c9040", "8fae58", "7fc4ea"], ["86a8d6", "b0c8ea", "4f96d8"], ["4a2a30", "6a3a38", "ff7a1c"], ["b08a40", "d4b05c", "8a6420"]]
const VOGEL := ["2c3a52", "f4f8ff", "1c0c14", ""]

var sun := DirectionalLight3D.new()
var env := Environment.new()
var sky := ShaderMaterial.new()
var _luft: MultiMeshInstance3D
var _voegel: MultiMeshInstance3D
var _kuh: MeshInstance3D       # Auf dem Mond kreist eine Kuh in der Umlaufbahn
var _t := 0.0

## Erst aufrufen, wenn Maps.cur aus dem Spielstand gelesen ist, sonst bekommt der Eisberg den Himmel der Alm
func aufbauen() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_fade_start = 0.75
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.6
	sun.shadow_blur = 1.4
	add_child(sun)
	var a: Array = FARBEN[Maps.cur]
	sky.shader = load("res://shaders/sky.gdshader")
	sky.set_shader_parameter("art", Maps.cur)
	sky.set_shader_parameter("ferne", load("res://textures/ferne_%d.webp" % Maps.cur))
	sky.set_shader_parameter("wolken", load("res://textures/wolken.webp"))
	sky.set_shader_parameter("rausch", load("res://textures/rauschen.webp"))
	sky.set_shader_parameter("berg", Color(a[3]))
	sky.set_shader_parameter("kuppe", Color(a[4]))
	for i in 3: sky.set_shader_parameter(["tal1", "tal2", "see"][i], Color(TAL[Maps.cur][i]))
	sky.set_shader_parameter("bewoelkt", a[6])
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_luft_bauen()
	_voegel_bauen()
	if Maps.cur == 3:
		_kuh = MeshInstance3D.new()
		_kuh.mesh = Meshes.cow()
		_kuh.scale = Vector3.ONE * 3.4
		_kuh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_kuh.visibility_range_end = 900.0
		add_child(_kuh)

static func _lin(c: Color) -> Vector3:
	c = c.srgb_to_linear()
	return Vector3(c.r, c.g, c.b)

## d = Maps.sky(...)
func setze(d: Dictionary) -> void:
	var a: Array = FARBEN[Maps.cur]
	var nacht: bool = d.night > 0.5
	sun.light_color = d.sun
	sun.light_energy = d.sunE
	sun.rotation_degrees = Vector3(d.tilt, d.get("yaw", -42.0), 0)
	env.ambient_light_color = d.amb
	env.ambient_light_energy = d.ambE
	env.fog_light_color = d.fog
	env.fog_density = d.fogd
	for k in ["top", "hor", "sun", "night"]: sky.set_shader_parameter(k, d[k])
	sky.set_shader_parameter("moon", 0.0 if Maps.cur == 3 else 1.0)
	sky.set_shader_parameter("dunst", d.fog)
	sky.set_shader_parameter("dunkel", Color(a[5]).lerp(d.top, 0.25))
	var himmel: Vector3 = _lin(d.amb.lerp(Color(a[0]), 0.55)) * d.ambE
	RenderingServer.global_shader_parameter_set("l_himmel", himmel)
	RenderingServer.global_shader_parameter_set("l_grund", _lin(Color(a[1])) * (d.ambE * 0.55 + d.sunE * 0.22))
	RenderingServer.global_shader_parameter_set("l_rand", (_lin(Color(a[2]).lerp(d.hor, 0.35)) * d.sunE if not nacht else Vector3(0.10, 0.14, 0.34)) * 0.9)
	RenderingServer.global_shader_parameter_set("l_wolke", Vector4(0.0 if nacht else a[7], 0.055, 0.03, 0.0))
	if _voegel: _voegel.visible = not nacht

func _luft_bauen() -> void:
	var a: Array = LUFT[Maps.cur]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/luft.gdshader")
	m.set_shader_parameter("art", Maps.cur)
	m.set_shader_parameter("farbe1", Color(a[0]))
	m.set_shader_parameter("farbe2", Color(a[1]))
	m.set_shader_parameter("zug", a[2])
	m.set_shader_parameter("klein", a[3])
	_luft = _viele(QuadMesh.new(), a[4], m, 3)

func _voegel_bauen() -> void:
	if VOGEL[Maps.cur] == "": return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-1.0, 1.0]:                   # Flügel mit Knick, dazu Rumpf
		for p: Vector3 in [Vector3(0, 0, 0.30), Vector3(x * 0.75, 0, 0.32), Vector3(x * 0.08, 0, -0.22), Vector3(x * 0.75, 0, 0.32), Vector3(x * 1.55, 0, -0.18), Vector3(x * 0.08, 0, -0.22)]: st.add_vertex(p)
		for p: Vector3 in [Vector3(0, 0.02, 0.62), Vector3(x * 0.13, 0.02, 0.1), Vector3(0, 0.02, -0.62)]: st.add_vertex(p)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/vogel.gdshader")
	m.set_shader_parameter("farbe", Color(VOGEL[Maps.cur]))
	_voegel = _viele(st.commit(), 7, m, 8)
	_voegel.position = Vector3(20, 40, -120)

func _viele(mesh: Mesh, n: int, m: Material, start: int) -> MultiMeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = start
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(r.randf(), r.randf(), r.randf(), r.randf() if start == 3 else r.randf_range(0.8, 1.2)))
	mm.custom_aabb = AABB(Vector3.ONE * -900.0, Vector3.ONE * 1800.0)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## Vögel bleiben in der Ferne vor der Kamera
func folge(cam: Vector3, dt: float) -> void:
	_t += dt
	if _kuh:
		var a := fmod(_t / 80.0 + 0.40, 1.0) * TAU
		_kuh.position = cam + Vector3(sin(a) * 120.0, 44.0 + sin(a * 2.0) * 9.0, cos(a) * 120.0)
		_kuh.rotation = Vector3(_t * 0.5, _t * 0.23, _t * 0.31)
	if _voegel == null: return
	var w := cam + Vector3(24, 30, -115)
	_voegel.position = w if _voegel.position.distance_to(w) > 200.0 else _voegel.position.lerp(w, minf(dt * 0.6, 1.0))

func stufe(g: int) -> void:
	var a: Array = LUFT[Maps.cur]
	_luft.multimesh.visible_instance_count = int(a[4] * [0.3, 0.6, 1.0][g])
	sun.directional_shadow_max_distance = [28.0, 42.0, 54.0][g]
