extends SceneTree
## Pieces on a shelf stand evenly about its middle, and the shelf's doors open for a piece going in. Windowed shots: tools/shots/sl_*.png.
## Run: godot --path . --resolution 1280x720 -s tests/shelf_layout.gd
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/sl_%s.png" % n)
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
func look(g: Node3D, at: Vector3, from: Vector3) -> void:
	g.state = "shots"
	g.cam.global_transform = Transform3D(Basis.looking_at(at - from), from)
	g.cam.fov = 50.0
func run() -> void:
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.visits.next_in = -1.0
	g.queue = [{"type": "buyer", "id": "decorator"}]
	g.money = 2000
	var kinds := ["pocket_watch", "canteen", "music_box", "flask", "toy_car", "revolver"]
	var seen_open := false
	for i in kinds.size():
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(kinds[i], g.rng, 0.0)
		g._place_item()
		g._buy(50)
		for k in 12:
			await wait(0.1)
			for u in ["L", "R"]:
				var doors: Node = g.shop["node"].find_child("ShelfDoors" + u, true, false)
				var leaf := doors.get_node_or_null("Leaf0") as Node3D if doors != null else null
				if leaf != null and absf(leaf.rotation.y) > 0.3:
					seen_open = true
		g.state = "idle"
		if i == 0 or i == 2 or i == 5:
			var slot: Vector3 = g.stock[0]["slot"]
			var at: Vector3 = g.slot_world(slot)
			var from := at + (Vector3(1.4, 0.1, 0) if slot.x < -2.0 else Vector3(0, 0.1, 1.4))
			look(g, at, from)
			g.ui.hide_speech()
			await wait(0.8)
			await snap("%d_items" % [1, 2, 3][[0, 2, 5].find(i)])
	check(seen_open, "a shelf door opened while a piece went in")
	for st: Dictionary in g.stock:
		var n: Node3D = st["node"]
		var m: Dictionary = g.shelf_meta.get(st["slot"], {})
		if m.is_empty():
			continue
		var off := (n.global_position - (m["base"] as Vector3)).dot(m["axis"] as Vector3) / float(m["k"])
		check(absf(off) < 0.5, "%s stands %.2f from the middle of its shelf: never out at the ends" % [st["item"]["kind"], off])
	quit(1 if fails > 0 else 0)
