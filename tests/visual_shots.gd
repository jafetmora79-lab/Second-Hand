extends SceneTree
## The 5.6 look: the cabinet glass, the workstation, the tools close up, and tools at work (the tweezers open and shut).
## Run windowed: godot --path . -s tests/visual_shots.gd; shots go to tools/shots/v_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/v_%s.png" % n)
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
	var side := Camera3D.new()
	g.add_child(side)
	g.ui.visible = false
	var shoot := func(name: String, eye: Vector3, at: Vector3, fov: float) -> void:
		side.fov = fov
		side.near = 0.02
		side.transform = Transform3D(Basis.looking_at(at - eye), eye)
		side.current = true
		await wait(0.4)
		await snap(name)
	await shoot.call("1_cabinet", Vector3(2.5, 1.55, -2.0), Vector3(3.6, 1.15, -3.65), 55.0)
	await shoot.call("1b_cabinet_left", Vector3(-1.0, 1.5, -2.6), Vector3(-2.5, 1.15, -2.0), 55.0)
	await shoot.call("2_workstation", Vector3(2.75, 1.85, 0.5), Vector3(4.3, 1.1, 0.15), 66.0)
	await shoot.call("3_tools", Vector3(3.66, 1.35, 0.56), Vector3(4.04, 1.0, 0.56), 42.0)
	await shoot.call("3b_board", Vector3(3.8, 1.5, 0.25), Vector3(4.65, 1.36, 0.25), 55.0)
	g.cam.current = true
	g.ui.visible = true
	g.to_bench()
	await wait(2.2)
	await snap("2b_bench_view")
	var work: Dictionary = {}
	for st: Dictionary in g.stock:
		if st["item"]["kind"] == "music_box":
			work = st
	g.start_restore(work)
	await wait(2.2)
	var mid: Vector2 = g.cam.unproject_position((work["node"] as Node3D).global_position)
	for k: String in ["soft_brush", "cloth", "screwdriver", "tweezers", "oiler", "rust_brush"]:
		g.select_tool(k)
		g.bench_mouse = mid
		await wait(1.2)
		if k == "tweezers":
			await snap("5_tweezers_open")
		g._scrubbing = true
		for i in 24:
			g.bench_mouse = mid + Vector2(-20 + 4 * (i % 10), 6)
			g._stroke_t = 0.12
			await process_frame
		g.ui._toast_t = 0.0
		await wait(0.5)
		g._scrubbing = true
		await snap("4_%s" % k)
		if k == "tweezers":
			var bt: BenchTools = g.bench_tools
			var tip := bt.tip_world
			var eye: Vector3 = tip + (g.cam.global_position - tip).normalized() * 0.2
			await shoot.call("5_tweezers_shut", eye, tip, 40.0)
			g.cam.current = true
		g._scrubbing = false
		await wait(0.3)
	quit()
