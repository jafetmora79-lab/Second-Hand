extends SceneTree
## Phase 4 on screen: the pieces with works repaired on the bench, step by step, with the real tools at the real places.
## Each step: the player's view, and a close-up of the part that moves. Run windowed: godot --path . -s tests/mech_shots.gd [kind]
## Shots go to tools/shots/mech_<kind>_<n>_<step>.png. (Cleaning steps are done instantly here; tests/bench.gd scrubs them for real.)
## "toy_car" is one with a broken mainspring, "toy_car_sound" a sound one, "toy_car_screws" the copy with cross-head screws; each also
## gets a close look at its underside after every step (..._under).
var g: Node3D
var side: Camera3D
var shot_n := 0
func _initialize() -> void:
	call_deferred("run")
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func snap(kind: String, n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("res://tools/shots/mech_%s_%02d_%s.png" % [kind, shot_n, n])
	shot_n += 1
## A close look at world point `at` from `dir` (away from it), then back to the game's view.
func close(kind: String, n: String, at: Vector3, dir: Vector3, dist := 0.16) -> void:
	side.global_transform = Transform3D(Basis.looking_at(-dir.normalized(), Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.FORWARD), at + dir.normalized() * dist)
	side.current = true
	await wait(0.15)
	await snap(kind, n)
	g.cam.current = true
## Turns the piece on the bench so its own direction `local_dir` (item space) faces the eye.
func face(st: Dictionary, local_dir: Vector3) -> void:
	var n: Node3D = st["node"]
	var to_eye: Vector3 = (g.cam.global_position - n.global_position).normalized()
	g.bench_q = Quaternion(local_dir.normalized(), to_eye)
	await wait(0.5)
## Turns the side target `tn` is reached from toward the eye (one turn, as a player would), and says whether the eye's ray through
## the target then meets the piece within reach of it.
func reach(st: Dictionary, mech: Mechanism, tn: String) -> bool:
	await face(st, mech.view_of(tn))
	var n: Node3D = st["node"]
	var tw: Array = mech.target_world(tn)
	var sp: Vector2 = g.cam.unproject_position(tw[0])
	var from: Vector3 = g.cam.project_ray_origin(sp)
	var q := PhysicsRayQueryParameters3D.create(from, from + g.cam.project_ray_normal(sp) * 3.0)
	var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(q)
	var ok: bool = not hit.is_empty() and hit.get("collider") == n.get_node("Hit") and (hit["position"] as Vector3).distance_to(tw[0]) < float(tw[1])
	if not ok and not hit.is_empty():
		print("  (", tn, " not reached: the ray meets the piece ", (hit["position"] as Vector3).distance_to(tw[0]), " from it, reach ", tw[1], ")")
	return ok
func frames(k: int) -> void:
	for i in k:
		await process_frame
## Holds the tool in hand on target `tn` for `t` seconds (aiming the mouse at it).
func hold_on(mech: Mechanism, tn: String, t: float) -> void:
	var tw: Array = mech.target_world(tn)
	g.bench_mouse = g.cam.unproject_position(tw[0])
	await wait(0.1)
	g._scrubbing = true
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame                                   ## (the mouse held still, as a player's is)
	g._scrubbing = false
	await wait(0.15)
func clean_all(st: Dictionary) -> void:
	var it: Dictionary = st["item"]
	for d: Dirt in Dirt.all(st["node"], it):
		d.set_all(0.0)
		it[Condition.KEYS[d.layer][0]] = 0.0
	Condition.revalue(it)
func item_dir(st: Dictionary, world_point: Vector3) -> Vector3:
	var n: Node3D = st["node"]
	return (n.global_transform.affine_inverse() * world_point).normalized()
## The toy car's works, the lantern's burner or filler, or the phone's transmitter, cord or hook (by the step), close up.
func under(st: Dictionary, label: String, n: String) -> void:
	var mech := Mechanism.of(st["node"])
	var tn := "movement"
	match String(st["item"]["kind"]):
		"lantern":
			tn = "filler" if n in ["cap", "fill", "cap_on"] else "wick"
		"dog_bank":
			tn = "slot"
		"carved_bear":
			tn = "flank"
		"duck_decoy":
			tn = "eye_r" if n == "eye_r" else "eye_l"
		"jug":
			tn = "neck"
		"snow_globe":
			tn = {"check": "glue", "wash": "loose", "glue": "glue", "shake": "glue"}.get(n, "stopper")
		"camera":
			tn = {"light_check": "pinholes", "patch": "pinholes", "folds": "folds", "polish": "lens", "rails": "rail0", "run": "pinholes"}.get(n, "lever")
		"candlestick_phone":
			tn = {"old_cord": "end_ear", "new_cord": "end_base", "hook": "hook", "test": "hook", "hang": "hook"}.get(n, "carbon")
	await face(st, mech.view_of(tn))
	var at: Vector3 = mech.target_world(tn)[0]
	await close(label, n + "_under", at, g.cam.global_position - at, 0.32)
func run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		only = a
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 21
	root.add_child(g)
	g.set_process_unhandled_input(false)
	await wait(0.5)
	g.ui.set_process_input(false)
	g.skip_tutorial()
	g.tools_owned = BenchTools.KINDS.duplicate()
	g.bench_tools.set_owned(g.tools_owned)
	g.money = 2000
	g.queue = [{"type": "buyer", "id": "decorator"}]
	var kinds := ["compass", "pocket_watch", "music_box", "toy_car", "toy_car_sound", "lantern", "candlestick_phone", "camera", "camera_sound", "snow_globe", "snow_globe_full", "dog_bank", "carved_bear", "duck_decoy", "jug"] if only == "" else [only]
	var labels := []
	for label: String in kinds:
		var k := "toy_car" if label.begins_with("toy_car") else ("camera" if label.begins_with("camera") else ("snow_globe" if label.begins_with("snow_globe") else label))
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(k, g.rng, 0.0, 1 if label == "toy_car_screws" else 0)
		if k == "toy_car":
			while Mechanism.spring_broken(g.item) != (label != "toy_car_sound"):
				g.item = Items.make(k, g.rng, 0.0, 1 if label == "toy_car_screws" else 0)
		if k == "camera":                                    ## "camera": holed bellows; "camera_sound": sound ones
			while Mechanism.bellows_holed(g.item) != (label != "camera_sound"):
				g.item = Items.make(k, g.rng, 0.0, 0)
		if k == "snow_globe":                                ## "snow_globe": leaking; "snow_globe_full": full
			while Mechanism.leaking(g.item) != (label != "snow_globe_full"):
				g.item = Items.make(k, g.rng, 0.0, 0)
		labels.append(label)
		g._place_item()
		g._buy(50)
		await wait(0.5)
	var t0 := Time.get_ticks_msec()
	while g.state != "at_door" and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
	await wait(1.0)
	g.ui.hide_speech()
	g.ui.hide_actions()
	g.ui.hide_feed()
	g.ui.set_tag("")
	g.state = "idle"
	g.talk_focus = false
	side = Camera3D.new()
	side.fov = 32.0
	side.near = 0.005
	g.add_child(side)
	for index in g.stock.size():
		var st: Dictionary = g.stock[index]
		var k: String = labels[index]
		var car: bool = st["item"]["kind"] in ["toy_car", "lantern", "candlestick_phone", "camera", "snow_globe", "dog_bank", "carved_bear", "duck_decoy", "jug"]      ## (these get close-ups after each step)
		shot_n = 0
		g.start_restore(st)
		await wait(1.5)
		var n: Node3D = st["node"]
		var mech := Mechanism.of(n)
		await snap(k, "start")
		if car:
			await under(st, k, "start")
		var guard := 0
		var tried := {}
		while not Mechanism.next_step(st["item"]).is_empty() and guard < 30 and g.restoring:
			guard += 1
			var s: Dictionary = Mechanism.next_step(st["item"])
			var id: String = s["id"]
			tried[id] = int(tried.get(id, 0)) + 1
			if int(tried[id]) > 2:                               ## a step that won't come right: say so, and stop this piece
				print(k, " STUCK at ", id)
				break
			match String(s["kind"]):
				"clean":
					clean_all(st)
					g._rubbed = true
					await wait(0.4)
					await snap(k, id)
				"tool", "brush":
					g.select_tool(s["tool"])
					await wait(1.0)
					var tns: Array = mech.step_targets()
					var tw: Array = mech.target_world(tns[0])
					var ok: bool = await reach(st, mech, tns[0])
					print(k, " reach ", tns[0], " ", ok)
					tw = mech.target_world(tns[0])
					if s["kind"] != "brush" and Mechanism.MULTI.has(s["target"]):
						var n_done := 0
						while not Mechanism.done(st["item"], id) and not mech.step_targets().is_empty() and n_done < 8:
							var tn: String = mech.step_targets()[0]
							print(k, " reach ", tn, " ", await reach(st, mech, tn))
							g.bench_mouse = g.cam.unproject_position(mech.target_world(tn)[0])
							await wait(0.1)
							g._scrubbing = true
							await wait(float(s["hold"]) * 0.5 + 0.05)
							if n_done == 0:
								await snap(k, id + "_mid")
								var tw4: Array = mech.target_world(tn)
								await close(k, id + "_close", tw4[0], g.cam.global_position - tw4[0], 0.14)
							var until := Time.get_ticks_msec() + 2000
							while tn in mech.step_targets() and not Mechanism.done(st["item"], id) and Time.get_ticks_msec() < until:
								await process_frame
							g._scrubbing = false
							await wait(0.25)
							n_done += 1
					elif s["kind"] == "brush":
						var tw0: Array = mech.target_world(tns[0])
						var c0: Vector2 = g.cam.unproject_position(tw0[0])
						g._scrubbing = true
						var end := Time.get_ticks_msec() + 3000
						var i := 0
						while Time.get_ticks_msec() < end and not Mechanism.done(st["item"], id):
							i += 1
							var d := Vector2(cos(i * 0.4), sin(i * 0.7)) * 30.0
							g.bench_mouse = c0 + d
							g._scrub(Vector2(4, 0), c0 + d)
							await process_frame
							if i == 40:
								await snap(k, id + "_mid")
						g._scrubbing = false
					else:
						g.bench_mouse = g.cam.unproject_position(tw[0])
						g._scrubbing = true
						await wait(float(s["hold"]) * 0.5 + 0.05)
						await snap(k, id + "_mid")
						var tw2: Array = mech.target_world(tns[0])
						await close(k, id + "_close", tw2[0], g.cam.global_position - tw2[0], 0.12)
						var deadline := Time.get_ticks_msec() + 4000
						while g._scrubbing and not Mechanism.done(st["item"], id) and Time.get_ticks_msec() < deadline:
							await process_frame
							if Mechanism.done(st["item"], id):
								break
						g._scrubbing = false
					await wait(0.4)
					await snap(k, id)
				"button":
					if car:
						var side_of := mech.view_of("movement") if st["item"]["kind"] == "toy_car" and id in ["plate", "shut"] else Vector3(0.25, 0.35, 1.0).normalized()
						await face(st, side_of)
					mech.press()
					g._show_repair()
					if car and id in ["listen", "run"]:
						await wait(0.9)
						await snap(k, id + "_winding")
						var wait_until := Time.get_ticks_msec() + 5000
						while not Mechanism.done(st["item"], id) and Time.get_ticks_msec() < wait_until:
							await process_frame
						await wait(0.35)
						await snap(k, id + "_after_a")
						await wait(0.17)
					else:
						await wait(1.6)
					await snap(k, id)
				"test":
					await face(st, Vector3.UP)                       ## the dial to the eye
					await wait(2.5)                                  ## (the needle settles where it is)
					await snap(k, "needle_before")
					var to_eye: Vector3 = (g.cam.global_position - n.global_position).normalized()
					g.bench_q = Quaternion(to_eye, PI * 0.7) * g.bench_q   ## turned in the hand, face still up
					await wait(0.35)
					await snap(k, "needle_swinging")
					var card := Mechanism.of(n).parts["card"] as Node3D
					var up: Vector3 = card.global_transform.basis.y.normalized()
					await close(k, "needle_close_swinging", card.global_position, up, 0.24)
					await wait(4.0)
					await close(k, "needle_close_settled", card.global_position, up, 0.24)
					await snap(k, "needle_settled")
			print(k, " step ", id, " done=", Mechanism.done(st["item"], id))
			if car and id != "case":
				await under(st, k, id)
		print(k, " fixed=", Mechanism.fixed(st["item"]), " value=", st["item"]["value"], " ", Condition.appraisal(st["item"]))
		await wait(1.0)
		await snap(k, "end")
		if g.restoring:
			g.stop_restore()
		await wait(1.0)
	quit()
