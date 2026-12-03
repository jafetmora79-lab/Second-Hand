extends SceneTree
## The top plaques (day, rent, shelves, cash) at the window's size. Run windowed: godot --path . --resolution WxH -s tests/topbar_shot.gd
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.6)
	g.skip_tutorial()
	g.money = 1234
	await wait(1.5)
	await RenderingServer.frame_post_draw
	var im := root.get_viewport().get_texture().get_image()
	im.get_region(Rect2i(0, 0, im.get_width(), 90)).save_png("res://tools/shots/topbar_%d.png" % im.get_width())
	quit()
