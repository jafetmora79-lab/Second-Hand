extends SceneTree
## Run with a disposable XDG_DATA_HOME. Exercises both versions via actual menu buttons.
var failed := false

func _initialize() -> void:
	run.call_deferred()

func wait_for(check: Callable, label: String, start: int) -> bool:
	var last := Time.get_ticks_usec()
	var frames := 0
	var worst := 0
	var first := last
	while not check.call():
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		frames += 1
		last = now
		if Time.get_ticks_msec() - start > 180000:
			push_error("Timed out: " + label)
			quit(1)
			return false
	print("[entry] %s %d ms, mean %.1f ms, worst %.1f ms, static %.1f MiB" % [
		label, Time.get_ticks_msec() - start, (last - first) / (1000.0 * maxi(frames, 1)),
		worst / 1000.0, OS.get_static_memory_usage() / 1048576.0])
	return true

func title_ready() -> bool:
	return current_scene != null and current_scene.menus != null and current_scene.menus.open == "main" and not curtain_present()

func curtain_present() -> bool:
	for node in current_scene.get_children():
		if node is CanvasLayer and node.layer == 100:
			return true
	return false

func press(prefix: String) -> void:
	for b: Button in current_scene.menus.find_children("*", "Button", true, false):
		if b.text.begins_with(prefix) and not b.disabled:
			b.pressed.emit()
			return
	push_error("Missing button " + prefix)
	failed = true

func run() -> void:
	if OS.get_environment("WAF_DISPOSABLE_PROFILE") != "1" or FileAccess.file_exists("user://week.save"):
		push_error("Use an empty, disposable profile for this benchmark.")
		quit(1)
		return
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	if not await wait_for(title_ready, "initial menu since engine start", 0): return
	for page in ["Settings", "Controls", "Credits"]:
		press(page)
		current_scene.menus.back()
		await process_frame
	var start := Time.get_ticks_msec()
	press("New game")
	if not await wait_for(func() -> bool: return current_scene is Node3D and current_scene.state == "intro", "new to intro", start): return
	var game := current_scene
	game.intro.finish()
	if not await wait_for(func() -> bool: return game.state == "idle" and not game.ui.cinema, "new to open shop (intro skipped)", start): return
	game.save_game()
	start = Time.get_ticks_msec()
	game.to_main_menu()
	if not await wait_for(title_ready, "return to menu", start): return
	start = Time.get_ticks_msec()
	press("Continue")
	if not await wait_for(func() -> bool: return current_scene is Node3D and current_scene.state == "idle" and not current_scene.ui.cinema and not current_scene.queue.is_empty(), "continue to open shop", start): return
	game = current_scene
	game.skip_tips()
	start = Time.get_ticks_msec()
	game.to_bench()
	if not await wait_for(func() -> bool: return game.station() == game.Station.BENCH, "walk to bench", start): return
	game.to_counter()
	if not await wait_for(func() -> bool: return game.station() == game.Station.COUNTER, "return to counter (round trip)", start): return
	start = Time.get_ticks_msec()
	if game.state == "idle" and game.visit_n == 0:
		game._next_visitor()
	if not await wait_for(func() -> bool: return game.state == "at_door", "first caller to door", start): return
	game.answer_door()
	game.buzz_in()
	if not await wait_for(func() -> bool: return game.state == "talk" and game.item_node != null, "first caller to item", start): return
	while game.ui._speech.visible:
		game.ui.advance()
		await process_frame
	start = Time.get_ticks_msec()
	game.start_inspect()
	await process_frame
	print("[entry] inspect action %d ms; state %s" % [Time.get_ticks_msec() - start, game.state])
	if game.state != "inspect": failed = true
	quit(1 if failed else 0)
