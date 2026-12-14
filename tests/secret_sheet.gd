extends SceneTree
## Every kind's hidden writing on its own piece, seen face on: -- --shot=<path>.
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.0
	cam.position = Vector3(0, 0, 5)
	world.add_child(cam)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.5, 0.3, 0)
	world.add_child(light)
	var rng := RandomNumberGenerator.new()
	var i := 0
	for kind: String in Secrets.TABLE:
		var it := Items.make(kind, rng, 0.0, 0)
		it["secret_mark"] = Secrets.mark(kind)
		it["secret"] = {}                                    ## (shown from the start here)
		var n := Models.build(it)
		var holder := Node3D.new()
		world.add_child(holder)
		holder.add_child(n)
		var c: Dictionary = it["secret_mark"]
		var found := n.find_child("SecretMark*", true, false)
		print("sheet ", kind, " laid ", found != null)
		if c.has("normal"):
			var nn: Vector3 = c["normal"]
			var face := Basis.looking_at(-nn, Vector3(0, 0, -1) if absf(nn.y) > 0.9 else Vector3.UP)
			n.transform.basis = face.inverse()
		var box := AABB()
		var first := true
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree():
				continue
			var b := world.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var s := 0.78 / maxf(box.size.x, box.size.y)
		holder.scale = Vector3.ONE * s
		var at := Vector3((i % 6 - 2.5) * 0.88, (1 - i / 6) * 0.98, 0)
		holder.position = at - box.get_center() * s
		i += 1
	await create_timer(1.0).timeout
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			root.get_texture().get_image().save_png(a.substr(7))
	quit()
