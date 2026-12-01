extends SceneTree
## Camera ownership, the doorbell, the zoom, and the one shop clock: Z lands on the middle (captured) or on the cursor (free),
## nothing snaps the view to the monitor, the customer is turned to smoothly and free look comes back after, and the clock only ever
## moves forward, in small steps, whatever is open, and agrees with the hands, the sky and the save.
## Run: godot --headless -s tests/consistency.gd
var g: Node3D
var fails := 0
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
func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	await frames(3)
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
func calm_shop() -> void:
	g.skip_tutorial()
	g.hints["off"] = true
	g.queue.clear()
	g.visits.next_in = 9999.0
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	await new_game()
	calm_shop()
	await wait(1.0)
	# ---- Z, with the mouse captured: the lens narrows on the middle and turns nothing
	var yaw := float(g.look_yaw)
	var fov0: float = g.cam.fov
	g.free_look = true
	await key(KEY_Z, true)
	await wait(0.8)
	check(g._zoom_fov and g._zoom_dir == Vector3.ZERO, "captured: the zoom narrows the lens on the ring, turning nothing")
	check(g.cam.fov < fov0 * 0.6, "captured: the view is closer (%.1f -> %.1f)" % [fov0, g.cam.fov])
	await key(KEY_Z, false)
	await wait(1.0)
	check(not g._zoom_fov and absf(g.cam.fov - fov0) < 2.0 and is_equal_approx(g.look_yaw, yaw), "released: the original view comes back (%.1f)" % g.cam.fov)
	# ---- Z, with a free cursor: toward the cursor's own ray, in viewport coordinates, however near the edge
	await key(KEY_TAB, true)
	await key(KEY_TAB, false)
	check(not g.free_look, "Tab gives the cursor")
	for at: Vector2 in [Vector2(0.5, 0.5), Vector2(0.06, 0.5), Vector2(0.94, 0.9), Vector2(0.5, 0.05)]:
		var vp: Vector2 = root.get_visible_rect().size
		var px := at * vp
		var m := InputEventMouseMotion.new()
		m.position = px
		m.global_position = px
		Input.parse_input_event(m)
		await frames(3)
		await key(KEY_Z, true)
		await wait(0.9)
		check(g._zoom_fov and g._zoom_dir != Vector3.ZERO, "free cursor at %s: the zoom is aimed at the cursor" % [at])
		check((-g.cam.global_transform.basis.z).angle_to(g._zoom_dir) < 0.12, "...and that spot has come to the middle (%.3f rad off)" % (-g.cam.global_transform.basis.z).angle_to(g._zoom_dir))
		await key(KEY_Z, false)
		await wait(0.7)
	# ---- the doorbell moves nothing
	await new_game()
	g.skip_tutorial()
	g.hints["off"] = true
	check(await until(func() -> bool: return g.state == "at_door", 40.0), "the caller rings")
	await wait(1.5)
	check(not g.monitor_view and not g.at_monitor and not g.talk_focus, "the bell turns no camera and enters no monitor view")
	check(g.ui._notice != null, "the monitor is lit and the notification shows")
	var y0: float = g.look_yaw
	g.look_yaw = clampf(g.look_yaw + 0.4, -1.5, 1.3)
	await wait(1.0)
	check(not g.at_monitor, "looking near the monitor doesn't lock the view to it")
	g.look_yaw = y0
	# ---- on purpose: C enters, C or Q leaves, the old view returns
	await key(KEY_C, true)
	await key(KEY_C, false)
	await wait(0.6)
	check(g.at_monitor or g.door_engaged, "C is the way in")
	# ---- the customer: smooth turn, cursor free, dialogue; free look back afterwards
	g.buzz_in()
	check(await until(func() -> bool: return g.state == "talk", 40.0), "they come in")
	check(await until(func() -> bool: return g.talk_focus, 3.0), "the view is handed to the customer")
	await wait(0.7)
	var face: Vector3 = g.figure.global_position + Vector3(0, 1.4, 0)
	var dir: Vector3 = (face - g.cam.global_position).normalized()
	check((-g.cam.global_transform.basis.z).angle_to(dir) < 0.2, "within 0.7 s the customer is centred")
	check(not g.free_look, "the cursor is free for the dialogue")
	g.start_inspect()
	await wait(0.4)
	g.stop_inspect()
	g.start_haggle()
	await wait(0.4)
	g.accept_ask()
	check(await until(func() -> bool: return g.state == "idle", 40.0), "the deal ends")
	check(await until(func() -> bool: return g.free_look and not g.talk_focus and not g.monitor_view, 6.0), "after the visit the view is free again")
	# ---- the clock
	await new_game()
	g.skip_tutorial()
	g.hints["off"] = true
	await wait(0.5)
	var h: float = g.game_hour
	var worst := 0.0
	var backwards := false
	var hands_prev := 0.0
	var hand_back := false
	for i in 240:
		match i:
			20:
				g.ui.toggle_ledger()
			60:
				g.ui.toggle_ledger()
			80:
				g.to_bench()
			140:
				g.to_counter()
		await process_frame
		var now: float = g.game_hour
		worst = maxf(worst, now - h)
		backwards = backwards or now < h - 1e-6
		var minute: float = fposmod(-float(g.shop["clock_hands"][1].rotation.z), TAU) if not g.shop.get("clock_hands", []).is_empty() else 0.0
		if i > 0 and minute < hands_prev - 0.5 and not (hands_prev > TAU - 0.5):
			hand_back = true
		hands_prev = minute
		h = now
	check(not backwards, "the clock never runs backwards")
	check(worst < 0.05, "...and moves in small steps (largest %.4f h)" % worst)
	check(not hand_back, "the minute hand never spins backwards")
	check(absf(g.day_time - (g.game_hour - 8.0) / 12.0) < 0.0001, "the sky reads the same time as the hands")
	var hr: float = g.game_hour
	g.menus.open = "pause" if g.menus != null else ""
	await wait(0.5)
	g.menus.open = ""
	check(absf(g.game_hour - hr) < 0.05, "a pause isn't a jump")
	check(g.save_now(), "saved")
	var saved: float = g.game_hour
	await new_game()
	g.menu_continue()
	await until(func() -> bool: return g.state == "idle" and not g.ui.cinema, 40.0)
	check(absf(g.game_hour - saved) < 0.35, "the saved hour is the hour restored (%.2f -> %.2f)" % [saved, g.game_hour])
	# ---- the tour holds the clock at opening time
	await new_game()
	await wait(1.5)
	check(g.tutor.active() and absf(g.game_hour - 8.0) < 0.001, "during the tour it is still 08:00")
	DirAccess.remove_absolute("user://week.save")
	print("RESULT: consistency, %d failures" % fails)
	quit(1 if fails > 0 else 0)
