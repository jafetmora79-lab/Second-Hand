extends SceneTree
## Phase 3 on screen: a piece's condition at the bench. For each piece: as found (with the appraisal card), a patch polished with the
## cloth, a patch taken back with the rust brush, and the shelf view after. Run windowed: godot --path . -s tests/condition_shots.gd
## Shots go to tools/shots/cond_<kind>_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/cond_%s.png" % n)
func run() -> void:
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
	var kinds := ["compass", "dog_bank", "pocket_watch"]
	for k: String in kinds:
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(k, g.rng, 0.0, 0)
		g._place_item()
		g._buy(50)
		await wait(0.5)
	# the next caller rings; leave them on the porch, for quiet shots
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
	for st: Dictionary in g.stock:
		var k: String = st["item"]["kind"]
		g.start_restore(st)
		await wait(4.0)
		var n: Node3D = st["node"]
		var to_eye: Vector3 = (g.cam.global_position - n.global_position).normalized()
		g.bench_q = Quaternion(Vector3.UP if k == "compass" else Vector3.BACK, to_eye)
		await wait(0.6)
		await snap("%s_found" % k)
		var mid: Vector2 = g.cam.unproject_position(n.global_position)
		var plan := []
		if "tarnish" in Condition.layers(st["item"]):
			plan.append(["cloth", Vector2(-40, -20)])
		if "corrosion" in Condition.layers(st["item"]):
			plan.append(["rust_brush", Vector2(40, 20)])
		plan.append(["soft_brush", Vector2(0, 0)])
		for p: Array in plan:
			g.select_tool(p[0])
			await wait(1.0)
			var at: Vector2 = mid + p[1]
			g.bench_mouse = at
			g._scrubbing = true
			for i in 40:
				var d := Vector2(10 if i % 2 == 0 else -10, 3 * sin(i))
				g.bench_mouse = at + d
				g._scrub(d, at + d)
				await process_frame
			g._scrubbing = false
			await wait(0.3)
			await snap("%s_%s" % [k, p[0]])
		print(k, " ", Condition.appraisal(st["item"]))
		g.stop_restore()
		await wait(1.0)
	quit()
