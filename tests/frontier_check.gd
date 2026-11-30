extends SceneTree
## Targeted check of the frontier collection with the game's own code, nothing else changed:
## all 25 variants have data and textures; every clue's ray meets the model and the spot it lands on is the intended one;
## clues don't crowd each other; each kind has one mark id; the piece rests flat on the mat; Items-style fields are present;
## every surface is drawn from both sides; every name, clue and task has its words in data/frontier/writing.json; the torn
## canteen strap is torn right through.
## Windowed, it also saves each kind's ledger icon (assets/frontier/<kind>/icon.png) and a close-up of every clue
## (tools/shots/clue_<id>_<clue>.png) from the inspection camera's closest distance.
##   godot --path . --resolution 480x360 -s tests/frontier_check.gd

const FLAT := ["belt_buckle", "revolver", "sheriff_badge"]
var fails := 0

func _initialize() -> void:
	call_deferred("run")

func frames(n: int) -> void:
	for i in n:
		await process_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL  ", what)

func build(item: Dictionary) -> Node3D:
	## What Models.build will do for these kinds once wired in: model, fit, skin, aimed clues.
	var root3 := Node3D.new()
	var model := (load(FrontierItems.model_path(item["kind"])) as PackedScene).instantiate() as Node3D
	root3.add_child(model)
	Models._fit(model)
	FrontierSkins.apply(model, item["kind"], item["skin"])
	var tris := Models._aim_clues(root3, model, item["clues"])
	for c: Dictionary in item["clues"]:
		Models._draw_clue(root3, c, tris)
	return root3

func run() -> void:
	var windowed := DisplayServer.get_name() != "headless"
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 0.95, 0.88)
	env.environment.ambient_light_energy = 0.6
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	w.add_child(sun)
	sun.light_color = Color(1.0, 0.92, 0.8)
	var cam := Camera3D.new()
	cam.near = 0.005
	w.add_child(cam)
	var per_kind := {}
	var rng := RandomNumberGenerator.new()
	for id: String in FrontierItems.ITEMS:
		var def: Dictionary = FrontierItems.ITEMS[id]
		var kind: String = def["kind"]
		per_kind[kind] = per_kind.get(kind, 0) + 1
		check(int(def["year"]) <= 1956, id + ": year after 1956")
		check(FrontierSkins.VARIANTS[kind].has(def["skin"]), id + ": no skin")
		var item := {}
		for t in 200:                        ## with all of its clues
			rng.seed = t
			item = FrontierItems.make(kind, rng, 0.2, id)
			if item["clues"].size() == def["clues"].size():
				break
		var node := build(item)
		w.add_child(node)
		await frames(2)
		for mi in node.get_child(0).find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for si in m.mesh.get_surface_count():
				var mat := m.get_active_material(si) as BaseMaterial3D
				check(mat != null and mat.cull_mode == BaseMaterial3D.CULL_DISABLED, "%s: %s is drawn from one side" % [id, m.name])
		if kind == "canteen":
			torn(node.get_child(0), id)
		for key: String in ["name", "maker", "description"]:
			check(FrontierText.item(id, key) != "", "%s: no %s written" % [id, key])
		for c: Dictionary in item["clues"]:
			check(String(c.get("text", "")) != "", "%s %s: no text written" % [id, c["id"]])
		var low := Models.lowest(node)
		check(low != INF and low < -0.005, id + ": no underside")
		var marks := 0
		for i in item["clues"].size():
			var c: Dictionary = item["clues"][i]
			if c["id"] in Items.MARK_IDS:
				marks += 1
			check(c.get("on_surface", false), "%s %s: ray misses the model" % [id, c["id"]])
			## the spot hit, back in model units, against the spot meant
			var model := node.get_child(0) as Node3D
			var p: Vector3 = (c["pos"] - model.position) / model.scale.x
			var from: String = c["from"]
			var got := Vector2(p.x, p.z) if from in ["top", "bottom"] else (Vector2(p.x, p.y) if from in ["front", "back"] else Vector2(p.z, p.y))
			check(got.distance_to(c["spot"]) < 0.04, "%s %s: lands %.3f from its spot" % [id, c["id"], got.distance_to(c["spot"])])
			for j in i:
				var o: Dictionary = item["clues"][j]
				check((c["pos"] as Vector3).distance_to(o["pos"]) > 0.012, "%s: %s and %s crowd each other" % [id, c["id"], o["id"]])
		check(marks == 1, id + ": needs exactly one mark id, has %d" % marks)
		check(item["value"] > 0 and (item["fake"] != bool(def["authentic"])), id + ": value or authenticity")
		if windowed:
			sun.rotation = Vector3(-0.9, 0.5, 0)
			for c: Dictionary in item["clues"]:
				var p: Vector3 = c["pos"]
				var n: Vector3 = c["normal"]
				var up := Vector3(0, 0, -1) if absf(n.y) > 0.9 else Vector3.UP
				var eye := p + n * maxf(0.28 - p.length(), 0.14) + Vector3(0.0005, 0.0005, 0.0005)
				cam.fov = 60.0
				cam.transform = Transform3D(Basis.looking_at(p - eye, up), eye)
				sun.transform = Transform3D(Basis.looking_at(-n + Vector3(0.35, -0.45, 0.25)), Vector3.ZERO)
				await frames(3)
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("res://tools/shots/clue_%s_%s.png" % [id, c["id"]])
		print("checked ", id, "  value ", item["value"])
		node.queue_free()
		await frames(1)
	for kind: String in FrontierItems.KINDS:
		check(per_kind.get(kind, 0) == 5, kind + ": not five variants")
		for i in 40:                          ## random pieces build their data without error, both ways
			rng.seed = i
			var it := FrontierItems.make(kind, rng, 1.0 if i % 2 == 0 else 0.0)
			check(it["fake"] == (i % 2 == 0), kind + ": authenticity roll")
	for f: String in FrontierItems.FAULTS:
		for key: String in ["clue", "noticed", "after_repair", "appraisal"]:
			check(FrontierText.fault(f, key) != "", "fault %s: no %s written" % [f, key])
	for t: String in ["case"] + FrontierBench.TASKS.keys():
		check(FrontierText.task(t, "text") != "", "task %s: no text written" % t)
		if (FrontierBench.TASKS.get(t, {}) as Dictionary).has("cost"):
			check(FrontierText.task(t, "uses") != "", "task %s: no material written" % t)
	for kind: String in FrontierItems.KINDS:
		for key: String in ["name", "metal", "patina", "restoration_label"]:
			check(FrontierText.family(kind, key) != "", "%s: no %s written" % [kind, key])
	for key: String in ["not_started", "restored_clean", "restored_prefix"]:
		check(FrontierText.appraisal(key) != "", "appraisal: no %s written" % key)
	if windowed:
		await icons()
	print("frontier check: %d failures" % fails)
	quit(1 if fails > 0 else 0)

## The damaged strap: nothing of it crosses the middle of the gap.
func torn(model: Node, id: String) -> void:
	var mesh := model.get_meta("torn_strap", null) as Mesh
	check(mesh != null, id + ": no torn strap")
	if mesh == null:
		return
	var tris := mesh.get_faces()
	var across := 0
	for i in range(0, tris.size(), 3):
		var lo := minf(tris[i].y, minf(tris[i + 1].y, tris[i + 2].y))
		var hi := maxf(tris[i].y, maxf(tris[i + 1].y, tris[i + 2].y))
		if maxf(tris[i].x, maxf(tris[i + 1].x, tris[i + 2].x)) < -0.34 and lo < -0.14 and hi > -0.14:
			across += 1
	check(across == 0, "%s: the torn strap is still joined (%d faces cross the gap)" % [id, across])

## The ledger's pictures, as tools/item_icons.gd makes them (each kind's first genuine variant).
func icons() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(160, 160)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 0.95, 0.88)
	env.environment.ambient_light_energy = 0.55
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.2
	sun.light_color = Color(1.0, 0.92, 0.8)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	var rng := RandomNumberGenerator.new()
	for kind: String in FrontierItems.KINDS:
		var node := build(FrontierItems.make(kind, rng, 0.0))
		vp.add_child(node)
		node.rotation = Vector3(0, -0.5 if not kind in FLAT else 0.25, 0)
		var eye := Vector3(0.0, 0.22, 0.62) if not kind in FLAT else Vector3(0.0, 0.5, 0.36)
		cam.transform = Transform3D(Basis.looking_at(-eye), eye)
		await frames(6)
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://assets/frontier/%s/icon.png" % kind)
		node.queue_free()
		await frames(2)
