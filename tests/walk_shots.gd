extends SceneTree
## A caller coming and going, and the pieces on the mat: one level floor in and out, clear of the open door's leaf, nothing on the mat
## reaching the counter's rail. Windowed; pictures: tools/shots/walk_*.png.
## godot --audio-driver Dummy --resolution 1280x720 --path . -s tests/walk_shots.gd
var g: Node3D
var cam: Camera3D
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok:
		fails += 1
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func shot(n: String, eye: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(eye, at)
	cam.current = true
	await wait(0.05)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/walk_%s.png" % n)
	g.cam.current = true
## how close the walking caller's body comes to the open leaf (a flat slab from the hinge)
func to_leaf(p: Vector3) -> float:
	var hinge: Node3D = g.shop["door"]
	var a := Vector2(hinge.global_position.x, hinge.global_position.z)
	var tip: Vector3 = hinge.global_transform * Vector3(Shop.DOOR_W, 0, 0)
	return Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, Vector2(tip.x, tip.z)).distance_to(Vector2(p.x, p.z))
## runs until the state is `until`, sampling the caller; returns [closest to the leaf, deepest below the floor]
func follow(until: String, tag: String) -> Array:
	var near := 9.0
	var sunk := 0.0
	var taken := {}
	var end := Time.get_ticks_msec() + 40000
	while g.state != until and Time.get_ticks_msec() < end:
		await RenderingServer.frame_post_draw
		if not is_instance_valid(g.figure):
			continue
		var f: Node3D = g.figure
		if f == null or not is_instance_valid(f):
			continue
		var p := f.position
		if p.z > -4.4 and p.z < -3.0 and p.x < -1.4:
			near = minf(near, to_leaf(p))
		sunk = maxf(sunk, absf(p.y))
		for mark: Array in [["porch", -5.4], ["door", -4.0], ["inside", -3.2]]:
			if not taken.has(mark[0]) and absf(p.z - float(mark[1])) < 0.07 and p.x < -1.7:
				taken[mark[0]] = true
				if mark[0] == "porch":
					await shot(tag + "_porch", Vector3(0.3, 1.2, -7.0), Vector3(-2.2, 0.7, -5.2))
				else:
					await shot(tag + "_" + String(mark[0]), Vector3(-0.5, 2.1, -1.2), Vector3(-2.2, 0.8, -3.6))
	return [near, sunk]
func rail_gap() -> float:
	var back := INF
	for mi in g.item_node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.is_visible_in_tree() and not m.has_meta("clue") and not m.has_meta("marker"):
			back = minf(back, (m.global_transform * m.get_aabb()).position.z)
	return back
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/shots"))
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.seed_override = 21
	g.cinematics = false
	root.add_child(g)
	cam = Camera3D.new()
	cam.fov = 55.0
	root.add_child(cam)
	g.cam.current = true
	await wait(0.5)
	g.skip_tips()
	g.visits.scale = 0.05
	for who: String in ["trapper", "sheriff", "mercer"]:
		if who == "trapper":
			g.queue = [{"type": "seller", "id": who, "legit": true}]
		else:
			g.queue = [{"type": "story", "id": who, "enc": "reed_intro" if who == "sheriff" else "mercer_first"}]
		g.visits.hours = "open"
		g._next_visitor()
		var end := Time.get_ticks_msec() + 30000
		while g.state != "at_door" and Time.get_ticks_msec() < end:
			await process_frame
		await shot(who + "_waiting", Vector3(0.3, 1.2, -7.0), Vector3(-2.2, 0.7, -5.4))
		g.buzz_in()
		var r: Array = await follow("talk" if who == "trapper" else "story", who + "_in")
		check(r[0] > 0.3 and r[1] < 0.06, "%s comes in clear of the door (%.2f m) with feet on the floor (%.2f)" % [who, r[0], r[1]])
		await wait(1.5)
		if who == "trapper":
			for kind: String in Items.KINDS.keys() + Items.STORY_KINDS.keys():
				g.item = Items.make(kind, RandomNumberGenerator.new(), 0.0, 0)
				g._place_item()
				await wait(1.0)
				check(rail_gap() >= g.RAIL_CLEAR - 0.006, "%s on the mat stays off the rail (back at z %.3f, moved %.3f)" % [kind, rail_gap(), g.pivot.position.z - Shop.MAT.z])
				var lv: Living = g._living()
				if lv != null:
					lv.toggle()
					await wait(1.2)
					check(rail_gap() >= g.RAIL_CLEAR - 0.006, "%s with its lid worked, still off the rail (%.3f)" % [kind, rail_gap()])
				if kind == "music_box":
					await shot("box", Vector3(0.75, 1.5, -0.15), Vector3(0.0, 1.12, -0.6))
			g.decline()
		else:
			g.story_answer((g.story.open(g.visitor["enc"], 3)["choices"] as Array)[0]["id"])
		r = await follow("idle", who + "_out")
		check(r[0] > 0.3 and r[1] < 0.06, "%s goes out clear of the door (%.2f m) with feet on the floor (%.2f)" % [who, r[0], r[1]])
	g._door(true)                                           ## the open doorway as you see it from the till, and the shop front
	await wait(1.2)
	await shot("sill", Vector3(-0.9, 1.6, -0.6), Vector3(-2.2, 0.5, -4.4))
	await shot("front", Vector3(-2.8, 2.5, -14.5), Vector3(-0.9, 1.8, -4.0))
	await shot("porch_side", Vector3(1.4, 1.3, -8.4), Vector3(-2.2, 0.8, -4.8))
	print("RESULT: walk, %d failures" % fails)
	quit(1 if fails > 0 else 0)
