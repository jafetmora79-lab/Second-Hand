extends SceneTree
## Each mechanical piece opened up on the bench, as a player sees it (build/mech/<kind>.png). Windowed, one piece per run:
##   NO_CAPTURE=1 godot --path . -s tools/render_bench_open.gd -- music_box
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/mech")
	var kind := String(OS.get_cmdline_user_args()[0])
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.skip_tutorial()
	g.hints["off"] = true
	g.lessons.append("bench")
	g.queue = [{"type": "buyer", "id": "decorator"}]
	g.money = 99999
	g.equip_all()
	g.craft.seen = BenchTools.KINDS.duplicate()
	g.bench_lamp = true
	Shop.set_work_lamp(g.shop["node"], true)
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	g.item = Items.make(kind, g.rng, 0.0)
	g.item["needs"] = ["*"]
	g._place_item()
	g._buy(0)
	await wait(0.3)
	g.state = "idle"
	g.figure = null
	g.to_bench()
	await wait(1.2)
	var st: Dictionary = g.stock[-1]
	var it: Dictionary = st["item"]
	g.start_restore(st)
	await wait(1.5)
	g.ui.visible = false
	var mech := Mechanism.of(st["node"])
	for d: Dirt in Dirt.all(st["node"], it):
		d.set_all(0.0)
		it[Condition.KEYS[d.layer][0]] = 0.0
	it["grime"] = 0.0
	g._rubbed = true
	await wait(0.8)
	var upto := {"music_box": "lid", "pocket_watch": "open", "compass": "pin_in", "toy_car": "plate", "lantern": "tilt", "candlestick_phone": "listen", "camera": "light_check",
		"snow_globe": "stopper", "jug": "uncork"}
	var target := String(upto.get(kind, ""))
	var guard := 0
	while target != "" and not Mechanism.done(it, target) and guard < 30:
		guard += 1
		var s := Mechanism.next_step(it)
		if s.is_empty():
			break
		if s["id"] == "open":
			mech.set_back(true)
		mech._complete(s)
		await wait(0.3)
	await wait(1.8)
	var view := {"music_box": "comb", "pocket_watch": "jewel0", "compass": "hinge", "toy_car": "spring", "lantern": "wick", "candlestick_phone": "cord_ear", "camera": "rail0",
		"snow_globe": "stopper", "jug": "cork"}
	var tn := String(view.get(kind, ""))
	if tn != "" and mech != null and mech.targets.has(tn):
		g.bench_q = Quaternion(mech.view_of(tn).normalized(), (g.cam.global_position - (st["node"] as Node3D).global_position).normalized())
	await wait(1.5)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("res://build/mech/%s.png" % kind)
	var box: Rect2 = g.screen_rect_of(st["node"])
	var c := box.get_center()
	img.get_region(Rect2i(Vector2i(c) - Vector2i(260, 200), Vector2i(520, 400)).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))).save_png("res://build/mech/%s_crop.png" % kind)
	quit()
