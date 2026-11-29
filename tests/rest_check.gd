extends SceneTree
## Every antique on the mat and on a shelf: its lowest visible point meets the surface. Headless: godot --headless --path . -s tests/rest_check.gd
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func low(n: Node3D) -> Array:
	var best := INF
	var who := ""
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or m.has_meta("marker") or not m.is_visible_in_tree():
			continue
		for v in m.mesh.get_faces():
			var y: float = (m.global_transform * v).y
			if y < best:
				best = y
				who = String(m.name)
	return [best, who]
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await create_timer(0.5).timeout
	g.skip_tutorial()
	g.visits.next_in = 999.0
	for kind: String in Items.KINDS:
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(kind, g.rng, 0.0, 0)
		g._place_item()
		await create_timer(0.8).timeout
		var a := low(g.item_node)
		var gap: float = float(a[0]) - g.MAT_TOP
		var slot: Vector3 = g.shelf_slots[0]
		var n: Node3D = Models.build(g.item)
		g.add_child(n)
		Mechanism.attach(n, g.item)
		await process_frame
		n.global_transform = g._seat(n, slot)
		await process_frame
		var b := low(n)
		var sgap: float = float(b[0]) - slot.y
		var ok: bool = absf(gap) < 0.003 and sgap > -0.002 and sgap < 0.008
		if not ok:
			fails += 1
		print("REST %-18s mat %+.4f (%s)  shelf %+.4f (%s) %s" % [kind, gap, a[1], sgap, b[1], "ok" if ok else "FAIL"])
		n.queue_free()
	print("RESULT: rest_check, %d failures" % fails)
	quit()
