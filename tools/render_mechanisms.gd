extends SceneTree
## Close-up renders of the mechanical pieces opened up (build/mech/<kind>_<n>.png), for looking at the insides.  Windowed:
##   godot --path . -s tools/render_mechanisms.gd
const OPEN := {"music_box": ["lid", "comb"], "pocket_watch": ["open", "jewels"], "compass": ["pin_in", "hinge"], "toy_car": ["plate", "spring"], "lantern": ["tilt", "wick"],
	"candlestick_phone": ["listen", "cord_ear"], "camera": ["light_check", "pinholes"], "snow_globe": ["stopper", "stopper"], "jug": ["uncork", "cork"]}
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/mech")
	var vp := SubViewport.new()
	vp.size = Vector2i(720, 540)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var only := OS.get_cmdline_user_args()
	for kind: String in OPEN.keys():
		if not only.is_empty() and not kind in only:
			continue
		for c in vp.get_children():
			c.queue_free()
		await process_frame
		var world := Node3D.new()
		vp.add_child(world)
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.1, 0.07, 0.05)
		e.ambient_light_color = Color(0.85, 0.7, 0.55)
		e.ambient_light_energy = 0.7
		var we := WorldEnvironment.new()
		we.environment = e
		world.add_child(we)
		var sun := DirectionalLight3D.new()
		sun.light_color = Color(1.0, 0.88, 0.7)
		sun.light_energy = 1.2
		sun.rotation_degrees = Vector3(-55, 25, 0)
		world.add_child(sun)
		var rng := RandomNumberGenerator.new()
		rng.seed = 21
		var it := Items.make(kind, rng, 0.0, 0)
		it["needs"] = ["*"]
		var piece := Models.build(it)
		var mech := Mechanism.attach(piece, it)
		world.add_child(piece)
		piece.position = Vector3.ZERO
		mech.on_bench = true
		var upto: String = OPEN[kind][0]
		var guard := 0
		while not Mechanism.done(it, upto) and guard < 30:
			guard += 1
			var s := Mechanism.next_step(it)
			if s.is_empty():
				break
			if s["id"] == "open":
				mech.set_back(true)
			mech._complete(s)
			for i in 12:
				await process_frame
		for i in 90:
			await process_frame
		var tn: String = OPEN[kind][1]
		var aim := piece.global_position
		var dirv := Vector3(0.35, 0.8, 0.9).normalized()
		if mech.targets.has(tn):
			aim = (mech.target_world(tn)[0] as Vector3)
			dirv = (piece.global_transform.basis * mech.view_of(tn)).normalized()
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			var b: AABB = mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var reach := maxf(box.size.x, maxf(box.size.y, box.size.z))
		var cam := Camera3D.new()
		cam.fov = 40.0
		world.add_child(cam)
		for n in 2:
			var dist := reach * (1.25 if n == 0 else 0.7)
			var at := aim if n == 1 else box.get_center()
			cam.position = at + (dirv + Vector3(0.0, 0.25, 0.0)).normalized() * dist
			cam.look_at(at, Vector3.UP)
			cam.current = true
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png("res://build/mech/%s_%d.png" % [kind, n])
		print("rendered ", kind)
	quit()
