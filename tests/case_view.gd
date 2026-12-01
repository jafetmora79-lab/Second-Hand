extends SceneTree
## The display case seen to choose a piece, the cleaning bar, and a lid worked while a later repair waits for tools. Screenshots
## tools/shots/cv_*. Windowed: godot --resolution 1280x720 -s tests/case_view.gd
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
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tools/shots/cv_%s.png" % n)
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.5)
	g.skip_tutorial()
	g.hints["off"] = true
	for l: String in ["bench"] + BenchTools.KINDS:
		g.lessons.append(l)
	g.queue.clear()
	g.state = "idle"
	g.money = 5000
	g.visits.next_in = 9999.0
	for kind: String in ["music_box", "compass", "lantern", "jug"]:
		g.visitor = {"type": "seller", "id": "trapper", "info": People.FOLK["trapper"]}
		g.item = Items.make(kind, g.rng, 0.0, 0)
		g.item["seller"] = "trapper"
		g._place_item()
		await wait(0.2)
		g._buy(40)
		await wait(0.8)
		g.state = "idle"
	g.visitor = {}
	# put them in the case under the counter
	var spots: Array = g.shop["decor"]
	var pick := [0, 1, 2, 3]
	for i in g.stock.size():
		var st: Dictionary = g.stock[i]
		st["slot"] = spots[mini(pick[i], spots.size() - 1)]
		(st["node"] as Node3D).global_transform = g._seat(st["node"], st["slot"])
	print("case spots ", spots)
	g.craft.delivered = ["cleaning"]
	g._equip()
	g.visits.next_in = 9999.0
	g.to_bench()
	await wait(2.2)
	g.open_selection()
	g.browsing = "case"
	await wait(1.8)
	var screen := root.get_visible_rect()
	for st: Dictionary in g.stock:
		var r: Rect2 = g.screen_rect_of(st["node"])
		check(screen.encloses(r), "%s whole on screen %s" % [st["item"]["kind"], r])
	await snap("1_case")
	g.stock = g.stock.slice(0, 1)
	await wait(1.5)
	await snap("2_case_one")
	var box: Dictionary = g.stock[0]
	g.fetch_piece(box)
	await wait(2.8)
	check(g.restoring, "the music box on the bench")
	(box["item"]["repair"]["done"] as Array).append_array(["case", "lid"])
	await wait(0.3)
	var mech := Mechanism.of(box["node"])
	g._lock_works()
	check(mech.locked, "its next repair waits for the screwdriver")
	var lv := box["node"].get_node("Living") as Living
	var lid: Dictionary = lv.parts.filter(func(p: Dictionary) -> bool: return p["type"] == "hinge")[0]
	var presses := 0
	for i in 3:
		var before := float(lid["target"])
		var lp: Vector2 = g.cam.unproject_position((lid["shape"] as CollisionShape3D).global_transform * (lid["shape"] as CollisionShape3D).shape.get_debug_mesh().get_aabb().get_center())
		for off: Vector2 in [Vector2.ZERO, Vector2(0, -20), Vector2(20, 0), Vector2(-20, 0), Vector2(0, 20), Vector2(0, -40)]:
			g._operate_part(lp + off)
			if float(lid["target"]) != before:
				presses += 1
				break
		await wait(0.9)
	check(presses == 3, "the lid opens and shuts again and again (%d of 3)" % presses)
	for d: Dirt in Dirt.all(box["node"], box["item"]):
		d.set_all(0.45)
		box["item"][Condition.KEYS[d.layer][0]] = 0.45
	g._rubbed = true
	await wait(0.4)
	await snap("3_bar")
	# the last specks come away by themselves
	g.select_tool("soft_brush")
	await wait(0.9)
	check("right button" in g.bench_guide(), "the card says how to reach the other sides: %s" % g.bench_guide())
	for d: Dirt in Dirt.all(box["node"], box["item"]):
		d.set_all(0.09)
		box["item"][Condition.KEYS[d.layer][0]] = 0.09
	g._rubbed = true
	await wait(0.3)
	check(absf(float(box["item"]["grime"]) - 0.09) < 0.01, "nine per cent left stays")
	for d: Dirt in Dirt.all(box["node"], box["item"]):
		d.set_all(0.045)
	g._rubbed = true
	await wait(0.3)
	check(float(box["item"]["grime"]) == 0.0, "under five per cent, it comes clean (%.3f)" % box["item"]["grime"])
	await snap("4_guide")
	print("RESULT: case_view, %d failures" % fails)
	quit(1 if fails > 0 else 0)
