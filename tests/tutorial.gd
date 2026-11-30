extends SceneTree
## The first morning's tour, done as a player does it: each step waits for its own action, nobody calls before the shop has been shown,
## the door can only be answered by letting them in, saving and loading, skipping, the tool lessons, and the question buttons keeping
## their height through repeated looks at the piece. Windowed, it also saves a screenshot of every step (tools/shots/tut_*).
## Run: godot --headless -s tests/tutorial.gd
var g: Node3D
var fails := 0
var shots := DisplayServer.get_name() != "headless"
func _initialize() -> void:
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
func shot(name: String) -> void:
	if not shots:
		return
	await frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/tut_%s.png" % name)
## Waits for step `id`, lets it settle, checks it doesn't pass by itself, photographs it and what it covers.
func step(id: String, hold: float = 0.7) -> bool:
	var here := await until(func() -> bool: return g.tutor.step_id() == id and g.tutor._done_for < 0.0, 40.0)
	check(here, "step %s (at '%s', state %s)" % [id, g.tutor.step_id(), g.state])
	if not here:
		return false
	await wait(hold)
	check(g.tutor.step_id() == id and g.tutor._done_for < 0.0, "%s waits for you" % id)
	if g.tutor._note.visible:
		var note: Rect2 = g.tutor._note.get_global_rect()
		check(root.get_visible_rect().encloses(note), "%s: the note is on screen %s" % [id, note])
		var f: Control = g.tutor._frame
		check(not f.visible or not note.intersects(f.get_global_rect()), "%s: the note is clear of what it points at" % id)
		var held: Node3D = g.item_node if g.state == "inspect" else null
		if held != null:
			var piece: Rect2 = g.screen_rect_of(held)
			check(not note.intersects(piece), "%s: the note is clear of the piece %s %s" % [id, note, piece])
	await shot(id)
	return true
func next() -> void:
	g.tutor._next.pressed.emit()
func press(box: Node, begins: String) -> bool:
	for c in box.find_children("*", "Button", true, false):
		var b := c as Button
		if not b.is_queued_for_deletion() and b.is_visible_in_tree() and (b.text.begins_with(begins) or String(b.name) == begins):
			b.pressed.emit()
			return true
	return false
func read_on() -> void:
	var n := 0
	while (g.ui.speaking() or not g.ui._pages.is_empty()) and n < 30:
		g.ui.advance()
		n += 1
		await process_frame
func questions() -> Array:
	return g.ui._choices.get_children().map(func(b: Control) -> float: return b.size.y)
func new_game() -> void:
	if g != null:
		g.queue_free()
		await process_frame
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.seed_override = 21
	g.cinematics = false
	g.title_menu = false
	root.add_child(g)
	await frames(8)
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://tools/shots")
	DirAccess.remove_absolute("user://week.save")
	await new_game()
	check(g.tutor.active() and g.tutor.tag == "tour", "day 1 starts the tour")
	var mat: Vector3 = Shop.MAT + Vector3(0, 0.05, 0)
	await wait(2.5)
	var off: float = (-g.cam.global_transform.basis.z).angle_to((mat - g.cam.global_position).normalized())
	check(g.tutor.step_id() == "look_mat", "it waits for you to look at the table (%.2f rad off at the start)" % off)
	await step("look_mat")
	g.start_inspect()
	g.to_bench()
	g.open_catalogue()
	check(g.station() == g.Station.COUNTER and g.ui._supplies == null, "nothing else can be done yet")
	check(g.visitor.is_empty() and g.state == "idle", "nobody calls during the tour")
	g._aim_at(mat)
	await step("mat")
	next()
	await step("mat2")
	next()
	await step("look_monitor")
	g._aim_at(g.monitor_screen)
	await step("leave_monitor", 1.2)
	check(g.at_monitor, "the monitor still zooms in")
	g._aim_at(Vector3.ZERO)
	await step("to_bench")
	g.to_bench()
	await step("bench", 1.5)
	next()
	await step("bench2")
	next()
	await step("open_catalogue")
	var money: int = g.money
	g.open_catalogue()
	await step("kit")
	next()
	await step("cost")
	next()
	await step("order")
	check(g.money == money, "nothing has been bought for you")
	next()
	await step("back")
	check(g.ui._supplies == null and g.state == "idle" and g.visitor.is_empty(), "the catalogue is shut, and still nobody calls")
	g.to_counter()
	check(await until(func() -> bool: return g.state == "at_door", 30.0), "now Old Amos rings")
	await step("door")
	await wait(1.0)
	g._aim_at(g.monitor_screen)
	await step("admit", 1.0)
	g.turn_away()
	check(g.state == "at_door", "he can't be turned away in the lesson")
	g.buzz_in()
	check(await until(func() -> bool: return g.state == "talk", 40.0), "he comes in")
	await read_on()
	await step("ask", 1.0)
	var before := questions()
	check(not before.is_empty() and before.max() <= 80.0, "the question buttons are compact %s" % [before])
	g.talk("item")
	await read_on()
	await step("inspect", 1.0)
	for i in 3:
		g.start_inspect()
		await wait(0.6)
		g.tutor.at = g.tutor.at            ## (the step moves on once inspecting; the buttons are looked at on the way back)
		g.stop_inspect()
		await wait(0.8)
		if g.tutor.step_id() != "inspect":
			break
	g.start_inspect()
	await step("turn", 1.2)
	g.want_q = Quaternion(Vector3.UP, 1.2) * g.want_q
	await step("part", 1.0)
	g._living().toggle()
	if await until(func() -> bool: return g.tutor.step_id() == "works" or g.tutor.step_id() == "lens", 5.0) and g.tutor.step_id() == "works":
		await step("works", 1.2)
		g._living().wind()
	await step("lens", 1.0)
	g.toggle_lens()
	if await until(func() -> bool: return g.tutor.step_id() == "detail" or g.tutor.step_id() == "insight", 5.0) and g.tutor.step_id() == "detail":
		await step("detail")
		for c: Dictionary in g.item["clues"]:
			if not c.has("story") and not c.get("ear_only", false) and not c["id"] in g.item["found"]:
				g.item["found"].append(c["id"])
				break
	await step("insight", 1.0)
	g.set_eye(true)
	await step("insight2", 1.2)
	var note: Control = g.ui._insight
	check(note.visible and note.size.y < 260.0 and not note.get_global_rect().intersects(g.screen_rect_of(g.item_node)), "the Insight note is compact and clear of the piece %s" % note.get_global_rect())
	next()
	await step("appraise", 1.0)
	g.set_eye(false)
	if g.lens_up:
		g.toggle_lens()
	g.stop_inspect()
	await wait(1.2)
	var after := questions()
	check(after.is_empty() or after.max() <= 80.0, "after looking again and again the question buttons keep their height %s" % [after])
	await shot("buttons_after")
	g.start_haggle()
	await step("price", 1.0)
	next()
	await wait(0.8)
	g.accept_ask()
	check(await until(func() -> bool: return g.state == "idle", 40.0), "the deal is done and he leaves")
	await step("ready", 1.0)
	next()
	await step("ready2")
	next()
	check(await until(func() -> bool: return not g.tutor.active(), 5.0) and g.tutorial == -1, "the shop is open")
	check(not g.hints["off"], "finished, not skipped: the later hints stay")
	check(g.tutor.allows("refuse") and g.tutor.allows("bench"), "nothing is held back afterwards")
	# ---- a tool's lesson
	var st: Dictionary = g.stock[-1]
	g.craft.delivered = ["cleaning"]
	g._equip()
	await wait(0.5)
	g.start_restore(st)
	check(await until(func() -> bool: return g.tutor.active() and g.tutor.tag != "tour", 8.0), "a lesson starts with work on the bench (%s)" % g.tutor.tag)
	var tool: String = g.tutor.tag
	if g.tutor.step_id() == "tool_pick":
		await step("tool_pick")
		g.select_tool(tool)
	await step("tool_use", 1.5)
	var layer: String = Restore.LAYER_TOOL.find_key(tool)
	for d: Dirt in Dirt.all(st["node"], st["item"]):
		if d.layer == layer:
			d.set_all(0.0)
	st["item"][Condition.KEYS[layer][0]] = 0.2 * float(st["item"][Condition.KEYS[layer][0]])
	await step("tool_done")
	next()
	check(await until(func() -> bool: return tool in g.lessons, 5.0), "the lesson is remembered (%s)" % [g.lessons])
	g.stop_restore()
	g.to_counter()
	# ---- saving, loading, skipping
	await new_game()
	g.tutor.complete()
	await wait(1.0)
	check(g.save_now(), "an untouched morning saves mid-tour")
	await new_game()
	g.menu_continue()                                     ## (as from the title: load, then the morning)
	await until(func() -> bool: return g.state == "idle" and g.tutor.active(), 40.0)
	check(g.tutor.active() and g.tutor.step_id() == "look_mat", "loaded mid-tour, the tour starts again")
	g.tutor.ask_skip()
	await wait(0.5)
	await shot("skip")
	check(g.tutor.confirming(), "skipping asks first")
	press(g.tutor, "Confirm_Keepgoing")
	await frames(3)
	check(g.tutor.active() and not g.tutor.confirming(), "keep going keeps going")
	g.tutor.ask_skip()
	await frames(3)
	press(g.tutor, "Confirm_Skipit")
	await frames(3)
	check(not g.tutor.active() and g.tutorial == -1 and g.hints["off"], "skipped")
	check(await until(func() -> bool: return g.state == "at_door", 40.0), "and the first caller comes")
	await new_game()
	g.skip_tutorial()
	check(g.save_now(), "saved after skipping")
	await new_game()
	g.menu_continue()
	await until(func() -> bool: return g.state == "idle" and not g.queue.is_empty() and not g.ui.cinema, 40.0)
	check(not g.tutor.active() and g.tutorial == -1, "no tour again after loading")
	DirAccess.remove_absolute("user://week.save")
	print("RESULT: tutorial, %d failures" % fails)
	quit(1 if fails > 0 else 0)
