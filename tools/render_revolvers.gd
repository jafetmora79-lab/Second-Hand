extends SceneTree
## The five decorative revolvers in the game's own models and materials, two angles each, one light (build/revolvers/<id>_<angle>.png):
##   NO_CAPTURE=1 godot --path . --resolution 640x440 -s tools/render_revolvers.gd -- [clean]
const IDS := ["revolver_frontier_standard", "revolver_silver_presentation", "revolver_ranchers_companion", "revolver_collectors_edition", "revolver_western_replica"]
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/revolvers")
	var clean := "clean" in OS.get_cmdline_user_args()
	var holder := Node3D.new()
	root.add_child(holder)
	var cam := Camera3D.new()
	holder.add_child(cam)
	cam.near = 0.02
	var l := DirectionalLight3D.new()
	holder.add_child(l)
	l.rotation_degrees = Vector3(-55, 25, 0)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.22, 0.2, 0.19)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.65, 0.65, 0.65)
	holder.add_child(env)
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
		for ang: Array in [["top", Vector3(0.0, 1.0, 0.18), 0.2], ["front", Vector3(-0.7, 0.55, 0.5), 0.2], ["close", Vector3(0.3, 1.0, 0.45), 0.09]]:
			var look := c if ang[0] != "close" else (n.find_child("Cylinder", true, false) as Node3D).global_position
			cam.global_position = look + (ang[1] as Vector3).normalized() * float(ang[2])
			cam.look_at(look, Vector3.BACK if ang[0] == "top" else Vector3.UP)
			for k in 6:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png("res://build/revolvers/%s_%s.png" % [id, ang[0]])
		n.queue_free()
		await process_frame
	quit()
