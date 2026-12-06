extends SceneTree
## Showcase footage of the repair (not the cleaning) of a piece, step by step, on the real bench. Waits are counted in frames so the
## film's clock is the game's (run with --write-movie and --fixed-fps).  Args: car | watch   (and "quick" for a short test)
##   xvfb-run -a godot --path . --resolution 1920x1080 --write-movie /tmp/x.avi --fixed-fps 60 -s tests/repair_video.gd -- watch
var g: Node3D
var quick := false
func _initialize() -> void:
	Mechanism.all_needs = true
	call_deferred("run")
func fr(n: int) -> void:
	for i in n:
		await process_frame
func secs(t: float) -> void:
	await fr(int(t * 60.0))
func mark(s: String) -> void:
	print("MARK %s %d" % [s, Engine.get_frames_drawn()])
func face(st: Dictionary, local_dir: Vector3, about := Vector3.INF) -> void:
	var n: Node3D = st["node"]
	g.bench_q = Quaternion(local_dir.normalized(), (g.cam.global_position - (n.global_position if about == Vector3.INF else about)).normalized())
	await fr(70)
func _sees(st: Dictionary, mech: Mechanism, tn: String) -> bool:
	var tw: Array = mech.target_world(tn)
	var sp: Vector2 = g.cam.unproject_position(tw[0])
	var from: Vector3 = g.cam.project_ray_origin(sp)
	var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + g.cam.project_ray_normal(sp) * 3.0))
	return not hit.is_empty() and hit.get("collider") == (st["node"] as Node3D).get_node("Hit") and (hit["position"] as Vector3).distance_to(tw[0]) < float(tw[1])
func reach(st: Dictionary, mech: Mechanism, tn: String) -> void:
	await face(st, mech.view_of(tn))
	if not _sees(st, mech, tn):
		await face(st, mech.view_of(tn), mech.target_world(tn)[0])
func hold_on(mech: Mechanism, tn: String, t: float) -> void:
	g.bench_mouse = g.cam.unproject_position(mech.target_world(tn)[0])
	await fr(12)
	var hand: bool = g.tool_down
	g._hand_down = hand
	g._scrubbing = not hand
	await secs(t)
	g._scrubbing = false
	g._hand_down = false
	await fr(10)
func take(tool: String) -> void:
	if tool == "":
		g.put_tool_down()
	else:
		g.select_tool(tool)
	await secs(1.2)
func do_step(st: Dictionary) -> void:
	var it: Dictionary = st["item"]
	var mech := Mechanism.of(st["node"])
	var s := Mechanism.next_step(it)
	print("STEP ", s["id"])
	match String(s["kind"]):
		"tool":
			await take(s["tool"])
			var guard := 0
			while not Mechanism.done(it, s["id"]) and guard < 6:
				guard += 1
				var tn: String = mech.step_targets()[0]
				await reach(st, mech, tn)
				await hold_on(mech, tn, float(s["hold"]) + 0.25)
		"brush":
			await take(s["tool"])
			await reach(st, mech, String(s["target"]))
			var c0: Vector2 = g.cam.unproject_position(mech.target_world(s["target"])[0])
			g._scrubbing = true
			var i := 0
			while not Mechanism.done(it, s["id"]) and i < 900:
				i += 1
				var d := Vector2(cos(i * 0.12), sin(i * 0.21)) * 25.0
				g.bench_mouse = c0 + d
				g._scrub(Vector2(4, 0), c0 + d)
				await process_frame
			g._scrubbing = false
		"button":
			g.put_tool_down()
			await secs(0.6)
			mech.press()
			await secs(1.6)
			var n := 0
			while not Mechanism.done(it, s["id"]) and n < 400:
				n += 1
				await process_frame
		"test":
			await secs(1.0)
	await secs(0.7)
func run() -> void:
	var what := "watch"
	for a in OS.get_cmdline_user_args():
		if a in ["car", "watch"]:
			what = a
		if a == "quick":
			quick = true
	DirAccess.remove_absolute("user://week.save")
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 31
	root.add_child(g)
	await fr(30)
	g.skip_tutorial()
	g.hints["off"] = true
	g.queue.clear()
	g.state = "idle"
	g.visits.next_in = 99999.0
	g.equip_all()
	g.tools_owned = ["soft_brush", "cloth", "screwdriver", "rust_brush", "tweezers", "oiler", "adhesive", "pliers", "case_opener"]
	g.bench_tools.set_owned(g.tools_owned)
	g.money = 2000
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	var kind := "pocket_watch" if what == "watch" else "toy_car"
	g.item = Items.make(kind, g.rng, 0.0, 0)
	while kind == "toy_car" and not Mechanism.spring_broken(g.item):
		g.item = Items.make(kind, g.rng, 0.0, 0)
	g.item["seller"] = "drifter"
	g._place_item()
	g._buy(50)
	await fr(10)
	g.to_bench()
	await secs(2.0)
	var st: Dictionary = g.stock[-1]
	g.start_restore(st)
	await secs(2.0)
	for d: Dirt in Dirt.all(st["node"], st["item"]):          ## (the cleaning isn't filmed: the piece is as the brush leaves it)
		d.set_all(0.0)
		st["item"][Condition.KEYS[d.layer][0]] = 0.0
	g._rubbed = true
	await secs(1.5)
	mark("start")
	var guard := 0
	while not Mechanism.next_step(st["item"]).is_empty() and guard < 12 and not Mechanism.fixed(st["item"]):
		guard += 1
		var kind2 := String(Mechanism.next_step(st["item"]).get("kind", ""))
		if kind2 == "clean":
			await secs(0.5)
			continue
		await do_step(st)
		if quick and guard >= 1:
			break
	await secs(2.0)
	mark("end")
	print("DONE fixed=", Mechanism.fixed(st["item"]))
	quit()
