extends SceneTree
## The story characters beside an old hand, standing, walking and talking, at the counter's light: for clipping, feet and eyes.
## Run windowed: godot --path . -s tests/cast_check.gd ; shots go to tools/shots/cast2_*.png.
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/cast2_%s.png" % n)
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.skip_tutorial()
	g.visits.next_in = 999.0
	g.ui.visible = false
	var cam := Camera3D.new()
	cam.fov = 62.0
	g.add_child(cam)
	var ids := ["trapper", "sheriff", "mercer"]
	var figs: Array = []
	for i in 3:
		var info: Dictionary = (People.STORY if People.STORY.has(ids[i]) else People.FOLK)[ids[i]]
		var f := People.figure(info, ids[i])
		g.add_child(f)
		f.position = Vector3(-0.75 + i * 0.75, 0, -2.6)
		figs.append(f)
		var low := INF
		var sk := f.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		People.play(f, "idle")
		await wait(0.3)
		for b in sk.get_bone_count():
			if "Toe" in sk.get_bone_name(b):
				low = minf(low, (sk.global_transform * sk.get_bone_global_pose(b)).origin.y)
		print("CAST %s height %.2f lowest toe bone %.3f clips %s" % [ids[i], info["height"], low, (f.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_list()])
	var shot := func(n: String, eye: Vector3, at: Vector3) -> void:
		cam.transform = Transform3D(Basis.looking_at(at - eye), eye)
		cam.current = true
		await wait(0.2)
		await snap(n)
	for anim: String in ["idle", "walk", "talk"]:
		for f: Node3D in figs:
			People.play(f, anim)
		await wait(0.45)
		await shot.call("%s_front" % anim, Vector3(0, 1.45, -0.85), Vector3(0, 0.9, -2.6))
		if anim == "walk":
			for f: Node3D in figs:
				f.rotation.y = PI * 0.5
			await wait(0.3)
			await shot.call("walk_side_a", Vector3(0, 1.15, -0.95), Vector3(0, 0.7, -2.6))
			await wait(0.27)
			await shot.call("walk_side_b", Vector3(0, 1.15, -0.95), Vector3(0, 0.7, -2.6))
			for f: Node3D in figs:
				f.rotation.y = PI
			await shot.call("walk_back", Vector3(0, 1.45, -0.85), Vector3(0, 0.9, -2.6))
			for f: Node3D in figs:
				f.rotation.y = 0.0
	figs[1].visible = false
	await shot.call("without_sheriff", Vector3(0, 1.45, -0.85), Vector3(0, 0.9, -2.6))
	figs[1].visible = true
	for f: Node3D in figs:
		People.play(f, "idle")
	await wait(0.4)
	for i in [1, 2]:
		var h: float = People.STORY[ids[i]]["height"]
		await shot.call("face_%s" % ids[i], Vector3(figs[i].position.x + 0.12, h * 0.9, -1.75), Vector3(figs[i].position.x, h * 0.87, -2.6))
	quit()
