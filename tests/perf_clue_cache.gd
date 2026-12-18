extends SceneTree
## A new instance must inherit the same surface, never another copy's discoveries.
func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var failures := 0
	for kind: String in ["music_box", "pocket_watch", "compass"]:
		var item := Items.make(kind, rng, 0.0, 0, true)
		var second := item.duplicate(true)
		var started := Time.get_ticks_usec()
		var cold := Models.build_begin(item)
		var first_time := Time.get_ticks_usec() - started
		started = Time.get_ticks_usec()
		var hot := Models.build_begin(second)
		print("%s build_begin: %d us cold, %d us warm" % [kind, first_time, Time.get_ticks_usec() - started])
		if cold["tris"] != hot["tris"] or item["clues"] != second["clues"]:
			failures += 1
		cold["root"].free()
		hot["root"].free()
	var root_node := Node3D.new()
	var model := Node3D.new()
	root_node.add_child(model)
	var part := MeshInstance3D.new()
	part.mesh = BoxMesh.new()
	model.add_child(part)
	var clue := {"from": "front"}
	Models._aim_clues(root_node, model, [clue])
	var before: Vector3 = clue["pos"]
	part.position.x += 1.0
	Models._aim_clues(root_node, model, [clue])
	if not (before + Vector3.RIGHT).is_equal_approx(clue["pos"]):
		failures += 1
	root_node.free()
	print("RESULT: perf_clue_cache, %d failures" % failures)
	quit(1 if failures else 0)
