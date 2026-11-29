extends SceneTree
## The widened shop: from behind the counter (ahead, right, left), from the customers' side, from above, and from the lane.
## Run windowed: godot --path . -s tests/expansion_shots.gd; shots go to tools/shots/exp_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/exp_%s.png" % n)
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.visits.next_in = -1.0
	for k: String in ["jug", "toy_car", "compass", "lantern", "music_box", "carved_bear"]:   ## something on the shelves
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(k, g.rng, 0.0)
		g._place_item()
		g._buy(20)
		await wait(0.2)
	g.state = "idle"
	g.visits.next_in = -1.0
	await wait(1.0)
	g.ui.visible = false
	for v: Array in [["a_ahead", 0.0, 0.0], ["b_right", -0.85, -0.15], ["c_far_right", -1.35, -0.25], ["d_left", 1.0, -0.15]]:
		g.talk_focus = false
		g.look_yaw = v[1]
		g.look_pitch = v[2]
		await wait(1.2)
		await snap(v[0])
	var side := Camera3D.new()
	g.add_child(side)
	for v: Array in [["e_public", Vector3(-1.2, 1.9, -3.4), Vector3(1.4, 0.8, -0.3), 75.0, false],
			["f_above", Vector3(0.9, 9.5, -1.4), Vector3(0.9, 0.0, -1.5), 55.0, false],
			["g_outside", Vector3(5.5, 3.0, -13.5), Vector3(0.9, 1.6, -4.0), 55.0, true],
			["h_outside_side", Vector3(11.5, 3.2, -9.0), Vector3(2.0, 1.8, -2.0), 55.0, true]]:
		side.fov = v[3]
		var dir: Vector3 = (v[2] as Vector3) - (v[1] as Vector3)
		side.transform = Transform3D(Basis.looking_at(dir, Vector3.BACK if v[0] == "f_above" else Vector3.UP), v[1])
		Outside.light_front(v[4])
		Shop.light_front(g.shop["node"], v[4])
		side.near = 6.9 if v[0] == "f_above" else 0.05       ## from above: cut away the roof and ceiling
		side.current = true
		await wait(0.4)
		await snap(v[0])
	quit()
