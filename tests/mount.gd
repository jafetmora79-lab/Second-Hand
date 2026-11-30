extends SceneTree
## Every detail stays on its antique: for every version of every kind, with lids and covers open, half way and shut, each detail is
## still on the surface of some part, and its artwork has moved with it. Also lists, per version, how many details of each way it is
## sure to carry (damage and what is only heard don't count: they may be absent). Run: godot --headless -s tests/mount.gd
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", what)
## How far world point `p` is from the nearest visible part of `n` (the details' own artwork apart).
func off_surface(n: Node3D, p: Vector3) -> float:
	var best := 1.0
	for found in n.find_children("*", "MeshInstance3D", true, false):
		var m := found as MeshInstance3D
		if m.mesh == null or m.has_meta("clue") or not m.visible:
			continue
		var xf := m.global_transform
		if not (xf * m.get_aabb()).grow(0.03).has_point(p):
			continue
		best = minf(best, ClueMount._distance(m.mesh, xf, p, best))
	return best
func run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var items: Array = []
	for kind: String in Items.KINDS:
		for v in 5:
			var all := {}
			var base := {}
			for i in 30:
				var it := Items.make(kind, rng, 1.0 if v > 0 else 0.0, v)
				for c: Dictionary in it["clues"]:
					all[c["id"]] = [it, c]
			var sure: Dictionary = {}
			for id: String in all:
				var c: Dictionary = all[id][1]
				if c.get("damage", false) or c.get("ear_only", false):
					continue
				var way := InspectRules.way(kind, c)
				sure[way] = int(sure.get(way, 0)) + 1
				base[id] = way
			var glass: int = int(sure.get("magnifier", 0)) + int(sure.get("combined", 0))
			var eye: int = int(sure.get("insight", 0)) + int(sure.get("combined", 0))
			print("variant %s v%d glass %d insight %d %s" % [kind, v, glass, eye, base])
			check(glass > 0 and eye > 0, "%s v%d uses both the glass (%d) and Insight (%d): %s" % [kind, v, glass, eye, base])
			var done: Array = []
			for id: String in all:
				if not all[id][0] in done:
					done.append(all[id][0])
					items.append([all[id][0], v])
	var story := Story.new()
	for id: String in Story.ITEMS:
		if Story.ITEMS[id].has("clue"):
			items.append([story.make_item(id, rng), 0])
	var moved := 0
	var seen := {}
	for entry: Array in items:
		var it: Dictionary = entry[0]
		var n := Models.build(it)
		root.add_child(n)
		Mechanism.attach(n, it)
		await process_frame
		var lv := n.get_node_or_null("Living") as Living
		var hinges: Array = lv.parts.filter(func(p: Dictionary) -> bool: return p["type"] == "hinge") if lv != null else []
		var riders: Dictionary = n.get_meta("riders", {})
		moved += riders.size()
		var start := {}
		for c: Dictionary in it["clues"]:
			start[c["id"]] = off_surface(n, ClueMount.at(n, c))
		for t: float in [0.0, 0.5, 1.0]:
			for p: Dictionary in hinges:
				p["t"] = t
				p["target"] = t
				lv._pose(p)
				lv._follow(p)
			for c: Dictionary in it["clues"]:
				if c.get("ear_only", false) or not c.has("pos"):
					continue
				var d := off_surface(n, ClueMount.at(n, c))
				var key := "%s v%d %s" % [it["kind"], entry[1], c["id"]]
				if not seen.has(key) and d > maxf(0.016, float(start[c["id"]]) + 0.004):
					seen[key] = true
					check(false, "%s leaves its surface at %.1f open (%.1f mm off; %s)" % [key, t, d * 1000.0, "rides a part" if riders.has(c["id"]) else "on the body"])
				for child in n.find_children("*", "Node3D", true, false):
					if String(child.get_meta("clue_id", "")) == String(c["id"]) and riders.has(c["id"]) and child.get_parent() != riders[c["id"]][0] and t == 1.0:
						check(false, "%s: its artwork didn't go with its part" % key)
		n.queue_free()
		await process_frame
	check(moved > 0, "details riding moving parts: %d" % moved)
	print("RESULT: mount, %d failures" % fails)
	quit(1 if fails > 0 else 0)
