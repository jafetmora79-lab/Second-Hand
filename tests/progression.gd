extends SceneTree
## Progression and value. The bench starts empty; its tools are ordered from the catalogue in four kits, paid for at once and delivered at
## the start of a later day (scripts/craft.gd). No money, no earlier kit or an order already placed: no order. Materials a repair uses cost
## money, once. A piece's gain depends on its condition, authenticity, quality, damage and kind of repair. Orders, deliveries and tools are
## kept with the week, and older saves keep what they had without paying.
## Run: godot --headless -s tests/progression.gd
var fails := 0
var g: Node3D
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
func buy(kind: String, fake := false, variant := 0) -> Dictionary:
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	g.item = Items.make(kind, g.rng, 1.0 if fake else 0.0, variant)
	g.item["seller"] = "drifter"
	g._place_item()
	g._buy(50)
	await frames(3)
	return g.stock[-1]
func face(st: Dictionary, local_dir: Vector3) -> void:
	g.bench_q = Quaternion(local_dir.normalized(), (g.cam.global_position - (st["node"] as Node3D).global_position).normalized())
	await frames(14)
func hold_on(mech: Mechanism, tn: String, t: float) -> void:
	g.bench_mouse = g.cam.unproject_position(mech.target_world(tn)[0])
	await frames(3)
	g._scrubbing = true
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		g.bench_mouse = g.cam.unproject_position(mech.target_world(tn)[0])
		await process_frame
	g._scrubbing = false
	await frames(3)
## A plain test piece's value dictionary: `kind`, worth `value` as found against a base of `base`, with these clues.
func piece(kind: String, value: int, base: int, clues: Array = [], fake := false) -> Dictionary:
	var it := {"kind": kind, "name": kind, "clues": clues, "fake": fake, "value": value, "found": [], "base": base, "grime": 1.0, "wear_seed": 3}
	Condition.ensure(it)
	return it
func cleaned(it: Dictionary) -> Dictionary:
	for layer: String in Condition.layers(it):
		it[Condition.KEYS[layer][0]] = 0.0
	return it
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 41
	root.add_child(g)
	await frames(5)
	g.skip_tutorial()
	g.queue.clear()
	g.state = "idle"
	# ---------------- an empty bench
	var shown := func() -> Array: return BenchTools.KINDS.filter(func(k: String) -> bool: return (g.bench_tools.models[k] as Node3D).visible)
	var board := func(id: String) -> bool:
		var groups: Array = g.shop["node"].find_children("Kit_%s_*" % id, "Node3D", true, false)
		return not groups.is_empty() and groups.all(func(n: Node3D) -> bool: return n.visible)
	check(g.tools_owned.is_empty() and shown.call().is_empty() and not g.bench_tools.get_node("ToolRoll").visible, "a new week: no tools, no roll")
	check(not board.call("mechanical") and not board.call("advanced") and not board.call("precision"), "...and nothing on the board or in the tray")
	check(g.bench_message([]) == "Your restoration bench needs equipment. Order supplies from the catalogue to get started.", "the bench says to order supplies")
	var early: Dictionary = await buy("jug")
	g.start_restore(early)
	check(not g.restoring, "nothing can be worked on without tools")
	# ---------------- ordering
	g.money = 40
	check(g.craft.status("cleaning", g.money) == "poor" and not g.order_kit("cleaning") and g.money == 40 and g.craft.orders.is_empty(), "$40 can't order the $45 kit: nothing paid")
	g.money = 1000
	check(g.craft.status("mechanical", g.money) == "locked" and not g.order_kit("mechanical") and g.money == 1000, "the repair kit waits for the cleaning kit")
	check(g.rent_note(45) == "This leaves $955; rent of $600 is due on day 7.", "the order says what it leaves against the rent (%s)" % g.rent_note(45))
	var spent0 := int(g.day_log["spent"])
	check(g.order_kit("cleaning") and g.money == 955 and int(g.day_log["spent"]) == spent0 + 45 and int(g.day_log["equipment"]) == 45 and g.craft.spent == 45, "ordered on day 1: paid at once, in the books")
	check(g.craft.status("cleaning", g.money) == "transit" and g.craft.order_of("cleaning")["arrives"] == 2, "in transit, due day 2")
	check(not g.order_kit("cleaning") and g.money == 955 and g.craft.orders.size() == 1, "it can't be ordered twice")
	check(g.craft.status("mechanical", g.money) == "locked", "ordered isn't delivered: the repair kit still waits")
	check(g.bench_message([]) == "Your cleaning kit is on its way. Expected delivery: Day 2.", "the bench says when it's due")
	check(g.tools_owned.is_empty(), "no tools before it arrives")
	g.day = 2
	g._deliveries()
	await frames(2)
	check(g.tools_owned == ["soft_brush", "cloth"] and shown.call() == ["soft_brush", "cloth"] and g.craft.status("cleaning", g.money) == "delivered" and g.craft.orders.is_empty(), "day 2: the brush and cloth are on the bench")
	check(g.shop["node"].find_child("Parcel", true, false) == null and not board.call("mechanical"), "no parcel left on the bench; the board still bare")
	g._deliveries()
	check(g.tools_owned.size() == 2, "delivered once")
	check(g.order_kit("mechanical") and g.craft.order_of("mechanical")["arrives"] == 4, "the repair kit, ordered day 2, is due day 4")
	g.day = 3
	g._deliveries()
	check(not "screwdriver" in g.tools_owned, "not on day 3")
	g.day = 4
	g._deliveries()
	check("screwdriver" in g.tools_owned and "oiler" in g.tools_owned and board.call("mechanical") and not board.call("advanced"), "day 4: the screwdriver and oiler, and their things on the board")
	g.start_restore(early)
	await wait(0.5)
	g.select_tool("soft_brush")
	await wait(0.2)
	check(g.restoring and g.ui._tool_card_kind == "soft_brush", "a new tool comes with its first-use card")
	g.stop_restore()
	await wait(0.8)
	# ---------------- without the advanced kit: rust stays
	var ln: Dictionary = await buy("lantern")
	g.start_restore(ln)
	await wait(1.0)
	g.select_tool("rust_brush")
	await wait(0.9)
	check(g.bench_tools.held != "rust_brush", "a tool that hasn't arrived can't be taken up")
	g.select_tool("soft_brush")
	await wait(0.9)
	var r0 := Condition.amount(ln["item"], "corrosion")
	await face(ln, Vector3.BACK)
	var mid: Vector2 = g.cam.unproject_position((ln["node"] as Node3D).global_position)
	for i in 40:
		g._scrub(Vector2(14 if i % 2 == 0 else -14, 3), mid)
		await process_frame
	await frames(3)
	check(Condition.amount(ln["item"], "corrosion") == r0 and float(ln["item"]["grime"]) < 1.0, "the soft brush takes the dirt but no rust: rust needs the wire brush")
	g.stop_restore()
	await wait(0.8)
	# ---------------- the advanced kit
	g.money = 1000
	check(g.order_kit("advanced") and g.craft.order_of("advanced")["arrives"] == 6, "the advanced kit, ordered day 4, is due day 6")
	g.day = 6
	g._deliveries()
	check("rust_brush" in g.tools_owned and "needle_thread" in g.tools_owned and "adhesive" in g.tools_owned and not "tweezers" in g.tools_owned and board.call("advanced"), "day 6: corrosion brush, needle and thread, adhesive (tweezers wait for the precision kit)")
	g.start_restore(ln)
	await wait(1.0)
	g.select_tool("rust_brush")
	await wait(1.0)
	await face(ln, Vector3.BACK)
	for i in 40:
		g._scrub(Vector2(14 if i % 2 == 0 else -14, 3), mid)
		await process_frame
	await frames(3)
	check(Condition.amount(ln["item"], "corrosion") < r0, "with it, the rust comes off (%.3f -> %.3f)" % [r0, Condition.amount(ln["item"], "corrosion")])
	g.stop_restore()
	await wait(0.8)
	# ---------------- a repair that needs a tool the bench hasn't got
	g.tools_owned.erase("oiler")
	var cp: Dictionary = await buy("compass")
	var cm := Mechanism.of(cp["node"])
	(cp["item"]["repair"]["done"] as Array).append_array(["dial", "case", "pin_out"])   ## (the cleaning and the pin: tests/repairs.gd does those)
	g.start_restore(cp)
	await wait(1.0)
	check(Mechanism.next_step(cp["item"])["id"] == "oil_hinge", "the compass's next step is oiling its hinge")
	g.select_tool("oiler")
	await wait(1.0)
	check(g.bench_tools.held != "oiler", "but with no oiler the step can't be done")
	g.stop_restore()
	await wait(0.8)
	g.tools_owned.append("oiler")
	g.bench_tools.set_owned(g.tools_owned)
	var m2: int = g.money
	g.start_restore(cp)
	await wait(1.0)
	g.select_tool("oiler")
	await wait(1.0)
	await face(cp, cm.view_of("hinge"))
	await hold_on(cm, "hinge", 0.4)
	check(Mechanism.done(cp["item"], "oil_hinge") and g.money == m2 - 3, "with it, the hinge is oiled, and the clock oil costs $3 (%d -> %d)" % [m2, g.money])
	await hold_on(cm, "hinge", 0.4)
	check(g.money == m2 - 3, "oiling it again costs nothing more")
	g.stop_restore()
	await wait(0.8)
	# ---------------- no money, no materials
	var wp: Dictionary = await buy("pocket_watch")
	(wp["item"]["repair"]["done"] as Array).append_array(["open", "brush"])
	wp["item"]["repair"]["dust"] = 0.0
	var wm := Mechanism.of(wp["node"])
	g.money = 2
	g.start_restore(wp)
	await wait(1.0)
	check(wm.locked and wm.step_targets().is_empty(), "a watch's movement is precision work: not before that kit")
	g.stop_restore()
	await wait(0.8)
	g.money = 1000
	var asked0: int = (g._rec("collector_b")["active_requests"] as Array).size()
	check(g.order_kit("precision") and g.craft.order_of("precision")["arrives"] == 9, "the precision kit, ordered day 6, is due day 9")
	g.day = 9
	g._deliveries()
	check(board.call("precision") and (g._rec("collector_b")["active_requests"] as Array).size() == asked0 + 1 and g.craft.spent == 530, "day 9: the manuals, and a collector's commission ($530 spent in all)")
	g.money = 2
	g.start_restore(wp)
	await wait(1.0)
	check(not wm.locked, "now the watch can be worked on")
	wm.set_back(true)
	await wait(0.7)
	g.select_tool("oiler")
	await wait(1.0)
	await face(wp, wm.view_of("jewel0"))
	for k in 3:
		await hold_on(wm, "jewel%d" % k, 0.3)
	check(not Mechanism.done(wp["item"], "oil") and g.money == 2, "with $2 in the till, the watch oil ($6) can't be bought: not oiled, nothing paid")
	g.money = 300
	g.stop_restore()
	await wait(0.8)
	# ---------------- the price of the work: never one flat percentage
	var plain := cleaned(piece("compass", 150, 150))
	var fine := cleaned(piece("compass", 330, 150))
	var dented := cleaned(piece("compass", 150, 150, [{"id": "dent", "damage": true, "mult": 0.85}]))
	var copy := cleaned(piece("compass", 12, 150, [{"id": "tell", "fake": true}], true))
	for it: Dictionary in [plain, fine, dented, copy]:
		it["cond0"] = {"dirt": 1.0, "tarnish": 0.6, "corrosion": 0.5}                     ## all as grimy, all cleaned
		Condition.revalue(it)
	var gp := float(plain["value"]) / 150.0
	var gf := float(fine["value"]) / 330.0
	var gd := float(dented["value"]) / 150.0
	check(gf > gp, "the same cleaning repays a fine piece more than a plain one (+%d%% against +%d%%)" % [roundi((gf - 1) * 100), roundi((gp - 1) * 100)])
	check(gd < gp, "and a dented one less (+%d%%)" % roundi((gd - 1) * 100))
	check(int(copy["value"]) == 12, "a copy gains nothing for it")
	var watch := piece("pocket_watch", 240, 240)
	var comp := piece("compass", 150, 150)
	watch["repair"] = {"done": [], "dust": 0.0, "fixed": true}
	comp["repair"] = {"done": [], "dust": 0.0, "fixed": true}
	check(Condition.fix_gain(watch) > Condition.fix_gain(comp), "a running watch is worth more of its price than a freed compass lid (+%d%% against +%d%%)" % [roundi(Condition.fix_gain(watch) * 100), roundi(Condition.fix_gain(comp) * 100)])
	var hidden := piece("compass", 150, 150, [{"id": "dent", "damage": true}])
	cleaned(hidden)
	check(Condition.gain(hidden, true) > Condition.gain(hidden), "the appraisal only counts damage the loupe has found (it can't give away a hidden dent)")
	# ---------------- kept with the week
	g.craft.delivered.erase("precision")
	g.money = 1000
	g.order_kit("precision")
	g.cinematics = true
	g.save_game()
	g.cinematics = false
	var owned: Array = g.tools_owned.duplicate()
	g.queue_free()
	await frames(3)
	var h: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	h.cinematics = false
	root.add_child(h)
	await frames(5)
	check(h.load_game() and h.tools_owned == owned and h.craft.delivered == ["cleaning", "mechanical", "advanced"] and h.craft.order_of("precision")["arrives"] == 12, "tools, kits and the order on its way are kept")
	check(h.craft.spent == 780 and not h.craft.legacy and "oiler" in h.craft.seen, "...and what was spent, and which tools have been tried (%d, %s)" % [h.craft.spent, ", ".join(h.craft.seen)])
	check((h.bench_tools.models["oiler"] as Node3D).visible and not h.shop["node"].find_children("Kit_mechanical_*", "Node3D", true, false).is_empty() and (h.shop["node"].find_children("Kit_mechanical_*", "Node3D", true, false)[0] as Node3D).visible, "the bench is set out again")
	# ---------------- older weeks keep what they had, free
	var write := func(d: Dictionary) -> void:
		var f := FileAccess.open(h.SAVE_PATH, FileAccess.WRITE)
		f.store_var(d)
		f.close()
	var old: Dictionary = h._read_save()
	old["craft"] = {"level": 3, "cleaned": 4, "repaired": 0, "legacy": false}       ## from the lessons
	old["tools"] = ["soft_brush", "cloth", "screwdriver", "tweezers", "oiler", "rust_brush"]
	var till := int(old["money"])
	write.call(old)
	check(h.load_game() and h.money == till and h.craft.delivered == ["cleaning", "mechanical", "advanced"] and h.craft.spent == 0 and (old["tools"] as Array).all(func(k: String) -> bool: return k in h.tools_owned) and h.tools_owned.size() == 9 and not h.craft.allows({"kind": "pocket_watch"}), "a week from the lessons keeps its three levels as kits, and every tool it had (tweezers too), paying nothing")
	old.erase("craft")
	old["tools"] = ["soft_brush", "cloth", "screwdriver", "rust_brush"]
	write.call(old)
	check(h.load_game() and (old["tools"] as Array).all(func(k: String) -> bool: return k in h.tools_owned) and h.tools_owned.size() == 6 and "oiler" in h.tools_owned and "pliers" in h.tools_owned and h.craft.delivered == ["cleaning", "mechanical"] and h.money == till, "an older week keeps its tools, a bought one too, and its repair kit is complete (%s)" % ", ".join(h.tools_owned))
	check(h.craft.allows({"kind": "pocket_watch"}), "...and may still work on a watch")
	old["craft"] = {"level": 0}
	old["tools"] = []
	write.call(old)
	check(h.load_game() and h.tools_owned.is_empty() and h.craft.delivered.is_empty(), "a week with nothing learned starts with an empty bench")
	h.delete_save()
	print("RESULT: progression, %d failures" % fails)
	quit(1 if fails > 0 else 0)
