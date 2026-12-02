extends SceneTree
## Trying a mechanism while appraising: untried at first, "Try it" (or winding the key) shows how it works and finds what only
## working it shows. Windowed it saves tools/shots/ty_*. Run: godot --headless -s tests/try_it.gd
var g: Node3D
var fails := 0
func _initialize() -> void:
	Mechanism.all_needs = true                              ## (every piece needs everything, so the whole of each repair is exercised)
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	if not ok:
		fails += 1
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func button() -> Button:
	return g.ui._inspect.find_child("TryIt", true, false) as Button
func snap(n: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tools/shots/ty_%s.png" % n)
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.5)
	g.skip_tutorial()
	g.hints["off"] = true
	g.queue.clear()
	g.visits.next_in = 9999.0
	for kind: String in ["music_box", "toy_car", "compass", "pocket_watch", "camera", "snow_globe", "lantern", "candlestick_phone", "jug"]:
		g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
		g.item = Items.make(kind, g.rng, 0.0, 0)
		g.item["seller"] = "trapper"
		g._place_item()
		g.state = "talk"
		g.start_inspect()
		await wait(0.5)
		if kind == "jug":
			check(button() == null and Condition.working(g.item)[1] == "Not tested.", "a jug has nothing to try")
		else:
			check(button() == null and not g.ui._clues.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Try it") and Condition.working(g.item)[1] == "Not tested.", "%s: no Try it button; not tested" % kind)
			if kind == "music_box":
				var lid0: String = g.part_label("Lid")
				g._living().toggle("Lid")
				await wait(0.1)
				var lid1: String = g.part_label("Lid")
				check(lid0 != "" and lid1 != "" and lid0 != lid1 and (lid0 == "Close lid") == (float(g._living().parts[0]["target"]) < 0.5 or lid1 == "Open lid"), "the lid says what a click will do, and flips with it (%s, %s)" % [lid0, lid1])
				g._living().toggle("Lid")
				await snap("1_untried")
			g.try_mechanism()
			var t0 := Time.get_ticks_msec()
			while not g.item.get("tried", false) and Time.get_ticks_msec() - t0 < 12000:
				await process_frame
			await wait(0.4)
			var missed: Array = g.item["clues"].filter(func(c: Dictionary) -> bool: return Condition.MECH_CLUES.has(c["id"]) and not c["id"] in g.item["found"])
			check(g.item.get("tried", false) and missed.is_empty() and String(Condition.working(g.item)[1]).begins_with("Mechanism:"), "%s: tried -> %s" % [kind, Condition.working(g.item)[1]])
			var line: Array = Condition.appraisal(g.item).filter(func(r: Array) -> bool: return r[0] == "Works")
			check(line.is_empty() or line[0][1] != "untested", "%s: the bench's notes say so too" % kind)
			if kind in ["music_box", "compass"]:
				await wait(1.5)
				await snap("2_" + kind)
		g.stop_inspect()
		await wait(0.5)
	print("RESULT: try_it, %d failures" % fails)
	DirAccess.remove_absolute("user://week.save")
	quit(1 if fails > 0 else 0)
