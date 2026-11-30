extends SceneTree
## The frontier collection's comparison renders: every variant from the same camera under the same light, beside the painted Meshy
## original; three views (as it lies on the mat, straight on, the back), plus one picture on the shop's own mat at the inspection
## camera. Saves tools/shots/frontier_*.png; tools/frontier/compose_sheet.py lays them out. Run windowed:
##   godot --path . --resolution 640x520 -s tests/frontier_sheet.gd

const KINDS := ["belt_buckle", "revolver", "canteen", "flask", "sheriff_badge"]
const FLAT := ["belt_buckle", "revolver", "sheriff_badge"]     ## lie face up; the others stand facing +Z

func _initialize() -> void:
	call_deferred("run")

func frames(n: int) -> void:
	for i in n:
		await process_frame

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/shots"))
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.13, 0.1, 0.09)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.57, 0.53)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	w.add_child(env)
	var lamp := DirectionalLight3D.new()                   ## the inspection lamp, warm, from the front right and above
	lamp.light_color = Color(1.0, 0.88, 0.7)
	lamp.light_energy = 1.15
	lamp.transform = Transform3D(Basis.looking_at(Vector3(-0.45, -0.75, -0.45)), Vector3.ZERO)
	w.add_child(lamp)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.01
	w.add_child(cam)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kinds="):
			only = a.substr(8)
	for kind: String in KINDS:
		if only != "" and not kind in only.split(","):
			continue
		var scene := load("res://assets/frontier/%s/%s.glb" % [kind, kind]) as PackedScene
		var flat: bool = kind in FLAT
		var names: Array = FrontierSkins.VARIANTS[kind].keys()
		names.push_front("meshy_original")
		for variant: String in names:
			var holder := Node3D.new()
			w.add_child(holder)
			var model: Node3D
			if variant == "meshy_original":                    ## the untouched painted model, laid the same way (straight from the file)
				var doc := GLTFDocument.new()
				var state := GLTFState.new()
				doc.append_from_file(ProjectSettings.globalize_path("res://art_src/frontier/meshy/%s_texture.glb" % kind), state)
				model = doc.generate_scene(state)
				holder.add_child(model)
				if flat:
					model.rotation = Vector3(-PI * 0.5, 0, 0)
			else:
				model = scene.instantiate() as Node3D
				holder.add_child(model)
				FrontierSkins.apply(model, kind, variant)
			Models._fit(model)
			await frames(2)
			var views: Array = [["mat", Vector3(0.12, 0.40, 0.36), Vector3.UP, Basis.IDENTITY],
				["face", Vector3(0.0, 0.52, 0.001), Vector3(0, 0, -1), Basis.IDENTITY],
				["back", Vector3(0.12, 0.40, 0.36), Vector3.UP, Basis(Vector3(0, 0, 1), PI)]]
			if not flat:
				views = [["mat", Vector3(0.22, 0.26, 0.44), Vector3.UP, Basis.IDENTITY],
					["face", Vector3(0.0, 0.02, 0.52), Vector3.UP, Basis.IDENTITY],
					["back", Vector3(0.0, 0.02, 0.52), Vector3.UP, Basis(Vector3.UP, PI)],
					["under", Vector3(0.0, 0.52, 0.001), Vector3(0, 0, 1), Basis(Vector3.RIGHT, PI)]]
			for view: Array in views:
				holder.basis = view[3]
				var eye: Vector3 = view[1]
				cam.transform = Transform3D(Basis.looking_at(-eye, view[2]), eye)
				await frames(4)
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("res://tools/shots/frontier_%s_%s_%s.png" % [kind, variant, view[0]])
			holder.queue_free()
			await frames(2)
			print("shot ", kind, " ", variant)
	quit()
