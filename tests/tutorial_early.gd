extends SceneTree
## The first morning's tour with a player who doesn't wait to be told: each step waits for its own action, nobody calls before the shop has been shown,
## the door can only be answered by letting them in, saving and loading, skipping, the tool lessons, and the question buttons keeping
## their height through repeated looks at the piece. Windowed, it also saves a screenshot of every step (tools/shots/tut_*).
## Run: godot --headless -s tests/tutorial.gd
var g: Node3D
var fails := 0
var shots := DisplayServer.get_name() != "headless"
var tall := 80.0 if shots else 130.0       ## (headless measures the font larger: three lines at most there)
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
func gets_to(id: String, secs: float = 30.0) -> bool:
	var ok := await until(func() -> bool: return g.tutor.step_id() == id and g.tutor._done_for < 0.0, secs)
	check(ok, "reaches '%s' (at '%s', state %s)" % [id, g.tutor.step_id(), g.state])
	return ok
## Orientation, quickly (the catalogue opened and shut again and again, nothing bought), then Old Amos in.
func to_amos() -> void:
	await wait(0.5)
	await motion(Vector2(640, 250), Vector2(0, 90), false)           ## (the mouse moved: the view turns, here down)
	await gets_to("monitor")
	await wait(0.4)
	await key(KEY_C)
	await wait(0.8)
	await key(KEY_Q)
	await key(KEY_E)
	await wait(1.8)
	await gets_to("catalogue")
	g.open_catalogue()
	await gets_to("order")
	g.tutor._next.pressed.emit()                                      ## (nothing bought: "Not now")
	await gets_to("close")
	g.ui.close_supplies()
	await gets_to("back")
	await key(KEY_Q)
	check(await until(func() -> bool: return g.state == "at_door", 30.0), "Amos rings")
	await wait(0.4)
	await key(KEY_C)
	await gets_to("admit")
	g.turn_away()
	check(g.state == "at_door" and g.visitor.get("tutorial", false), "refusing him is held back")
	g.buzz_in()
	check(await until(func() -> bool: return g.state == "talk", 40.0), "he comes in")
	await read_on()
	await gets_to("inspect")
func offer_and_finish() -> void:
	if g.tutor.step_id() == "notes":
		g.tutor._next.pressed.emit()                          ## (the notes are read: "Got it")
	if g.state != "haggle":
		await gets_to("offer")
		g.start_haggle()
	await wait(0.6)
	g.accept_ask()
	check(await until(func() -> bool: return g.state == "idle", 40.0), "the deal is done")
	await gets_to("ready")
	check(g.state == "idle", "nobody rings over the last word")
	check(await until(func() -> bool: return not g.tutor.active(), 10.0) and g.tutorial == -1 and g.tutor.allows("refuse"), "the shop is open")
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	# ---- the view, first person: the mouse turns it; held still while waiting for customers; no turn while the cursor is wanted
	await new_game()
	await wait(1.0)
	check(g.free_look, "behind the counter with nobody there, the mouse is on the view")
	var y: float = g.look_yaw
	await motion(Vector2(640, 360), Vector2(-200, 0), false)
	check(g.look_yaw > y + 0.2, "the view turns the way the mouse moves (%.2f)" % g.look_yaw)
	y = g.look_yaw
	await motion(Vector2(640, 360), Vector2(0, -3000), false)
	await motion(Vector2(640, 360), Vector2(-90000, 0), false)
	check(g.look_yaw <= 1.351 and g.look_yaw >= -1.6001, "the turn stays within its limits, however far the mouse goes (%.2f)" % g.look_yaw)
	await key(KEY_Q)
	await wait(0.4)
	check(g.free_look and absf(g.look_yaw) < 0.01, "Q straightens the view, and the mouse still turns it")
	await key(KEY_TAB)
	await wait(0.3)
	check(not g.free_look, "Tab: the cursor, for the buttons")
	y = g.look_yaw
	await motion(Vector2(640, 360), Vector2(-300, 0), false)
	check(is_equal_approx(g.look_yaw, y), "...and the mouse turns nothing meanwhile")
	await key(KEY_TAB)
	await wait(0.3)
	check(g.free_look, "Tab again: back to looking")
	# what the dot is on
	g.look_pitch = -0.43
	g.look_yaw = 0.0
	await wait(1.2)
	var hot: Array = g.hot_at_aim()
	check(hot.is_empty() or hot[0] != "mat", "the empty counter is nothing the ring can use (%s)" % [hot])
	var pitch0: float = g.look_pitch
	var yaw0: float = g.look_yaw
	g._aim_click()
	await wait(0.3)
	check(g.free_look and is_equal_approx(g.look_pitch, pitch0) and is_equal_approx(g.look_yaw, yaw0), "clicking the empty counter locks nothing and moves nothing")
	await motion(Vector2(640, 360), Vector2(60, 0), false)
	check(g.look_yaw < yaw0, "...and the mouse goes on turning the view")
	g._aim_at(Vector3(4.2, 1.0, 0.27))
	await wait(1.2)
	hot = g.hot_at_aim()
	check(not hot.is_empty() and hot[0] == "bench", "the dot on the workbench finds it (%s)" % [hot])
	g._aim_at(g.monitor_screen)
	await wait(1.2)
	hot = g.hot_at_aim()
	check(not hot.is_empty() and hot[0] == "monitor", "the dot on the monitor finds it (%s)" % [hot])
	await new_game()                                        ## (a fresh tutorial: the marks above were made by hand)
	root.size = Vector2i(960, 540)                          ## a smaller window from here on
	await wait(0.5)
	# ---- everything done early, with the piece in hand, before being asked
	await to_amos()
	g.start_inspect()
	await wait(0.8)
	g.want_q = Quaternion(Vector3.UP, 1.2) * g.rest_q
	g._living().toggle()
	await frames(5)
	g._living().toggle()
	g._living().wind()
	await frames(5)
	g.toggle_lens()
	await frames(5)
	g.toggle_lens()
	g.set_eye(true)
	await frames(5)
	g.set_eye(false)
	for c: Dictionary in g.item["clues"]:                    ## every detail found early
		if not c["id"] in g.item["found"]:
			g.item["found"].append(c["id"])
	await gets_to("notes")
	await offer_and_finish()
	# ---- one detail early; put down and picked up again; paused; the rest done when asked
	await new_game()
	await to_amos()
	g.start_inspect()
	await wait(0.5)
	for c: Dictionary in g.item["clues"]:                    ## the damage (if any) and the small mark, early
		if InspectRules.way("music_box", c) in ["normal", "magnifier"]:
			g.item["found"].append(c["id"])
	await gets_to("turn")
	for i in 3:
		g.stop_inspect()
		await wait(0.8)
		check(g.tutor.step_id() == "turn" and "closer look at the music box" in g.tutor._text.text.replace("\n", " ") and g.tutor._note.visible, "put down, it says how to carry on")
		g.start_inspect()
		await wait(0.5)
	paused = true
	await wait(0.3)
	paused = false
	g.want_q = Quaternion(Vector3.UP, 1.2) * g.rest_q
	await gets_to("part")
	g._living().toggle()
	if await until(func() -> bool: return g.tutor.step_id() in ["works", "lens"], 5.0) and g.tutor.step_id() == "works":
		g._living().wind()
	await gets_to("eye")                                    ## (the small mark was noted before: the glass isn't asked for again)
	g.set_eye(true)
	await wait(0.6)
	check(g.tutor.step_id() == "eye", "Expert Insight alone, with nothing found by it, is not the lesson")
	for c: Dictionary in g.item["clues"]:
		if not c["id"] in g.item["found"]:
			g.item["found"].append(c["id"])
	g.set_eye(false)
	if g.lens_up:
		g.toggle_lens()
	await gets_to("notes")
	await offer_and_finish()
	# ---- an offer straight away, before any of it
	await new_game()
	await to_amos()
	g.start_haggle()
	await wait(0.4)
	check(g.state == "talk", "an offer before any of it is refused")
	g.start_inspect()
	await wait(0.6)
	g.want_q = Quaternion(Vector3.UP, 1.2) * g.rest_q
	g._living().toggle()
	g._living().wind()
	await wait(0.6)
	for c: Dictionary in g.item["clues"]:
		if not c["id"] in g.item["found"]:
			g.item["found"].append(c["id"])
	await gets_to("notes")
	await offer_and_finish()
	DirAccess.remove_absolute("user://week.save")
	print("RESULT: tutorial_early, %d failures" % fails)
	quit(1 if fails > 0 else 0)
