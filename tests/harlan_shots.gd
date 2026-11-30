extends SceneTree
## Pictures of the opening and the Harlan affair for checking by eye (windowed): tools/shots/harlan_*.png
## godot --resolution 1280x720 --path . -s tests/harlan_shots.gd
var g: Node3D
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func until(f: Callable, secs: float = 40.0) -> void:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end and not f.call():
		await process_frame
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/harlan_%s.png" % n)
	print("shot ", n)
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/shots"))
	DirAccess.remove_absolute("user://week.save")
	DirAccess.remove_absolute("user://settings.cfg")
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.seed_override = 21
	root.add_child(g)
	await wait(1.0)
	g.menus.close()
	g.menu_new()
	await wait(0.3)
	for at: float in [3.5, 6.0, 9.0, 12.5, 15.5, 20.5, 23.0, 26.0, 28.5]:
		g.intro.t = at
		await wait(0.15)
		await shot("intro_%02d" % int(at))
	g.intro.finish()
	await wait(0.8)
	await shot("after_intro")
	g.visits.scale = 0.1
	await until(func() -> bool: return g.state == "at_door")
	g.buzz_in()
	await until(func() -> bool: return g.state == "talk")
	await wait(1.2)
	await shot("amos_box")
	g.start_inspect()
	await wait(0.8)
	g.want_q = Quaternion(Vector3.UP, PI) * g.rest_q
	g.zoom = 0.45
	await wait(1.0)
	await shot("box_back")
	g.item["found"].append("dedication")
	g.ui.refresh_inspect(g.item)
	await wait(0.4)
	await shot("box_found")
	g.accept_ask()
	await until(func() -> bool: return g.state == "idle")
	g.skip_tips()
	# the story callers
	for who: Array in [["sheriff", "reed_intro", 3], ["mercer", "mercer_first", 12], ["mercer", "mercer_final", 19]]:
		g.day = who[2]
		g.queue = [{"type": "story", "id": who[0], "enc": who[1]}]
		g.visits.hours = "open"
		g._next_visitor()
		await until(func() -> bool: return g.state == "at_door")
		await wait(1.0)
		if who[1] != "mercer_final":
			await shot(who[1] + "_door")
		g.buzz_in()
		await until(func() -> bool: return g.state == "story")
		await wait(1.5)
		await shot(who[1])
		g.story_answer("refuse" if who[1] == "mercer_final" else (g.story.open(who[1], who[2])["choices"] as Array)[0]["id"])
		await until(func() -> bool: return g.state == "idle")
	g.ui.show_post(["paper_estate"])
	await wait(0.4)
	await shot("paper")
	g.ui.show_post(["letter_mercer"])
	await wait(0.4)
	await shot("letter")
	g.ui._post.queue_free()
	g.ui._post = null
	for s: String in ["watch_serial", "camera_photo", "clock_receipt"]:
		g.story.gain(s)
	g.ui.toggle_ledger()
	g.ui._ledger_tab = "case"
	g.ui._fill_ledger()
	await wait(0.4)
	await shot("ledger_case")
	g.ui.toggle_ledger()
	g.hints = {"off": false, "seen": []}
	await wait(0.4)
	await shot("hint")
	g.day = 21
	g.queue = []
	g.visits.hours = "closed"
	g.finish_day()
	await wait(6.0)
	await shot("ending")
	# the details on the other pieces
	for id: String in ["watch", "camera", "compass", "clock"]:
		await show_piece(id)
	DirAccess.remove_absolute("user://week.save")
	DirAccess.remove_absolute("user://settings.cfg")
	quit()

func show_piece(id: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 480)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.18, 0.16)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 0.95, 0.88)
	env.environment.ambient_light_energy = 0.7
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	var s := Story.new()
	var it := s.make_item(id, RandomNumberGenerator.new())
	var node := Models.build(it)
	vp.add_child(node)
	var c: Dictionary = (it["clues"] as Array).filter(func(x: Dictionary) -> bool: return x.has("story"))[0]
	var n: Vector3 = c.get("normal", Vector3(0, 0, 1))
	var eye := (n + Vector3(0.25, 0.3, 0.25)).normalized() * 0.65
	cam.look_at_from_position(eye, Vector3.ZERO, Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD)
	await wait(0.5)
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://tools/shots/harlan_piece_%s.png" % id)
	vp.queue_free()
