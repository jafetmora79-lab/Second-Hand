extends SceneTree
## After the first outside play-test: the door says no descriptions; cleaning is within reach (mostly open surfaces, and the bar counts
## only what the tools can do); V at the bench lights what is left and rings the place to mend. Windowed: tools/shots/pn_*.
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
func snap(n: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tools/shots/pn_%s.png" % n)
func ring(id: String) -> String:
	g.queue = [{"type": "seller", "id": id, "legit": true}]
	g._next_visitor()
	Engine.time_scale = 8.0
	var t0 := Time.get_ticks_msec()
	while g.state != "at_door" and Time.get_ticks_msec() - t0 < 15000:
		await process_frame
	Engine.time_scale = 1.0
	g.answer_door()
	await wait(2.5)
	return g.ui._page_text() if g.ui.has_method("_page_text") else String(g.ui.get("_babble_text"))
## Cleans what a player can see: the piece turned every way, its face brushed.
func brush_all(st: Dictionary, secs: float) -> void:
	var to_eye: Vector3 = (g.cam.global_position - g.BENCH_SPOT).normalized()
	var t0 := Time.get_ticks_msec()
	for v: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN]:
		if not g.restoring or g._finishing:
			return
		g.bench_q = Quaternion(v, to_eye)
		await wait(0.3)
		var box: Rect2 = g.screen_rect_of(st["node"])
		for p in 2:
			var y := box.position.y
			while y <= box.end.y and g.restoring and not g._finishing:
				var x := box.position.x
				while x < box.end.x:
					g._scrub(Vector2(26, 0), Vector2(x + 26, y))
					x += 26
				y += 12
				await process_frame
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.6)
	g.skip_tutorial()
	g.hints["off"] = true
	for l: String in ["bench"] + BenchTools.KINDS:
		g.lessons.append(l)
	g.queue.clear()
	g.state = "idle"
	g.money = 2000
	g.visits.next_in = 9999.0
	# ---- the door
	await ring("widow")
	var said := String(g.ui._babble_text)
	check(said == "*Bzzz.*" or said.begins_with("*Bzzz.*") and said.length() < 12, "a stranger at the door: the buzzer, no description ('%s')" % said)
	await snap("1_door_new")
	g.turn_away()
	await wait(14.0)
	g.rep["widow"] = {"visits": 3} if not g.rep.has("widow") else g.rep["widow"]
	g.rep["widow"]["visits"] = 3
	g.state = "idle"
	await wait(0.5)
	await ring("widow")
	said = String(g.ui._babble_text)
	check("Look at that, Mrs. Holt is back." in said, "someone known: '%s'" % said)
	await snap("2_door_known")
	g.turn_away()
	await wait(1.0)
	g.state = "idle"
	g.visitor = {}
	g.ui.hide_actions()
	g.ui.hide_speech()
	g.visits.next_in = 9999.0
	# ---- cleaning, with only the cleaning kit
	for kind: String in ["toy_car", "lantern", "music_box"]:
		g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
		g.item = Items.make(kind, g.rng, 0.0, 0)
		g.item["seller"] = "drifter"
		g._place_item()
		g._buy(30)
		await wait(0.8)
		g.state = "idle"
	g.visitor = {}
	g.craft.delivered = ["cleaning", "advanced"]
	g._equip()
	g.tools_owned.erase("tweezers")
	g.to_bench()
	await wait(2.0)
	for st: Dictionary in g.stock.duplicate():
		var kind := String(st["item"]["kind"])
		g.start_restore(st)
		await wait(1.2)
		var start: float = g.ui.bench_progress
		if kind == "toy_car":
			g.select_tool("soft_brush")
			await wait(0.9)
			g.set_seek(true)
			await wait(0.6)
			await snap("3_seek")
			check(g.seeking, "V lights what is left")
			g.set_seek(false)
		for tool: String in ["rust_brush", "cloth", "soft_brush"]:
			if g.restoring and not g._finishing and Restore.LAYER_TOOL.find_key(tool) in Condition.layers(st["item"]) and Condition.amount(st["item"], Restore.LAYER_TOOL.find_key(tool)) > 0.0:
				g.select_tool(tool)
				await wait(0.9)
				await brush_all(st, 20.0)
		await wait(0.2)
		var left: Array = Condition.layers(st["item"]).map(func(l: String) -> String: return "%s %.2f" % [l, Condition.amount(st["item"], l)])
		var share := Restore.clean_share(st["item"], g.tools_owned)
		check(is_equal_approx(share, 1.0) and (g._finishing or is_equal_approx(g.ui.bench_progress, 1.0)), "%s: two passes a side and the cleaning bar is at 100%% (%.2f, shown %.2f, from %.2f; left %s)" % [kind, share, g.ui.bench_progress, start, left])
		var fix := Restore.repair_share(st["item"], g.tools_owned, g.craft)
		check((fix < 0.0) == (Restore.doable(st["item"], g.tools_owned, g.craft) == 0), "%s: a repair bar only while there is repair to do (%.2f)" % [kind, fix])
		var card: String = g.bench_guide()
		check(not "additional equipment" in card.to_lower(), "%s: nothing said of tools you haven't got: %s" % [kind, card])
		if kind == "toy_car":
			await snap("4_after")
		if kind == "toy_car" and g.restoring and not g._finishing:
			await snap("5_bars")
		if g.restoring:
			g.stop_restore()
		await wait(1.6)
	print("RESULT: playnotes, %d failures" % fails)
	DirAccess.remove_absolute("user://week.save")
	quit(1 if fails > 0 else 0)
