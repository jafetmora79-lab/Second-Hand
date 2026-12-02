extends SceneTree
## An autoplayer for the bench: one antique at a time is put on the mat and played through as a person would, with the real tools: the
## brush over the dirt, then every repair step with the tool it takes (or the bare hand), the piece turned to face each glowing mark.
## Frames are recorded as it goes: build/play/<kind>/f0000.png ... (tools/play_gifs.py joins them into one GIF a piece).
## Windowed, one piece per run (the safest):   NO_CAPTURE=1 godot --path . -s tests/debug_play.gd -- compass
var g: Node3D
var kind := ""
var recording := false
var frame_n := 0
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func frames(n: int) -> void:
	for i in n:
		await process_frame
func record() -> void:
	while recording:
		await create_timer(0.14, true, false, true).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_viewport().get_texture().get_image()
		img.resize(560, 315, Image.INTERPOLATE_BILINEAR)
		img.save_png("res://build/play/%s/f%04d.png" % [kind, frame_n])
		frame_n += 1
func face(st: Dictionary, local_dir: Vector3) -> void:
	var n: Node3D = st["node"]
	g.bench_q = Quaternion(local_dir.normalized(), (g.cam.global_position - n.global_position).normalized())
	await frames(14)
func reach(st: Dictionary, mech: Mechanism, tn: String) -> void:
	await face(st, mech.view_of(tn))
func hold_on(mech: Mechanism, tn: String, t: float) -> void:
	g.bench_mouse = g.cam.unproject_position(mech.target_world(tn)[0])
	await frames(3)
	var hand: bool = g.tool_down
	g._hand_down = hand
	g._scrubbing = not hand
	await wait(t)
	g._scrubbing = false
	g._hand_down = false
	await frames(3)
func take(tool: String) -> void:
	if tool == "":
		g.put_tool_down()
	else:
		g.select_tool(tool)
	await wait(1.0)
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var spec := String(args[0]) if not args.is_empty() else "music_box"            ## "kind", "kind:variant" (0 genuine, 1-4 copies) or "frontier:<id>" (every fault and mark)
	kind = spec.replace(":", "_")                              ## ("kind:0:all", "kind:0:none", "toy_car:0:broken", "camera:0:holed", "snow_globe:0:leak")
	DirAccess.make_dir_recursive_absolute("res://build/play/%s" % kind)
	g = (load("res://main.tscn") as PackedScene).instantiate()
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
	if spec.begins_with("frontier:"):
		g.item = FrontierItems.make_exact(spec.get_slice(":", 1), ["*"], ["*"], true)
	elif ":" in spec:
		g.item = Items.make(spec.get_slice(":", 0), g.rng, 0.0, int(spec.get_slice(":", 1)))
	else:
		g.item = Items.make(spec, g.rng, 0.0)
	var third := spec.get_slice(":", 2) if spec.count(":") >= 2 else ""
	if third == "none":
		g.item["needs"] = []                                 ## a sound piece: clean and try it, nothing taken apart
	elif third != "":
		g.item["needs"] = ["*"]                              ## everything it can need
		var damage := {"broken": "spring", "holed": "bellows", "leak": "water"}.get(third, "") as String
		if damage != "" and not g.item["clues"].any(func(c: Dictionary) -> bool: return c["id"] == damage):
			for c: Dictionary in Items.kind_info(String(g.item["kind"]))["clues"]:
				if c["id"] == damage:
					g.item["clues"].append(c.duplicate())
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
	Engine.time_scale = 1.6
	recording = true
	record()
	var mech := Mechanism.of(st["node"])
	var log := FileAccess.open("res://build/play/%s/log.txt" % kind, FileAccess.WRITE)
	# the brush over the dirt: a few real strokes, then the rest of the dirt is taken off at once
	await take("soft_brush")
	var n: Node3D = st["node"]
	var d0: Dirt = n.get_meta("dirt") if n.has_meta("dirt") else null
	if d0 != null:
		var box := Rect2(g.cam.unproject_position(n.global_position), Vector2.ZERO)
		for k in 8:
			box = box.expand(g.cam.unproject_position(n.global_transform * (d0.box.position + d0.box.size * Vector3(k & 1, (k >> 1) & 1, (k >> 2) & 1))))
		g._scrubbing = true
		var y := box.position.y + box.size.y * 0.3
		for row in 4:
			var x := box.position.x + box.size.x * 0.25
			while x < box.end.x - box.size.x * 0.25:
				g.bench_mouse = Vector2(x, y)
				g._scrub(Vector2(22, 0), Vector2(x + 11, y))
				x += 22
				await process_frame
			y += box.size.y * 0.12
		g._scrubbing = false
	for d: Dirt in Dirt.all(n, it):
		d.set_all(0.0)
		it[Condition.KEYS[d.layer][0]] = 0.0
	it["grime"] = 0.0
	g._rubbed = true
	await wait(1.2)
	log.store_line("cleaned")
	var guard := 0
	while mech != null and not Mechanism.next_step(it).is_empty() and guard < 40:
		guard += 1
		var s := Mechanism.next_step(it)
		var tool := String(s.get("tool", ""))
		var f0 := frame_n
		var label := "%s  (%s: %s)" % [s["id"], String(s["kind"]), tool if s.has("tool") and tool != "" else ("hand" if s.has("tool") else "card button")]
		match String(s["kind"]):
			"clean":
				for d: Dirt in Dirt.all(n, it):
					d.set_all(0.0)
					it[Condition.KEYS[d.layer][0]] = 0.0
				g._rubbed = true
				await wait(0.5)
			"tool":
				await take(tool)
				var tries := 0
				while not Mechanism.done(it, s["id"]) and tries < 6:
					tries += 1
					var tn: String = mech.step_targets()[0]
					await reach(st, mech, tn)
					await hold_on(mech, tn, float(s["hold"]) + 0.3)
			"brush":
				await take(tool)
				await reach(st, mech, String(s["target"]))
				var c0: Vector2 = g.cam.unproject_position(mech.target_world(s["target"])[0])
				g._scrubbing = true
				var i := 0
				while not Mechanism.done(it, s["id"]) and i < 500:
					i += 1
					var dd := Vector2(cos(i * 0.4), sin(i * 0.7)) * 25.0
					g.bench_mouse = c0 + dd
					g._scrub(Vector2(4, 0), c0 + dd)
					await process_frame
				g._scrubbing = false
			"button":
				g.put_tool_down()
				mech.press()
				await wait(1.6)
				var t1 := Time.get_ticks_msec()
				while not Mechanism.done(it, s["id"]) and Time.get_ticks_msec() - t1 < 3000:
					await process_frame
			"test":
				await face(st, Vector3.UP)
				await wait(0.6)
				g.bench_q = Quaternion((g.cam.global_position - n.global_position).normalized(), PI * 0.7) * g.bench_q
				var t0 := Time.get_ticks_msec()
				while not Mechanism.done(it, s["id"]) and Time.get_ticks_msec() - t0 < 8000:
					await process_frame
			_:
				break
		log.store_line("%s  frames %d-%d  \"%s\"" % [label, f0, frame_n, String(s["text"])])
		if not Mechanism.done(it, s["id"]):
			log.store_line("  ! not done (%s)" % s["id"])
			mech._complete(s)                                ## (carried on so the rest can be seen)
	await wait(1.5)
	log.store_line("repaired: %s" % str(Mechanism.fixed(it)))
	log.close()
	recording = false
	await wait(0.4)
	Engine.time_scale = 1.0
	quit()
