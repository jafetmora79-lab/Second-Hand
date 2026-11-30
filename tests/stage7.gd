extends SceneTree
## Stage 7: only delivered equipment is offered, partial restoration, the loupe, Expert's Eye and arguing from evidence.
## Headless checks: godot --headless --path . -s tests/stage7.gd. Run windowed with "-- shots" for screenshots (tools/shots/s7_*.png).
var g: Node3D
var fails := 0
var shots := false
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
func snap(n: String) -> void:
	if shots:
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("res://tools/shots/s7_%s.png" % n)
func buy(kind: String, grime := 0.7, variant := 0) -> Dictionary:
	g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
	g.item = Items.make(kind, g.rng, 0.0, variant)
	g.item["grime"] = grime
	g._place_item()
	g._buy(40)
	await wait(0.5)
	g.state = "idle"
	g.visits.next_in = 999.0
	g.ui.hide_speech()
	g.ui.hide_actions()
	return g.stock[-1]
func texts(box: Node) -> Array:
	return box.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion()).map(func(c: Node) -> String: return (c as Button).text)
func deliver(id: String) -> void:
	g.craft.delivered.append(id)
	g._equip()
func run() -> void:
	shots = "shots" in OS.get_cmdline_user_args()
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.visits.next_in = 999.0
	g.money = 2000
	await wait(1.0)
	var lantern: Dictionary = await buy("lantern")
	# ---------------- ordered is not owned
	g.order_kit("cleaning")
	check(g.tools_owned.is_empty() and not Restore.actionable(g._conditioned(lantern["item"]), g.tools_owned, g.craft), "an order on its way gives no tools and no work")
	deliver("cleaning")
	g.to_bench()
	await wait(2.4)
	check(texts(g.ui._actions).any(func(t: String) -> bool: return "oil lantern" in t), "with the cleaning kit the rusty lantern is offered for what can be cleaned: %s" % [texts(g.ui._actions)])
	g.start_restore(lantern)
	await wait(1.5)
	check(texts(g.ui._tools) == ["1 Brush", "2 Cloth"], "only delivered tools in the bar: %s" % [texts(g.ui._tools)])
	check(not g.ui._hours_row.visible and g.ui._guide.visible and not g.ui._appraisal.visible and g.ui._appraisal_tab.visible, "at work: no hours buttons, one task strip, the appraisal folded")
	g.ui.toggle_appraisal()
	check(g.ui._appraisal.visible, "the appraisal unfolds")
	g.ui.toggle_appraisal()
	await wait(2.5)
	await snap("1_restoring")
	# partial: the dirt comes off, the rust stays, nothing is marked done
	for d: Dirt in Dirt.all(lantern["node"], lantern["item"]):
		if d.layer == "dirt":
			d.set_all(0.0)
			lantern["item"]["grime"] = 0.0
	g._rubbed = true
	await wait(0.6)
	check(g.restoring and g.bench_guide() == Restore.NONE, "dirt gone, rust beyond the kit: %s" % g.bench_guide())
	check(not Mechanism.done(lantern["item"], "case") and Condition.amount(lantern["item"], "corrosion") > 0.1 and Mechanism.of(lantern["node"]).button().is_empty(), "nothing unavailable is marked done or actionable")
	g._show_repair()
	check(g.ui._guide_shop.visible, "with a shortcut to the catalogue")
	await snap("2_no_more_work")
	g.stop_restore()
	await wait(1.0)
	g._bench_shown = false
	await wait(0.4)
	check(not texts(g.ui._actions).any(func(t: String) -> bool: return "oil lantern" in t), "the lantern leaves the bench's list")
	# a delivery brings it back
	deliver("mechanical")
	deliver("advanced")
	g._bench_shown = false
	await wait(0.4)
	check(texts(g.ui._actions).any(func(t: String) -> bool: return "oil lantern" in t), "the advanced kit delivered: it is offered again")
	g.start_restore(lantern)
	await wait(1.5)
	var guide: String = g.bench_guide().to_lower()
	check(texts(g.ui._tools).size() == 6 and ("rust" in guide or "wire" in guide), "and the rust is next: %s" % guide)
	g.to_counter()
	await wait(2.0)
	check(not g.restoring and not g.at_bench, "Q: put back, back to the counter")
	# precision work without its kit
	var watch: Dictionary = await buy("pocket_watch", 0.0)
	Condition.ensure(watch["item"])
	for l: String in Condition.layers(watch["item"]):
		watch["item"][Condition.KEYS[l][0]] = 0.0
	check(not Restore.actionable(watch["item"], g.tools_owned, g.craft), "a clean watch waits for the precision kit")
	deliver("precision")
	check(Restore.actionable(watch["item"], g.tools_owned, g.craft), "and is workable once it has come")
	# a caller during work
	g.to_bench()
	await wait(2.2)
	g.start_restore(watch)
	await wait(1.0)
	g.queue = [{"type": "buyer", "id": "decorator"}]
	g.visits.next_in = 0.05
	var t0 := Time.get_ticks_msec()
	while g.state != "at_door" and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	await wait(0.3)
	check(g.state == "at_door" and g.restoring and g.ui._notice.visible, "a ring during work: noted, work goes on")
	g.answer_door()
	await wait(1.0)
	check(not g.restoring, "answering sets the piece aside")
	g.turn_away()
	await wait(14.0)                                      ## until they have gone for good (their leaving ends the encounter)
	g.visits.next_in = 999.0
	g.state = "idle"
	g.ui.hide_speech()
	g.ui.hide_actions()
	g.to_counter()
	await wait(2.0)
	# ---------------- the loupe and the eye
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	g.item = Items.make("music_box", g.rng, 0.0, 4)            ## the copy with new screws
	g.item["floor"] = 5
	g.item["grime"] = 0.0
	g.ask = 120
	g.patience = 5
	g._place_item()
	g.state = "talk"
	g.start_inspect()
	await wait(1.2)
	g.toggle_lens()
	await wait(0.8)
	check(g.lens_up and g.lens.visible and g.lens._view.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "the loupe comes up and renders")
	if shots:                                                  ## the loupe over the underside's mark, then the eye
		g.want_q = Quaternion(Vector3.RIGHT, -2.15)
		g.zoom = 0.6
		await wait(1.2)
		var mark: Dictionary = g.item["clues"].filter(func(c: Dictionary) -> bool: return c["id"] == "mark")[0]
		var sp: Vector2 = g.cam.unproject_position(g.item_node.global_transform * (mark["pos"] as Vector3))
		Input.warp_mouse(root.get_final_transform() * sp)
		await wait(1.0)
		await snap("3_loupe_mark")
		g.lens.adjust(2.0)
		await wait(0.4)
		await snap("3b_loupe_closer")
		g.lens.adjust(-2.0)
		g.toggle_lens()
		g.item["found"].clear()
		g.want_q = Quaternion(Vector3.UP, -0.5)
		g.zoom = 0.7
		Input.warp_mouse(Vector2(60, 650))
		await wait(1.5)
		g.set_eye(true)
		await wait(0.8)
		if not g.eye.marks.is_empty():
			Input.warp_mouse(root.get_final_transform() * ((g.eye.marks[0][0] as Vector2) + Vector2(18, 14)))
		await wait(0.8)
		await snap("4_experts_eye")
		g.set_eye(false)
		g.item["found"].clear()
	g.set_eye(true)
	await wait(0.4)
	check(g.eye.visible and g.eye.marks.size() <= Expert.LIMIT and (g.eye.marks.size() > 0 or g.eye.thought != ""), "Expert's Eye marks what can be seen (%d) or says where to look: %s" % [g.eye.marks.size(), g.eye.thought])
	var clean := true
	for p: Dictionary in Expert.points(g.item):
		var line := String(p["line"]).to_lower()
		clean = clean and not ("fake" in line or "copy" in line or "genuine" in line or "$" in line)
	check(clean, "its words give no verdict")
	g.item["found"].erase("tell")
	check(not g.tactics().any(func(t: Array) -> bool: return t[0] == "evidence"), "no argument from evidence before it is found")
	g.set_eye(false)
	check(not g.eye.visible, "V again: the room comes back")
	g.item["found"].append("tell")
	check(Expert.points(g.item).all(func(p: Dictionary) -> bool: return p["id"] != "tell"), "a found detail is not pointed at again")
	g.set_eye(true)
	g.toggle_lens()
	g.start_haggle()
	await wait(0.4)
	check(not g.lens_up and not g.lens.visible and not g.eye_on and not g.eye.visible, "making an offer puts the loupe and the eye away")
	check(g.tactics().any(func(t: Array) -> bool: return t[0] == "evidence"), "once found, it can be said (%s, %s, found %s)" % [g.state, g.visitor.get("type", ""), g.item.get("found", [])])
	var a0: int = g.ask
	g.use_tactic("evidence")
	await wait(0.3)
	check(g.ask <= a0 and not g.tactics().any(func(t: Array) -> bool: return t[0] == "evidence"), "said once ($%d -> $%d)" % [a0, g.ask])
	g.decline()
	await wait(1.0)
	print("RESULT: stage7, %d failures" % fails)
	quit(1 if fails > 0 else 0)
