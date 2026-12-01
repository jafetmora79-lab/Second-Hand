extends SceneTree
## The bench's controls and guidance, headless: a left-drag on the piece works it, a right-drag on it turns it; the guide's buttons turn it;
## "Show me" brings round the place to work; and the guide says what to do next, keeping pace.
## Run: godot --headless -s tests/turning.gd
var fails := 0
var g: Node3D
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
func frames(n: int) -> void:
	for i in n:
		await process_frame
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func buy(kind: String) -> Dictionary:
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	g.item = Items.make(kind, g.rng, 0.0, 0)
	g.item["seller"] = "drifter"
	g._place_item()
	g._buy(50)
	await frames(3)
	return g.stock[-1]
func button(at: Vector2, down: bool, which: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = which
	e.pressed = down
	e.position = at
	g._unhandled_input(e)
func drag(from: Vector2, by: Vector2, which: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	button(from, true, which)
	var at := from
	for i in 8:
		var e := InputEventMouseMotion.new()
		at += by / 8.0
		e.position = at
		e.relative = by / 8.0
		e.button_mask = MOUSE_BUTTON_MASK_RIGHT if which == MOUSE_BUTTON_RIGHT else MOUSE_BUTTON_MASK_LEFT
		g._unhandled_input(e)
		await process_frame
	button(at, false, which)
	await frames(3)
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 31
	root.add_child(g)
	await frames(5)
	g.skip_tutorial()
	g.craft.delivered = ["cleaning", "mechanical"]
	g._equip()
	g.queue.clear()
	g.state = "idle"
	var st: Dictionary = await buy("toy_car")
	var it: Dictionary = st["item"]
	var n: Node3D = st["node"]
	g.start_restore(st)
	await wait(1.2)
	var mid: Vector2 = g.cam.unproject_position(n.global_position)
	check(g._on_piece(mid), "the middle of the piece counts as on it")
	var beside := mid + Vector2(-330, -60)
	check(not g._on_piece(beside), "well to the side doesn't")
	var guide: String = g.bench_guide()
	check("rust brush" in guide.to_lower() or "soft brush" in guide.to_lower(), "the guide says what to clean with: %s" % guide)
	# without the rust brush the guide goes on to the dirt
	check("rust_brush" in g.tools_owned or g._cleaning_job(it)[1] == "soft_brush", "with no rust brush yet, the guide starts on what the bench can do")
	var q0: Quaternion = g.bench_q
	var dirt0 := Condition.amount(it, "dirt")
	await drag(beside, Vector2(120, 0), MOUSE_BUTTON_RIGHT)
	check(g.bench_q.angle_to(q0) < 0.001 and is_equal_approx(Condition.amount(it, "dirt"), dirt0), "a drag beside the piece does nothing")
	await drag(mid, Vector2(120, 0), MOUSE_BUTTON_RIGHT)
	check(g.bench_q.angle_to(q0) > 0.5 and is_equal_approx(Condition.amount(it, "dirt"), dirt0), "a right drag on the piece turns it, and cleans nothing")
	check(not g._turning and not g._scrubbing, "letting go ends the drag")
	g.bench_turn("reset")
	await wait(0.4)
	g.select_tool("soft_brush")
	await wait(1.0)
	q0 = g.bench_q
	await drag(g.cam.unproject_position(n.global_position) + Vector2(-30, 0), Vector2(90, 10))
	check(g.bench_q.angle_to(q0) < 0.001 and Condition.amount(it, "dirt") < dirt0, "dragging on the piece cleans it, and doesn't turn it")
	for how in ["left", "right", "up", "down", "flip"]:
		q0 = g.bench_q
		g.bench_turn(how)
		var turned: float = g.bench_q.angle_to(q0)
		check(absf(turned - (PI if how == "flip" else PI * 0.25)) < 0.01, "the %s button turns it (%d degrees)" % [how, roundi(rad_to_deg(turned))])
	g.bench_turn("reset")
	check(g.bench_q.is_equal_approx(g.bench_q0), "Reset lays it as it came")
	# Show me, cleaning: the grimiest side comes round
	var d := Dirt.of(n, it, "dirt")
	g.bench_show()
	var to_eye: Vector3 = (g.cam.global_position - n.global_position).normalized()
	check((g.bench_q * d.worst_side()).angle_to(to_eye) < 0.02, "Show me, cleaning: the grimiest side is turned to you")
	# Show me, repairing: the step's place comes round and can be reached
	for x: Dirt in Dirt.all(n, it):
		x.set_all(0.0)
		it[Condition.KEYS[x.layer][0]] = 0.0
	await wait(0.3)
	var mech := Mechanism.of(n)
	check("Wind it" in g.bench_guide(), "at a button step the guide names the button: %s" % g.bench_guide())
	(it["repair"]["done"] as Array).append("listen")
	await frames(3)
	check("screwdriver" in g.bench_guide() and "pick up" in g.bench_guide(), "at a tool step the guide asks for the tool: %s" % g.bench_guide())
	g.select_tool("screwdriver")
	await wait(1.0)
	check("glowing mark" in g.bench_guide(), "with it in hand, the guide says where and how: %s" % g.bench_guide())
	g.bench_show()
	await wait(0.5)
	var tn: String = mech.step_targets()[0]
	var tw: Array = mech.target_world(tn)
	var sp: Vector2 = g.cam.unproject_position(tw[0])
	var from: Vector3 = g.cam.project_ray_origin(sp)
	var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + g.cam.project_ray_normal(sp) * 3.0))
	check(not hit.is_empty() and (hit["position"] as Vector3).distance_to(tw[0]) < float(tw[1]), "Show me, repairing: the place for the tool is turned to you and in reach")
	g.stop_restore()
	await wait(0.8)
	check(g.ui._guide != null and not g.ui._guide.visible, "off the bench, the guide goes")
	var cp: Dictionary = await buy("compass")
	g.start_restore(cp)
	await wait(1.0)
	var dial: String = g.bench_guide()
	check("Clean the dial" in dial and "soft brush" in dial and not "cloth" in dial, "the compass's dial is the soft brush's work: %s" % dial)
	g.stop_restore()
	await wait(0.8)
	print("RESULT: turning, %d failures" % fails)
	quit(1 if fails > 0 else 0)
