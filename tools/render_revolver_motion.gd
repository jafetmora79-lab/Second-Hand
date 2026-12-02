extends SceneTree
## The revolver's hands-on motion as frames (build/motion/<id>_NNN.png): a trigger pull, the hammer cocked and let down, a spin of the cylinder.
##   NO_CAPTURE=1 godot --path . --resolution 640x440 -s tools/render_revolver_motion.gd -- [revolver_id]
func _initialize() -> void:
	call_deferred("run")
var frame := 0
var id := ""
var m: FrontierBench
func shoot(count: int, every: int) -> void:
	for i in count:
		for k in every:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("res://build/motion/%s_%03d.png" % [id, frame])
		print("f%d ham %.2f trig %.2f cyl %.2f" % [frame, m._ham, m._rev_pull, m._rev_angle])
		frame += 1
func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/motion")
	var args := OS.get_cmdline_user_args()
	id = args[0] if args.size() > 0 else "revolver_collectors_edition"
	var holder := Node3D.new()
	root.add_child(holder)
	var cam := Camera3D.new()
	holder.add_child(cam)
	cam.near = 0.02
	cam.fov = 50.0
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.22, 0.2, 0.19)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.65, 0.65, 0.65)
	holder.add_child(env)
	var sun := DirectionalLight3D.new()
	holder.add_child(sun)
	var it := FrontierItems.make_exact(id, [], [], true)
	var n := Models.build(it)
	holder.add_child(n)
	Condition.ensure(it)
	m = Mechanism.attach(n, it) as FrontierBench
	Dirt.prepare(n)
	for d: Dirt in Dirt.all(n, it):
		d.set_all(0.0)
	await process_frame
	var mi := n.find_child("revolver", true, false) as MeshInstance3D
	var look: Vector3 = mi.global_transform * Vector3(0.2, 0.006, -0.12)
	cam.global_position = look + Vector3(0, 1.0, 0.02).normalized() * 0.2
	cam.look_at(look, Vector3.FORWARD)
	var b := cam.global_transform.basis
	sun.global_transform = Transform3D(b, look).looking_at(look - b.z + b.y * -0.7 - b.x * 0.4, Vector3.FORWARD)
	for k in 10:
		await process_frame
	m.fidget("trigger")                      ## a full pull
	await shoot(22, 2)
	m.fidget("hammer")                       ## cocked by hand
	await shoot(16, 2)
	m.fidget("hammer")                       ## let down
	await shoot(10, 2)
	m.spin_by(0.6)                           ## a flick of the cylinder
	m.spin_by(0.6)
	m.spin_by(0.6)
	m.spin_end()
	await shoot(22, 3)
	quit()
