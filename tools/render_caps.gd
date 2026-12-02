extends SceneTree
## The five flasks and five canteens' caps in the game's own models: as bought (damaged), the original, and the spare fitted (build/caps/<id>_<state>.png):
##   NO_CAPTURE=1 godot --path . --resolution 420x320 -s tools/render_caps.gd
const IDS := ["canteen_military_surplus", "canteen_ranchers", "canteen_mountain_expedition", "canteen_copper_traveler", "canteen_tourist_reproduction",
	"flask_longhorn_leather", "flask_silver_gentleman", "flask_mountain_hunter", "flask_copper_traveler", "flask_tourist_replica"]
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/caps")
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
		for state: String in ["damaged", "original", "spare"]:
			var it := FrontierItems.make_exact(id, ["*"], [], true)
			it["faults"] = ["cap"] if state != "original" else []
			var n := Models.build(it)
			holder.add_child(n)
			Condition.ensure(it)
			var m := Mechanism.attach(n, it) as FrontierBench
			Dirt.prepare(n)
			for d: Dirt in Dirt.all(n, it):
				d.set_all(0.0)
			if state == "spare":
				(it["repair"]["done"] as Array).append_array(["cap_off", "cap_on"])
			for k in 4:
				await process_frame
			var cap := n.find_child("Cap", true, false) as MeshInstance3D
			var worn := n.find_child("WornCap", true, false) as MeshInstance3D
			var ref := worn if (worn != null and worn.visible) else cap
			var c: Vector3 = ref.global_transform * ref.mesh.get_aabb().get_center()
			cam.global_position = c + Vector3(0.0, 0.5, 0.55).normalized() * 0.22
			cam.look_at(c)
			for k in 6:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png("res://build/caps/%s_%s.png" % [id, state])
			n.queue_free()
			await process_frame
	quit()
