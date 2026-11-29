extends SceneTree
## The shots from the lane with each kind of visitor, and the raven in flight close up at several points of its wing beat.
## Run windowed: godot --path . -s tests/forest_shots.gd; shots go to tools/shots/forest_*.png and raven_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/%s.png" % n)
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
	var out: Node3D = g.get_node("Outside")
	var cam := Camera3D.new()
	cam.far = 1000.0
	g.add_child(cam)
	Outside.light_front(true)
	Shop.light_front(g.shop["node"], true)
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for c: Array in [["deer", 2], ["rabbit", 2], ["raven", 1]]:
		Outside.cast_pan(out, dice, c[0], c[1])
		await wait(2.0)
		for v: Array in [["far", g.SHOT_FAR[0], g.SHOT_FAR[1]],
				["mid", (g.SHOT_FAR[0] as Vector3).lerp(g.SHOT_NEAR[0], 0.5), (g.SHOT_FAR[1] as Vector3).lerp(g.SHOT_NEAR[1], 0.5)]]:
			cam.fov = 50.0
			cam.transform = Transform3D(Basis.looking_at((v[2] as Vector3) - (v[1] as Vector3)), v[1])
			cam.current = true
			await wait(0.5)
			await snap("forest_%s_%s" % [c[0], v[0]])
	# the raven close up: from ahead, beside and below, through a beat
	Outside.cast_pan(out, dice, "raven", 1)
	var w := get_nodes_in_group("pan_cast")[0] as Node3D
	w.set_process(false)
	w.position = Vector3(-6.0, 5.0, -9.0)
	w.rotation.y = 0.0
	var flight := w.find_child("Flight", true, false) as RavenFlight
	flight.set_process(false)
	var at := w.position + Vector3(0, 0.35, 0)
	for i in 3:
		flight.pose([0.105, 0.0, 0.31][i])
		for v: Array in [["front", Vector3(0.25, 0.15, 1.0)], ["side", Vector3(1.0, 0.1, 0.15)], ["under", Vector3(0.5, -0.6, 0.6)]]:
			var eye: Vector3 = at + (v[1] as Vector3).normalized() * 2.0
			cam.fov = 42.0
			cam.transform = Transform3D(Basis.looking_at(at - eye), eye)
			await wait(0.15)
			await snap("raven_%d_%s" % [i, v[0]])
	quit()
