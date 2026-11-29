extends SceneTree
## Views that show texture and mesh quality, for comparing before and after a size change: callers at the counter, pieces close up,
## the shop and the lane. User arg: a name prefix. Run windowed: godot --path . -s tests/size_shots.gd -- before
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
var tag := "before"
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/size_%s_%s.png" % [tag, n])
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		tag = args[0]
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.skip_tutorial()
	g.visits.next_in = -1.0
	g.ui.visible = false
	var cam := Camera3D.new()
	cam.far = 1000.0
	g.add_child(cam)
	var shot := func(n: String, eye: Vector3, at: Vector3, fov: float) -> void:
		cam.fov = fov
		cam.near = 0.02
		cam.transform = Transform3D(Basis.looking_at(at - eye), eye)
		cam.current = true
		await wait(0.4)
		await snap(n)
	var i := 0
	for id: String in ["trapper", "widow", "kid", "drifter"]:
		var f := People.figure(People.FOLK[id], id)
		g.add_child(f)
		f.position = Shop.CUSTOMER_SPOT
		People.play(f, "idle")
		await wait(0.2)
		var h: float = float(People.FOLK[id].get("height", 1.7))
		await shot.call("a%d_%s" % [i, id], Vector3(0.25, h * 0.86, -0.35), Vector3(0.0, h * 0.82, -1.45), 40.0)
		f.queue_free()
		i += 1
	for kind: String in ["pocket_watch", "dog_bank", "lantern", "snow_globe"]:
		var it := Items.make(kind, g.rng, 0.0, 0)
		var n := Models.build(it)
		g.add_child(n)
		n.position = Vector3(0, 1.4, -0.55)
		await shot.call("b_%s" % kind, Vector3(0.18, 1.58, -0.15), Vector3(0, 1.4, -0.55), 38.0)
		n.queue_free()
	await shot.call("c_till", g.SHOP_EYE, g.SHOP_LOOK, 66.0)
	await shot.call("d_left", Vector3(-0.2, 1.55, -0.6), Vector3(-2.6, 1.2, -2.4), 60.0)
	Outside.light_front(true)
	Shop.light_front(g.shop["node"], true)
	await shot.call("e_lane", g.SHOT_FAR[0], g.SHOT_FAR[1], 50.0)
	quit()
