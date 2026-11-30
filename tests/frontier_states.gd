extends SceneTree
## Restoration states as the game draws them (needs docs/frontier/integration.patch): one piece per kind as it arrives (every
## fault and mark, dirty), part restored (the cleaning kit's and mechanical kit's work), and fully restored; from the side or
## sides its work is on. Also one picture of each bench task half way through, with its tool props and the parts tray.
## Saves tools/shots/state_*.png and bench_*.png; tools/frontier/compose_states.py lays them out. Run windowed:
##   godot --path . --resolution 640x520 -s tests/frontier_states.gd

const SHOW := ["buckle_silver_eagle", "revolver_ranchers_companion", "canteen_ranchers", "flask_longhorn_leather", "badge_county_sheriff"]
const VIEWS := {"belt_buckle": ["top", "bottom"], "revolver": ["top"], "canteen": ["front", "left"], "flask": ["front"], "sheriff_badge": ["top", "bottom"]}
const EARLY := ["case", "engraving", "grip", "covering", "leather", "decor", "stud_off", "stud_on", "cap_off", "cap_on"]

func _initialize() -> void:
	call_deferred("run")

func frames(n: int) -> void:
	for i in n:
		await process_frame

func shot(path: String) -> void:
	await frames(5)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/%s.png" % path)

func finish(it: Dictionary, ids: Array) -> void:
	for s: Dictionary in Mechanism.steps_of(it):
		if s["id"] in ids:
			(it["repair"]["done"] as Array).append(s["id"])
			if s["id"] == "case":
				for layer: String in s["layers"]:
					it[Condition.KEYS[layer][0]] = 0.0
			if s["id"] == "rust":
				it[Condition.KEYS["corrosion"][0]] = 0.0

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
	env.environment.ambient_light_energy = 0.75
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	w.add_child(env)
	var lamp := DirectionalLight3D.new()
	lamp.light_color = Color(1.0, 0.88, 0.7)
	lamp.light_energy = 1.15
	w.add_child(lamp)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.01
	w.add_child(cam)
	var rng := RandomNumberGenerator.new()
	for id: String in SHOW:
		var kind: String = FrontierItems.ITEMS[id]["kind"]
		for stage in ["before", "partly", "restored"]:
			rng.seed = 12
			var it := FrontierItems.make(kind, rng, 0.0, id, true)
			it["clues"] = (it["clues"] as Array).filter(func(c: Dictionary) -> bool: return not c.has("part"))   ## (lasting dents aside)
			Condition.ensure(it)
			for layer: String in Condition.layers(it):
				it[Condition.KEYS[layer][0]] = 0.85 if layer == "dirt" else 0.7
			Mechanism.ensure(it)
			if stage == "partly":
				finish(it, EARLY)
			elif stage == "restored":
				finish(it, Mechanism.steps_of(it).map(func(s: Dictionary) -> String: return s["id"]))
			var node := Models.build(it)
			w.add_child(node)
			Mechanism.attach(node, it)
			Dirt.prepare(node)
			Dirt.show(node, it)
			var flat: bool = kind in ["belt_buckle", "revolver", "sheriff_badge"]
			for side: String in VIEWS[kind]:
				var eye := Vector3(0.0, 0.5, 0.15)
				node.basis = Basis.IDENTITY
				if flat and side == "bottom":
					node.basis = Basis(Vector3.RIGHT, PI)
				elif not flat:
					eye = Vector3(0.08, 0.13, 0.55)
					if side == "left":
						node.basis = Basis(Vector3.UP, PI * 0.36)
				cam.transform = Transform3D(Basis.looking_at(-eye), eye)
				lamp.transform = Transform3D(Basis.looking_at(Vector3(-0.45, -0.75, -0.45)), Vector3.ZERO)
				await shot("state_%s_%s_%s" % [kind, side, stage])
			node.free()
			await frames(1)
		print("states ", kind)
	await bench_pictures()
	quit()

## Each task half way, on the real bench.
func bench_pictures() -> void:
	for c: Node in root.get_children():
		if c.get_child_count() > 0 and c is Node3D:
			c.queue_free()
	await frames(2)
	var g: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 31
	root.add_child(g)
	await frames(5)
	g.skip_tutorial()
	g.queue.clear()
	g.state = "idle"
	g.money = 2000
	g.equip_all()
	var wanted := {"buckle_silver_eagle": ["engraving", "stud_on", "polish", "stone"], "canteen_ranchers": ["covering", "cap_on", "strap_on"],
		"flask_longhorn_leather": ["cap_on", "stitch"], "badge_county_sheriff": ["pin_on", "straighten"], "revolver_ranchers_companion": ["grip"]}
	for id: String in wanted:
		g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
		g.item = FrontierItems.make(FrontierItems.ITEMS[id]["kind"], g.rng, 0.0, id, true)
		g.item["seller"] = "drifter"
		g._place_item()
		g._buy(20)
		await frames(3)
		var st: Dictionary = g.stock[-1]
		var it: Dictionary = st["item"]
		g.at_bench = true
		g.start_restore(st)
		await create_timer(1.2).timeout
		var m := Mechanism.of(st["node"]) as FrontierBench
		for s: Dictionary in Mechanism.steps_of(it):
			if s["id"] in wanted[id]:
				if s["kind"] != "clean":
					g.select_tool(s["tool"])
					g.bench_q = g._facing(m.view_of(s["id"]))
					await create_timer(0.9).timeout
					g.bench_mouse = g.cam.unproject_position(m.target_world(s["id"])[0])
					g._scrubbing = true
					if s["kind"] == "tool":
						await create_timer(float(s["hold"]) * 0.55).timeout
					else:
						for i in 60:
							var p: Vector2 = g.cam.unproject_position(m.target_world(s["id"])[0]) + Vector2(cos(i * 0.4), sin(i * 0.7)) * 25.0
							g.bench_mouse = p
							g._scrub(Vector2(4, 0), p)
							await process_frame
					await shot("bench_%s_%s" % [it["kind"], s["id"]])
					g._scrubbing = false
					await frames(3)
			if not Mechanism.done(it, s["id"]):
				if s["id"] == "case":
					for layer: String in s["layers"]:
						Dirt.of(st["node"], it, layer).set_all(0.0)
						it[Condition.KEYS[layer][0]] = 0.0
				m._complete(s)
				await frames(3)
		g.stop_restore()
		await create_timer(0.8).timeout
		print("bench ", id)
