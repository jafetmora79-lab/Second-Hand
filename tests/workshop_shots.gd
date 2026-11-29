extends SceneTree
## The workstation on screen: the walk over from the counter, the bench's choices, pieces being worked, the way back.
## Run windowed: godot --path . -s tests/workshop_shots.gd; shots go to tools/shots/work_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/work_%s.png" % n)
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
	var kinds := ["music_box", "lantern", "jug", "camera", "carved_bear"]
	for k: String in kinds:
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(k, g.rng, 0.0)
		g._place_item()
		g._buy(20)
		await wait(0.2)
	g.state = "idle"
	g.talk_focus = false
	g.visits.next_in = -1.0
	await wait(1.0)
	g.ui.hide_speech()
	g.ui.hide_actions()
	g._aim_at(g.BENCH_SPOT)
	await wait(0.2)
	await snap("a_walking")
	await wait(1.8)
	await snap("b_choices")
	for i in g.stock.size():
		var st: Dictionary = g.stock[i]
		g.start_restore(st)
		await wait(2.5)
		g.bench_mouse = g.cam.unproject_position((st["node"] as Node3D).global_position)
		g._scrubbing = true
		await wait(0.4)
		await snap("c_%s" % st["item"]["kind"])
		g._scrubbing = false
		g.stop_restore()
		await wait(0.8)
	g._aim_at(Vector3.ZERO)
	await wait(2.0)
	await snap("d_back")
	var side := Camera3D.new()
	side.fov = 60.0
	g.add_child(side)
	var eye := Vector3(1.9, 1.9, -0.25)
	side.transform = Transform3D(Basis.looking_at(Vector3(4.2, 0.85, 0.3) - eye), eye)
	side.current = true
	g.ui.visible = false
	await wait(0.5)
	await snap("e_bench")
	quit()
