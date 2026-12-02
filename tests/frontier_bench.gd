extends "res://tests/repairs.gd"
## The frontier collection on the real bench, with the game's own tools (needs docs/frontier/integration.patch):
##   - eligibility: with each kit in turn, only the tasks that equipment allows are offered, in an order that never strands one;
##   - every task of one piece per kind (all faults and marks) done with its tool at its mark, reachable from its side;
##   - parts: the damaged one shown until it's off, in the tray until its replacement is fitted, then the new one in place;
##   - value: rises for a genuine piece, never for a reproduction (whose stamps and tells stay), nothing paid or earned twice;
##   - a caller mid-task keeps everything; putting a piece back re-fits a part left off; saving and loading keeps progress.
## Run: godot --headless -s tests/frontier_bench.gd

const SHOW := ["buckle_silver_eagle", "revolver_ranchers_companion", "canteen_ranchers", "flask_longhorn_leather", "badge_county_sheriff"]
const BY_KIT := {"cleaning": ["case", "engraving", "grip", "covering", "leather", "decor", "cap_off", "cap_on", "strap_off", "strap_on", "cyl_off", "cyl_on"],
	"mechanical": ["stud_off", "stud_on", "pin_off", "pin_on", "straighten", "trig_oil", "cyl_oil"], "advanced": ["rust", "polish", "stitch"], "precision": ["stone"]}

func buy_piece(id: String) -> Dictionary:
	var d: Dictionary = FrontierItems.ITEMS[id]
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	g.item = FrontierItems.make(d["kind"], g.rng, 0.0, id, true)
	g.item["seller"] = "drifter"
	g._place_item()
	g._buy(20)
	await frames(3)
	return g.stock[-1]

func kits(n: int) -> void:
	g.craft.delivered = Craft.KITS.slice(0, n).map(func(k: Dictionary) -> String: return k["id"])
	g.craft.legacy = false
	g.tools_owned = g.craft.tools()

## A cleaning step, wiped as a scrub would leave it: only the layers it asks for.
func wipe(st: Dictionary, s: Dictionary) -> void:
	for layer: String in s["layers"]:
		var d := Dirt.of(st["node"], st["item"], layer)
		d.set_all(0.0)
		st["item"][Condition.KEYS[layer][0]] = 0.0
	g._rubbed = true
	await frames(4)

func work(st: Dictionary) -> void:
	var s := Mechanism.next_step(st["item"])
	if s["kind"] == "clean":
		await wipe(st, s)
		check(Mechanism.done(st["item"], s["id"]), "%s: %s" % [st["item"]["id"], s["text"]])
	else:
		await do_step(st)

func part(st: Dictionary, f: String, which: String) -> bool:
	var m := Mechanism.of(st["node"]) as FrontierBench
	var n: MeshInstance3D = (m._old if which == "old" else m._new).get(f)
	return n != null and n.visible

func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 31
	root.add_child(g)
	await frames(5)
	g.skip_tutorial()
	g.queue.clear()
	g.state = "idle"
	g.money = 2000
	# ---------------- all 25: data, steps, building with every fault
	var ids_seen := {}
	for id: String in FrontierItems.ITEMS:
		ids_seen[id] = true
		var d: Dictionary = FrontierItems.ITEMS[id]
		var it := FrontierItems.make(d["kind"], g.rng, 0.0, id, true)
		var n := Models.build(it)
		g.add_child(n)
		var m := Mechanism.attach(n, it)
		Dirt.prepare(n)
		Condition.ensure(it)
		var list := Mechanism.steps_of(it)
		var tiers: Array = list.filter(func(s: Dictionary) -> bool: return not s["id"] in ["cyl_off", "cyl_on"]).map(func(s: Dictionary) -> int:
			for i in 4:
				if s["id"] in BY_KIT[Craft.KITS[i]["id"]]:
					return i
			return -1)
		var sorted := tiers.duplicate()
		sorted.sort()
		var aimed := list.all(func(s: Dictionary) -> bool: return s["kind"] == "clean" or m.targets.has(s["id"]))
		check(m is FrontierBench and not -1 in tiers and tiers == sorted and aimed, "%s: %d tasks, cheapest equipment first, each with its place" % [id, list.size()])
		if id.begins_with("revolver"):
			check(list.all(func(s: Dictionary) -> bool: return s["kind"] != "tool" or s["id"] in ["cyl_off", "cyl_oil", "cyl_on", "trig_oil"]), "%s: only the cylinder and trigger need real work" % id)
		n.free()
	check(ids_seen.size() == 25, "25 unique variants")
	# ---------------- one of each kind, kit by kit
	for id: String in SHOW:
		kits(0)
		var st := await buy_piece(id)
		var it: Dictionary = st["item"]
		var m := Mechanism.of(st["node"]) as FrontierBench
		Condition.ensure(it)
		check(not Restore.actionable(it, g.tools_owned, g.craft), "%s: nothing offered without equipment" % id)
		var asking := int(it["value"])
		for f: String in it["faults"]:
			if m._new.has(f):
				check(part(st, f, "old") == (f != "stone") and not part(st, f, "new"), "%s: arrives with its %s damaged or missing" % [id, f])
		for level in range(1, 5):
			kits(level)
			if not g.restoring:
				await start(st)
			var guard := 0
			while guard < 20 and not Restore.step(it, g.tools_owned, g.craft).is_empty():
				guard += 1
				var s := Mechanism.next_step(it)
				var tier := -1
				for i in 4:
					if s["id"] in BY_KIT[Craft.KITS[i]["id"]]:
						tier = i
				check(tier < level, "%s: %s offered with %d kit(s)" % [id, s["id"], level])
				var before := int(it["value"])
				var cash: int = g.money
				if s["id"] == "cap_on" or s["id"] == "pin_on":        ## a caller, half-way through fitting it
					await take(s["tool"])
					await reach(st, m, s["id"])
					await hold_on(m, s["id"], 0.4)
					g.stop_restore(true)
					await wait(0.8)
					var f := String(s["fault"])
					check(not Mechanism.done(it, s["id"]) and Mechanism.done(it, String(f) + "_off") and not part(st, f, "old") and g.money == cash,
						"%s: set aside mid-fitting, the old part stays off, nothing paid" % id)
					await start(st)
				await work(st)
				if not Mechanism.done(it, s["id"]):
					break
				check(g.money == cash - int(s.get("cost", 0)), "%s: %s costs $%d, once" % [id, s["id"], int(s.get("cost", 0))])
				check(int(it["value"]) >= before, "%s: %s never lowers the price ($%d -> $%d)" % [id, s["id"], before, it["value"]])
				if s.has("fault") and s.get("final", false):
					var f := String(s["fault"])
					if m._new.has(f):
						await frames(3)
						check(part(st, f, "new") and not part(st, f, "old"), "%s: the replacement %s sits in place" % [id, f])
					var clue: Dictionary = (it["clues"] as Array).filter(func(c: Dictionary) -> bool: return c["id"] == f + "_fault")[0]
					check(clue.get("repaired", false), "%s: the %s now reads as mended" % [id, f])
			var left := Mechanism.next_step(it)
			if not left.is_empty():
				var needs := ""
				for i in 4:
					if left["id"] in BY_KIT[Craft.KITS[i]["id"]]:
						needs = Craft.KITS[i]["id"]
				check(not needs in g.craft.delivered, "%s: with %d kit(s), stops at %s, which needs the %s kit" % [id, level, left["id"], needs])
		check(Mechanism.next_step(it).is_empty() and Mechanism.fixed(it), "%s: every task done" % id)
		check(int(it["value"]) > asking, "%s: worth more restored ($%d -> $%d)" % [id, asking, it["value"]])
		var v := int(it["value"])
		var cash2: int = g.money
		var done_before: int = (it["repair"]["done"] as Array).size()
		for s: Dictionary in Mechanism.steps_of(it):
			m._complete(s)
		Condition.revalue(it)
		check(int(it["value"]) == v and g.money == cash2 and (it["repair"]["done"] as Array).size() == done_before, "%s: doing a task again pays and costs nothing" % id)
		g.stop_restore()
		await wait(0.8)
	# ---------------- a reproduction: restored, still a reproduction, worth no more
	kits(4)
	var fake := await buy_piece("flask_tourist_replica")
	var fit: Dictionary = fake["item"]
	var marks: Array = (fit["clues"] as Array).filter(func(c: Dictionary) -> bool: return c.get("fake", false)).map(func(c: Dictionary) -> String: return c["text"])
	var fv := int(fit["value"])
	await start(fake)
	for i in 20:
		if Mechanism.next_step(fit).is_empty():
			break
		await work(fake)
	check(Mechanism.next_step(fit).is_empty() and fit["fake"] and int(fit["value"]) == fv, "reproduction: restored, and still worth $%d" % fv)
	check((fit["clues"] as Array).filter(func(c: Dictionary) -> bool: return c.get("fake", false)).map(func(c: Dictionary) -> String: return c["text"]) == marks, "reproduction: its wrong stamp and tell are untouched")
	g.stop_restore()
	await wait(0.8)
	# ---------------- shelving with a part off; saving mid-work
	var cn := await buy_piece("canteen_copper_traveler")
	var c: Dictionary = cn["item"]
	await start(cn)
	while Mechanism.next_step(c)["id"] != "cap_on":
		await work(cn)
	var meters := str(c["repair"])
	g.stop_restore()
	await wait(0.8)
	check(not Mechanism.done(c, "cap_off") and part(cn, "cap", "old"), "put back on the shelf, a cap left off goes back on")
	await start(cn)
	await work(cn)                                            ## off again
	var covering := float(c["repair"].get("covering", 1.0))
	var kept := FileAccess.get_file_as_bytes(g.SAVE_PATH) if FileAccess.file_exists(g.SAVE_PATH) else PackedByteArray()   ## the player's own week
	g.cinematics = true
	g.save_game()
	g.cinematics = false
	var saved_done: Array = (c["repair"]["done"] as Array).duplicate()
	g.stop_restore()
	g.queue_free()
	await frames(5)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 77
	root.add_child(g)
	await frames(5)
	check(g.load_game(), "the week loads")
	await frames(5)
	var back: Array = g.stock.filter(func(st: Dictionary) -> bool: return st["item"].get("id", "") == "canteen_copper_traveler")
	check(back.size() == 1, "one copy of the canteen comes back")
	var b: Dictionary = back[0]["item"]
	await frames(3)
	check(b["repair"]["done"] == saved_done and Mechanism.done(b, "cap_off") and not Mechanism.done(b, "cap_on") and is_equal_approx(float(b["repair"].get("covering", 1.0)), covering),
		"its finished tasks come back (%s)" % str(b["repair"]["done"]))
	check(not part(back[0], "cap", "old") and not part(back[0], "cap", "new"), "no cap is duplicated: it is still off")
	check(b["faults"] == c["faults"] and b["marks"] == c["marks"], "its condition comes back")
	if kept.is_empty():
		DirAccess.remove_absolute(g.SAVE_PATH)
	else:
		var f := FileAccess.open(g.SAVE_PATH, FileAccess.WRITE)
		f.store_buffer(kept)
		f.close()
	print("RESULT: frontier_bench, %d failures" % fails)
	quit(1 if fails > 0 else 0)
