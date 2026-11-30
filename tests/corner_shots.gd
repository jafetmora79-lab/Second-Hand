extends SceneTree
## Someone rings while a piece is on the bench: the door notice, the appraisal's tab and its card must not touch (windowed):
## tools/shots/corner_*.png.  godot --audio-driver Dummy --resolution 1353x749 --path . -s tests/corner_shots.gd
var g: Node3D
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func until(f: Callable, secs: float = 40.0) -> void:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end and not f.call():
		await process_frame
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/corner_%s.png" % n)
	var seen: Array = [g.ui._notice, g.ui._appraisal_tab, g.ui._appraisal].filter(func(c: Control) -> bool: return c != null and c.is_visible_in_tree() and c.modulate.a > 0.0)
	for i in seen.size():
		for j in range(i + 1, seen.size()):
			if (seen[i] as Control).get_global_rect().intersects((seen[j] as Control).get_global_rect()):
				fails += 1
				print("OVERLAP ", n, " ", (seen[i] as Control).get_global_rect(), " ", (seen[j] as Control).get_global_rect())
	print("shot ", n, ": ", seen.map(func(c: Control) -> Rect2: return c.get_global_rect()))
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/shots"))
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.seed_override = 21
	g.cinematics = false
	root.add_child(g)
	await wait(0.5)
	g.skip_tips()
	g.craft.delivered = ["cleaning"]
	g._equip()
	var it := Items.make("jug", RandomNumberGenerator.new(), 0.0, 0)
	it["grime"] = 1.0
	Condition.ensure(it)
	var node := Models.build(it)
	Dirt.prepare(node)
	g.add_child(node)
	node.global_transform = g._seat(node, g._free_shelf())
	g.stock.append({"item": it, "paid": 5, "node": node, "slot": g._free_shelf(), "record": {}})
	g.queue = [{"type": "seller", "id": "kid", "legit": true}]
	g.visits.next_in = -1.0
	g.to_bench()
	await wait(1.4)
	g.start_restore(g.stock[0])
	await wait(1.2)
	await shot("working")
	g._next_visitor()
	await until(func() -> bool: return g.state == "at_door")
	await wait(0.8)
	await shot("rung")
	g.ui.toggle_appraisal()
	await wait(0.4)
	await shot("rung_closed")
	g.ui.toggle_appraisal()
	await wait(0.4)
	await shot("rung_open")
	g.ui.toast("Someone's at the door. Finish what you're doing, then check the monitor (C).")
	await wait(0.4)
	await shot("rung_toast")
	print("RESULT: corner, %d overlaps" % fails)
	quit(1 if fails > 0 else 0)
