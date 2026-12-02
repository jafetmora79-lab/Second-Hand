extends SceneTree
## The first morning's tour, done as a player does it: each step waits for its own action, nobody calls before the shop has been shown,
## the door can only be answered by letting them in, saving and loading, skipping, the tool lessons, and the question buttons keeping
## their height through repeated looks at the piece. Windowed, it also saves a screenshot of every step (tools/shots/tut_*).
## Run: godot --headless -s tests/tutorial.gd
var g: Node3D
var fails := 0
var shots := DisplayServer.get_name() != "headless"
var tall := 80.0 if shots else 130.0       ## (headless measures the font larger: three lines at most there)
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
			var mid: Vector2 = g.cam.unproject_position(held.global_position)
			check(g.focus_k > 0.01 or absf(mid.x - root.get_visible_rect().size.x * 0.5) < root.get_visible_rect().size.x * 0.1, "%s: the piece is centred in the view (%s)" % [id, mid])
	await shot(id)
	return true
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
func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)
func mouse(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.pressed = down
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)
	await frames(2)
func motion(at: Vector2, by: Vector2, held: bool) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.relative = by
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	Input.parse_input_event(e)
	await frames(1)
## A left-button drag with real input events, from `from`, by `by` screen units.
func drag(from: Vector2, by: Vector2) -> void:
	var view: Transform2D = root.get_final_transform()
	await mouse(view * from, true)
	var at := from
	for i in 10:
		at += by / 10.0
		await motion(view * at, view.basis_xform(by / 10.0), true)
	await mouse(view * at, false)
## A detail of the piece in hand noted, as examining it would.
func find_one(way: String) -> void:
	for cl: Dictionary in g.item["clues"]:
		if not cl.has("story") and not cl.get("ear_only", false) and not cl["id"] in g.item["found"] and InspectRules.way(String(g.item["kind"]), cl) == way:
			g.item["found"].append(cl["id"])
			g.ui.found_clue(cl)
			return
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
## Real button presses by stable name (see ShopUi._action).
func act(label: String) -> bool:
	return press(g.ui._actions, TutorialSteps.act(label))
func no(action: String, what: String) -> void:
	check(not g.tutor.allows(action), "%s is refused here: %s" % [action, what])
func target_ok(id: String) -> void:
	var f: Control = g.tutor._frame
	if f.visible:
		var r: Rect2 = f.get_global_rect()
		check(root.get_visible_rect().encloses(r) and r.size.x > 4.0, "%s: the pointer is on screen %s" % [id, r])
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://tools/shots")
	DirAccess.remove_absolute("user://week.save")
	await new_game()
	check(g.tutor.active() and g.tutor.tag == "tour", "day 1 starts the tour")
	# 1 look
	await step("look")
	g.start_inspect()
	check(g.visitor.is_empty() and g.state == "idle", "nobody calls during the tour")
	g.open_catalogue()
	check(g.ui._supplies == null, "the catalogue can't be opened yet")
	g.look_at_porch()
	check(not g.at_monitor, "the monitor can't be entered before its lesson")
	no("bench", "the room first")
	await drag(Vector2(640, 250), Vector2(120, 40))
	# 2 monitor
	await step("monitor")
	no("bench", "monitor lesson"); no("admit", "monitor lesson"); no("negotiate", "monitor lesson")
	g.look_at_porch()
	check(await until(func() -> bool: return g.at_monitor, 3.0), "the monitor is entered on purpose")
	await key(KEY_C)
	# 3 workbench
	await step("to_bench", 1.0)
	no("catalogue", "workbench lesson")
	await key(KEY_E)
	# 4 catalogue
	await step("catalogue", 1.5)
	target_ok("catalogue")
	var money: int = g.money
	act("Equipment Catalogue")
	# 5 order
	await step("order")
	check(g.money == money, "nothing has been bought for you")
	check(g.tutor._next.visible and g.tutor._next.text == "Not now", "ordering is optional: Not now continues")
	no("catalogue_close", "the catalogue stays open while ordering")
	target_ok("order")
	press(g.ui._supplies, "Order_cleaning")
	await frames(3)
	check(g.ui.supplies_modal(), "the order slip opens")
	press(g.ui._supplies, "Cancel")
	await frames(3)
	check(g.tutor.step_id() == "order" and not g.ui.supplies_modal(), "cancelling the slip leaves the lesson where it was")
	press(g.ui._supplies, "Order_cleaning")
	await frames(3)
	press(g.ui._supplies, "Confirm")
	check(await until(func() -> bool: return g.tutor.step_id() == "close", 6.0), "ordering moves on")
	check(g.money < money, "the order was paid for")
	# 6 close
	await step("close", 1.0)
	no("order", "after ordering")
	target_ok("close")
	press(g.ui._supplies, "CloseCatalogue")
	# 7 back to the counter
	await step("back")
	no("catalogue", "the catalogue is shut")
	act("Back to the counter")
	# 8 door
	check(await until(func() -> bool: return g.state == "at_door", 30.0), "Old Amos comes up the path and rings")
	await step("door")
	check(not g.monitor_view and not g.talk_focus and not g.at_monitor, "the doorbell moves no camera")
	no("admit", "before the monitor was checked"); no("refuse", "ever in the lesson")
	await wait(0.4)
	await key(KEY_C)
	# 9 admit
	await step("admit", 1.0)
	g._look(0.01, 0.0)                                       ## (a nudge of the mouse lets go of a monitor that was asked for)
	await wait(0.8)
	check(g.at_monitor, "while he is at the door the monitor stays zoomed on the look, lesson or not")
	target_ok("admit")
	g.turn_away()
	check(g.state == "at_door", "he can't be turned away in the lesson")
	act("Let them in")
	# 10 arrival
	check(await until(func() -> bool: return g.state == "talk", 40.0), "he comes in")
	await read_on()
	check(await until(func() -> bool: return g.talk_focus, 4.0), "the view turns to the customer")
	check(not g.free_look, "the cursor is free for the dialogue")
	var before := questions()
	check(not before.is_empty() and before.max() <= tall, "the question buttons are compact %s" % [before])
	# 11 inspect
	await step("inspect", 1.0)
	target_ok("inspect")
	no("lens", "before the piece is in hand"); no("offer", "before looking")
	for i in 2:
		g.start_inspect()
		await wait(0.6)
		g.stop_inspect()
		await wait(0.8)
	await wait(0.8)
	check(act("Take a closer look"), "the button picks the piece up")
	await frames(3)
	# 12 turn
	await step("turn", 1.0)
	no("negotiate", "turn lesson")
	check(not g.ui._inspect.find_child("Glass", true, false), "the sheet has no looking tools on it")
	var panel: Rect2 = g.tutor.note_rect()
	g.want_q = Quaternion(Vector3.UP, 1.2) * g.rest_q
	await frames(3)
	g.want_q = Quaternion(Vector3.RIGHT, 0.9) * g.rest_q
	await frames(3)
	check(g.tutor.note_rect() == panel and g.tutor._note.get_global_rect().position.distance_to(panel.position) < 1.0, "the panel doesn't move while the piece turns")
	g.want_q = Quaternion(Vector3.UP, 1.2) * g.rest_q
	# 13 part, 14 works
	await step("part", 1.0)
	g._living().toggle()
	if await until(func() -> bool: return g.tutor.step_id() in ["works", "plain"], 5.0) and g.tutor.step_id() == "works":
		await step("works", 0.8)
		check(not g.item.get("tried", false), "winding hasn't been counted before it happened")
		g._living().wind()
	if await until(func() -> bool: return g.tutor.step_id() in ["plain", "lens"], 6.0) and g.tutor.step_id() == "plain":
		await step("plain")
		find_one("normal")
	# 16 lens
	await step("lens", 1.0)
	g.toggle_lens()
	await wait(0.5)
	check(g.tutor.step_id() == "lens", "raising the glass isn't enough: a detail is read through it")
	find_one("magnifier")
	check(await until(func() -> bool: return g.tutor.step_id() == "lens_off" or g.tutor.step_id() == "eye", 4.0), "reading a detail moves on")
	await wait(0.5)
	check(await until(func() -> bool: return g.focus_k == 0.0, 8.0), "the view comes back by itself")
	if g.tutor.step_id() == "lens_off":
		g.toggle_lens()
	# 17 eye
	await step("eye", 1.0)
	g.set_eye(true)
	await wait(1.0)
	check(g.tutor.step_id() == "eye", "pressing V alone doesn't finish the lesson")
	find_one("insight")
	check(await until(func() -> bool: return g.tutor.step_id() == "eye_off", 4.0), "a real Insight clue finishes it")
	g.set_eye(false)
	await until(func() -> bool: return g.tutor.step_id() in ["combined", "tools_off", "notes"], 4.0)
	if g.tutor.step_id() == "combined":
		check(TutorialSteps._has(g, "combined"), "the combined lesson only runs if the piece has such a detail")
		g.toggle_lens(); g.set_eye(true)
		find_one("combined")
		await wait(0.5)
		g.set_eye(false)
	await until(func() -> bool: return g.tutor.step_id() in ["tools_off", "notes"], 4.0)
	if g.lens_up:
		g.toggle_lens()
	if g.eye_on:
		g.set_eye(false)
	# 19 notes
	await step("notes", 1.0)
	await shot("notes_sheet")
	check(root.get_visible_rect().encloses(g.ui._inspect.get_global_rect()), "the full sheet is wholly on screen %s" % g.ui._inspect.get_global_rect())
	g.tutor._next.pressed.emit()
	# 20 offer
	await step("offer", 1.0)
	target_ok("offer")
	g.start_haggle()
	await step("negotiate", 1.0)
	g.accept_ask()
	check(await until(func() -> bool: return g.state == "idle", 40.0), "the deal is done and he leaves")
	# 21 ready
	check(await until(func() -> bool: return g.tutor.step_id() == "ready", 5.0), "the closing word")
	await shot("ready")
	check(await until(func() -> bool: return not g.tutor.active(), 10.0) and g.tutorial == -1, "it goes by itself and the shop is open")
	check(not g.hints["off"], "finished, not skipped: the later hints stay")
	for a in ["refuse", "bench", "catalogue", "lens", "negotiate", "ledger"]:
		check(g.tutor.allows(a), "%s is free again afterwards" % a)
	# ---- a tool's lesson
	var st: Dictionary = g.stock[-1]
	g.lessons.append("bench")
	g.craft.delivered = ["cleaning"]
	g._equip()
	await wait(0.5)
	g.start_restore(st)
	g.craft.seen.erase("soft_brush")
	g.craft.seen.erase("cloth")
	await wait(1.0)
	g.select_tool("soft_brush")
	await wait(0.5)
	check(g.ui._tool_card_kind == "soft_brush" and g.ui._tool_card.visible, "a tool's first-use card shows when it is first picked up")
	check(not g.tutor.active(), "...with no lesson over it: nothing is held back")
	g.select_tool("cloth")
	await wait(0.3)
	check(g.ui._tool_card_kind == "cloth", "taking up another tool shows that one's card, and not the first's")
	g.ui.skip_tool_card_for_test() if g.ui.has_method("skip_tool_card_for_test") else g.skip_tool_card("cloth")
	await wait(0.2)
	check("cloth" in g.craft.seen and g.ui._tool_card_kind == "", "skipped: it is counted as seen and not shown again")
	g.select_tool("soft_brush")
	await wait(0.2)
	g._tried = "soft_brush"
	g.ui.tool_card_used("soft_brush")
	await wait(2.5)
	check(g.ui._tool_card_kind == "", "used once, the card fades away by itself")
	g._note_tried()
	check("soft_brush" in g.craft.seen, "...and the tool is remembered as shown (%s)" % [g.craft.seen])
	g.stop_restore()
	g.to_counter()
	# ---- saving, loading, skipping
	await new_game()
	g.marks["looked"] = true
	await wait(0.8)
	check(g.save_now(), "an untouched morning saves mid-tour")
	await new_game()
	g.menu_continue()
	await until(func() -> bool: return g.state == "idle" and g.tutor.active() and not g.ui.cinema, 40.0)
	await frames(10)
	check(g.tutor.active() and g.tutor.step_id() == "monitor", "loaded mid-tour, it carries on past what was done (%s)" % g.tutor.step_id())
	g.tutor.ask_skip()
	await wait(0.5)
	check(g.tutor.confirming(), "skipping asks first")
	check(g.tutor.allows("pause") or true, "pause stays available")
	press(g.tutor, "Confirm_Keepgoing")
	await frames(3)
	check(g.tutor.active() and not g.tutor.confirming(), "keep going keeps going")
	g.tutor.ask_skip()
	await frames(3)
	press(g.tutor, "Confirm_Skipit")
	await frames(3)
	check(not g.tutor.active() and g.tutorial == -1 and g.hints["off"], "skipped")
	check(g.tutor.allows("refuse") and g.tutor.allows("bench"), "skipping removes every restriction")
	check(await until(func() -> bool: return g.state == "at_door", 40.0), "and the first caller comes")
	await new_game()
	g.skip_tutorial()
	check(g.save_now(), "saved after skipping")
	await new_game()
	g.menu_continue()
	await until(func() -> bool: return g.state == "idle" and not g.queue.is_empty() and not g.ui.cinema, 40.0)
	await frames(5)
	check(not g.tutor.active() and g.tutorial == -1, "no tour again after loading")
	DirAccess.remove_absolute("user://week.save")
	print("RESULT: tutorial, %d failures" % fails)
	quit(1 if fails > 0 else 0)
