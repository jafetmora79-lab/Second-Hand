extends SceneTree
## Start-up and preparation timing of the real game (windowed): when the menu is usable, when the first caller's pieces are ready, and
## how long the rest takes once the player is waiting about in the shop, with the frame times meanwhile.
## Run: godot --path . --resolution 1280x720 -s tests/perf_start.gd -- --perf [--full-warmup]
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var t0 := Time.get_ticks_msec()
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	while Perf.menu_ready < 0 and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	var menu_t := Time.get_ticks_msec()
	if OS.get_cmdline_user_args().has("--menu-wait"):         ## how far the preparation gets while the player only sits on the menu
		for secs in [5, 10, 20, 40]:
			while Time.get_ticks_msec() - menu_t < secs * 1000:
				await process_frame
			print("[perf] on the menu for %d s: %d prepared, %d waiting" % [secs, Prep.warmed.size(), g.prep.pending()])
		quit()
		return
	var full := OS.get_cmdline_user_args().has("--full-warmup")
	if full and not OS.get_cmdline_user_args().has("--arrival"):
		await create_timer(0.5).timeout
		Perf.report()
		quit()
		return
	while not full and not (Prep.warmed.has("item:music_box:0") and Prep.warmed.has("person:trapper")) and Time.get_ticks_msec() - menu_t < 60000:
		await process_frame
	Perf.mark("first caller and the tutorial piece prepared (on the menu)")
	g.state = "idle"                                     ## the player waits about in the shop
	if OS.get_cmdline_user_args().has("--arrival"):
		await arrival(g)
	else:
		while g.prep.pending() > 0 and Time.get_ticks_msec() - menu_t < 180000:
			await process_frame
		Perf.mark("everything prepared")
	Perf.report()
	quit()

## The first caller: from the morning's opening to the piece standing on the mat, the frames that came late.
func arrival(g: Node3D) -> void:
	g._leave_title()
	g._start_day()
	await create_timer(1.0).timeout
	g._next_visitor()
	var t_start := Time.get_ticks_usec()
	var last := t_start
	var worst := 0.0
	var late := 0
	var frames_n := 0
	var answered := false
	var by_state := {}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		await process_frame
		var now := Time.get_ticks_usec()
		var d := float(now - last) / 1000.0
		last = now
		frames_n += 1
		if d > 33.0:
			late += 1
			by_state[g.state] = int(by_state.get(g.state, 0)) + 1
			if g.state != "idle":
				print("[perf]   late frame %.0f ms (state %s, %.1f s in)" % [d, g.state, float(now - t_start) / 1000000.0])
		worst = maxf(worst, d)
		if g.state == "at_door" and not answered:
			answered = true
			Perf.mark("caller at the door")
			g.answer_door()
		if answered and g.item_node != null and is_instance_valid(g.item_node) and g.state in ["talk", "inspect", "haggle"]:
			break
	Perf.mark("piece on the mat (state %s)" % g.state)
	print("[perf] arrival: %d frames, %d over 33 ms, worst %.0f ms, late frames by state %s" % [frames_n, late, worst, by_state])
