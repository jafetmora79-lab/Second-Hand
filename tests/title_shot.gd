extends SceneTree
## The shop from the lane at closing light, with no interface: the picture behind the web loading screen and the startup splash
## (tools/make_web_shell.py). Run windowed: godot --path . -s tests/title_shot.gd; writes tools/shots/title_*.png.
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
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.skip_tutorial()
	g.visits.next_in = -1.0
	g.ui.visible = false
	for c in g.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	var cam := Camera3D.new()
	g.add_child(cam)
	Outside.light_front(true)
	Shop.light_front(g.shop["node"], true)
	Shop.set_sign(g.shop.get("sign"), 1.0)
	for flakes in g.find_children("*", "CPUParticles3D", true, false):
		(flakes as Node3D).visible = false              ## the page draws its own snow
	## the loading screen's cast: one deer beside the shop, and it stays put for the picture
	Outside.cast_pan(g.get_node("Outside"), g.fx_rng, "deer", 1)
	for w: Node in g.get_tree().get_nodes_in_group("pan_cast"):
		var deer := w as Node3D
		deer.set_process(false)
		deer.position = Vector3(7.6, 0, -4.4)
		deer.rotation.y = -1.0
	var views := [["a", 0.74, Vector3(-4.2, 2.0, -11.4), Vector3(0.1, 2.35, -4.0), 52.0]]
	## drawn large (4K, with edges smoothed) and scaled down by make_web_shell.py, so it stays crisp on big and sharp screens
	var big := SubViewport.new()
	big.size = Vector2i(3840, 2160)
	big.msaa_3d = Viewport.MSAA_4X
	big.world_3d = g.get_world_3d()
	big.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	g.add_child(big)
	var wide := Camera3D.new()
	big.add_child(wide)
	for v: Array in views:
		g._set_time(v[1], 0.1)
		cam.fov = v[4]
		cam.transform = Transform3D(Basis.looking_at((v[3] as Vector3) - (v[2] as Vector3)), v[2])
		cam.current = true
		wide.fov = cam.fov
		wide.cull_mask = cam.cull_mask
		wide.far = cam.far
		wide.global_transform = cam.global_transform
		wide.current = true
		await wait(1.5)
		await RenderingServer.frame_post_draw
		big.get_texture().get_image().save_png("res://tools/shots/title_%s.png" % v[0])
	quit()
