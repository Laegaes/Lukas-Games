class_name Models
extends RefCounted
## Lädt die in Blender gebauten Modelle (models/*.glb, Quellen in tools/blender). Farbe steckt in den Vertexfarben, das Material kommt vom Spiel.

static var _cache := {}

## Festes Netz, z. B. Models.mesh("kuh"). kind wie bei Meshes.mat: "", "wind", "gras"
static func mesh(id: String, kind := "") -> ArrayMesh:
	var key := id + "|" + kind
	if not _cache.has(key):
		var n: Node = (load("res://models/%s.glb" % id) as PackedScene).instantiate()
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0] if not n is MeshInstance3D else n
		var m: ArrayMesh = mi.mesh if kind == "" else mi.mesh.duplicate()
		for i in m.get_surface_count(): m.surface_set_material(i, Meshes.mat(kind))
		_cache[key] = m
		n.free()
	return _cache[key]

## Mit Skelett. AnimationPlayer über player(); Endlos-Bewegungen stehen in loops.
static func scene(id: String, loops: Array = [], inked := false) -> Node3D:
	var n: Node3D = (load("res://models/%s.glb" % id) as PackedScene).instantiate()
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): m.material_override = Meshes.inked() if inked else Meshes.mat()
	var p := player(n)
	for a: String in loops: p.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	return n

static func player(n: Node) -> AnimationPlayer: return n.find_children("*", "AnimationPlayer", true, false)[0]
