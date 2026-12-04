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
	check(await until(func() -> bool: return g.state == "walking" and not g.ui.cinema and g.visitor.get("tutorial", false), 40.0), "the intro hands off to Amos already approaching the window")
	var shown: int = g.get_children().filter(func(c: Node) -> bool: return c.has_node("Hit")).size()
	check(g.stock.is_empty() and shown == 0, "no stock, and nothing on show in the displays (%d pieces)" % shown)
	check(g.tools_owned == ["soft_brush", "cloth"] and g.craft.spent == 0, "the two starter tools are ready without a purchase")
	# pause
	await esc()
	var left: Vector3 = g.figure.position
	check(paused and g.menus.open == "pause", "Escape pauses")
	await wait(1.0)
	check(g.figure.position.is_equal_approx(left), "the approaching caller stands still")
	await esc()
	check(not paused and g.menus.open == "", "Escape again resumes")
	# the first caller (the tour itself is tests/tutorial.gd's)
	g.skip_tips()
	check(g.hints["off"] and g.tutorial == -1 and not g.tutor.active(), "skipping the tour turns the hints off for this week")
	check(await until(func() -> bool: return g.state == "at_door", 30.0), "Old Amos rings")
	g.answer_door()
	await wait(1.5)
	g.buzz_in()
	check(await until(func() -> bool: return g.state == "talk" and g.item_node != null, 40.0), "he comes in with the music box")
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
	check(not g.ui._bench_prompt.visible and g.ui._hint.visible, "inspecting: no bench button, the controls along the foot")
	g.toggle_lens()
	await wait(0.5)
	check(g.lens.visible and g.lens.mag >= 1.5 and g.lens.mag <= 2.0, "the glass up")
	g.set_eye(true)
	await wait(0.5)
	check(g.eye.thought != "", "Insight: the details in sight, one thought (%s)" % g.eye.thought)
	g.set_eye(false)
	g.toggle_lens()
	g.start_haggle()
	await wait(0.3)
	check(g.state == "haggle", "offering")
	g.accept_ask()
	check(await until(func() -> bool: return g.state == "idle", 40.0) and g.stock.size() == 1 and not g.ui._speech.visible, "bought, they leave, nothing said stays up")
	# The almanac unlocks a portrait by visit and a family by purchase.
	g.ui.toggle_ledger()
	var body: VBoxContainer = g.ui._ledger_body
	var people: GridContainer = body.get_child(0)
	var amos: Button = people.get_child(0).get_child(0)
	var stranger: Button = people.get_child(1).get_child(0)
	check(not amos.disabled and stranger.disabled, "the caller's portrait opens and unseen callers remain locked")
	amos.pressed.emit()
	check(body.find_children("*", "Label", true, false).any(func(n: Node) -> bool: return "1 visit" in n.text), "the portrait opens the existing visit record")
	g.ui._ledger_tabs["antiques"].pressed.emit()
	var antiques: GridContainer = body.get_child(0)
	check(antiques.get_child_count() == 1, "only the purchased antique family is listed")
	antiques.get_child(0).get_child(0).pressed.emit()
	check(body.find_children("*", "Label", true, false).any(func(n: Node) -> bool: return "Variants seen  1 /" in n.text), "the family displays seen and hidden variants")
	g.ui.toggle_ledger()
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
	var seen_before: Array = g.ledger_seen.get("music_box", []).duplicate()
	g.save_game()
	await fresh()
	check(labels(g.menus).any(func(s: String) -> bool: return s.begins_with("Continue")), "with a save: Continue")
	g.menus.close()
	g.menu_continue()
	check(g.intro == null, "continuing: no cinematic")
	check(await until(func() -> bool: return g.state == "idle" and not g.ui.cinema, 40.0) and g.stock.size() == 1, "continuing brings the shelf back")
	check(not seen_before.is_empty() and g.ledger_seen.get("music_box", []) == seen_before, "an inspected variant survives save and load")
	g.menus.show_pause()
	for pg in ["controls", "settings", "credits"]:
		g.menus._go(pg)
		await wait(0.1)
	g.menus.close()
	check(not paused, "every page opens and closes")
	print("RESULT: menus, %d failures" % fails)
	DirAccess.remove_absolute("user://week.save")
	quit(1 if fails > 0 else 0)
