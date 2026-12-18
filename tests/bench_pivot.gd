extends SceneTree
## Verifies that turning antiques on the bench keeps the body above the same spot.
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
	print("ok   " if condition else "FAIL ", message)

func run() -> void:
	var game: Node3D = load("res://main.tscn").instantiate()
	game.cinematics = false
	root.add_child(game)
	game.skip_tips()
	game.visits.next_in = -1.0
	game.craft.delivered = ["cleaning"]
	game._equip()
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	var kinds := ["music_box", "compass", "pocket_watch", "toy_car", "camera", "canteen"]
	for kind: String in kinds:
		var item := Items.make(kind, dice, 0.0, 0)
		var node := Models.build(item)
		Mechanism.attach(node, item)
		if kind == "music_box":
			var living := node.get_node("Living") as Living
			for part: Dictionary in living.parts:
				if part["type"] == "hinge":
					var collider: CollisionShape3D = part["shape"]
					check(collider != null and collider.transform.is_equal_approx(Models._rel(node, part["node"])),
						"the lid collider follows the music box when it is snapped shut")
		Dirt.prepare(node)
		game.add_child(node)
		var slot: Vector3 = game._free_slot()
		var home: Transform3D = game._seat(node, slot)
		node.global_transform = home
		var stock := {"item": item, "node": node, "slot": slot, "paid": 40, "record": {}}
		game.stock.append(stock)
		game.start_restore(stock)
		await create_timer(game.TO_BENCH_SECS + 0.15).timeout
		check(game._bench_ready, kind + " finished the trip to the mat")
		if not game.restoring:
			check(false, kind + " reaches the workbench")
			continue
		var center := Models.turn_center(node)
		if kind in kinds.slice(0, 4):
			var body := node.find_child("Body", true, false) as MeshInstance3D
			check(body != null and center.is_equal_approx(Models._rel(node, body) * body.get_aabb().get_center()), kind + " uses its fixed body")
		var anchor := node.to_global(center)
		var mat: Vector3 = game.BENCH_SPOT
		check(Vector2(anchor.x - mat.x, anchor.z - mat.z).length() < 0.002, kind + " starts centered on the mat")
		var living := node.get_node_or_null("Living") as Living
		if living != null and living.has_hinges():
			living.toggle()
		game.bench_q = Quaternion(Vector3(1, 1, 0).normalized(), 1.7) * game.bench_q
		await create_timer(0.6).timeout
		var turned := node.to_global(center)
		check(Vector2(turned.x - anchor.x, turned.z - anchor.z).length() < 0.002, kind + " turns in place")
		await check_tools(game, node, kind)
		game.stop_restore()
		game._settle_return()
		check(node.global_transform.is_equal_approx(game._seat(node, slot)), kind + " returns to its shelf")
		game.stock.clear()
		node.queue_free()
		await process_frame
	print("RESULT: bench_pivot, %d failures" % failures)
	quit(1 if failures else 0)


func check_tools(game: Node3D, node: Node3D, kind: String) -> void:
	var center: Vector2 = game.cam.unproject_position(node.to_global(Models.turn_center(node)))
	for offset: Vector2 in [Vector2.ZERO, Vector2(0, -12), Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12)]:
		game.bench_mouse = center + offset
		var hit: Dictionary = game._tool_aim()
		if hit.get("hit", false):
			break
	var aim: Dictionary = game._tool_aim()
	check(aim.get("hit", false), kind + " has an aimable surface after rotation")
	if not aim.get("hit", false):
		return
	var tools: BenchTools = game.bench_tools
	for id: String in ["soft_brush", "cloth"]:
		game.select_tool(id)
		for pressing: bool in [false, true]:
			aim["press"] = pressing
			aim["moving"] = pressing
			for frame in 3:
				tools.update(0.5, aim)
			var tip: Vector3 = aim["pos"]
			var normal: Vector3 = aim["normal"]
			var min_height := INF
			var model: Node3D = tools.models[id]
			for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				for vertex: Vector3 in mesh.mesh.get_faces():
					min_height = minf(min_height, normal.dot(mesh.to_global(vertex) - tip))
			check(min_height >= -0.0001, "%s %s stays outside the surface (%s)" % [kind, id, "pressed" if pressing else "hover"])
