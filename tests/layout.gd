extends SceneTree
## The shop's layout, measured: callers stay on their side of the security line; the way on foot to the bench is clear of everything;
## the passage is wide enough; the bench, the shelves and their stock are where they belong; the bench is only walked to when asked.
## Run: godot --headless -s tests/layout.gd
var fails := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1

func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame

func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 5
	root.add_child(g)
	await wait(0.3)
	g.skip_tutorial()
	g.visits.next_in = -1.0
	g.queue.clear()
	g.state = "idle"
	var shop: Node3D = g.shop["node"]
	# ---- callers: every stretch of their walk stays on the customers' side (a straight stretch is as near as its nearer end)
	var route: Array = [g.PORCH, g.INSIDE] + g.ROUTE_IN + [Shop.CUSTOMER_SPOT] + g.ROUTE_OUT
	var nearest := -INF
	for p: Vector3 in route:
		nearest = maxf(nearest, p.z)
	check(nearest < Shop.BARRIER_Z - 0.6, "callers come no nearer than z %.2f; the security line is at %.2f" % [nearest, Shop.BARRIER_Z])
	# ---- the way to the bench: no part of anything within a shoulder's room of it, and the right arm really is cut short
	var pts: Array = []
	for i in 61:
		pts.append(g._walk_point(i / 60.0))
	var clear := INF
	var arm_end := -INF
	for n in shop.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var xf := mi.global_transform
		var box := xf * mi.get_aabb()
		if box.end.x < -0.3 or box.position.x > 3.4 or box.end.z < -0.1 or box.position.z > 0.95 or box.position.y > 1.75 or box.end.y < 0.08:
			continue
		for s in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var w := xf * v
				if w.y < 0.08 or w.y > 1.75:
					continue
				if w.x > 0.82 and w.x < 1.5 and w.z < 0.87 and w.z > -0.42:
					arm_end = maxf(arm_end, w.z)
				if w.z < 0.87:                                    ## (the wall behind you is checked by the passage's width)
					for p: Vector3 in pts:
						clear = minf(clear, Vector2(w.x - p.x, w.z - p.z).length())
	check(clear > 0.24, "the walk to the bench keeps %.2f m from everything" % clear)
	var passage := (1.0 - LogWall.HALF_D) - arm_end
	check(passage >= 0.75, "the way past the right arm is %.2f m wide (the arm ends at z %.2f)" % [passage, arm_end])
	var along_z := true
	for p: Vector3 in pts:
		along_z = along_z and p.z > Shop.BARRIER_Z + 0.4 and p.z < 1.0 - LogWall.HALF_D - 0.3 and absf(p.y - g.SHOP_EYE.y) < 0.01
	check(along_z, "...at eye height, on your side all the way")
	# ---- furniture
	var b := Shop.WORK_BENCH
	check(b.end.x <= Shop.ROOM_R - LogWall.HALF_D + 0.005 and b.end.x > Shop.ROOM_R - LogWall.HALF_D - 0.05, "the bench stands against the right wall (%.3f)" % b.end.x)
	check(b.position.y >= Shop.BARRIER_Z + 0.11 and b.end.y <= 1.0 - LogWall.HALF_D + 0.005, "...between the security line and the wall behind you")
	check((g.shelf_slots as Array).size() == 24, "24 shelf places")
	var inside := true
	for s: Vector3 in g.shelf_slots:
		inside = inside and s.x > Shop.ROOM_L + LogWall.HALF_D and s.x < Shop.ROOM_R - LogWall.HALF_D and s.z > -3.9 and s.z < Shop.BARRIER_Z - 0.5
	check(inside, "every shelf place is inside the room, in its cabinet")
	check(Shop.FRONT_WINDOW.end.x < Shop.SHELF_FRONT.x - 0.82, "the front cabinet stands clear of the window")
	# ---- the bench is walked to only when asked
	g._aim_at(g.BENCH_SPOT)
	await wait(1.5)
	check(not g.at_bench and g.cam.position.distance_to(g.SHOP_EYE) < 0.05, "looking right moves you nowhere")
	check(g.looking_at_bench() and not g.ui._bench_prompt.visible, "...the dot names it, and no button (the mouse is on the view)")
	g._cursor_key = true                                    ## Tab: the cursor, and the buttons with it
	await wait(0.4)
	check(g.looking_at_bench() and g.ui._bench_prompt.visible, "...with the cursor free it offers the walk")
	g.to_bench()
	await wait(2.5)
	check(g.at_bench and g.walk_t >= 1.0 and g.cam.position.distance_to(Shop.WORK_EYE) < 0.25 and g.ui.actions_owner == "bench", "E takes you to the bench, and its choices come up")
	g._look(0.4, 0.0)
	check(g.at_bench and absf(g.bench_yaw - 0.4) < 0.01, "looking about there keeps you there")
	g.to_counter()
	await wait(2.5)
	check(not g.at_bench and g.walk_t <= 0.0 and g.cam.position.distance_to(g.SHOP_EYE) < 0.05, "Q brings you back to the till")
	# ---- a caller while you're at the bench: you stay until you answer, then you're back at the till
	g.to_bench()
	await wait(2.0)
	g.queue = [{"type": "seller", "id": "widow"}, {"type": "seller", "id": "kid"}]
	g._next_visitor()
	Engine.time_scale = 4.0
	var end := Time.get_ticks_msec() + 20000
	while g.state != "at_door" and Time.get_ticks_msec() < end:
		await process_frame
	Engine.time_scale = 1.0
	await wait(0.3)
	check(g.at_bench and not g.door_engaged, "a ring leaves you at the bench")
	g.answer_door()
	await wait(2.5)
	check(not g.at_bench and g.at_monitor and g.walk_t <= 0.0, "answering walks you back to the monitor")
	g.to_bench()
	check(not g.at_bench, "no leaving for the bench with the door in hand")
	print("RESULT: layout, %d failures" % fails)
	quit(1 if fails > 0 else 0)
