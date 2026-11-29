extends SceneTree
## Every clue of every version of the music box and the pocket watch, as the loupe sees it: the piece turned so the clue faces the
## inspection camera, with its spot ringed on screen. Prints whether the eye's ray reaches it. Run windowed:
## godot --path . -s tests/variant_clues.gd [-- kind,kind]
var g: Node3D
var fails := 0
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var kinds: Array = ["music_box", "pocket_watch"] if args.is_empty() else Array(args[0].split(","))
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.visits.next_in = 999.0
	await wait(1.0)
	for kind: String in kinds:
		for v in 5:
			g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
			var it: Dictionary = Items.make(kind, g.rng, 0.0, v)
			var tries := 0
			while v == 0 and it["clues"].size() < Items.KINDS[kind]["clues"].size() and tries < 60:
				it = Items.make(kind, g.rng, 0.0, 0)
				tries += 1
			it["grime"] = 0.0
			g.item = it
			g._place_item()
			g.rest_q = Quaternion.IDENTITY
			g.want_q = g.rest_q
			await wait(0.5)
			g.start_inspect()
			g.ui.visible = false
			g.zoom = 0.45
			for c: Dictionary in it["clues"]:
				if c.get("ear_only", false):
					continue
				var n: Vector3 = c.get("normal", Vector3(0, 0, 1))
				var eye := Vector3(0, 0.55, 0.85).normalized()
				var q := Quaternion(n, eye) if n.dot(eye) > -0.99 else Quaternion(Vector3.RIGHT, PI)
				if absf(n.y) < 0.5:                                  ## a side: turned about the upright, so it stays upright
					q = Quaternion(Vector3.UP, -atan2(n.x, n.z))
				g.want_q = q
				await wait(0.7)
				var wp: Vector3 = g.item_node.global_transform * (c["pos"] as Vector3)
				var sp: Vector2 = g.cam.unproject_position(wp)
				var from: Vector3 = g.cam.project_ray_origin(sp)
				var rq := PhysicsRayQueryParameters3D.create(from, from + g.cam.project_ray_normal(sp) * 3.0)
				var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(rq)
				var d: float = (hit["position"] as Vector3).distance_to(wp) if not hit.is_empty() else 9.0
				var ok: bool = d < g.LOUPE_REACH and c.get("on_surface", true)
				if not ok:
					fails += 1
				print("CLUE %s v%d %-9s %s miss %.3f surface %s" % [kind, v, c["id"], "ok  " if ok else "FAIL", d, c.get("on_surface", true)])
				await RenderingServer.frame_post_draw
				var img := root.get_viewport().get_texture().get_image()
				var r := Rect2i(Vector2i(sp) - Vector2i(150, 120), Vector2i(300, 240))
				var crop := img.get_region(r)
				for k in 64:
					var p := Vector2i(150, 120) + Vector2i(Vector2.from_angle(TAU * k / 64.0) * 38.0)
					crop.set_pixelv(p, Color.CYAN)
				crop.save_png("res://tools/shots/clue2_%s_%d_%s.png" % [kind, v, c["id"]])
			g.stop_inspect()
			g.state = "idle"
			g.ui.hide_actions()
			g.ui.hide_speech()
	print("RESULT: variant_clues, %d failures" % fails)
	quit()
