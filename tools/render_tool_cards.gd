extends SceneTree
## Renders the ten first-use tool cards' pictures from the game's own models: each tool at work on a representative antique, under warm
## workshop light on a dark walnut board, with a small pixel arrow. Windowed:  godot --path . -s tools/render_tool_cards.gd
## Writes assets/ui/toolcards/<tool>.png (no text: the card draws its words in the game's font).
const ON := {"soft_brush": "carved_bear", "cloth": "compass", "screwdriver": "music_box", "oiler": "compass", "pliers": "toy_car",
	"rust_brush": "dog_bank", "needle_thread": "canteen", "adhesive": "camera", "tweezers": "belt_buckle", "case_opener": "pocket_watch"}
## where on the piece (fractions of its box: x, y from the bottom, z) the tool's tip rests, and the way the handle leans
const AT := {"soft_brush": Vector3(0.5, 0.95, 0.45), "cloth": Vector3(0.4, 0.95, 0.5), "screwdriver": Vector3(0.62, 0.9, 0.5), "oiler": Vector3(0.55, 0.9, 0.35),
	"pliers": Vector3(0.5, 0.2, 0.9), "rust_brush": Vector3(0.5, 0.95, 0.5), "needle_thread": Vector3(0.5, 0.5, 0.95), "adhesive": Vector3(0.5, 0.6, 0.9),
	"tweezers": Vector3(0.6, 0.9, 0.5), "case_opener": Vector3(0.5, 0.45, 0.95)}
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/ui/toolcards")
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 192)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	for tool: String in ON.keys():
		for c in vp.get_children():
			c.queue_free()
		await process_frame
		var world := Node3D.new()
		vp.add_child(world)
		var env := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.13, 0.08, 0.05)
		e.ambient_light_color = Color(0.9, 0.7, 0.5)
		e.ambient_light_energy = 0.55
		env.environment = e
		world.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.light_color = Color(1.0, 0.86, 0.66)
		sun.light_energy = 1.1
		sun.rotation_degrees = Vector3(-50, 40, 0)
		world.add_child(sun)
		var board := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.6, 0.01, 0.4)
		board.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.3, 0.17, 0.09)
		mat.roughness = 0.8
		board.material_override = mat
		world.add_child(board)
		var it := Items.make(String(ON[tool]), RandomNumberGenerator.new(), 0.0, 0)
		var piece := Models.build(it)
		world.add_child(piece)
		var box := _box(piece)
		var s := 0.16 / maxf(box.size.x, maxf(box.size.y, box.size.z))
		piece.scale = Vector3.ONE * s
		piece.position = Vector3(-box.get_center().x * s, 0.005 - box.position.y * s, -box.get_center().z * s)
		var top := piece.position + Vector3(box.position.x + box.size.x * AT[tool].x, box.position.y + box.size.y * AT[tool].y, box.position.z + box.size.z * AT[tool].z) * s \
			- Vector3(0, 0, 0)
		top = Vector3(piece.position.x + (box.position.x + box.size.x * AT[tool].x) * s, piece.position.y + (box.position.y + box.size.y * AT[tool].y) * s, piece.position.z + (box.position.z + box.size.z * AT[tool].z) * s)
		var t := BenchTools._build(tool)
		world.add_child(t)
		var lean := Vector3(0.7, 1.0, 0.45).normalized()
		if AT[tool].z > 0.8:
			lean = Vector3(0.75, 0.7, 0.9).normalized()
		t.transform = Transform3D(Basis(Quaternion(Vector3.UP, lean)) * Basis.from_scale(Vector3.ONE * 0.8), top)
		var arrow := MeshInstance3D.new()                                  # a small pixel arrow showing the movement
		var am := PrismMesh.new()
		am.size = Vector3(0.018, 0.018, 0.004)
		arrow.mesh = am
		var amat := StandardMaterial3D.new()
		amat.albedo_color = Color(0.95, 0.75, 0.3)
		amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		arrow.material_override = amat
		arrow.position = top + Vector3(-0.045, 0.03, 0.04)
		arrow.rotation_degrees = Vector3(0, 0, 90)
		world.add_child(arrow)
		var cam := Camera3D.new()
		cam.fov = 42.0
		world.add_child(cam)
		cam.position = top + Vector3(-0.01, 0.07, 0.2)
		cam.look_at(top + Vector3(0.03, 0.04, 0.0))
		cam.current = true
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png("res://assets/ui/toolcards/%s.png" % tool)
		print("card ", tool, " on ", ON[tool])
	quit()
func _box(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out
