class_name Vorwaermen
extends Node3D
## Zeichnet beim Laden jeden Shader einmal winzig klein vor die Kamera (einzeln und als MultiMesh). Sonst übersetzt ihn der Browser
## erst, wenn das erste Schaf oder der erste Turbopfeil auftaucht, und das Bild bleibt mitten in der Fahrt kurz stehen.

var _bilder := 0

func setup(stoffe: Array) -> void:
	position = Vector3(0, 0, -3)
	for m: Material in stoffe:
		var a := MeshInstance3D.new()
		a.mesh = Meshes.merge([[Meshes.box(1, 1, 1), Transform3D.IDENTITY, Color.WHITE]])
		a.material_override = m
		a.scale = Vector3.ONE * 0.002
		add_child(a)
		var b := Meshes.many(a.mesh, 1)
		b.multimesh.instance_count = 0          # mit Farbe je Stück, wie bei den Teilchen
		b.multimesh.use_colors = true
		b.multimesh.use_custom_data = true
		b.multimesh.instance_count = 1
		b.multimesh.set_instance_color(0, Color.WHITE)
		b.multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.002), Vector3.ZERO))
		b.multimesh.visible_instance_count = 1
		b.material_override = m
		add_child(b)

func _process(_dt: float) -> void:
	_bilder += 1
	if _bilder > 3: queue_free()
