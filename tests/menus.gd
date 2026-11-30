extends SceneTree
## The menus, the tutorial and the contextual screen: main menu, new and continue, pause stops the callers, when saving is allowed,
## the magnifier and Expert Insight steps, speech dismissal, station states, empty displays. Headless: godot --headless --path . -s tests/menus.gd
var g: Node3D
var fails := 0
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
func until(f: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		await process_frame
	return false
func fresh() -> void:
	if g != null:
		g.queue_free()
		await process_frame
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.seed_override = 21
	root.add_child(g)
	await wait(0.6)
func esc() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.pressed = true
	Input.parse_input_event(e)
	await wait(0.25)
func labels(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return not b.is_queued_for_deletion()).map(func(b: Node) -> String: return (b as Button).text)
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	DirAccess.remove_absolute("user://settings.cfg")
	await fresh()
	check(g.state == "menu" and g.menus.open == "main", "the game opens on the main menu")
	var l := labels(g.menus)
	check("New game" in l and "Settings" in l and "Controls" in l and "Credits" in l and not l.any(func(s: String) -> bool: return s.begins_with("Continue")), "no save: no Continue (%s)" % [l])
	await wait(1.0)
	check(g.queue.is_empty(), "nothing starts behind the menu")
	g.menus.close()
	g.menu_new()
	await wait(0.5)
	check(g.state == "intro" and g.intro != null and g.queue.is_empty() and g.visits.next_in < 0.0, "a new game opens with the cinematic, nobody counting down")
	g.intro.finish()
	check(await until(func() -> bool: return g.state == "idle" and not g.ui.cinema and not g.queue.is_empty(), 40.0), "a new game opens day 1")
	var shown: int = g.get_children().filter(func(c: Node) -> bool: return c.has_node("Hit")).size()
	check(g.stock.is_empty() and shown == 0, "no stock, and nothing on show in the displays (%d pieces)" % shown)
	check(g.why_no_save() == "" and g.save_now() and g.has_save() and g.saved_day() == 1, "an untouched morning can be saved")
	# pause
	check(await until(func() -> bool: return g.visits.next_in >= 0.0, 10.0), "a caller is on the way")
	await esc()
	var left: float = g.visits.next_in
	check(paused and g.menus.open == "pause", "Escape pauses")
	await wait(1.0)
	check(is_equal_approx(g.visits.next_in, left), "the countdown to the caller stands still")
	await esc()
	check(not paused and g.menus.open == "", "Escape again resumes")
	# the tutorial
	check(await until(func() -> bool: return g.state == "at_door", 30.0) and g.tutorial == 1, "Old Amos rings, with the first tip")
	g.answer_door()
	await wait(1.5)
	g.buzz_in()
	check(await until(func() -> bool: return g.state == "talk" and g.item_node != null, 40.0) and g.tutorial == 2, "he comes in with the music box (tip %d)" % g.tutorial)
	check(g.item["kind"] == "music_box" and g.why_no_save() != "", "a day under way says it can't be saved")
	g.ui.set_process_input(false)
	var n := 0
	while g.ui._speech.visible and n < 20:
		g.ui.advance()
		n += 1
		await process_frame
	check(not g.ui._speech.visible and g.ui.actions_owner == "seller", "his words are dismissed by turning the pages (%d), the choices remain" % n)
	g.start_inspect()
	await wait(0.8)
	var notes: Rect2 = g.ui._inspect.get_global_rect()
	check(notes.size.x >= g.ui.NOTES_W - 1.0 and absf(notes.end.x - (g.ui.get_viewport_rect().size.x - 24.0)) < 2.0, "the empty notes keep their width, at the right edge (%s)" % notes)
	check(g.tutorial == 3 and not g.ui._bench_prompt.visible and not g.ui._hint.visible, "inspecting: tip 3, no bench button, no controls strip")
	g.want_q = Quaternion(Vector3.UP, 1.2) * g.rest_q
	await wait(0.3)
	check(g.tutorial == 4, "turned: scroll next (%d)" % g.tutorial)
	g.zoom = 0.6
	await wait(0.3)
	check(g.tutorial == 5, "zoomed: the glass next (%d)" % g.tutorial)
	g.toggle_lens()
	await wait(0.5)
	check(g.tutorial == 6 and g.lens.visible and g.lens.mag >= 1.5 and g.lens.mag <= 2.0, "the glass up: Insight next (%d)" % g.tutorial)
	g.set_eye(true)
	await wait(0.5)
	check(g.tutorial == 7 and g.eye.marks.size() <= 1 and g.eye.thought != "", "Insight: one detail, one thought (%s)" % g.eye.thought)
	g.set_eye(false)
	g._living().toggle()
	await wait(0.4)
	check(g.tutorial == 8, "the lid worked: read the notes (%d)" % g.tutorial)
	check(await until(func() -> bool: return g.tutorial == 9, 9.0), "then make an offer")
	g.start_haggle()
	await wait(0.3)
	check(g.tutorial == 10, "offering (%d)" % g.tutorial)
	g.skip_tips()
	check(g.hints["off"], "skipping the tips turns the hints off for this week")
	check(g.tutorial == -1 and g.state == "haggle" and Prefs.tutorial_done, "skipping leaves the deal as it was, and is remembered")
	g.accept_ask()
	check(await until(func() -> bool: return g.state == "idle", 40.0) and g.stock.size() == 1 and not g.ui._speech.visible, "bought, they leave, nothing said stays up")
	# stations
	check(g.station() == g.Station.COUNTER, "at the counter")
	g.to_bench()
	check(g.station() == g.Station.TO_BENCH, "the button sets off at once")
	g.to_bench()
	var t0 := Time.get_ticks_msec()
	await until(func() -> bool: return g.station() == g.Station.BENCH and g.ui.actions_owner == "bench", 3.0)
	var took := (Time.get_ticks_msec() - t0) / 1000.0
	check(took > 0.7 and took < 1.6, "the bench is ready after an unhurried walk, %.2f s" % took)
	g.open_catalogue()
	await wait(0.3)
	check(g.ui._supplies != null and g.ui._actions.modulate.a == 0.0, "the catalogue has the screen to itself")
	g.ui.close_supplies()
	await wait(0.3)
	check(g.ui._actions.modulate.a == 1.0, "and gives it back")
	g.to_counter()
	check(g.station() == g.Station.TO_COUNTER, "on the way back")
	await wait(1.4)
	check(g.station() == g.Station.COUNTER, "back")
	g.look_yaw = 0.0
	var e := InputEventKey.new()
	e.keycode = KEY_E
	e.pressed = true
	g._unhandled_input(e)
	check(g.station() == g.Station.TO_BENCH, "E sets off for the bench even when looking straight ahead")
	g.to_counter()
	await wait(1.4)
	# continue
	g.save_game()
	await fresh()
	check(labels(g.menus).any(func(s: String) -> bool: return s.begins_with("Continue")), "with a save: Continue")
	g.menus.close()
	g.menu_continue()
	check(g.intro == null, "continuing: no cinematic")
	check(await until(func() -> bool: return g.state == "idle" and not g.ui.cinema, 40.0) and g.stock.size() == 1, "continuing brings the shelf back")
	g.menus.show_pause()
	for pg in ["controls", "settings", "credits"]:
		g.menus._go(pg)
		await wait(0.1)
	g.menus.close()
	check(not paused, "every page opens and closes")
	print("RESULT: menus, %d failures" % fails)
	DirAccess.remove_absolute("user://week.save")
	quit(1 if fails > 0 else 0)
