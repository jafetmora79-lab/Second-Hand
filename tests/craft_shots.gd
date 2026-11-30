extends SceneTree
## The five antiques' workmanship details, a genuine and a copy of each: without the detail (as before), with it, with Insight on,
## and the maker's mark under the glass (tools/shots/craft_*). Windowed: godot --resolution 1280x720 -s tests/craft_shots.gd
var g: Node3D
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().get_region(Rect2i(340, 110, 600, 500)).save_png("res://tools/shots/%s.png" % n)
func face(c: Dictionary) -> Vector2:
	for k in 3:
		var q: Quaternion = (Quaternion(ClueMount.facing(g.item_node, c), Vector3(0, 0.55, 0.85).normalized()) * g.pivot.quaternion).normalized()
		g.want_q = q
		g.pivot.quaternion = q
		await wait(0.4)
	return g.cam.unproject_position(ClueMount.at(g.item_node, c))
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://tools/shots")
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.title_menu = false
	g.seed_override = 21
	root.add_child(g)
	await wait(0.5)
	g.skip_tutorial()
	g.hints["off"] = true
	g.lessons = ["combined"]
	g.queue.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for kind: String in Items.CRAFT:
		for v: int in [0, int(Items.CRAFT[kind][0][0])]:
			g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
			g.item = Items.make(kind, rng, 1.0 if v > 0 else 0.0, v)
			g.item["seller"] = "drifter"
			g._place_item()
			g.state = "talk"
			g.ask = 100
			g.start_inspect()
			await wait(3.2)
			var craft: Dictionary = g.item["clues"].filter(func(c: Dictionary) -> bool: return c["id"] == "craft")[0]
			var p := await face(craft)
			var art: Array = g.item_node.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return String(n.get_meta("clue_id", "")) == "craft")
			var overlays: Array = []
			if kind == "snow_globe":
				for m: MeshInstance3D in g.item_node.find_child("Inside", true, false).find_children("*", "MeshInstance3D", true, false):
					if m.material_overlay != null:
						overlays.append([m, m.material_overlay])
			for a: Node3D in art:
				a.visible = false
			for o: Array in overlays:
				o[0].material_overlay = null
			await wait(0.3)
			var name := "craft_%s_v%d" % [kind, v]
			await shot(name + "_before")
			for a: Node3D in art:
				a.visible = true
			for o: Array in overlays:
				o[0].material_overlay = o[1]
			await wait(0.3)
			await shot(name + "_after")
			g.set_eye(true)
			await wait(1.2)
			print(name, " seen ", g._in_sight(craft), " art ", art.size(), " overlays ", overlays.size(), " at ", p, " hint ", g.guidance(g._detail_at(p)))
			await shot(name + "_insight")
			g.set_eye(false)
			var mark: Dictionary = g.item["clues"].filter(func(c: Dictionary) -> bool: return c["id"] in Items.MARK_IDS)[0]
			var m := await face(mark)
			g.toggle_lens()
			root.warp_mouse(root.get_final_transform() * m)
			await wait(1.0)
			print(name, " mark seen ", g._in_sight(mark), " hint ", g.ui.loupe_hint)
			await shot(name + "_mark")
			g.toggle_lens()
			g.stop_inspect()
			await wait(0.4)
	quit()
