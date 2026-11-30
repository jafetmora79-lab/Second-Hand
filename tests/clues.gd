extends SceneTree
## The appraisal tools (scripts/inspect_rules.gd): every clue of every antique has a stated way; on the mat each is read only that
## way, can be reached, is never given away by pointing, turning or the wheel, and is noted once. AUDIT=1 also writes
## docs/CLUE_AUDIT.md. Run: godot --headless -s tests/clues.gd
var g: Node3D
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", what)
func frames(n: int) -> void:
	for i in n:
		await process_frame
		await physics_frame
## Turns the piece until the detail is on a side you see and the pointer on it meets it; the screen point, or INF.
func bring_round(c: Dictionary) -> Vector2:
	var n: Node3D = g.item_node
	var pos: Vector3 = n.global_transform.affine_inverse() * ClueMount.at(n, c)       ## (where its part is now)
	var dirs: Array = []
	dirs.append((n.global_transform.basis.inverse() * ClueMount.facing(n, c)).normalized())      ## (as its part holds it now)
	if pos.length() > 0.001:
		dirs.append(pos.normalized())
	dirs.append_array([Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT])
	var to_cam := Vector3(0, 0.55, 0.85).normalized()
	for d: Vector3 in dirs:
		for tilt: float in [0.0, 0.5, -0.5]:
			var world: Vector3 = (n.global_transform.basis.orthonormalized() * d).normalized()
			var q: Quaternion = (Quaternion(Vector3.UP, tilt) * Quaternion(world, to_cam) * g.pivot.quaternion).normalized()
			g.want_q = q
			g.pivot.quaternion = q
			await frames(2)
			var at: Vector2 = g.cam.unproject_position(ClueMount.at(n, c))
			for off: Vector2 in [Vector2.ZERO, Vector2(6, 0), Vector2(-6, 0), Vector2(0, 6), Vector2(0, -6)]:
				if String(g._detail_at(at + off).get("id", "")) == String(c["id"]):
					return at + off
	return Vector2.INF
func put(it: Dictionary) -> void:
	if g.item_node != null and is_instance_valid(g.item_node):
		g.item_node.queue_free()
		g.item_node = null
	g.state = "talk"
	g.item = it
	it["seller"] = "drifter"
	g._place_item()
	g.start_inspect()
	g.cam.global_transform = Transform3D(Basis.looking_at(-Vector3(0, 0.55, 0.85).normalized()), g.pivot.global_position + Vector3(0, 0.55, 0.85).normalized() * g.inspect_distance())
	await create_timer(0.5).timeout
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 31
	root.add_child(g)
	await frames(6)
	g.skip_tutorial()
	g.queue.clear()
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var rows := {}
	var unreached: Array = []
	var counts := {}
	var tested := 0
	var items: Array = []
	for kind: String in Items.KINDS:
		for v in 5:
			var seen := {}
			for i in 24:                                      ## (damage comes and goes: gather every clue this version can carry)
				var it := Items.make(kind, rng, 1.0 if v > 0 else 0.0, v)
				for c: Dictionary in it["clues"]:
					if not seen.has(c["id"]):
						seen[c["id"]] = it
			var done: Array = []
			for id: String in seen:
				if not seen[id] in done:
					done.append(seen[id])
					items.append([seen[id], v, seen.keys().filter(func(k: String) -> bool: return seen[k] == seen[id])])
	var story := Story.new()
	for id: String in Story.ITEMS:
		if Story.ITEMS[id].has("clue"):
			var it := story.make_item(id, rng)
			items.append([it, 0, [String(Story.ITEMS[id]["clue"]["id"])]])
	for entry: Array in items:
		var it: Dictionary = entry[0]
		var kind := String(it["kind"])
		await put(it)
		for c: Dictionary in it["clues"]:
			if not c["id"] in entry[2]:
				continue
			var way := InspectRules.way(kind, c)
			var key := "story/%s" % c["id"] if c.has("story") else "%s/%s" % [kind, c["id"]]
			check(InspectRules.WAYS.has(key) or InspectRules.WAYS.has("%s/%s" % [key, c.get("part", "")]), "%s has a stated way" % key)
			counts[way] = int(counts.get(way, 0)) + 1
			var heard: bool = c.get("ear_only", false)
			var affects: Array = []
			if c.has("story"):
				affects.append("story evidence")
			if c.get("fake", false):
				affects.append("authenticity")
			if c.get("damage", false):
				affects.append("condition")
			if affects.is_empty():
				affects.append("value" if c.has("mult") else "observation")
			var at := Vector2.INF
			if not heard:
				it["found"] = []
				it.erase("spotted")
				at = await bring_round(c)
				if at == Vector2.INF and g._living() != null:       ## under a lid or cover: opened
					g._living().toggle()
					await create_timer(0.9).timeout
					at = await bring_round(c)
					g._living().toggle()
			var shut: bool = at == Vector2.INF and not heard
			rows["| %s | %d | %s | %s | %s | %s | %s | %s | %s |" % [kind, entry[1], c["id"], String(c.get("text", "")).replace("|", "/").replace("\n", " "),
				"face %s" % c.get("from", "-"), "by ear" if heard else way,
				"heard by winding" if heard else ("not reached by this test" if shut else "side facing you"),
				"wind it" if c.get("heard", false) or heard else "-", ", ".join(affects)]] = true
			if heard:
				continue
			if shut:
				unreached.append("%s v%d %s" % [kind, entry[1], c["id"]])
				continue
			tested += 1
			var lids: bool = g._living() != null
			if lids and g._detail_at(at).is_empty():
				g._living().toggle()
				await create_timer(0.9).timeout
				await bring_round(c)
			for tools: Array in [[false, false], [true, false], [false, true], [true, true]]:
				it["found"] = []
				it.erase("spotted")
				g._focus = {}
				g.lens_up = tools[0]
				g.eye_on = tools[1]
				var want: bool = {InspectRules.NORMAL: true, InspectRules.MAGNIFIER: tools[0], InspectRules.INSIGHT: tools[1],
					InspectRules.COMBINED: tools[0] and tools[1]}[way]
				var got: bool = g.examine(at)
				check(got == want, "%s (%s) glass %s, insight %s: noted %s, should be %s" % [key, way, tools[0], tools[1], got, want])
				if got:
					g._focus = {}
					check(not g.examine(at) or it["found"].count(c["id"]) == 1, "%s is noted once" % key)
			if way == InspectRules.COMBINED:                      ## shown by Insight earlier, the glass alone confirms it
				it["found"] = []
				it["spotted"] = [c["id"]]
				g._focus = {}
				g.lens_up = true
				g.eye_on = false
				check(g.examine(at), "%s: spotted before, the glass confirms it" % key)
			check(InspectRules.glints(kind, c) == (way in ["insight", "combined"]), "%s glints only for a dealer's eye" % key)
			g.lens_up = false
			g.eye_on = false
	check(tested > 150, "details tried on the mat: %d" % tested)
	check(unreached.size() <= tested / 20, "nearly every detail can be reached: %d not (%s)" % [unreached.size(), unreached])
	# pointing, turning and the wheel give nothing away
	var box := Items.make("music_box", rng, 0.0, 0)
	await put(box)
	g.lens_up = true
	g.eye_on = true
	var mark: Dictionary = box["clues"].filter(func(c: Dictionary) -> bool: return c["id"] == "mark")[0]
	var spot := await bring_round(mark)
	g.eye_on = true
	g.lens_up = true
	for i in 40:
		var m := InputEventMouseMotion.new()
		m.position = spot
		g._unhandled_input(m)
		await process_frame
	check(box["found"].is_empty(), "resting the glass on a detail notes nothing")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = spot
	g._unhandled_input(press)
	var drag := InputEventMouseMotion.new()
	drag.position = spot + Vector2(60, 0)
	drag.relative = Vector2(60, 0)
	g._unhandled_input(drag)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = spot + Vector2(60, 0)
	g._unhandled_input(release)
	check(box["found"].is_empty(), "turning the piece notes nothing")
	g.lens_up = false
	g.eye_on = false
	var z: float = g.zoom
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	g._unhandled_input(wheel)
	check(absf(g.zoom - z) < 0.01, "the wheel doesn't bring the piece nearer")
	g.start_haggle()
	check(g.state == "haggle", "an offer can be made with nothing noted")
	# ---------------- the pointer's guidance, forgiving aim, and a detail that rides its lid
	var rid := Story.new().make_item("box", rng)
	await put(rid)
	var plate: Dictionary = rid["clues"].filter(func(c: Dictionary) -> bool: return c["id"] == "dedication")[0]
	check((g.item_node.get_meta("riders") as Dictionary).has("dedication"), "the plate belongs to the lid")
	var lv: Living = g._living()
	var lid: Dictionary = lv.parts.filter(func(p: Dictionary) -> bool: return p["type"] == "hinge")[0]
	var last := Vector3.INF
	for open: float in [0.0, 0.35, 0.65, 1.0]:
		lid["t"] = open
		lid["target"] = open
		lv._pose(lid)
		lv._follow(lid)
		await frames(3)
		var w := ClueMount.at(g.item_node, plate)
		check(w.distance_to(last) > 0.005 if last != Vector3.INF else true, "the plate moves with the lid (%.2f)" % open)
		last = w
		rid["found"] = []
		var sp := await bring_round(plate)
		check(sp != Vector2.INF, "it can be pointed at with the lid at %.2f" % open)
		if sp != Vector2.INF:
			rid["found"] = []
			g.lens_up = false
			g.eye_on = false
			check(g.guidance(g._detail_at(sp)) == "Look closer", "without the glass: Look closer")
			var near_id := String(g._detail_at(sp + Vector2(18, 10)).get("id", ""))
			check(near_id == "dedication", "a little off is near enough (%s)" % near_id)
			g._focus = {}
			check(not g.examine(sp), "and a click doesn't read it")
			g.lens_up = true
			check(g.guidance(g._detail_at(sp)) == "Examine" and g.examine(sp), "under the glass: Examine, and noted")
			g._focus = {}
			g.discovered(plate)
			check(g._focus.get("clue", {}) == plate and ClueMount.at(g.item_node, g._focus["clue"]).distance_to(ClueMount.at(g.item_node, plate)) < 0.001, "the close look goes where the plate is now")
			g._focus = {}
	# a detail under a shut lid is not there to find
	var comb_box := {}
	for i in 40:
		var it := Items.make("music_box", rng, 0.0, 0)
		if it["clues"].any(func(c: Dictionary) -> bool: return c["id"] == "comb"):
			comb_box = it
			break
	await put(comb_box)
	var comb: Dictionary = comb_box["clues"].filter(func(c: Dictionary) -> bool: return c["id"] == "comb")[0]
	var seen_open := await bring_round(comb)
	check(seen_open != Vector2.INF, "lid open: the comb can be pointed at")
	g._living().toggle()
	await create_timer(0.9).timeout
	check((await bring_round(comb)) == Vector2.INF, "lid shut: nothing through the wood")
	# guidance by way, and Insight's words
	var mb := Items.make("music_box", rng, 0.0, 0)
	await put(mb)
	var inlay: Dictionary = mb["clues"].filter(func(c: Dictionary) -> bool: return c["id"] == "inlay")[0]
	g.lens_up = false
	g.eye_on = false
	check(g.guidance(inlay) == "", "a dealer's detail says nothing without Insight")
	g.eye_on = true
	check(g.guidance(inlay) == "Examine", "with Insight on: Examine")
	g.eye_on = false
	var bear := Items.make("pocket_watch", rng, 1.0, 4)
	g.item = bear
	var stamp: Dictionary = bear["clues"].filter(func(c: Dictionary) -> bool: return c["id"] == "tell")[0]
	check(g.guidance(stamp) == "", "a combined detail not yet shown says nothing")
	bear["spotted"] = ["tell"]
	check(g.guidance(stamp) == "Look closer", "once Insight has shown it: Look closer, with Insight off")
	check(g._eye_elsewhere([stamp]) == "I should examine the other side.", "hidden ones: the other side")
	check(g._eye_elsewhere([]) == "Some details may need a closer look.", "small ones left: a closer look")
	# the five with a maker's mark for the glass and their workmanship for Insight
	for kind: String in Items.CRAFT:
		var drawn := {}
		for v in 5:
			var it := Items.make(kind, rng, 1.0 if v > 0 else 0.0, v)
			g.item = it
			g.lens_up = false
			g.eye_on = false
			var craft: Dictionary = it["clues"].filter(func(c: Dictionary) -> bool: return c["id"] == "craft")[0]
			var maker: Dictionary = it["clues"].filter(func(c: Dictionary) -> bool: return c["id"] in Items.MARK_IDS)[0]
			check(g.guidance(maker) == "Look closer" and g.guidance(craft) == "", "%s v%d: the mark asks for the glass, without Insight" % [kind, v])
			g.lens_up = true
			check(InspectRules.readable(kind, maker, true, false) and not InspectRules.readable(kind, craft, true, false), "%s v%d: the glass alone reads the mark, not the workmanship" % [kind, v])
			check(InspectRules.readable(kind, craft, false, true), "%s v%d: Insight alone reads the workmanship" % [kind, v])
			check(not craft.has("fake") and not craft.has("mult") and String(craft["text"]) != "", "%s v%d: it prices nothing and accuses nothing" % [kind, v])
			var how: Array = Items.CRAFT[kind][2 if v in Items.CRAFT[kind][0] else 1]
			check(craft["tex"] == how[0] and craft["text"] == how[1], "%s v%d: the words are those of what is drawn" % [kind, v])
			drawn[craft["text"]] = true
			it["found"] = []
			var before := Items.estimate(it)
			it["found"] = ["craft"]
			check(Items.estimate(it) == before, "%s v%d: noting it moves no estimate" % [kind, v])
			check(g._found_types(it).is_empty(), "%s v%d: nothing to bargain with" % [kind, v])
		check(drawn.size() == 2, "%s: both looks are in use" % kind)
	# the first detail that needs both gets its two sentences, once, and the week remembers
	var watch := Items.make("pocket_watch", rng, 1.0, 4)
	await put(watch)
	var tell: Dictionary = watch["clues"].filter(func(c: Dictionary) -> bool: return c["id"] == "tell")[0]
	g.tutorial = -1
	g.lessons = []
	g.lens_up = false
	await bring_round(tell)
	await frames(10)
	check(not g.tutor.active(), "not before Insight has shown it")
	watch["spotted"] = ["tell"]
	await frames(10)
	check(g.tutor.active() and g.tutor.tag == "combined", "shown and in view: the note comes (%s)" % g.tutor.tag)
	watch["found"].append("tell")
	await create_timer(0.8).timeout
	check(not g.tutor.active() and "combined" in g.lessons, "read: it goes, and is remembered")
	g.queue.clear()
	watch["found"] = []
	await frames(10)
	check(not g.tutor.active(), "never again")
	var saved: Dictionary = g._save_data()
	check("combined" in saved["lessons"], "and the save keeps it")
	bear = Items.make("lantern", rng, 0.0, 0)
	g.item = bear
	bear["clues"] = bear["clues"].filter(func(c: Dictionary) -> bool: return InspectRules.way("lantern", c) == "normal")
	bear["found"] = []
	check(bear["clues"].is_empty() or g._eye_elsewhere([]) == "There's nothing else unusual here.", "only plain things left: nothing unusual")
	for c: Dictionary in bear["clues"]:
		bear["found"].append(c["id"])
	check(g._eye_elsewhere([]) == "I've examined everything I can find.", "all found: everything")
	print("ways: ", counts, "  tried ", tested, "  not reached ", unreached)
	if OS.get_environment("AUDIT") != "":
		var keys := rows.keys()
		keys.sort()
		var f := FileAccess.open("res://docs/CLUE_AUDIT.md", FileAccess.WRITE)
		f.store_string("# How each clue is appraised\n\nMade by `tests/clues.gd` (AUDIT=1) from the game's data; the ways are set in `scripts/inspect_rules.gd`.\nVersion 0 is the genuine piece for the older kinds; the frontier kinds' versions are their five variants.\nWays: %s.\n\n" % str(counts)
			+ "| Antique | Version | Clue | Description | Place | Way | Seen | Mechanism | Affects |\n|---|---|---|---|---|---|---|---|---|\n" + "\n".join(keys) + "\n")
		print("audit: %d rows" % keys.size())
	print("RESULT: clues, %d failures" % fails)
	quit(1 if fails > 0 else 0)
