extends SceneTree
## Progression and value. The bench isn't set up for the first three days; then Old Amos teaches it lesson by lesson (scripts/craft.gd),
## each unlocking work that couldn't be done before, at no charge. Materials a repair uses cost money, once. A piece's gain depends on its
## condition, authenticity, quality, damage and kind of repair; the appraisal works only from what the player knows. What's learned is
## kept with the week, and a week saved before there were lessons keeps every tool it had.
## Run: godot --headless -s tests/progression.gd
var fails := 0
var g: Node3D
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
	# ---------------- nothing at the bench until the first lesson
	check(g.craft.level == 0 and g.tools_owned.is_empty(), "a new week starts with nothing learned")
	var shown: Array = BenchTools.KINDS.filter(func(k: String) -> bool: return (g.bench_tools.models[k] as Node3D).visible)
	check(shown == BenchTools.KINDS, "all six tools lie on the roll from the start")
	check(g.craft.due(1) == 0 and g.craft.due(2) == 1, "with nothing bought, the first lesson waits for day 2")
	var money0: int = g.money
	var early: Dictionary = await buy("jug")
	await frames(5)
	var spent: int = money0 - g.money
	check(g.craft.level == 1 and g.tools_owned == ["soft_brush", "cloth"] and spent == 50, "your first purchase brings it, on day 1: brush and cloth, free (%s)" % ", ".join(g.tools_owned))
	check(g.stock.size() == 2 and g.stock[-1]["item"]["kind"] == "carved_bear" and g.ui._speech.visible and g.ui.speaker_id == "trapper", "Old Amos speaks, and leaves a bear to practise on")
	var needs: Array = Mechanism.steps_of(g.stock[-1]["item"]).filter(func(s: Dictionary) -> bool: return s.has("tool") and not String(s["tool"]) in g.tools_owned)
	check(needs.is_empty(), "the practice bear can be finished with what you've just learned")
	var second: Dictionary = await buy("toy_car")
	await frames(5)
	check(g.craft.level == 1 and g.stock.size() == 3, "it's taught once: no second bear")
	g.start_restore(early)
	await wait(0.5)
	check(g.restoring, "and the bench can be used")
	g.stop_restore()
	await wait(0.8)
	# ---------------- later lessons: practice brings them sooner, time brings them anyway
	check(g.craft.due(5) == 0, "the screwdriver isn't taught on day 5 with nothing cleaned")
	g.craft.cleaned = 2
	check(g.craft.due(5) == 2, "...it is with two pieces cleaned")
	g.craft.cleaned = 0
	check(g.craft.due(8) == 2, "...and on day 8 regardless")
	g.craft.level = 2
	g._grant_tools()
	check(g.craft.due(11) == 0 and g.craft.due(12) == 3, "tweezers, oil and rust: by day 12 at the latest")
	# ---------------- the wire brush isn't learned yet: rust stays
	var ln: Dictionary = await buy("lantern")
	g.start_restore(ln)
	await wait(1.0)
	g.select_tool("rust_brush")
	await wait(0.9)
	check(g.bench_tools.held != "rust_brush", "a tool not learned can't be taken up")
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
	# ---------------- the third lesson
	g.craft.level = 3
	g._grant_tools()
	check("rust_brush" in g.tools_owned and "oiler" in g.tools_owned, "learned: the oiler and the rust brush")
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
	g.craft.level = 2
	var cp: Dictionary = await buy("compass")
	var cm := Mechanism.of(cp["node"])
	(cp["item"]["repair"]["done"] as Array).append_array(["dial", "case", "pin_out"])   ## (the cleaning and the pin: tests/repairs.gd does those)
	g.start_restore(cp)
	await wait(1.0)
	check(Mechanism.next_step(cp["item"])["id"] == "oil_hinge", "the compass's next step is oiling its hinge")
	g.select_tool("oiler")
	await wait(1.0)
	check(g.bench_tools.held != "oiler", "but the oiler isn't learned: the step can't be done")
	g.stop_restore()
	await wait(0.8)
	var m1: int = g.money
	g.craft.level = 3
	g._grant_tools()
	check(g.money == m1, "learning costs nothing")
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
	check(wm.locked and wm.step_targets().is_empty(), "a watch's movement is precision work: not before the fourth lesson")
	g.stop_restore()
	await wait(0.8)
	g.craft.repaired = 2
	check(g.craft.due(15) == 4, "precision work comes on day 15 with two repairs done")
	g.craft.level = 4
	g.start_restore(wp)
	await wait(1.0)
	check(not wm.locked, "learned: the watch can be worked on")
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
	check(h.load_game() and h.tools_owned == owned and h.craft.level == 4 and not h.craft.legacy, "what's learned is kept with the week (%s)" % ", ".join(h.tools_owned))
	# ---------------- a week saved before the lessons
	var old: Dictionary = h._read_save()
	old.erase("craft")
	old["tools"] = ["soft_brush", "cloth", "screwdriver", "rust_brush"]
	old["day"] = 3
	var f := FileAccess.open(h.SAVE_PATH, FileAccess.WRITE)
	f.store_var(old)
	f.close()
	check(h.load_game() and "rust_brush" in h.tools_owned and "screwdriver" in h.tools_owned and h.craft.legacy and h.craft.level == 2, "an older week keeps the tools it had, bought ones too (%s)" % ", ".join(h.tools_owned))
	check(h.craft.allows({"kind": "pocket_watch"}), "...and may still work on a watch")
	h.delete_save()
	print("RESULT: progression, %d failures" % fails)
	quit(1 if fails > 0 else 0)
