extends SceneTree
## The overhead restoration view: each piece on the mat, plain and with Expert Insight on, and one cleaned through.
## Run windowed: godot --path . --resolution 1280x720 -s tests/bench_view.gd [kind ...]; shots go to tools/shots/bv_<kind>_<state>.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/bv_%s.png" % n)
func run() -> void:
	var kinds: Array = OS.get_cmdline_user_args()
	if kinds.is_empty():
		kinds = ["music_box", "pocket_watch", "canteen", "flask", "sheriff_badge"]
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.queue = [{"type": "buyer", "id": "decorator"}]
	g.tools_owned = ["soft_brush", "cloth", "screwdriver", "rust_brush", "tweezers", "oiler", "adhesive", "pliers"]
	g.bench_tools.set_owned(g.tools_owned)
	for k in kinds:
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(k, g.rng, 0.0)
		g._place_item()
		g._buy(50)
		await wait(0.3)
	g.state = "idle"
	g.figure = null
	await wait(0.8)
	g.to_bench()
	await wait(1.2)
	for i in kinds.size():
		var st: Dictionary = g.stock[i]
		g.start_restore(st)
		if g.tutor.active():
			g.tutor.skip()
		g.ui.hide_speech()
		await wait(3.0)
		await snap("%s_plain" % kinds[i])
		g.select_tool("soft_brush")
		await wait(1.0)
		var mid: Vector2 = g.cam.unproject_position((st["node"] as Node3D).global_position)
		g.bench_mouse = mid + Vector2(0, -60)
		g._scrubbing = true
		for j in 30:
			g._scrub(Vector2(5 if j % 2 == 0 else -5, 0), mid + Vector2(0, -60))
			await process_frame
		await snap("%s_tool" % kinds[i])
		g._scrubbing = false
		g.set_seek(true)
		await wait(0.6)
		await snap("%s_seek" % kinds[i])
		if true:
			var n: Node3D = st["node"]
			for d: Dirt in Dirt.all(n, st["item"]):
				d.set_all(0.0)
				st["item"][Condition.KEYS[d.layer][0]] = 0.0
			g._rubbed = true
			await wait(1.0)
			await snap("%s_done" % kinds[i])
			await wait(2.0)
			await snap("%s_done2" % kinds[i])
			if not g._finishing:
				g.bench_q = g.showcase_q(n)
				await wait(1.5)
				await snap("%s_show" % kinds[i])
		g.set_seek(false)
		g.queue.clear()
		g.stop_restore()
		await wait(1.0)
	quit()
