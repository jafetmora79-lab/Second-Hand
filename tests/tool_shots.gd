extends SceneTree
## The bench's tools on screen: the roll beside the bench, each tool in hand pressed on the piece (the player's view), and a close-up
## from the side of each at work, to see that its tip sits on the surface and nothing goes into the piece.
## Run windowed: godot --path . -s tests/tool_shots.gd [kind]; shots go to tools/shots/tool_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/tool_%s.png" % n)
func run() -> void:
	var kind := "compass"
	for a in OS.get_cmdline_user_args():
		kind = a
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.tools_owned = BenchTools.KINDS.duplicate()
	g.bench_tools.set_owned(g.tools_owned)
	g.money = 2000
	g.queue = [{"type": "buyer", "id": "decorator"}]
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	g.item = Items.make(kind, g.rng, 0.0)
	g._place_item()
	g._buy(50)
	# the next caller rings; leave them on the porch (nobody else comes while someone waits at the door), for quiet shots
	var t0 := Time.get_ticks_msec()
	while g.state != "at_door" and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	await wait(1.0)
	g.ui.hide_speech()
	g.ui.hide_actions()
	g.ui.hide_feed()
	g.ui.set_tag("")
	g.state = "idle"
	g.talk_focus = false
	g._aim_at(g.BENCH_SPOT)
	await wait(1.5)
	await snap("roll")
	var st: Dictionary = g.stock[0]
	g.start_restore(st)
	await wait(4.0)
	var n: Node3D = st["node"]
	g.bench_q = Quaternion(Vector3.BACK, (g.cam.global_position - n.global_position).normalized())
	await wait(0.5)
	var mid: Vector2 = g.cam.unproject_position(n.global_position)
	var side := Camera3D.new()
	side.fov = 30.0
	g.add_child(side)
	for k: String in BenchTools.KINDS:
		g.select_tool(k)
		if k == "screwdriver":                                  ## one change of tools, mid-way: the cloth going down, the screwdriver coming up
			await wait(0.2)
			await snap("switch_down")
			await wait(0.4)
			await snap("switch_up")
		g.bench_mouse = mid + Vector2(-30, 10)
		await wait(1.3)
		await snap("hover_%s" % k)
		g._scrubbing = true
		for i in 20:
			g.bench_mouse = mid + Vector2(-30 + 3 * (i % 10), 10)
			g._scrub(Vector2(3, 0), g.bench_mouse)
			await process_frame
		await wait(0.1)
		await snap("press_%s" % k)
		# from the side, close in on the tip
		var bt: BenchTools = g.bench_tools
		var tip := bt.tip_world
		var view_dir := bt.normal_world.cross(bt.axis_world).normalized()       ## edge-on to the surface: any gap or overlap shows
		if view_dir.length() < 0.1:
			view_dir = bt.normal_world.cross(Vector3.UP).normalized()
		var space: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
		var eye := tip + view_dir * 0.22 + bt.normal_world * 0.012
		for cand: Vector3 in [view_dir, -view_dir, (view_dir + bt.normal_world * 0.5).normalized(), (-view_dir + bt.normal_world * 0.5).normalized()]:
			var e := tip + cand * 0.22 + bt.normal_world * 0.012
			var q := PhysicsRayQueryParameters3D.create(tip + bt.normal_world * 0.004, e)
			if space.intersect_ray(q).is_empty():
				eye = e
				break
		side.global_transform = Transform3D(Basis.looking_at(tip - eye, bt.normal_world), eye)
		side.current = true
		await wait(0.1)
		await snap("side_%s" % k)
		g.cam.current = true
		print(k, " restoring=", g.restoring, " state=", g.state, " touching=", bt.touching, " state=", bt.state, " clipped_fix=", bt.clipped_fix, " contacts=", bt.contacts)
		g._scrubbing = false
		await wait(0.2)
	g.stop_restore()
	await wait(1.2)
	await snap("putdown")
	quit()
