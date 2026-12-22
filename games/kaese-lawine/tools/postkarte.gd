# xvfb-run -a godot --path . --resolution 1280x720 --rendering-driver opengl3 --script res://tools/postkarte.gd
# Fotografiert die fertige Fabrik für die Postkarte aus der Zukunft (scripts/hof.gd). Nach Änderungen an der Grafik neu machen, dann --import.
extends SceneTree

func _initialize() -> void:
	await process_frame
	Profile.write = false
	Farm.reset()
	var g: Node = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.hud.visible = false
	g.state = g.St.MENU                # Kamera bleibt, wo wir sie hinstellen
	g.walker.active = false
	for id: String in Farm.LIST: Farm.lv[id] = mini(12, Farm.LIST[id].max)
	for id: String in Empire.LIST: Empire.lv[id] = 6
	Farm.stock = 0.0
	Farm.sold = 5.0e5
	g._farm_props()
	g.works.refresh()
	g.empire.refresh()
	for i in 45: await process_frame
	for l: Label3D in g.works.find_children("*", "Label3D", false, false): l.modulate.a = 0.0
	g.hof.visible = false
	g.cam.fov = 58
	g.cam.look_at_from_position(Vector3(28, 24, -20), Vector3(-6, 0, 42))
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_jpg("res://bilder/zukunft.jpg", 0.88)
	quit()
