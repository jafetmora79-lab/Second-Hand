extends SceneTree
## Renders the catalogue's small pictures from the bench's own tool models: assets/ui/kits/<kit>.png, 48 x 36 pixels shown at twice
## size. Run windowed from the project folder: godot -s tools/render_kits.gd
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/ui/kits")
	for kit: Dictionary in Craft.KITS:
		if (kit["tools"] as Array).is_empty():
			continue                                              ## (the precision kit has no models: tools/make_keycap_art.py draws it)
		var view := SubViewport.new()
		view.size = Vector2i(96, 72)
		view.transparent_bg = true
		view.own_world_3d = true
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.85, 0.8, 0.74)
		env.environment.ambient_light_energy = 0.9
		view.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.8, -0.5, 0)
		sun.light_energy = 0.9
		view.add_child(sun)
		var box := AABB()
		var first := true
		var tools: Array = kit["tools"]
		for i in tools.size():
			var t := BenchTools._build(String(tools[i]))
			view.add_child(t)
			t.rotation = Vector3(0, 0.5 if tools[i] == "cloth" else 0.0, -0.75)
			if tools[i] == "cloth":
				t.rotation = Vector3(0.9, 0.3, 0.0)
			var own := _box(t)
			var want := Vector3((float(i) - (tools.size() - 1) * 0.5) * maxf(own.size.x, own.size.y) * 0.8, 0, 0)
			t.position = want - own.get_center()
			var now := _box(t)
			box = now if first else box.merge(now)
			first = false
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = maxf(box.size.y, box.size.x * 0.75) * 1.12
		cam.position = box.get_center() + Vector3(0, 0, 2)
		view.add_child(cam)
		for k in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := view.get_texture().get_image()
		img.resize(48, 36, Image.INTERPOLATE_BILINEAR)
		var out := Image.create(48, 36, false, Image.FORMAT_RGBA8)
		for y in 36:                                              ## hard edges and a line of ink round them
			for x in 48:
				var c := img.get_pixel(x, y)
				if c.a > 0.35:
					out.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
					continue
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var p := Vector2i(x, y) + d
					if p.x >= 0 and p.y >= 0 and p.x < 48 and p.y < 36 and img.get_pixel(p.x, p.y).a > 0.35:
						out.set_pixel(x, y, Color(0.15, 0.09, 0.04, 1.0))
						break
		out.resize(96, 72, Image.INTERPOLATE_NEAREST)
		out.save_png("res://assets/ui/kits/%s.png" % kit["id"])
		print("kit ", kit["id"], " ", box.size)
		view.queue_free()
	quit()
func _box(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
