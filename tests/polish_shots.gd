extends SceneTree
## The architecture pass on screen: from the till (ahead, left, right), the walk to the bench and the bench, the passage, the barrier
## from the customers' side, the plan from above, outside front and side, the television, the walls.
## Run windowed: godot --path . -s tests/polish_shots.gd; shots go to tools/shots/p_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/p_%s.png" % n)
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
	for k: String in ["jug", "music_box", "camera", "lantern", "carved_bear", "toy_car", "compass", "snow_globe"]:
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(k, g.rng, 0.0)
		g._place_item()
		g._buy(20)
		await wait(0.15)
	g.state = "idle"
	g.talk_focus = false
	g.visits.next_in = -1.0
	await wait(1.0)
	g.ui.hide_speech()
	g.ui.hide_actions()
	g._aim_at(Vector3.ZERO)
	await wait(1.5)
	await snap("01_sales")
	g.look_yaw = 0.8
	g.look_pitch = -0.1
	await wait(1.2)
	await snap("02_left")
	g.look_yaw = -0.8
	await wait(1.2)
	await snap("03_right")
	g.look_yaw = -1.5
	g.look_pitch = -0.12
	await wait(1.2)
	await snap("03b_prompt")
	g.to_bench()
	await wait(0.55)
	await snap("05_passage_walking")
	await wait(1.8)
	await snap("04_bench")
	for st: Dictionary in g.stock:
		if st["item"]["kind"] in ["music_box", "jug", "lantern"]:
			g.start_restore(st)
			await wait(2.2)
			await snap("04b_%s" % st["item"]["kind"])
			g.stop_restore()
			await wait(0.8)
	g.to_counter()
	await wait(2.2)
	await snap("05b_back")
	# the television, answered
	g.queue = [{"type": "seller", "id": "trapper"}]
	g._next_visitor()
	Engine.time_scale = 4.0
	var end := Time.get_ticks_msec() + 20000
	while g.state != "at_door" and Time.get_ticks_msec() < end:
		await process_frame
	Engine.time_scale = 1.0
	g.answer_door()
	await wait(2.0)
	await snap("10_monitor")
	g.ui.visible = false
	var side := Camera3D.new()
	g.add_child(side)
	var mon: Vector3 = g.monitor_screen
	var face: Vector3 = (g.SHOP_EYE - mon) * Vector3(1, 0, 1)
	face = face.normalized()
	for v: Array in [["10b_monitor_angle", mon + face.rotated(Vector3.UP, 0.75) * 0.65 + Vector3(0, 0.12, 0), mon, 40.0, false],
			["10c_monitor_side", mon + face.rotated(Vector3.UP, -1.2) * 0.65 + Vector3(0, 0.1, 0), mon, 40.0, false],
			["05c_passage", Vector3(2.0, 2.6, 0.45), Vector3(1.0, 0.2, 0.2), 74.0, false],
			["06_barrier", Vector3(-1.4, 1.9, -3.2), Vector3(1.2, 0.8, -0.4), 75.0, false],
			["07_plan", Vector3(0.9, 9.6, -1.5), Vector3(0.9, 0.0, -1.5), 55.0, false],
			["08_front", Vector3(3.2, 2.3, -9.6), Vector3(0.7, 1.5, -4.0), 62.0, true],
			["09_side", Vector3(7.4, 2.6, -7.2), Vector3(4.2, 1.6, -1.2), 62.0, true],
			["11_wall_front", Vector3(0.9, 1.75, -0.9), Vector3(1.0, 1.4, -4.0), 80.0, false],
			["11b_wall_right", Vector3(1.2, 2.0, -2.6), Vector3(4.7, 1.4, -0.6), 75.0, false],
			["11c_wall_rear", Vector3(0.9, 2.1, -2.8), Vector3(1.4, 1.2, 1.0), 80.0, false]]:
		side.fov = v[3]
		var dir: Vector3 = (v[2] as Vector3) - (v[1] as Vector3)
		var up := Vector3.BACK if String(v[0]).begins_with("07") else Vector3.UP
		side.transform = Transform3D(Basis.looking_at(dir, up), v[1])
		Outside.light_front(v[4])
		Shop.light_front(g.shop["node"], v[4])
		side.near = 7.0 if String(v[0]).begins_with("07") else 0.05
		side.current = true
		await wait(0.4)
		await snap(v[0])
	quit()
