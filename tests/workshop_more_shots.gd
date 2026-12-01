extends SceneTree
## A second and third antique at the bench (the lantern and the compass), for screenshots (tools/shots/wb_*), and the week saved in the
## middle of a restoration. Run windowed: godot --resolution 1280x720 -s tests/workshop_more_shots.gd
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
func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/wb_%s.png" % n)
func new_game() -> void:
	if g != null:
		g.queue_free()
		await frames(3)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 8
	root.add_child(g)
	await wait(0.5)
func quiet() -> void:
	g.skip_tutorial()
	g.hints["off"] = true
	for l: String in ["bench"] + BenchTools.KINDS:
		if not l in g.lessons:
			g.lessons.append(l)
	g.queue.clear()
	g.state = "idle"
	g.visits.next_in = 9999.0
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://tools/shots")
	DirAccess.remove_absolute("user://week.save")
	await new_game()
	quiet()
	for kind: String in ["lantern", "compass", "jug", "dog_bank"]:
		g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
		g.item = Items.make(kind, g.rng, 0.0, 0)
		g.item["seller"] = "trapper"
		g._place_item()
		await frames(3)
		g._buy(20)
		await wait(0.8)
		g.state = "idle"
	g.visits.next_in = 9999.0
	g.craft.delivered = ["cleaning", "mechanical", "advanced"]
	g._equip()
	g.to_bench()
	await wait(2.2)
	g.open_selection()
	for a: String in g.browse_areas():
		g.browsing = a
		g.browse_over = {}
		for st: Dictionary in g.stock:
			if g.area_of(st["slot"]) == a:
				g.browse_over = st
				break
		await wait(1.4)
		await shot("1_display_" + a)
	var lantern: Dictionary = g.stock.filter(func(s: Dictionary) -> bool: return s["item"]["kind"] == "lantern")[0]
	g.browsing = g.area_of(lantern["slot"])
	await wait(1.0)
	g.fetch_piece(lantern)
	await wait(0.35)
	await shot("2_door_opening")
	await wait(2.2)
	check(g.restoring and g._bench_ready, "the lantern on the bench")
	await shot("3_lantern_ready")
	g.toggle_bench_lamp()
	g.select_tool("rust_brush")
	await wait(0.9)
	var at: Vector2 = g.cam.unproject_position((lantern["node"] as Node3D).global_position + Vector3(0, 0.07, 0))
	g.bench_mouse = at
	g._scrubbing = true
	for i in 50:
		var p := at + Vector2(sin(i * 0.4) * 45.0, float(i) - 25.0)
		g.bench_mouse = p
		g._scrub(Vector2(18, 4), p)
		await process_frame
	await shot("4_lantern_rust_brush")
	g._scrubbing = false
	for kind: String in ["cloth", "screwdriver", "tweezers", "oiler"]:
		g.select_tool(kind)
		await wait(0.9)
		g.bench_mouse = at
		g._scrubbing = true
		await wait(0.25)
		await shot("5_tool_" + kind)
		g._scrubbing = false
	g.put_tool_down()
	await wait(0.8)
	# ---- saved in the middle of the work
	var grime := float(lantern["item"]["grime"])
	var rust := Condition.amount(lantern["item"], "corrosion")
	g.cinematics = true
	g.save_game()                                          ## (the week written as it stands, the lantern still on the bench)
	await new_game()
	check(g.load_game(), "the week saved with the lantern on the bench loads")
	await wait(1.0)
	quiet()
	var again: Array = g.stock.filter(func(s: Dictionary) -> bool: return s["item"]["kind"] == "lantern")
	check(g.stock.size() == 4 and again.size() == 1 and not g.restoring, "loaded: one lantern, on its shelf, nothing lost (%d)" % g.stock.size())
	check(absf(float(again[0]["item"]["grime"]) - grime) < 0.002 and absf(Condition.amount(again[0]["item"], "corrosion") - rust) < 0.002 and g.bench_lamp, "its cleaning and the lamp kept")
	# ---- the compass, finished
	g.cinematics = false
	var compass: Dictionary = g.stock.filter(func(s: Dictionary) -> bool: return s["item"]["kind"] == "compass")[0]
	g.craft.delivered = ["cleaning"]
	g.tools_owned = []
	g._equip()
	g.to_bench()
	await wait(2.2)
	g.start_restore(compass)
	await wait(1.4)
	g.select_tool("cloth")
	await wait(0.9)
	for d: Dirt in Dirt.all(compass["node"], compass["item"]):
		d.set_all(0.0)
		compass["item"][Condition.KEYS[d.layer][0]] = 0.0
	g._rubbed = true
	await wait(1.8)
	check(g._finishing, "the compass finishes with the cleaning kit")
	await shot("6_compass_finished")
	await wait(4.5)
	check(not g.restoring and g.stock.size() == 4, "and goes back")
	await wait(0.8)
	await shot("7_back_at_bench")
	print("RESULT: workshop_more_shots, %d failures" % fails)
	DirAccess.remove_absolute("user://week.save")
	quit(1 if fails > 0 else 0)
