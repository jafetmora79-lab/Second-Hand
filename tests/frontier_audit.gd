extends SceneTree
## Looks at every frontier piece from every side (needs docs/frontier/integration.patch for the damaged states).
##   default      six views and a three-quarter view of all 25 variants -> <out>/audit_<kind>_<variant>_<view>.png
##   --holes      every kind, intact and with every fault, from 26 directions: magenta wherever the game would draw nothing (a back
##                face of a one-sided surface). Prints the count per kind and saves the worst view of each.
##   --culled     with --holes: as if every surface were one-sided (what the meshes alone would leave open).
## Run windowed:  godot --path . --resolution 480x400 -s tests/frontier_audit.gd -- --out=C:/some/folder [--holes] [--kinds=flask]

var out := "res://tools/shots"
var only := ""
var culled := false
var cam: Camera3D

func _initialize() -> void:
	call_deferred("run")

func frames(n: int) -> void:
	for i in n:
		await process_frame

func grab() -> Image:
	await frames(3)
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()

func piece(kind: String, id: String, damaged: bool) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var it := FrontierItems.make(kind, rng, 0.0, id, damaged)
	if not damaged:
		it["faults"] = []
		it["marks"] = []
	it["clues"] = (it["clues"] as Array).filter(func(c: Dictionary) -> bool: return not c.has("part"))
	it.erase("wear_seed")
	var n := Models.build(it)
	root.add_child(n)
	if damaged:
		Mechanism.attach(n, it)
	return n

func aim(dir: Vector3) -> void:
	var d := dir.normalized()
	var up := Vector3.UP if absf(d.y) < 0.9 else Vector3(0, 0, -1 if d.y > 0 else 1)
	cam.look_at_from_position(d * 0.52, Vector3.ZERO, up)

func run() -> void:
	var holes := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--kinds="):
			only = a.substr(8)
		elif a == "--culled":
			culled = true
		elif a == "--holes":
			holes = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.13, 0.1, 0.09) if not holes else Color(0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.57, 0.53)
	env.environment.ambient_light_energy = 0.75
	if not holes:
		env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.01
	root.add_child(cam)
	var lamp := DirectionalLight3D.new()                ## a lamp that travels with the eye, as the inspection's fill does
	lamp.light_color = Color(1.0, 0.88, 0.7)
	lamp.light_energy = 1.0
	cam.add_child(lamp)
	lamp.rotation = Vector3(-0.55, -0.45, 0)
	if holes:
		await hole_check()
	else:
		await views()
	quit()

func views() -> void:
	var dirs := {"front": Vector3(0, 0, 1), "back": Vector3(0, 0, -1), "left": Vector3(-1, 0, 0), "right": Vector3(1, 0, 0),
		"top": Vector3(0, 1, 0), "bottom": Vector3(0, -1, 0), "corner": Vector3(0.6, 0.55, 0.65)}
	for id: String in FrontierItems.ITEMS:
		var d: Dictionary = FrontierItems.ITEMS[id]
		if only != "" and not d["kind"] in only.split(","):
			continue
		var n := piece(d["kind"], id, false)
		for v: String in dirs:
			aim(dirs[v])
			(await grab()).save_png("%s/audit_%s_%s_%s.png" % [out, d["kind"], d["skin"], v])
		n.free()
		print("seen ", id)

func hole_check() -> void:
	var shader := Shader.new()
	shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() { ALBEDO = FRONT_FACING ? vec3(0.35) : vec3(1.0, 0.0, 1.0); }"
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var both := Shader.new()
	both.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() { ALBEDO = vec3(0.35); }"
	var plain := ShaderMaterial.new()
	plain.shader = both
	var dirs: Array = []
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x != 0 or y != 0 or z != 0:
					dirs.append(Vector3(x, y, z))
	for kind: String in FrontierItems.KINDS:
		if only != "" and not kind in only.split(","):
			continue
		var id := FrontierItems.id_at(kind, 0)
		if kind == "flask":
			id = "flask_longhorn_leather"
		for damaged in [false, true]:
			var n := piece(kind, id, damaged)
			await frames(3)
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if m.has_meta("clue") or m.has_meta("marker"):
					m.visible = false
					continue
				var own := m.get_active_material(0) as BaseMaterial3D          ## drawn from both sides in the game: no pinhole to see
				var open := culled or own == null or own.cull_mode != BaseMaterial3D.CULL_DISABLED
				m.material_override = mat if open else plain
			var worst := 0
			var total := 0
			var worst_image: Image
			var worst_dir := Vector3.ZERO
			for dir: Vector3 in dirs:
				aim(dir)
				var img := await grab()
				var count := 0
				for y in img.get_height():
					for x in img.get_width():
						var c := img.get_pixel(x, y)
						if c.r > 0.9 and c.b > 0.9 and c.g < 0.1:
							count += 1
				total += count
				if count >= worst:
					worst = count
					worst_image = img
					worst_dir = dir
			var tag := "damaged" if damaged else "intact"
			worst_image.save_png("%s/holes_%s_%s.png" % [out, kind, tag])
			print("holes %s %s: %d px over 26 views, worst %d from %s" % [kind, tag, total, worst, str(worst_dir)])
			n.free()
