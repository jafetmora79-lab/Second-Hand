extends SceneTree
## The owner's review pictures (needs docs/frontier/integration.patch), saved to a folder outside the repository:
##   <kind>_variants.png-parts: each variant front and rear, restored; each damaged and restored; close-ups of every clue;
##   replacement parts half way in; and the developer testing panel in the shop.
## Run windowed:  godot --path . --resolution 1280x720 -s tests/frontier_review.gd -- --out=C:/some/folder

var out := "res://tools/shots/review"
var g: Node
var dev: CanvasLayer

func _initialize() -> void:
	call_deferred("run")

func frames(n: int) -> void:
	for i in n:
		await process_frame

func wait(t: float) -> void:
	await create_timer(t).timeout

func shot(name: String) -> void:
	await frames(4)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])

## One piece on its own under the inspection's light, from the camera the player looks with.
func studio() -> void:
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
	lamp.light_energy = 1.1
	lamp.transform = Transform3D(Basis.looking_at(Vector3(-0.45, -0.75, -0.45)), Vector3.ZERO)
	w.add_child(lamp)
	var cam := Camera3D.new()
	cam.near = 0.005
	w.add_child(cam)
	cam.current = true
	for id: String in FrontierItems.ITEMS:
		var d: Dictionary = FrontierItems.ITEMS[id]
		var flat: bool = d["kind"] in ["belt_buckle", "revolver", "sheriff_badge"]
		for state in ["restored", "damaged"]:
			var it := FrontierItems.make_exact(id, ["*"], ["*"], true) if state == "damaged" else FrontierItems.make_exact(id, [], [], false)
			Condition.ensure(it)
			for layer: String in Condition.layers(it):
				it[Condition.KEYS[layer][0]] = 0.8 if state == "damaged" else 0.0
				it.erase(Condition.KEYS[layer][1])
			Mechanism.ensure(it)
			it.erase("wear_seed")
			var n := Models.build(it)
			w.add_child(n)
			Mechanism.attach(n, it)
			Dirt.prepare(n)
			if state == "damaged":                            ## as it stands on a shelf or the bench; on the mat it shows no film
				Dirt.show(n, it)
			for side in ["front", "rear"]:
				cam.fov = 34.0
				n.basis = Basis.IDENTITY
				var eye := Vector3(0.0, 0.5, 0.17)
				if flat and side == "rear":
					n.basis = Basis(Vector3.RIGHT, PI)
				elif not flat:
					eye = Vector3(0.07, 0.12, 0.55)
					if side == "rear":
						n.basis = Basis(Vector3.UP, PI)
				cam.transform = Transform3D(Basis.looking_at(-eye), eye)
				await shot("%s_%s_%s" % [id, state, side])
			if state == "damaged":                            ## the clues as they're read on the appraisal mat
				n.free()
				var mat_item := FrontierItems.make_exact(id, ["*"], ["*"], true)
				Condition.ensure(mat_item)
				Mechanism.ensure(mat_item)
				mat_item.erase("wear_seed")
				it = mat_item
				n = Models.build(it)
				w.add_child(n)
				Mechanism.attach(n, it)
				Dirt.prepare(n)
				await frames(2)
				for c: Dictionary in it["clues"]:
					var p: Vector3 = c["pos"]
					var nn: Vector3 = c["normal"]
					var up := Vector3(0, 0, -1) if absf(nn.y) > 0.9 else Vector3.UP
					var eye := p + nn * maxf(0.28 - p.length(), 0.14) + Vector3(0.0004, 0.0004, 0.0004)
					cam.fov = 60.0
					cam.transform = Transform3D(Basis.looking_at(p - eye, up), eye)
					await shot("clue_%s_%s" % [id, c["id"]])
			n.free()
		print("review ", id)
	w.free()

## Replacement parts half way to their places, and the panel, in the shop's own testing session.
func shop() -> void:
	(load("res://scripts/frontier/dev/frontier_dev.gd") as GDScript).set("wanted", true)
	g = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(g)
	await wait(2.0)
	for c: Node in g.get_children():
		if c is CanvasLayer and c.has_method("select"):
			dev = c
	dev.select("flask_longhorn_leather", 4)
	await shot("panel_testing_mode")
	dev.unlock()
	var wanted := {"buckle_silver_eagle": ["stud_on", "stone"], "canteen_ranchers": ["cap_on", "strap_on"], "flask_longhorn_leather": ["cap_on", "stitch"],
		"badge_county_sheriff": ["pin_on", "straighten"]}
	for id: String in wanted:
		dev.select(id, 4)
		dev.place_on_bench()
		await wait(1.2)
		dev.panel.visible = false
		for t: String in wanted[id]:
			dev.panel.visible = true
			dev._fill_tasks()
			for i in dev.task.item_count:
				if dev.task.get_item_metadata(i) == t:
					dev.task.select(i)
			dev.start_task()
			dev.panel.visible = false
			await wait(1.2)
			var st: Dictionary = dev.current()
			var m := Mechanism.of(st["node"])
			var s := Mechanism.next_step(st["item"])
			g.select_tool(s["tool"])
			g.bench_q = g._facing(m.view_of(t))
			await wait(1.0)
			g.bench_mouse = g.cam.unproject_position(m.target_world(t)[0])
			await frames(3)
			g._scrubbing = true
			await wait(float(s["hold"]) * 0.55)
			await shot("fitting_%s_%s" % [id, t])
			var until := Time.get_ticks_msec() + 6000
			while not Mechanism.done(st["item"], t) and Time.get_ticks_msec() < until:    ## held to the end, as a player does
				await process_frame
			g._scrubbing = false
			await wait(0.8)
			if not Mechanism.done(st["item"], t):
				print("shop NOT DONE ", id, " ", t)
			await shot("fitted_%s_%s" % [id, t])
		dev.interrupt()
		dev._remove(id)
		await wait(0.6)
		print("shop ", id)
	g.free()

func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	await studio()
	await shop()
	quit()
