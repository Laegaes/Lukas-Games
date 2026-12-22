class_name Boden
extends RefCounted
## Aussehen des Bergs: Material für das Gelände und die Fleckenkarte (Trampelpfade, Schatten unter Bäumen). Höhen und Kollision macht track.gd.

const BILD := ["wiese", "schnee", "lava", "mond"]
## Je Berg: Trampelpfad, Zunge am Hang, ihre Glut, Kachel in m, Kraft der Struktur, Blumen
const ART := [
	["d9b680", "aca79c", 0.0, 7.0, 0.95, "fff6e6", "f58ab4"],
	["a9c4e2", "8fd2f6", 0.0, 15.0, 0.40, "ffffff", "ffffff"],
	["a08a84", "ff8a1e", 1.1, 9.0, 0.90, "ffffff", "ffffff"],
	["d2a94e", "ffc83a", 0.45, 11.0, 0.90, "ffffff", "ffffff"],
]
const B := 512                 # Fleckenkarte: 230 m x 920 m
const H := 2048

var _px := PackedByteArray()
var mat := ShaderMaterial.new()

func _init() -> void:
	_px.resize(B * H * 2)
	var a: Array = ART[Maps.cur]
	mat.shader = load("res://shaders/boden.gdshader")
	mat.set_shader_parameter("art", Maps.cur)
	mat.set_shader_parameter("bild", load("res://textures/boden_%s.webp" % BILD[Maps.cur]))
	mat.set_shader_parameter("felsbild", load("res://textures/boden_fels.webp"))
	mat.set_shader_parameter("rausch", load("res://textures/rauschen.webp"))
	for k: String in ["g1", "g2", "side", "rock", "peak", "goal", "ramp1", "ramp2"]: mat.set_shader_parameter(k, _v(Maps.m()[k]))
	for x: Array in [["weg", 0], ["strom", 1], ["blume1", 5], ["blume2", 6]]: mat.set_shader_parameter(x[0], _v(a[x[1]]))
	mat.set_shader_parameter("strom_glut", a[2])
	mat.set_shader_parameter("breite", [-1.0, 0.022, 0.026, 0.016][Maps.cur])
	mat.set_shader_parameter("fels_ab", [31.0, 37.0, 27.0, 34.0][Maps.cur])
	mat.set_shader_parameter("gipfel_ab", [42.5, 43.0, 45.0, 43.0][Maps.cur])
	mat.set_shader_parameter("gross", a[3])
	mat.set_shader_parameter("kraft", a[4])
	mat.set_shader_parameter("ziel", Track.FINISH)
	mat.set_shader_parameter("pflaster", _v(Dorf.PFLASTER[Maps.cur]))
	mat.set_shader_parameter("gassen", PackedVector4Array(Dorf.GASSEN.map(func(g: Array) -> Vector4: return g[0])))
	mat.set_shader_parameter("gassen_breit", PackedFloat32Array(Dorf.GASSEN.map(func(g: Array) -> float: return g[1])))
	var r := PackedFloat32Array(Maps.m().ramps)
	while r.size() < 5: r.append(-9999.0)
	mat.set_shader_parameter("ramps", r)

static func _v(hex: String) -> Vector3:
	var c := Color(hex)
	return Vector3(c.r, c.g, c.b)

## Weicher Fleck an der Weltstelle (x, z). kanal 0 = Pfad, 1 = Schatten
func fleck(x: float, z: float, r: float, kanal: int, stark := 1.0) -> void:
	var u := (x + 115.0) / 230.0 * B - 0.5
	var v := (z + 720.0) / 920.0 * H - 0.5
	var k := B / 230.0
	for j in range(maxi(ceili(v - r * k), 0), mini(floori(v + r * k), H - 1) + 1):
		for i in range(maxi(ceili(u - r * k), 0), mini(floori(u + r * k), B - 1) + 1):
			var w := 1.0 - Vector2(i - u, j - v).length() / (r * k)
			if w <= 0.0: continue
			var at := (j * B + i) * 2 + kanal
			_px[at] = maxi(_px[at], int(255.0 * stark * minf(w * 1.6, 1.0)))

func pfad(pts: Array, breit: float, stark := 1.0) -> void:           # pts = Vector2(x, z), leicht geschlängelt
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var n := maxi(int(a.distance_to(b) / (breit * 0.4)), 1)
		var quer := (b - a).orthogonal().normalized()
		for j in n + 1:
			var u := float(j) / n
			var p := a.lerp(b, u) + quer * sin(u * PI) * sin(i * 2.4 + 1.0) * a.distance_to(b) * 0.10
			fleck(p.x, p.y, breit * (0.85 + 0.25 * sin(p.x * 0.9 + p.y * 0.7)), 0, stark)

## Wege auf dem Hof: von der Anschub-Stelle zu allen Stationen, zur Hütte und zu den Ecken, dazu Viehpfade an den Hängen
func hof() -> void:
	var mitte := Vector2(0, 1.5)
	for p: Vector2 in [Vector2(-7.0, 0.5), Vector2(5.0, 0.5), Vector2(-7.0, -5.2), Vector2(6.0, -6.5), Vector2(10.5, -5.8), Vector2(-15.5, 1.5), Vector2(0, 11), Vector2(Bau.SHOP[0] - 3.4, Bau.SHOP[1] + 1.4)]: pfad([mitte, p], 1.35)
	pfad([Vector2(-7, 0.5), Vector2(-15.5, 1.5), Vector2(-21, -2)], 1.0)
	pfad([mitte, Vector2(-1.5, -9), Vector2(1.5, -20), Vector2(-1, -34), Vector2(0.5, -52)], 1.5, 0.85)
	for sx: float in [-1.0, 1.0]:
		var pts: Array = []
		for i in 38:
			var s := 24.0 + i * 15.0
			pts.append(Vector2(Track.cx(s) + sx * (20.5 + 2.6 * sin(i * 1.7 + sx)), -s))
		pfad(pts, 0.85, 0.74)

## Weiche Schatten unter allen Wäldchen (MultiMeshes mit hohen Dingen), die keinen echten Schatten werfen
func schatten(t: Node) -> void:
	for m: MultiMeshInstance3D in t.find_children("*", "MultiMeshInstance3D", false, false):
		if m.multimesh.mesh.get_aabb().size.y < 3.0: continue
		for i in m.multimesh.instance_count:
			var x := m.multimesh.get_instance_transform(i)
			fleck(x.origin.x, x.origin.z, 2.7 * x.basis.get_scale().x, 1)

func fertig() -> void:
	mat.set_shader_parameter("flecken", ImageTexture.create_from_image(Image.create_from_data(B, H, false, Image.FORMAT_RG8, _px)))
	_px.clear()
