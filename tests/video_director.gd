extends SceneTree
## Director for the gameplay video: plays the real game, calling its own functions, and prints frame markers ("MARK name frame") so the
## kept stretches can be cut after. Run under xvfb with --write-movie.  Arg: preview  (low-res stills of each beat)
var g: Node3D
var preview := false
func _initialize() -> void:
	call_deferred("run")
func fr(n: int) -> void:
	for i in n:
		await process_frame
func secs(t: float) -> void:
	await fr(int(t * 30.0))
func mark(name_: String) -> void:
	print("MARK %s %d" % [name_, Engine.get_frames_drawn()])
func snap(n: String) -> void:
	if preview:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/vid/p_%s.png" % n)
func until(cond: Callable, max_frames := 4000) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await process_frame
		n += 1
func run() -> void:
	preview = OS.get_cmdline_user_args().has("preview")
	DirAccess.remove_absolute("user://week.save")
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await secs(2.0)
	g.skip_tutorial()
	g.hints["off"] = true
	g.queue.clear()
	g.state = "idle"
	g.visits.next_in = 99999.0
	g.queue = [{"type": "seller", "id": "trapper", "legit": true, "tutorial": false}]
	await secs(1.0)
	mark("start")
	await snap("0_shop")
	# --- the door
	Engine.time_scale = 6.0
	g._next_visitor()
	await until(func() -> bool: return g.state == "at_door")
	Engine.time_scale = 1.0
	await secs(1.0)
	mark("door")
	g.answer_door()
	await secs(3.0)
	await snap("1_door")
	mark("door_end")
	g.buzz_in()
	await until(func() -> bool: return g.state == "talk", 1500)
	await secs(1.0)
	mark("talk")
	await secs(5.0)
	await snap("2_talk")
	mark("talk_end")
	g.start_inspect()
	await secs(2.0)
	mark("inspect")
	for k in 4:
		g.want_q = Quaternion(Vector3.UP, 0.9 * float(k + 1)) * g.rest_q
		await secs(1.2)
	await snap("3_inspect")
	g.toggle_lens()
	await secs(2.0)
	await snap("4_lens")
	g.toggle_lens()
	g.set_eye(true)
	await secs(3.0)
	await snap("5_eye")
	g.set_eye(false)
	mark("inspect_end")
	print("STATE ", g.state, " ask ", g.ask)
	quit()
