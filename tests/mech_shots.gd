extends SceneTree
## Phase 4 on screen: the three prototypes repaired on the bench, step by step, with the real tools at the real places.
## Each step: the player's view, and a close-up of the part that moves. Run windowed: godot --path . -s tests/mech_shots.gd [kind]
## Shots go to tools/shots/mech_<kind>_<n>_<step>.png. (Cleaning steps are done instantly here; tests/bench.gd scrubs them for real.)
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
		var tw2: Array = mech.target_world(tn)
		g.bench_mouse = g.cam.unproject_position(tw2[0])
		await process_frame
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
	var kinds := ["compass", "pocket_watch", "music_box"] if only == "" else [only]
	for k: String in kinds:
		g.visitor = {"type": "seller", "id": "widow", "info": People.FOLK["widow"]}
		g.item = Items.make(k, g.rng, 0.0, 0)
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
	for st: Dictionary in g.stock:
		var k: String = st["item"]["kind"]
		shot_n = 0
		g.start_restore(st)
		await wait(1.5)
		var n: Node3D = st["node"]
		var mech := Mechanism.of(n)
		await snap(k, "start")
		var guard := 0
		var tried := {}
		while not Mechanism.next_step(st["item"]).is_empty() and guard < 20 and g.restoring:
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
					if s["kind"] == "brush":
						var tw0: Array = mech.target_world("movement")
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
					elif s["target"] == "jewels":
						var tries2 := 0
						while not Mechanism.done(st["item"], id) and not mech.step_targets().is_empty() and tries2 < 8:
							tries2 += 1
							await reach(st, mech, mech.step_targets()[0])
							await hold_on(mech, mech.step_targets()[0], 0.3)
					else:
						g.bench_mouse = g.cam.unproject_position(tw[0])
						g._scrubbing = true
						await wait(float(s["hold"]) * 0.5 + 0.05)
						await snap(k, id + "_mid")
						var tw2: Array = mech.target_world(tns[0])
						await close(k, id + "_close", tw2[0], g.cam.global_position - tw2[0], 0.12)
						var deadline := Time.get_ticks_msec() + 4000
						while g._scrubbing and not Mechanism.done(st["item"], id) and Time.get_ticks_msec() < deadline:
							var tw3: Array = mech.target_world(tns[0])
							g.bench_mouse = g.cam.unproject_position(tw3[0])
							await process_frame
							if Mechanism.done(st["item"], id):
								break
						g._scrubbing = false
					await wait(0.4)
					await snap(k, id)
				"button":
					mech.press()
					g._show_repair()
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
		print(k, " fixed=", Mechanism.fixed(st["item"]), " value=", st["item"]["value"], " ", Condition.appraisal(st["item"]))
		await wait(1.0)
		await snap(k, "end")
		if g.restoring:
			g.stop_restore()
		await wait(1.0)
	quit()
