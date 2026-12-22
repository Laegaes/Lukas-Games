class_name Teile
extends RefCounted
## Einzelne Netze aus Sammeldateien (models/kaese.glb, strecke.glb, gefaehrte.glb, teilchen.glb; Quellen in tools/blender)

static var _files := {}
static var _mats := {}

static func raw(file: String, id: String) -> ArrayMesh:
	if not _files.has(file):
		var n: Node = (load("res://models/%s.glb" % file) as PackedScene).instantiate()
		var d := {}
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count(): m.mesh.surface_set_material(i, Meshes.mat())
			d[String(m.name)] = m.mesh
		if n is MeshInstance3D: d[String(n.name)] = n.mesh
		n.free()
		_files[file] = d
	return _files[file][id]

## Als Baustein für Meshes.merge, col färbt um
static func part(id: String, col := Color.WHITE, file := "strecke") -> Array:
	return [raw(file, id), Transform3D.IDENTITY, col]

## Wie das normale Material, aber leuchtende Farben pulsieren als Welle bergab
static func puls() -> ShaderMaterial:
	if not _mats.has("puls"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/puls.gdshader")
		_mats["puls"] = m
	return _mats["puls"]
