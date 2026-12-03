extends SceneTree
## The restoration bench: bought pieces arrive grimy, and the grime lives on the surface (scripts/dirt.gd), so:
## - scrubbing one spot cleans that spot and nothing else, however often it is scrubbed: not the far side, not the piece as a whole;
## - turning the piece brings its other sides under the brush;
## - a caller ringing puts it back on its shelf with exactly what was cleaned kept, and so does saving and loading the week;
## - cleaned all over, a genuine piece is worth more, once (a second clean pays nothing), and a copy gives away its tell.
## Run: godot --headless -s tests/bench.gd
var fails := 0
func _initialize() -> void:
	Mechanism.all_needs = true                              ## (every piece needs everything, so the whole of each repair is exercised)
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func frames(n: int) -> void:
	for i in n:
		await process_frame
func buy(g: Node, kind: String, fake: bool) -> Dictionary:
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	g.item = Items.make(kind, g.rng, 1.0 if fake else 0.0)
	g.item["seller"] = "drifter"
	g._place_item()
	g._buy(50)
	await frames(3)
	return g.stock[-1]
func dirt(st: Dictionary) -> Dirt:
	return (st["node"] as Node3D).get_meta("dirt")
## The middle of the piece on screen.
func middle(g: Node) -> Vector2:
	return g.cam.unproject_position((g.restore_st["node"] as Node3D).global_position)
## Scrubs short strokes back and forth around screen point `at`, `strokes` times (the mouse held down, as the player would).
func scrub_spot(g: Node, at: Vector2, strokes: int) -> void:
	for i in strokes:
		var d := Vector2(14 if i % 2 == 0 else -14, 3)
		g._scrub(d, at + d * 0.5)
		await process_frame
## Turns the piece on the bench to quaternion `q` and lets it settle.
func turn_to(g: Node, q: Quaternion) -> void:
	g.bench_q = q
	await frames(12)
## Scrubs the whole visible face of the piece: strokes across its screen box, row after row.
func scrub_face(g: Node, passes: int) -> void:
	var n: Node3D = g.restore_st["node"]
	var box := Rect2(middle(g), Vector2.ZERO)
	var d: Dirt = n.get_meta("dirt")
	for k in 8:
		var c := d.box.position + d.box.size * Vector3(k & 1, (k >> 1) & 1, (k >> 2) & 1)
		box = box.expand(g.cam.unproject_position(n.global_transform * c))
	for p in passes:
		var y := box.position.y
		while y <= box.end.y:
			var x := box.position.x
			while x < box.end.x:
				g._scrub(Vector2(24, 0), Vector2(x + 24, y))
				x += 24
			y += 9
		await process_frame
## Cleans every side: the piece turned to face the eye from each of 14 directions, its face scrubbed each time, until it's done.
func scrub_all(g: Node, st: Dictionary) -> void:
	var dirs := [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN,
		Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(1, -1, 1), Vector3(-1, -1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1), Vector3(1, -1, -1), Vector3(-1, -1, -1)]
	var to_eye: Vector3 = (g.cam.global_position - g.BENCH_SPOT).normalized()
	var it: Dictionary = st["item"]
	var plan: Array = []                                         ## the wire for rust first (it takes dirt too), the cloth for tarnish, the brush
	if "corrosion" in Condition.layers(it):
		plan.append(["rust_brush", "corrosion"])
	if "tarnish" in Condition.layers(it):
		plan.append(["cloth", "tarnish"])
	plan.append(["soft_brush", "dirt"])
	plan.append(["cloth", "dirt"])                               ## (the brush leaves a haze: the cloth finishes it)
	for step: Array in plan:
		g.select_tool(step[0])
		await wait(1.0)
		for round in 3:
			if not g.restoring or Condition.amount(it, step[1]) <= g.CLEAN_ENOUGH:
				break
			for v: Vector3 in dirs:
				if not g.restoring:
					return
				await turn_to(g, Quaternion(v.normalized(), to_eye))     ## that side of the piece toward the eye
				await scrub_face(g, 2)
## The bench's six tools: one comes to hand with the piece; each is taken up and laid down, works with its tip on the surface (not
## floating, not sunk) and its handle clear of the piece, makes its sound, and only the cleaning ones clean; a caller puts it back.
func tools_check(h: Node) -> void:
	var tp: Dictionary = await buy(h, "lantern", false)
	h.start_restore(tp)
	await wait(3.0)                                       ## (the walk over to the workstation, from wherever the view was)
	var bt: BenchTools = h.bench_tools
	check(bt.held == "", "no tool in your hand until you take one")
	h.select_tool("soft_brush")
	await wait(1.0)
	check(bt.held == "soft_brush" and bt.state == "idle", "the brush taken up (%s, %s)" % [bt.held, bt.state])
	var on_roll := true
	for k: String in BenchTools.KINDS:
		if k != bt.held and (bt.models[k] as Node3D).global_position.distance_to((bt.rests[k] as Transform3D).origin) > 0.001:
			on_roll = false
	check(on_roll, "the other tools lie in their places on the roll")
	var to_eye: Vector3 = (h.cam.global_position - (tp["node"] as Node3D).global_position).normalized()
	await turn_to(h, Quaternion(Vector3.BACK, to_eye))
	var mid := middle(h)
	var space: PhysicsDirectSpaceState3D = h.get_world_3d().direct_space_state
	var body: CollisionObject3D = (tp["node"] as Node3D).get_node("Hit")
	for k: String in BenchTools.KINDS:
		var was: String = bt.held
		h.select_tool(k)
		if was != k:
			await wait(0.15)
			check(bt.state == "putdown" and bt.held == was, "%s: the last tool goes down first (%s)" % [k, bt.state])
		await wait(0.9)
		check(bt.held == k and bt.state == "idle", "%s: taken up (%s)" % [k, bt.state])
		check((bt.models[was] as Node3D).global_position.distance_to((bt.rests[was] as Transform3D).origin) < 0.001 or was == k, "%s: the last one is back in its place" % k)
		var g0 := float(tp["item"]["grime"])
		var c0 := bt.contacts
		var spot: Vector2 = mid + {"soft_brush": Vector2(0, -25), "cloth": Vector2(0, 25)}.get(k, Vector2.ZERO)   ## each cleaning tool on fresh grime
		h.bench_mouse = spot
		h._scrubbing = true
		var worst_gap := 0.0
		var clipped := 0
		for i in 40:
			h._scrub(Vector2(4 if i % 2 == 0 else -4, 0), spot)
			await process_frame
			var aim: Dictionary = h._tool_aim()
			if bt.touching and aim["hit"]:
				worst_gap = maxf(worst_gap, absf((bt.tip_world - (aim["pos"] as Vector3)).dot(aim["normal"])))
				var len: float = (bt.models[k] as Node3D).get_meta("length")
				var q := PhysicsRayQueryParameters3D.create(bt.tip_world + bt.axis_world * 0.01, bt.tip_world + bt.axis_world * len)
				q.hit_back_faces = true
				if space.intersect_ray(q).get("collider") == body:
					clipped += 1
		await frames(2)
		check(bt.touching and bt.state == "contact", "%s: pressed, it works on the piece" % k)
		check(worst_gap < 0.005, "%s: its tip stays on the surface, neither floating nor sunk (worst %.2f mm)" % [k, worst_gap * 1000.0])
		check(clipped <= 4, "%s: its handle stays clear of the piece (grazed it on %d of 40 frames)" % [k, clipped])
		check(bt.contacts > c0, "%s: it makes its sound as it works" % k)
		var cleans := float(BenchTools.INFO[k]["cleans"]) > 0.0
		var g1 := float(tp["item"]["grime"])
		check(g1 < g0 if cleans else g1 == g0, "%s: %s (%.3f -> %.3f)" % [k, "cleans" if cleans else "cleans nothing", g0, g1])
		h._scrubbing = false
		await frames(3)
		var aim2: Dictionary = h._tool_aim()
		check(not bt.touching and bt.state == "idle" and aim2["hit"] and (bt.tip_world - (aim2["pos"] as Vector3)).dot(aim2["normal"]) > 0.004, "%s: let go, it lifts off the surface" % k)
	for snd: String in ["tool_pick", "tool_down"] + BenchTools.KINDS.map(func(k: String) -> String: return String(BenchTools.INFO[k]["sound"])):
		check(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % snd), "the sound %s exists" % snd)
	# a caller: the tool goes back on the roll
	Engine.time_scale = 6.0
	h.queue.append({"type": "seller", "id": "widow"})
	h._next_visitor()
	var t0 := Time.get_ticks_msec()
	while h.state != "at_door" and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	Engine.time_scale = 1.0
	h.answer_door()                                       ## (you check the monitor)
	await wait(0.6)
	var all_back := bt.held == "" and bt.state == "rest"
	for k: String in BenchTools.KINDS:
		if (bt.models[k] as Node3D).global_position.distance_to((bt.rests[k] as Transform3D).origin) > 0.001:
			all_back = false
	check(not h.restoring and all_back, "the doorbell: the tool is laid back on its roll (%s, %s)" % [bt.held, bt.state])
	check(h.tool_kind == BenchTools.KINDS[-1], "and the bench remembers which tool you had")
	Engine.time_scale = 6.0
	h.turn_away()                                         ## (answer them, so the next check starts with the shop empty)
	t0 = Time.get_ticks_msec()
	while h.state != "idle" and Time.get_ticks_msec() - t0 < 12000:
		await process_frame
	Engine.time_scale = 1.0
	check(h.state == "idle", "sent off, the shop is quiet again (%s)" % h.state)

## Clue and wear meshes on a piece: [count, all visible and with no overlay, their transforms].
func marks(n: Node3D) -> Array:
	var count := 0
	var ok := true
	var xf: Array = []
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.has_meta("clue"):
			count += 1
			ok = ok and m.is_visible_in_tree() and m.material_overlay == null
			xf.append(m.transform)
	return [count, ok, xf]

## Phase 3: each piece's own condition. Only the layers that fit it; each tool takes off only its own; the patina, the maker's marks
## and a copy's tell are never touched; the appraisal shows only what you know; the value rises with the work and only once; it all
## survives saving, and an older save gets a condition too.
func condition_check(h: Node) -> void:
	h.select_tool("soft_brush")
	var lay := {"compass": ["dirt", "tarnish", "corrosion"], "lantern": ["dirt", "corrosion"], "pocket_watch": ["dirt", "tarnish"],
		"music_box": ["dirt"], "carved_bear": ["dirt"], "jug": ["dirt"], "dog_bank": ["dirt", "corrosion"]}
	for kind: String in lay:
		check(Condition.layers({"kind": kind}) == lay[kind], "%s carries %s" % [kind, ", ".join(lay[kind])])
	# a brass compass: tarnish, and verdigris
	var cp: Dictionary = await buy(h, "compass", false)
	var it: Dictionary = cp["item"]
	check(it.has("as_found") and Condition.amount(it, "tarnish") > 0.4 and Condition.amount(it, "corrosion") > 0.25, "a bought compass arrives tarnished and green in places (%.2f, %.2f)" % [Condition.amount(it, "tarnish"), Condition.amount(it, "corrosion")])
	var n: Node3D = cp["node"]
	var marks0 := marks(n)
	var found0: Array = (it["found"] as Array).duplicate()
	var v_found := int(it["value"])
	var lines := Condition.appraisal(it)
	var labels: Array = lines.map(func(r: Array) -> String: return String(r[0]))
	check("When bought" in labels and "Now" in labels and "Restored" in labels and "Tarnish" in labels and "Verdigris" in labels and "Patina" in labels and "Works" in labels and not "Rust" in labels, "the compass's appraisal: bought, now, restored, its tarnish, verdigris, patina, whether it works")
	var hidden_damage := false
	for c: Dictionary in it["clues"]:
		if c.get("damage", false) and not c["id"] in it["found"]:
			hidden_damage = true
	if hidden_damage:
		var dmg_line := ""
		for r: Array in lines:
			if r[0] == "Damage":
				dmg_line = r[1]
		check(dmg_line == "none found", "damage the loupe hasn't found isn't given away (%s)" % dmg_line)
	h.start_restore(cp)
	await wait(3.0)
	var to_eye: Vector3 = (h.cam.global_position - n.global_position).normalized()
	await turn_to(h, Quaternion(Vector3.DOWN, to_eye))           ## its brass underside (the dial is paper: no tarnish, no verdigris)
	var mid := middle(h)
	# the cloth: tarnish (and a little dirt), not verdigris
	h.select_tool("cloth")
	await wait(1.0)
	var t0 := Condition.amount(it, "tarnish")
	var c0 := Condition.amount(it, "corrosion")
	await scrub_spot(h, mid, 30)
	await frames(2)
	check(Condition.amount(it, "tarnish") < t0 and absf(Condition.amount(it, "corrosion") - c0) < 0.0001, "the cloth polishes tarnish off, and leaves the verdigris (%.3f -> %.3f, %.3f)" % [t0, Condition.amount(it, "tarnish"), Condition.amount(it, "corrosion")])
	var spot: Array = h._bench_ray(mid)
	check(not spot.is_empty() and Dirt.of(n, it, "tarnish").at(spot[0], spot[1]) < 0.2 and Dirt.of(n, it, "corrosion").at(spot[0], spot[1]) > 0.25, "...only where it rubbed: there the tarnish is gone, the verdigris still on")
	# the wire: verdigris
	h.select_tool("rust_brush")
	await wait(1.0)
	await scrub_spot(h, mid, 30)
	await frames(2)
	check(Condition.amount(it, "corrosion") < c0, "the rust brush takes the verdigris (%.3f -> %.3f)" % [c0, Condition.amount(it, "corrosion")])
	var v_part := int(it["value"])
	check(v_part > v_found and v_part < roundi(float(it["as_found"]) * (Condition.full_gain(it) - Condition.fix_gain(it))), "part of the way, part of the gain ($%d -> $%d, of $%d)" % [v_found, v_part, roundi(float(it["as_found"]) * Condition.full_gain(it))])
	# saved and loaded mid-work: the polished spot is still polished
	var tar := Condition.amount(it, "tarnish")
	h.stop_restore()
	await wait(0.7)
	check(absf(float(it["tarnish"]) - tar) < 0.002 and it.get("tarnish_cells") is PackedByteArray, "put back, the compass keeps its polishing (%.3f)" % float(it["tarnish"]))
	h.cinematics = true
	h.save_game()
	h.cinematics = false
	h.queue_free()                                           ## (one shop at a time: the outside's sun and sky are shared)
	await frames(3)
	var k: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	k.cinematics = false
	k.seed_override = 9
	root.add_child(k)
	await frames(5)
	check(k.load_game(), "a week with a half-polished compass loads")
	k.delete_save()                                          ## (leave no week behind for the next test)
	k.skip_tutorial()
	k.queue.clear()
	k.state = "idle"
	await frames(2)
	var kc: Dictionary = {}
	for st: Dictionary in k.stock:
		if st["item"]["kind"] == "compass":
			kc = st
	check(not kc.is_empty() and absf(Condition.amount(kc["item"], "tarnish") - tar) < 0.002 and int(kc["item"]["value"]) == v_part, "its tarnish and its value come back ($%d)" % int(kc.get("item", {}).get("value", 0)))
	var kn: Node3D = kc["node"]
	check(Dirt.of(kn, kc["item"], "tarnish").at(spot[0], spot[1]) < 0.2, "the polished spot comes back where it was")
	# finished: every layer gone; the marks and the patina just as they were; the price once
	k.start_restore(kc)
	await wait(3.0)
	await scrub_all(k, kc)
	var kit: Dictionary = kc["item"]
	check(k.restoring and Condition.clean(kit, 0.0), "brushed, polished and the verdigris off, the compass is clean, and stays on the bench for its repair")
	k.stop_restore()
	await wait(0.7)
	var marks1 := marks(kn)
	check(marks1[0] == marks0[0] and marks1[1] and marks1[2] == marks0[2], "its maker's mark, its damage and its wear (patina) are untouched: %d marks, all there" % marks1[0])
	check((kit["found"] as Array).size() >= found0.size(), "nothing found on it was lost")
	var full := roundi(float(kit["as_found"]) * (Condition.full_gain(kit) - Condition.fix_gain(kit)))   ## (its repair is still to do)
	check(int(kit["value"]) == full, "cleaned, it's worth its full cleaned price ($%d), the repair still to come" % full)
	k._restored(kc)
	k._keep_dirt(kc)
	check(int(kit["value"]) == full, "and finishing again changes nothing ($%d)" % int(kit["value"]))
	var ap := Condition.appraisal(kit)
	check(ap[1][1] != ap[2][1], "the appraisal still holds the repair's worth in \"restored\" (%s, %s)" % [ap[1][1], ap[2][1]])
	# the wire brush won't touch a piece with no rust on it
	var mb: Dictionary = await buy(k, "music_box", false)
	k.start_restore(mb)
	await wait(3.0)
	k.select_tool("rust_brush")
	await wait(1.0)
	var g0 := float(mb["item"]["grime"])
	await scrub_spot(k, middle(k), 20)
	await frames(2)
	check(float(mb["item"]["grime"]) == g0 and k._wire_warned, "the wire brush is refused on the music box's wood, with a word why")
	k.select_tool("soft_brush")
	k.stop_restore()
	await wait(0.7)
	# a copy: its tell survives the cleaning, the appraisal never gave it away, and it gains nothing
	var cy: Dictionary = await buy(k, "dog_bank", true)
	var cyi: Dictionary = cy["item"]
	var orig0 := ""
	for r: Array in Condition.appraisal(cyi):
		if r[0] == "Original":
			orig0 = r[1]
	check(orig0 != "a reproduction", "a copy's appraisal doesn't give it away before you find out (%s)" % orig0)
	var vc := int(cyi["value"])
	var cm0 := marks(cy["node"])
	k.start_restore(cy)
	await wait(3.0)
	await scrub_all(k, cy)
	var orig1 := ""
	for r: Array in Condition.appraisal(cyi):
		if r[0] == "Original":
			orig1 = r[1]
	var cm1 := marks(cy["node"])
	check(Items.known_fake(cyi) and orig1 == "a reproduction", "cleaned, the copy shows what it is (%s)" % orig1)
	check(cm1[0] == cm0[0] and cm1[1], "its tell and marks are all still on it, uncleaned (%d)" % cm1[0])
	check(int(cyi["value"]) == vc, "and a copy is worth no more for its cleaning ($%d)" % int(cyi["value"]))
	# an older save: a piece with only "grime" gets a condition when it loads
	var old := {"kind": "lantern", "name": "Oil lantern", "clues": [], "fake": false, "value": 70, "found": [], "base": 70, "grime": 0.5, "wear_seed": 5}
	Condition.ensure(old)
	check(old.has("as_found") and float(old["cond0"]["dirt"]) == 0.5 and Condition.amount(old, "corrosion") > 0.0 and int(old["value"]) == 70, "an older save's piece gets its condition, its grime as it was")
	var old2 := {"kind": "compass", "name": "Brass compass", "clues": [], "fake": false, "value": 168, "found": [], "base": 150, "grime": 0.0, "restored": true, "wear_seed": 5}
	Condition.ensure(old2)
	check(Condition.clean(old2, 0.0) and int(old2["value"]) == 168, "...and one it had already cleaned stays clean, at its price")
	k.queue_free()

func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	await frames(5)
	g.skip_tutorial()
	g.queue.clear()
	g.state = "idle"
	g.equip_all()
	var real: Dictionary = await buy(g, "jug", false)
	real["item"]["repair"] = {"done": Mechanism.steps_of(real["item"]).map(func(s: Dictionary) -> String: return s["id"]),
		"dust": 0.0, "fixed": true}                           ## (its own jobs already done: once clean it goes back to its shelf)
	check(float(real["item"]["grime"]) == 1.0, "a bought piece arrives grimy")
	var v0 := int(real["item"]["value"])
	g.start_restore(real)
	check(g.restoring and g.restore_st == real and g.tool_down, "the piece goes to the bench, nothing in your hand")
	g.select_tool("soft_brush")
	await wait(1.0)
	var d := dirt(real)
	check(d.sample_count() > 400, "the grime is averaged over the piece's reachable surface (%d points)" % d.sample_count())
	# --- one spot, scrubbed: that spot comes clean, nothing else (the piece's +z side toward the eye)
	var to_eye: Vector3 = (g.cam.global_position - (real["node"] as Node3D).global_position).normalized()
	await turn_to(g, Quaternion(Vector3.BACK, to_eye))
	var front: Array = g._bench_ray(middle(g))
	check(not front.is_empty(), "a ray through the middle of the view meets the piece")
	await scrub_spot(g, middle(g), 12)
	await frames(2)
	var after_spot := float(real["item"]["grime"])
	check(d.at(front[0], front[1]) < 0.36, "the scrubbed spot is clean (the brush leaves a thin haze) (%.2f)" % d.at(front[0], front[1]))
	check(after_spot < 1.0 and after_spot > 0.8, "a few strokes on one spot clean only a little of the piece (%.2f left)" % after_spot)
	await scrub_spot(g, middle(g), 60)                        ## the same spot, again and again
	await frames(2)
	var after_more := float(real["item"]["grime"])
	check(after_more > 0.75, "scrubbing the same spot over and over never cleans the rest (%.2f left)" % after_more)
	# --- turn it round: the back was never touched, and can be cleaned now
	await turn_to(g, Quaternion(Vector3.FORWARD, to_eye))    ## its -z side toward the eye
	var back: Array = g._bench_ray(middle(g))
	var apart := 0.0 if back.is_empty() else (back[0] as Vector3).distance_to(front[0]) / d.box.get_longest_axis_size()
	check(not back.is_empty() and apart > 0.1 and (front[1] as Vector3).z > 0.3 and (back[1] as Vector3).z < -0.3, "turned round, the eye meets the far side (%.2f of the piece's size away; facing z %.2f, then %.2f)" % [apart, (front[1] as Vector3).z, 0.0 if back.is_empty() else (back[1] as Vector3).z])
	check(d.at(back[0], back[1]) > 0.95, "the far side is still fully grimy (%.2f)" % d.at(back[0], back[1]))
	await scrub_spot(g, middle(g), 12)
	await frames(2)
	check(d.at(back[0], back[1]) < 0.36, "...and scrubbing it there cleans it (%.2f)" % d.at(back[0], back[1]))
	var part := float(real["item"]["grime"])
	# --- a caller rings: it goes back to its shelf, keeping what was cleaned, exactly where
	Engine.time_scale = 6.0
	g.queue.append({"type": "seller", "id": "widow"})
	g._next_visitor()
	var t0 := Time.get_ticks_msec()
	while g.state != "at_door" and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	Engine.time_scale = 1.0
	check(g.state == "at_door" and g.restoring and not g.door_engaged, "the doorbell leaves you at the bench, to finish what you're doing")
	g.answer_door()
	check(g.door_engaged and not g.restoring and g.suspended == real, "checking the door sets the job aside")
	await wait(1.8)                                       ## (the doors, and back in)
	check((real["node"] as Node3D).global_position.distance_to(g.slot_world(real["slot"]) + Vector3(0, 0.12, 0)) < 0.05, "put back: it's on its shelf again")
	check(absf(float(real["item"]["grime"]) - part) < 0.002 and real["item"].get("dirt") is PackedByteArray, "the piece keeps what was cleaned (%.3f)" % float(real["item"]["grime"]))
	check(d.at(front[0], front[1]) < 0.36 and d.at(back[0], back[1]) < 0.36, "its clean spots still show on the shelf")
	# the caller goes; back to the bench later
	if g.figure != null and is_instance_valid(g.figure):
		g.figure.queue_free()
	g.state = "idle"
	g.visitor = {}
	g.ui.hide_actions()                                   ## (the door's buttons go with the caller)
	# a caller rings while the bench's choices are up (nothing on it): the door's choices must survive
	await wait(0.8)                                       ## (the walk back to the till, finished)
	g.to_bench()
	await wait(1.5)
	check(g._bench_shown, "looking at the bench offers its pieces")
	Engine.time_scale = 6.0
	g.queue.append({"type": "seller", "id": "widow"})
	g._next_visitor()
	t0 = Time.get_ticks_msec()
	while g.state != "at_door" and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	Engine.time_scale = 1.0
	g.answer_door()                                       ## (you check the monitor)
	await wait(0.4)
	check(g.state == "at_door" and g.ui._actions.get_child_count() == 2, "the doorbell's choices aren't taken down by the bench's (%d buttons)" % g.ui._actions.get_child_count())
	if g.figure != null and is_instance_valid(g.figure):
		g.figure.queue_free()
	g.state = "idle"
	g.visitor = {}
	g.start_restore(real)
	await wait(3.0)
	check(absf(float(real["item"]["grime"]) - part) < 0.002 and d.at(front[0], front[1]) < 0.36, "back on the bench, its progress was kept")
	g.stop_restore()
	await wait(0.7)
	# --- saved and loaded: the clean spots come back where they were
	g.cinematics = true
	g.save_game()
	g.cinematics = false
	var h: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	h.cinematics = false
	h.seed_override = 5
	g.queue_free()
	await frames(3)
	root.add_child(h)
	await frames(5)
	check(h.load_game(), "the week with a half-cleaned piece loads")
	h.delete_save()
	h.skip_tutorial()
	h.queue.clear()
	h.state = "idle"
	await frames(2)
	var re: Dictionary = h.stock[0]
	check(absf(float(re["item"]["grime"]) - part) < 0.002, "its grime comes back (%.3f)" % float(re["item"]["grime"]))
	var d2: Dirt = (re["node"] as Node3D).get_meta("dirt")
	check(d2.at(front[0], front[1]) < 0.36 and d2.at(back[0], back[1]) < 0.36, "its clean spots come back where they were")
	check(d2.at(Vector3(0, d2.box.end.y - 0.001, 0), Vector3.UP) > 0.95, "and its untouched top is still grimy")
	# --- cleaned all over: worth more, once
	h.start_restore(re)
	await wait(3.0)
	await scrub_all(h, re)
	await wait(5.0)                                          ## (the finished piece is shown, then goes back by itself)
	check(not h.restoring and float(re["item"]["grime"]) == 0.0, "scrubbed clean on every side, it goes back to its shelf")
	check(int(re["item"]["value"]) == roundi(v0 * Condition.full_gain(re["item"])) and int(re["item"]["value"]) > v0, "a cleaned genuine piece is worth more (%d -> %d)" % [v0, re["item"]["value"]])
	check("Cleaned and polished on the bench." in re["record"]["findings"], "the ledger notes the cleaning")
	var paid := int(re["item"]["value"])
	h._restored(re)                                          ## finishing again (as a reload or a stray call might) pays nothing more
	check(int(re["item"]["value"]) == paid and (re["record"]["findings"] as Array).count("Cleaned and polished on the bench.") == 1, "a second finish pays out nothing")
	re["item"]["grime"] = 0.4                                ## even if it somehow got dirty again
	h.select_tool("soft_brush")
	h.start_restore(re)
	await wait(3.0)
	await scrub_all(h, re)
	await wait(5.0)
	check(not h.restoring and float(re["item"]["grime"]) == 0.0, "dirtied again, it cleans again (%.2f left)" % float(re["item"]["grime"]))
	check(int(re["item"]["value"]) == paid, "cleaning it a second time doesn't pay twice (%d)" % int(re["item"]["value"]))
	# --- a copy gives itself away
	var copy: Dictionary = await buy(h, "pocket_watch", true)
	var fakes0 := int(h._rec("drifter")["fakes"])
	var vc := int(copy["item"]["value"])
	h.start_restore(copy)
	await wait(3.0)
	await scrub_all(h, copy)
	await wait(5.0)
	var told := false
	for c: Dictionary in copy["item"]["clues"]:
		if c.get("fake", false) and c["id"] in copy["item"]["found"]:
			told = true
	check(float(copy["item"]["grime"]) == 0.0, "the copy comes clean (%.2f left)" % float(copy["item"]["grime"]))
	check(told, "cleaning a copy reveals its tell")
	check(int(h._rec("drifter")["fakes"]) == fakes0 + 1, "and the shop remembers who brought it")
	check(int(copy["item"]["value"]) == vc, "a copy isn't worth more for the cleaning")
	if h.restoring:                                          ## (a copy watch, clean, waits on the bench for its repair: put it back)
		h.stop_restore()
		await wait(0.7)
	await tools_check(h)
	await condition_check(h)
	print("RESULT: bench, %d failures" % fails)
	quit(1 if fails > 0 else 0)
