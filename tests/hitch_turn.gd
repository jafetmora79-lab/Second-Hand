extends SceneTree
## Frame times while turning the camera around after the first purchase and the ledger being opened and closed (windowed: xvfb-run).
## Prints each frame over 40 ms with where the camera was. Run: xvfb-run -a godot --path . -s tests/hitch_turn.gd
var g: Node3D
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func sweep(label: String) -> void:
	var worst := 0.0
	var n := 0
	var spikes: Array = []
	var last := Time.get_ticks_usec()
	var med := 20.0
	for pass_i in 2:
		for step in 160:
			var u := float(step) / 160.0
			g.look_yaw = lerpf(-1.55, 1.3, u) if pass_i == 0 else lerpf(1.3, -1.55, u)
			g.look_pitch = 0.0 if step < 80 else -0.25
			await process_frame
			var now := Time.get_ticks_usec()
			var ms := float(now - last) / 1000.0
			last = now
			n += 1
			if ms > maxf(45.0, med * 2.5):
				spikes.append("%.0fms@yaw%.2f/pitch%.2f" % [ms, g.look_yaw, g.look_pitch])
			worst = maxf(worst, ms)
			if n == 30:
				med = ms
	print("[%s] %d frames, worst %.0f ms, spikes: %s" % [label, n, worst, str(spikes)])
func run() -> void:
	DirAccess.remove_absolute("user://week.save")
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(3.0)
	g.skip_tutorial()
	await sweep("before anything")
	g.queue = [{"type": "seller", "id": "trapper", "legit": true}]
	g._next_visitor()
	var t0 := Time.get_ticks_msec()
	while g.state != "at_door" and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	g.buzz_in()
	t0 = Time.get_ticks_msec()
	while g.state != "talk" and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	await wait(2.0)
	g.accept_ask()
	await wait(6.0)
	print("state after buy: ", g.state, " stock ", g.stock.size(), " purchases ", g.purchases.size())
	await sweep("after the purchase")
	g.ui.toggle_ledger()
	await wait(1.5)
	g.ui.toggle_ledger()
	await wait(0.3)
	await sweep("after the ledger")
	quit()
