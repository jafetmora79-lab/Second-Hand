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
	g.queue = [{"type": "seller", "id": "trapper", "legit": true, "tutorial": false}, {"type": "buyer", "id": "decorator"}]
	await secs(1.0)
	mark("start")
	var only := OS.get_cmdline_user_args().has("benchonly")
	if only:
		g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
		g.item = Items.make("music_box", g.rng, 0.0, 0)
		g.item["seller"] = "trapper"
		g._place_item()
		g._buy(50)
		g.queue = [{"type": "buyer", "id": "decorator"}]
		g.visits.next_in = -1.0
		await secs(2.0)
		await bench_part()
		quit()
		return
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
	# --- the haggle
	g.start_haggle()
	await secs(2.5)
	await snap("6_haggle")
	mark("haggle")
	g.make_offer(int(g.ask * 0.6))
	await secs(4.0)
	await snap("7_counter")
	if g.state == "haggle":
		g.make_offer(int(g.ask * 0.8))
		await secs(4.0)
	if g.state == "haggle" or g.state == "talk" or g.state == "inspect":
		g.accept_ask()
	await secs(3.0)
	await snap("8_bought")
	mark("haggle_end")
	print("STATE ", g.state, " stock ", g.stock.size(), " money ", g.money)
	Engine.time_scale = 8.0
	await until(func() -> bool: return g.state == "idle", 1200)
	Engine.time_scale = 1.0
	await bench_part()
	quit()

func bench_part() -> void:
	g.visits.next_in = -1.0
	g.craft.delivered = ["cleaning"]
	g.craft.legacy = false
	g.tools_owned = g.craft.tools()
	g.to_bench()
	await secs(2.0)
	mark("bench")
	await snap("9_bench")
	var st: Dictionary = g.stock[-1]
	g.start_restore(st)
	await secs(2.5)
	await snap("10_bench_item")
	g.select_tool("soft_brush")
	await secs(1.5)
	var n: Node3D = st["node"]
	var box: Rect2 = g.screen_rect_of(n)
	var pass_i := 0
	while Condition.amount(st["item"], "dirt") > g.CLEAN_ENOUGH and pass_i < 12:
		var y := box.position.y + 10.0
		var down := true
		while y < box.end.y:
			var xs := [box.position.x, box.end.x] if down else [box.end.x, box.position.x]
			for k in 10:
				var x := lerpf(float(xs[0]), float(xs[1]), float(k) / 9.0)
				g.bench_mouse = Vector2(x, y)
				g._scrub(Vector2(40, 0), g.bench_mouse)
				await process_frame
			y += 26.0
			down = not down
		pass_i += 1
		if pass_i == 2:
			await snap("11_scrub")
	await secs(1.0)
	await snap("12_clean")
	mark("bench_end")
	g.stop_restore()
	await secs(2.0)
	g.to_counter()
	await secs(2.5)
	mark("shelf")
	g.set_hours("closed")
	await secs(3.0)
	g.finish_day()
	await secs(1.0)
	mark("closing")
	await snap("13_closing")
	await secs(5.0)
	mark("end")
	print("STATE ", g.state, " dirt ", Condition.amount(st["item"], "dirt"))

