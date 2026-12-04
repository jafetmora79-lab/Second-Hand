extends SceneTree
## Makes the speech box's portraits: one still picture of each caller's face, taken from their own in-game model under a warm lamp, so
## the box shows a set picture of whoever is speaking (assets/ui/portraits/<id>.png). Run windowed after a caller's model changes,
## then let Godot import them:
##   godot --path . -s tools/make_portraits.gd
##   godot --headless --path . --import
## Add `-- --silhouettes` to generate just the Ledger cutouts, using the same framing.
const SIZE := 144

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var silhouettes := OS.get_cmdline_user_args().has("--silhouettes")
	var output := "res://assets/ui/silhouettes" if silhouettes else "res://assets/ui/portraits"
	DirAccess.make_dir_recursive_absolute(output)
	var folk := {}
	for table: Dictionary in [People.FOLK, People.PASSERS, People.ROBBERS, People.BUYERS, People.STORY]:
		folk.merge(table)
	for id: String in folk:
		var view := SubViewport.new()
		view.size = Vector2i(SIZE, SIZE)
		view.own_world_3d = true
		view.transparent_bg = silhouettes
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var env := Environment.new()
		env.background_mode = Environment.BG_CLEAR_COLOR if silhouettes else Environment.BG_COLOR
		env.background_color = Color(0.2, 0.11, 0.07)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(1.0, 0.86, 0.72)
		env.ambient_light_energy = 0.65
		var world := WorldEnvironment.new()
		world.environment = env
		view.add_child(world)
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = Vector3(-30, 32, 0)
		lamp.light_color = Color(1.0, 0.9, 0.76)
		lamp.light_energy = 0.9
		view.add_child(lamp)
		var info: Dictionary = folk[id]
		var figure := People.figure(info, id)
		view.add_child(figure)
		People.play(figure, "idle")
		var settle := Time.get_ticks_msec() + 600
		while Time.get_ticks_msec() < settle:
			await process_frame
		for ap: AnimationPlayer in figure.find_children("*", "AnimationPlayer", true, false):   ## held still, so the bones read
			ap.pause()                                                                         ## are where the picture shows them
		for i in 3:
			await process_frame
		# framed from the head itself (each caller stands and holds their head their own way): looking at its middle, from
		# the side the face is on, a little to one side, as far off as the head is big
		var height := float(info.get("height", 1.7))
		var face := Vector3(0, height * 0.9 - 0.04, 0)
		var ahead := Vector3(0, 0, 1)
		var size := 0.25
		for sk: Skeleton3D in figure.find_children("*", "Skeleton3D", true, false):
			var at := {}
			for bone: String in ["mixamorig_Head", "mixamorig_HeadTop_End", "headfront"]:
				var i := sk.find_bone(bone)
				if i >= 0:
					at[bone] = sk.global_transform * sk.get_bone_global_pose(i).origin
			if at.size() == 3:
				var head: Vector3 = at["mixamorig_Head"]
				var top: Vector3 = at["mixamorig_HeadTop_End"]
				size = head.distance_to(top)
				face = head.lerp(top, 0.4).lerp(at["headfront"], 0.5)
				ahead = (at["headfront"] as Vector3) - head
				ahead = Vector3(ahead.x, 0, ahead.z).normalized()
		var cam := Camera3D.new()
		cam.fov = 28.0
		cam.near = 0.05
		view.add_child(cam)
		var eye := face + (ahead.rotated(Vector3.UP, 0.22) * 2.95 + Vector3(0, 0.15, 0)) * size
		cam.look_at_from_position(eye, face, Vector3.UP)
		cam.current = true
		var end := Time.get_ticks_msec() + 300
		while Time.get_ticks_msec() < end:
			await process_frame
		await RenderingServer.frame_post_draw
		var portrait := view.get_texture().get_image()
		if silhouettes:
			# Keep only the model's coverage. Locked portraits never ship facial detail.
			portrait.convert(Image.FORMAT_RGBA8)
			var data := portrait.get_data()
			for offset in range(0, data.size(), 4):
				data[offset] = 54
				data[offset + 1] = 38
				data[offset + 2] = 31
			portrait = Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, data)
		portrait.save_png("%s/%s.png" % [output, id])
		print("portrait: ", id)
		view.queue_free()
		await process_frame
	quit()
