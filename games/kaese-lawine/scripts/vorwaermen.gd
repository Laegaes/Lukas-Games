class_name Vorwaermen
extends Node3D
## Zeichnet beim Laden jeden Shader und die Schrift einmal winzig klein vor die Kamera (einzeln und als MultiMesh). Sonst übersetzt ihn der Browser
## erst, wenn das erste Schaf oder der erste Turbopfeil auftaucht, und das Bild bleibt mitten in der Fahrt kurz stehen.

var _bilder := 0

func setup(stoffe: Array) -> void:
	position = Vector3(0, 0, -3)
	for m: Material in stoffe:
		var a := MeshInstance3D.new()
		a.mesh = Meshes.merge([[Meshes.box(1, 1, 1), Transform3D.IDENTITY, Color.WHITE]])
		a.material_override = m
		a.scale = Vector3.ONE * 0.01
		add_child(a)
		var b := Meshes.many(a.mesh, 1)
		b.multimesh.instance_count = 0          # mit Farbe je Stück, wie bei den Teilchen
		b.multimesh.use_colors = true
		b.multimesh.use_custom_data = true
		b.multimesh.instance_count = 1
		b.multimesh.set_instance_color(0, Color.WHITE)
		b.multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.01), Vector3.ZERO))
		b.multimesh.visible_instance_count = 1
		b.material_override = m
		add_child(b)
	for id: String in ["krume", "wolke"]:
		var e := Effekte.leer(id, 5.0)
		e.local_coords = true
		e.scale_amount_min = 0.01
		e.scale_amount_max = 0.01
		e.explosiveness = 1.0
		add_child(e)
		e.emitting = true
	for frei: bool in [true, false]:            # Schrift in der Welt: Der erste Treffer-Text hielt sonst das Bild an, samt Zeichnen der Buchstaben
		var l := Label3D.new()
		l.text = "ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜabcdefghijklmnopqrstuvwxyzäöüß0123456789+-x,.!?: "
		l.font_size = 72 if frei else 56       # wie main.pop und die Namen in riders.gd
		l.outline_size = 16
		l.pixel_size = 0.00001
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = frei
		add_child(l)

func _process(_dt: float) -> void:
	_bilder += 1
	if _bilder > 5: queue_free()
