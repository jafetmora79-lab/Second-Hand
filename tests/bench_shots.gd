extends SceneTree
## The restoration bench on screen: looking at it with grimy pieces on the shelves, then a piece with one band scrubbed across its front,
## seen from the front, turned a quarter, from behind and from above (only the scrubbed band should be clean), then back on its shelf.
## Run windowed: godot --path . -s tests/bench_shots.gd [kind]; shots go to tools/shots/bench_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/bench_%s.png" % n)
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
	g.queue = [{"type": "buyer", "id": "decorator"}]       ## someone on the way, so the day doesn't end while we look
	for k in [kind, "camera", "music_box"]:
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(k, g.rng, 0.0)
		g._place_item()
		g._buy(50)
		await wait(0.3)
	g.state = "idle"
	g.figure = null
	await wait(1.0)
	g._aim_at(g.BENCH_SPOT)
	await wait(1.5)
	await snap("look")
	var st: Dictionary = g.stock[0]
	g.start_restore(st)
	g.ui.hide_speech()                                       ## (the last seller's goodbye)
	await wait(4.0)                                          ## the tip fades
	var n: Node3D = st["node"]
	var to_eye: Vector3 = (g.cam.global_position - n.global_position).normalized()
	g.bench_q = Quaternion(Vector3.BACK, to_eye)              ## its front toward the eye
	await wait(0.4)
	await snap("dirty")
	var q_front: Quaternion = g.bench_q
	g.bench_q = Quaternion(g.cam.global_transform.basis.x, PI * 0.45) * q_front
	await wait(0.5)
	await snap("dirty_top")
	g.bench_q = q_front
	await wait(0.5)
	# one band across the middle of its front, scrubbed back and forth
	var mid: Vector2 = g.cam.unproject_position(n.global_position)
	for pass_i in 6:
		for k in 12:
			var x := -110.0 + k * 20.0
			g._scrub(Vector2(20, 0), mid + Vector2(x, -6))
			g._scrub(Vector2(20, 0), mid + Vector2(x, 8))
		await process_frame
	await wait(0.3)
	print("grime after the band: ", st["item"]["grime"])
	await snap("band_front")
	var up: Vector3 = g.cam.global_transform.basis.y
	var q0: Quaternion = g.bench_q
	g.bench_q = Quaternion(up, PI * 0.5) * q0
	await wait(0.5)
	await snap("band_side")
	g.bench_q = Quaternion(up, PI) * q0
	await wait(0.5)
	await snap("band_back")
	g.bench_q = Quaternion(g.cam.global_transform.basis.x, PI * 0.45) * q0
	await wait(0.5)
	await snap("band_top")
	g.bench_q = Quaternion(up, -0.6) * Quaternion(g.cam.global_transform.basis.x, 0.35) * q0
	await wait(0.5)
	await snap("band_three_quarter")
	g.queue.clear()
	g.stop_restore()
	await wait(1.0)
	g.state = "shots"                                        ## (the view is ours: up close to the piece on its shelf)
	var at: Vector3 = (st["node"] as Node3D).global_position
	var from := at + Vector3(0, 0.15, 0.55) if at.z < 0.0 else at + Vector3(0, 0.15, -0.55)
	if absf(at.x) > 2.0:
		from = at + Vector3(-signf(at.x) * 0.55, 0.15, 0)
	g.cam.global_transform = Transform3D(Basis.looking_at(at - from), from)
	g.cam.fov = 45.0
	await wait(0.3)
	g.ui.hide_speech()
	g.ui.hide_actions()
	await wait(0.3)
	await snap("shelf")
	quit()
