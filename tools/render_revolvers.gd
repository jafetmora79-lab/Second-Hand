extends SceneTree
## The five decorative revolvers in the game's own models and materials, upright (grip down), under a neutral light or under the shop's own
## warm lights (the values of shop.gd: room bulb, banker's lamp, bench fill, ambient and filmic tonemap). Writes build/revolvers/<mode>_<id>_<angle>.png:
##   NO_CAPTURE=1 godot --path . --resolution 640x440 -s tools/render_revolvers.gd -- neutral|shop [clean] [down]
## angles: side (the whole piece), close (the frame and cylinder), other (the opposite flank). `down` flips the camera's up (if a model's z points the other way).
const IDS := ["revolver_frontier_standard", "revolver_silver_presentation", "revolver_ranchers_companion", "revolver_collectors_edition", "revolver_western_replica"]
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/revolvers")
	var args := OS.get_cmdline_user_args()
	var clean := "clean" in args
	var shop := "shop" in args
	var up := Vector3.FORWARD if "down" in args else Vector3.BACK
	var mode := "shop" if shop else "neutral"
	var holder := Node3D.new()
	root.add_child(holder)
	var cam := Camera3D.new()
	holder.add_child(cam)
	cam.near = 0.02
	cam.fov = 50.0
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	holder.add_child(env)
	var lights: Array[Light3D] = []
	if shop:
		env.environment.background_color = Color(0.05, 0.05, 0.06)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.55, 0.5, 0.48)
		env.environment.ambient_light_energy = 0.4
		env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		var room := OmniLight3D.new()                           ## the room bulb, warm
		room.light_color = Color(1.0, 0.86, 0.70)
		room.light_energy = 0.3
		room.omni_range = 3.0
		var lamp := SpotLight3D.new()                           ## the bench lamp's pool
		lamp.light_color = Color(1.0, 0.9, 0.72)
		lamp.light_energy = 0.45
		lamp.spot_angle = 48.0
		lamp.spot_range = 1.4
		var fill := OmniLight3D.new()                           ## the soft fill from the player's side
		fill.light_color = Color(0.96, 0.95, 0.92)
		fill.light_energy = 0.15
		fill.omni_range = 1.2
		for l: Light3D in [room, lamp, fill]:
			holder.add_child(l)
			lights.append(l)
	else:
		env.environment.background_color = Color(0.22, 0.2, 0.19)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.65, 0.65, 0.65)
		var sun := DirectionalLight3D.new()
		holder.add_child(sun)
		lights.append(sun)
	for id: String in IDS:
		var it := FrontierItems.make_exact(id, [] if clean else ["*"], [] if clean else ["*"], true)
		var n := Models.build(it)
		holder.add_child(n)
		Condition.ensure(it)
		var m := Mechanism.attach(n, it)
		Dirt.prepare(n)
		if clean:
			for d: Dirt in Dirt.all(n, it):
				d.set_all(0.0)
		await process_frame
		var mi := n.find_child("revolver", true, false) as MeshInstance3D
		var c: Vector3 = mi.global_transform * mi.mesh.get_aabb().get_center()
		for ang: Array in [["side", 1.0, 0.27], ["close", 1.0, 0.085], ["other", -1.0, 0.27]]:
			var dirn := float(ang[1])
			var look := c if ang[0] != "close" else (n.find_child("Cylinder", true, false) as Node3D).global_position
			cam.global_position = look + Vector3(0, dirn, 0.02).normalized() * float(ang[2])
			cam.look_at(look, up)
			var b := cam.global_transform.basis
			if shop:
				lights[0].global_position = look + b.z * 0.35 - b.x * 0.15 + b.y * 0.3
				lights[1].global_position = look + b.z * 0.28 - b.x * 0.22 + b.y * 0.24
				(lights[1] as SpotLight3D).look_at(look, up)
				lights[2].global_position = look + b.z * 0.4 + b.x * 0.3 + b.y * 0.1
			else:
				lights[0].global_transform = Transform3D(b, look).looking_at(look - b.z + b.y * -0.7 - b.x * 0.4, up)
			for k in 6:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png("res://build/revolvers/%s_%s_%s.png" % [mode, id, ang[0]])
		n.queue_free()
		await process_frame
	quit()
