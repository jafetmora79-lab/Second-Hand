extends SceneTree
## The workbench as a place to work: dirt the same from the first look to the shelf, choosing a piece from the displays, tools picked
## up off the bench, right button turning and working parts, no zoom, the lamp, finishing by itself, the guided first sitting, and
## the quicker pacing. Windowed it also saves screenshots (tools/shots/ws_*). Run: godot --headless -s tests/workshop.gd
var g: Node3D
var fails := 0
var shots := DisplayServer.get_name() != "headless"
func _initialize() -> void:
	Mechanism.all_needs = true                              ## (every piece needs everything, so the whole of each repair is exercised)
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok:
		fails += 1
func frames(n: int) -> void:
	for i in n:
		await process_frame
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func until(f: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		await process_frame
	return false
func shot(n: String) -> void:
	if not shots:
		return
	await frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/ws_%s.png" % n)
func button(b: MouseButton, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = down
	e.position = at
	g._unhandled_input(e)
func move(at: Vector2, by: Vector2, mask: int) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.relative = by
	e.button_mask = mask
	g._unhandled_input(e)
func step(id: String) -> bool:
	var ok := await until(func() -> bool: return g.tutor.step_id() == id and g.tutor._done_for < 0.0, 20.0)
	check(ok, "tutorial step %s (at '%s')" % [id, g.tutor.step_id()])
	return ok
func scrub_clean() -> void:
	var n: Node3D = g.restore_st["node"]
	for d: Dirt in Dirt.all(n, g.restore_st["item"]):
		d.set_all(0.0)
		g.restore_st["item"][Condition.KEYS[d.layer][0]] = 0.0
	g._rubbed = true
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://tools/shots")
	DirAccess.remove_absolute("user://week.save")
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.5)
	g.skip_tutorial()
	g.hints["off"] = false
	g.queue.clear()
	g.state = "idle"
	# ---- one condition from the first look
	g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
	g.item = Items.make("music_box", g.rng, 0.0, 0)
	g.item["seller"] = "trapper"
	g._place_item()
	g.state = "talk"
	g.start_inspect()
	await wait(1.2)
	var as_shown := float(g.item.get("grime", -1.0))
	var tarnish: Dictionary = {}
	for layer: String in Condition.layers(g.item):
		tarnish[layer] = Condition.amount(g.item, layer)
	check(as_shown == 1.0 and g.item_node.has_meta("dirt"), "dirty on the mat, as it came")
	await shot("1_appraisal_mat")
	var worth: int = int(g.item["value"])
	g.stop_inspect()
	g._buy(50)
	await wait(0.8)
	g.state = "idle"
	var st: Dictionary = g.stock[-1]
	check(int(st["item"]["value"]) == worth, "showing the dirt changed no value")
	for layer: String in tarnish:
		check(absf(Condition.amount(st["item"], layer) - float(tarnish[layer])) < 0.001, "the same %s on the shelf (%.2f)" % [layer, tarnish[layer]])
	for kind: String in ["lantern", "compass"]:
		g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
		g.item = Items.make(kind, g.rng, 0.0, 0)
		g.item["seller"] = "trapper"
		g._place_item()
		await frames(3)
		g._buy(40 if kind == "lantern" else 200)
		await wait(0.8)
		g.state = "idle"
	g.craft.delivered = ["cleaning"]
	g.tools_owned = []
	g._equip()
	await step("bench_ready")
	g.to_bench()
	check(await until(func() -> bool: return g.station() == g.Station.BENCH and g.ui.actions_owner == "bench", 5.0), "at the bench")
	var labels: Array = g.ui._actions.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion()).map(func(c: Button) -> String: return c.text)
	check("Select an antique" in labels and not labels.any(func(s: String) -> bool: return s.begins_with("Clean the")), "one way to choose, no list (%s)" % [labels])
	# ---- the guided first sitting
	await step("select")
	await shot("2_bench")
	g.open_selection()
	check(g.browsing != "", "looking at the %s display" % g.browsing)
	var displays: Array = g.ui._actions.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion()).map(func(c: Button) -> String: return c.text)
	check(["Vitrine", "Left shelf", "Right shelf"].all(func(label: String) -> bool: return label in displays), "each display is named directly")
	await step("choose")
	g.browsing = g.area_of(st["slot"])
	await wait(1.3)
	var at: Vector2 = g.cam.unproject_position((st["node"] as Node3D).global_position + Vector3(0, 0.05, 0))
	check(root.get_visible_rect().has_point(at) and g.piece_at(at).get("item") == st["item"], "pointing at the music box picks it (%s)" % at)
	var hover := InputEventMouseMotion.new()                 ## (the pointer put over it, in the game only)
	hover.position = at
	hover.global_position = at
	g._unhandled_input(hover)
	await frames(3)
	check(g.browse_over.get("item") == st["item"] and g.ui._tag.visible and g.ui._tag_name.text == st["item"]["name"], "pointed at, its name shows (%s)" % [g.ui._tag.visible])
	await shot("3_cabinet")
	var money: int = g.money
	g.fetch_piece(st)
	await wait(0.2)
	await shot("4_door")
	check(await until(func() -> bool: return g.restoring and g._bench_ready, 5.0), "fetched to the bench")
	check(g.restore_st == st and g.browsing == "" and g.tool_down and g.money == money and g.stock.size() == 3, "the right piece, nothing in your hand, nothing lost")
	for unit: String in ["L", "R"]:
		var holder: Node = g.shop["node"].find_child("ShelfDoors" + unit, true, false)
		await wait(0.4)
		check(holder == null or absf((holder.get_node("Leaf0") as Node3D).rotation.y) < 0.05, "doors %s shut again" % unit)
	await step("brush")
	var lamp_at: Vector2 = g.cam.unproject_position(Shop.WORK_LAMP_HEAD)
	check(g.lamp_at(lamp_at), "the lamp can be pointed at (%s)" % lamp_at)
	button(MOUSE_BUTTON_LEFT, lamp_at, true)
	button(MOUSE_BUTTON_LEFT, lamp_at, false)
	var light := g.shop["node"].find_child("BenchLight", true, false) as SpotLight3D
	check(g.bench_lamp and light.light_energy > 0.0, "it lights")
	var r: Rect2 = g.tool_rect("soft_brush")
	check(r.has_area() and root.get_visible_rect().encloses(r), "the brush lies in view %s" % r)
	check(g.tool_rect("screwdriver") == Rect2(), "no tool that hasn't arrived")
	button(MOUSE_BUTTON_LEFT, r.get_center(), true)
	button(MOUSE_BUTTON_LEFT, r.get_center(), false)
	check(not g.tool_down and g.tool_kind == "soft_brush", "clicking the brush takes it up")
	await step("insight")
	var eye_btn: Control = g.ui._look_tools.get_node("Insight/Insight")
	check(eye_btn.is_visible_in_tree() and not g.ui._look_tools.get_node("Glass").visible, "at the bench the Expert Insight button shows, with no glass (and no V to learn)")
	check(not g.seeking, "the dirt is not lit until asked for")
	eye_btn.pressed.emit()
	check(g.seeking and Mechanism.seeking, "the Expert Insight button lights the dirt")
	await step("brushed")
	await wait(0.8)
	var mid: Vector2 = g.cam.unproject_position((st["node"] as Node3D).global_position + Vector3(0, 0.05, 0))
	var grime0 := float(st["item"]["grime"])
	var q0: Quaternion = g.bench_q
	button(MOUSE_BUTTON_LEFT, mid, true)
	for i in 120:
		var p: Vector2 = mid + Vector2(sin(i * 0.5) * 90.0, -60.0 + float(i % 40) * 3.0)
		g.bench_mouse = p
		g._scrub(Vector2(26, 6), p)
		await process_frame
	await shot("5_brushing")
	button(MOUSE_BUTTON_LEFT, mid, false)
	check(float(st["item"]["grime"]) < grime0 - 0.01 and g.bench_q.angle_to(q0) < 0.001, "the left button brushes and turns nothing (%.2f)" % st["item"]["grime"])
	if g.tutor.step_id() == "brushed":
		var d := Dirt.of(st["node"], st["item"])
		d.set_all(0.5)
		st["item"]["grime"] = 0.5
	await step("turned")
	var grime1 := float(st["item"]["grime"])
	var lid_before: Array = (st["node"].get_node("Living") as Living).parts.map(func(p: Dictionary) -> float: return float(p.get("target", 0.0)))
	q0 = g.bench_q
	button(MOUSE_BUTTON_RIGHT, mid, true)
	var p2 := mid
	for i in 10:
		p2 += Vector2(12, 0)
		move(p2, Vector2(12, 0), MOUSE_BUTTON_MASK_RIGHT)
		await process_frame
	button(MOUSE_BUTTON_RIGHT, p2, false)
	check(g.bench_q.angle_to(q0) > 0.4, "a right drag on the piece turns it")
	var lid_after: Array = (st["node"].get_node("Living") as Living).parts.map(func(p: Dictionary) -> float: return float(p.get("target", 0.0)))
	check(lid_after == lid_before and is_equal_approx(float(st["item"]["grime"]), grime1), "and opens nothing, cleans nothing")
	await step("part")
	check("moving part" in g.tutor._text.text.to_lower(), "it asks for a moving part (%s)" % g.tutor._text.text)
	g.bench_turn("reset")
	await wait(0.5)
	var body: CollisionObject3D = g.bench_tools.item_body
	var living := st["node"].get_node("Living") as Living
	var opened := false
	var lid: Dictionary = living.parts.filter(func(p: Dictionary) -> bool: return p["type"] == "hinge")[0]
	var lp: Vector2 = g.cam.unproject_position((lid["shape"] as CollisionShape3D).global_transform * (lid["shape"] as CollisionShape3D).shape.get_debug_mesh().get_aabb().get_center())
	for off: Vector2 in [Vector2.ZERO, Vector2(0, -20), Vector2(20, 0), Vector2(-20, 0), Vector2(0, 20), Vector2(0, -40)]:
		var t0 := float(lid["target"])
		button(MOUSE_BUTTON_RIGHT, lp + off, true)
		button(MOUSE_BUTTON_RIGHT, lp + off, false)
		await frames(2)
		if float(lid["target"]) != t0:
			opened = true
			break
	check(opened, "a short right click works the lid")
	check(Mechanism.done(st["item"], "lid") or Mechanism.next_step(st["item"]).get("id", "") != "lid" or float(st["item"]["grime"]) > 0.15, "opening it counts for the repair step when that is next")
	# ---- no zoom
	var cam0: Transform3D = g.cam.transform
	var fov0: float = g.cam.fov
	var sc0: Vector3 = (st["node"] as Node3D).scale
	for i in 6:
		button(MOUSE_BUTTON_WHEEL_UP, mid, true)
		button(MOUSE_BUTTON_WHEEL_DOWN, mid, true)
		button(MOUSE_BUTTON_WHEEL_UP, mid, true)
	await wait(0.4)
	check(g.cam.transform.origin.distance_to(cam0.origin) < 0.001 and absf(g.cam.fov - fov0) < 0.01 and (st["node"] as Node3D).scale == sc0, "the wheel changes nothing at the bench (%.4f %.3f %s %s)" % [g.cam.transform.origin.distance_to(cam0.origin), absf(g.cam.fov - fov0), (st["node"] as Node3D).scale, sc0])
	# ---- Escape lays the tool down first
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	g._unhandled_input(esc)
	check(g.tool_down and not paused, "Escape puts the tool down, no pause")
	# ---- finishing by itself
	await step("clean")
	var value0: int = int(st["item"]["value"])
	(st["item"]["repair"]["done"] as Array).erase("lid")             ## (the lid was opened above, for that test: shut it again, so it is still to do)
	var lv0 := st["node"].get_node("Living") as Living
	for hp: Dictionary in lv0.parts:
		if hp["type"] == "hinge" and float(hp["target"]) < 0.5:
			lv0.toggle(String(hp["name"]))
	await wait(0.8)
	scrub_clean()
	await wait(1.2)
	check(not g._finishing and Mechanism.next_step(st["item"])["id"] == "lid", "cleaned, the lid is still to be opened: not finished yet (%s %s)" % [g._finishing, Mechanism.next_step(st["item"])])
	g.bench_turn("reset")
	await wait(0.6)
	living.toggle(String(lid["name"])) if float(lid["target"]) > 0.5 else null
	await wait(0.8)
	lp = g.cam.unproject_position((lid["shape"] as CollisionShape3D).global_transform * (lid["shape"] as CollisionShape3D).shape.get_debug_mesh().get_aabb().get_center())
	for off: Vector2 in [Vector2.ZERO, Vector2(0, -20), Vector2(20, 0), Vector2(-20, 0), Vector2(0, 20), Vector2(0, -40)]:
		button(MOUSE_BUTTON_RIGHT, lp + off, true)
		button(MOUSE_BUTTON_RIGHT, lp + off, false)
		await frames(2)
		if Mechanism.done(st["item"], "lid"):
			break
	check(Mechanism.done(st["item"], "lid"), "right-clicking the lid does its step")
	check(await until(func() -> bool: return g._finishing, 4.0), "nothing more to do with these tools: it finishes by itself")
	if not g._finishing:
		print("  debug: ", Restore.cleaning(st["item"], g.tools_owned), Restore.step(st["item"], g.tools_owned, g.craft), g._session)
	await wait(1.0)
	await shot("6_finished")
	var card: Control = g.ui._result
	check(card != null and root.get_visible_rect().encloses(card.get_global_rect()) and not card.get_global_rect().intersects(g.screen_rect_of(st["node"])), "the card is on screen, clear of the piece")
	check(int(st["item"]["value"]) >= value0, "valued once ($%d -> $%d)" % [value0, st["item"]["value"]])
	check(await until(func() -> bool: return not g.restoring, 8.0), "and goes back to its shelf")
	await wait(1.2)
	check((st["node"] as Node3D).global_position.distance_to(st["slot"]) < 0.4 and g.stock.size() == 3, "on its own shelf again")
	check(await until(func() -> bool: return "bench" in g.lessons, 5.0), "the first sitting is remembered (%s)" % [g.lessons])
	var paid := int(st["item"]["value"])
	g._restored(st)
	check(int(st["item"]["value"]) == paid, "finishing again pays nothing")
	var state_now: String = g.restore_state(st)
	check(state_now != "", "the finished piece can't be chosen (%s)" % state_now)
	g.fetch_piece(st)
	await wait(0.3)
	check(not g.restoring, "and isn't fetched")
	g.craft.delivered = ["cleaning", "mechanical"]
	g._equip()
	check(g.restore_state(st) == "" or Restore.unfinished(st["item"]) == false, "better tools make it choosable again if there's more")
	await wait(0.5)
	g.open_selection()
	await wait(1.3)
	await shot("7_selection_glint")
	g.close_selection()
	# ---- saving, the lamp remembered
	check(bool(g._save_data()["bench_lamp"]), "the lamp's switch is saved")
	Shop.light_front(g.shop["node"], true)                    ## (the day's opening shot, as a real week goes through)
	Shop.set_room_lights(g.shop["node"], 0.15)
	Shop.light_front(g.shop["node"], false)
	g.toggle_bench_lamp()
	g.toggle_bench_lamp()
	check(g.bench_lamp and is_equal_approx(light.light_energy, Shop.BENCH_LIGHT) and light.light_cull_mask & 1 != 0, "after the day's opening shot the lamp still lights the bench")
	# ---- pacing
	g.craft.delivered = []
	g.tools_owned = []
	check(g._pace_tier() == "idle" and Visits.PACE["gap"]["idle"] == [4.0, 8.0], "no tools: callers every 4-8 s")
	g.craft.orders = [{"id": "cleaning", "ordered": 1, "arrives": 2, "price": 45}]
	check(g._pace_tier() == "idle", "a kit on its way changes nothing")
	check(Visits.PACE["first"] == [3.0, 8.0], "the first of a day in 3-8 s")
	g.to_counter()
	await wait(1.5)
	await shot("8_counter_mat")
	print("RESULT: workshop, %d failures" % fails)
	DirAccess.remove_absolute("user://week.save")
	quit(1 if fails > 0 else 0)
