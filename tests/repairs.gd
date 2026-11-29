extends SceneTree
## Phase 4: the mechanical repairs (scripts/mechanism.gd), headless, done with the real tools on the bench.
## For the compass, the pocket watch and the music box:
##   - the model was fixed first: the compass's card cut out of its body onto its own pivot, the watch's painted back cut away with a
##     hinged back and a movement in its place (the hallmark carried onto the back), the box given its winding work;
##   - every step done with its tool at its place, in order (a step out of turn does nothing), each part moving about its true pivot:
##     the pin along the hinge's axis, the back about its hinge, the wheels about their arbors, the card about the dial's centre, the
##     screw along its own axis;
##   - a caller at the door mid-repair keeps what's done; so does saving the week; a half-held step starts again;
##   - the repair raises the price once; a music box with a worn click runs short until it's put right; the needle settles on north.
## Run: godot --headless -s tests/repairs.gd
var fails := 0
var g: Node3D
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
func wait(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
func frames(n: int) -> void:
	for i in n:
		await process_frame
func buy(kind: String) -> Dictionary:
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	g.item = Items.make(kind, g.rng, 0.0, 0)
	g.item["seller"] = "drifter"
	g._place_item()
	g._buy(50)
	await frames(3)
	return g.stock[-1]
func face(st: Dictionary, local_dir: Vector3) -> void:
	var n: Node3D = st["node"]
	g.bench_q = Quaternion(local_dir.normalized(), (g.cam.global_position - n.global_position).normalized())
	await frames(14)
## Turns target `tn`'s side to the eye; true if the eye's ray through it then meets the piece within reach of it.
func reach(st: Dictionary, mech: Mechanism, tn: String) -> bool:
	await face(st, mech.view_of(tn))
	var tw: Array = mech.target_world(tn)
	var sp: Vector2 = g.cam.unproject_position(tw[0])
	var from: Vector3 = g.cam.project_ray_origin(sp)
	var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + g.cam.project_ray_normal(sp) * 3.0))
	return not hit.is_empty() and hit.get("collider") == (st["node"] as Node3D).get_node("Hit") and (hit["position"] as Vector3).distance_to(tw[0]) < float(tw[1])
## The tool in hand pressed on target `tn` for `t` seconds.
func hold_on(mech: Mechanism, tn: String, t: float) -> void:
	g.bench_mouse = g.cam.unproject_position(mech.target_world(tn)[0])
	await frames(3)
	g._scrubbing = true
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		g.bench_mouse = g.cam.unproject_position(mech.target_world(tn)[0])
		await process_frame
	g._scrubbing = false
	await frames(3)
func take(tool: String) -> void:
	g.select_tool(tool)
	await wait(1.0)
## Cleans every layer of the piece by scrubbing it (each layer with its tool), as tests/bench.gd does.
func scrub_clean(st: Dictionary) -> void:
	var dirs := [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN,
		Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(1, -1, 1), Vector3(-1, -1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1), Vector3(1, -1, -1), Vector3(-1, -1, -1)]
	var it: Dictionary = st["item"]
	var plan: Array = []
	if "corrosion" in Condition.layers(it):
		plan.append(["rust_brush", "corrosion"])
	if "tarnish" in Condition.layers(it):
		plan.append(["cloth", "tarnish"])
	plan.append(["soft_brush", "dirt"])
	var n: Node3D = st["node"]
	for step: Array in plan:
		await take(step[0])
		for round in 3:
			if Condition.amount(it, step[1]) <= g.CLEAN_ENOUGH:
				break
			for v: Vector3 in dirs:
				await face(st, v)
				var box := Rect2(g.cam.unproject_position(n.global_position), Vector2.ZERO)
				var d: Dirt = n.get_meta("dirt")
				for k in 8:
					box = box.expand(g.cam.unproject_position(n.global_transform * (d.box.position + d.box.size * Vector3(k & 1, (k >> 1) & 1, (k >> 2) & 1))))
				for p in 2:
					var y := box.position.y
					while y <= box.end.y:
						var x := box.position.x
						while x < box.end.x:
							g._scrub(Vector2(24, 0), Vector2(x + 24, y))
							x += 24
						y += 9
					await process_frame
## Does the next step, whatever it is, with the right tool at the right place.
func do_step(st: Dictionary) -> void:
	var it: Dictionary = st["item"]
	var mech := Mechanism.of(st["node"])
	var s := Mechanism.next_step(it)
	match String(s["kind"]):
		"clean":
			await scrub_clean(st)
			await frames(4)
		"tool":
			await take(s["tool"])
			var guard := 0
			while not Mechanism.done(it, s["id"]) and guard < 4:
				guard += 1
				var tn: String = mech.step_targets()[0]
				check(await reach(st, mech, tn), "%s: %s can be reached from its side" % [it["kind"], tn])
				await hold_on(mech, tn, float(s["hold"]) + 0.25)
		"brush":
			await take(s["tool"])
			await reach(st, mech, "movement")
			var c0: Vector2 = g.cam.unproject_position(mech.target_world("movement")[0])
			g._scrubbing = true
			var i := 0
			while not Mechanism.done(it, s["id"]) and i < 600:
				i += 1
				var d := Vector2(cos(i * 0.4), sin(i * 0.7)) * 25.0
				g.bench_mouse = c0 + d
				g._scrub(Vector2(4, 0), c0 + d)
				await process_frame
			g._scrubbing = false
		"button":
			mech.press()
			await wait(1.4)
		"test":
			await face(st, Vector3.UP)
			await wait(1.0)
			g.bench_q = Quaternion((g.cam.global_position - (st["node"] as Node3D).global_position).normalized(), PI * 0.7) * g.bench_q
			var t0 := Time.get_ticks_msec()
			while not Mechanism.done(it, s["id"]) and Time.get_ticks_msec() - t0 < 8000:
				await process_frame
			check(Time.get_ticks_msec() - t0 < 8000, "compass: turned in the hand, the needle swings back and settles on north (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	check(Mechanism.done(it, s["id"]), "%s: %s" % [it["kind"], s["text"]])
func start(st: Dictionary) -> void:
	g.start_restore(st)
	await wait(1.0)
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 31
	root.add_child(g)
	await frames(5)
	g.skip_tutorial()
	g.queue.clear()
	g.state = "idle"
	g.tools_owned = BenchTools.KINDS.duplicate()             ## (every tool: these tests are about the tools; tests/progression.gd buys them)
	g.bench_tools.set_owned(g.tools_owned)
	g.money = 2000                                           ## (materials cost money: plenty, so nothing waits on the till)
	# ---------------- the compass
	var cp: Dictionary = await buy("compass")
	var cn: Node3D = cp["node"]
	var cm := Mechanism.of(cn)
	check(cm != null and cm.parts.has("card") and cm.parts.has("pin"), "compass: its card is cut out onto its own pivot, and it has a hinge pin")
	var card := cm.parts["card"] as Node3D
	var body := cn.find_child("Body", true, false) as MeshInstance3D
	var card_tris := 0
	for mi in card.find_children("*", "MeshInstance3D", true, false):
		card_tris += (mi as MeshInstance3D).mesh.get_faces().size() / 3
	check(card_tris > 100 and body.mesh.get_faces().size() / 3 > 4000, "compass: the rose, needle and pivot (%d triangles) are no longer part of the body" % card_tris)
	var v0 := int(cp["item"]["value"])
	await start(cp)
	await do_step(cp)                                        ## the dial
	# a step out of turn does nothing: oil before the pin is out
	var s1 := Mechanism.next_step(cp["item"])
	if s1["id"] == "case":
		await do_step(cp)
	check(Mechanism.next_step(cp["item"])["id"] == "pin_out", "compass: next, the hinge pin")
	await take("oiler")
	await reach(cp, cm, "hinge")
	await hold_on(cm, "hinge", 0.4)
	check(not Mechanism.done(cp["item"], "oil_hinge"), "compass: oiling the hinge before the pin is out counts for nothing")
	# the pin, half out: on the hinge's axis all the way
	await take("screwdriver")
	await reach(cp, cm, "pin")
	var pin := cm.parts["pin"] as Node3D
	var rest_o: Vector3 = cn.global_transform * cm._pin_rest.origin
	var axis: Vector3 = (cn.global_transform.basis * cm._pin_rest.basis.y).normalized()
	g.bench_mouse = g.cam.unproject_position(cm.target_world("pin")[0])
	await frames(3)
	g._scrubbing = true
	await wait(0.5)
	var off: Vector3 = pin.global_position - (cn.global_transform * cm._pin_rest.origin)
	check(off.length() > 0.001 and off.normalized().abs().dot(axis.abs()) > 0.98, "compass: the pin comes out along the hinge's own axis (%.1f mm)" % (off.length() * 1000.0))
	# a caller rings, half-way through backing it out
	g._scrubbing = false
	var done_before: Array = (cp["item"]["repair"]["done"] as Array).duplicate()
	g.stop_restore()
	await wait(0.8)
	check(not g.restoring and (cp["item"]["repair"]["done"] as Array) == done_before and not Mechanism.done(cp["item"], "pin_out"), "compass: taken off the bench mid-step, it keeps what's done (%s) and the half-done step starts again" % ", ".join(done_before))
	await start(cp)
	while Mechanism.next_step(cp["item"])["id"] != "lid":
		await do_step(cp)
	check(pin.global_position.distance_to(cn.global_transform * cm._pin_rest.origin) < 0.0005, "compass: the pin is seated again, exactly where it was")
	# the lid swings free now, shut and open again
	await do_step(cp)
	await wait(1.2)
	check(cm.lid_open(), "compass: worked, the lid swings shut and open again (open for the needle)")
	var piv0 := cn.to_local(card.global_position)             ## (in the piece's own space: the piece itself turns)
	var a0: Basis = card.transform.basis
	await do_step(cp)
	check(cn.to_local(card.global_position).distance_to(piv0) < 0.0001 and not card.transform.basis.is_equal_approx(a0), "compass: the card turned, about the dial's centre (which stayed put)")
	check(Mechanism.fixed(cp["item"]), "compass: repaired")
	var vfix := int(cp["item"]["value"])
	check(vfix == roundi(float(cp["item"]["as_found"]) * Condition.full_gain(cp["item"])) and vfix > v0, "compass: cleaned and repaired, worth its full price ($%d -> $%d)" % [v0, vfix])
	cm._complete(Mechanism.STEPS["compass"][0])
	Condition.revalue(cp["item"])
	check(int(cp["item"]["value"]) == vfix, "compass: finishing a step again pays nothing more ($%d)" % int(cp["item"]["value"]))
	if g.restoring:
		g.stop_restore()
	await wait(0.8)
	# ---------------- the pocket watch
	var wp: Dictionary = await buy("pocket_watch")
	var wn: Node3D = wp["node"]
	var wm := Mechanism.of(wn)
	check(wm != null and wm.parts.has("back") and wm.parts.has("movement") and wm._gears.size() == 4 and wm._balance != null, "watch: a hinged back and a movement behind it (four wheels, a balance)")
	var hall := false
	for mi in (wm.parts["back"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("clue"):
			hall = true
	check(hall, "watch: the hallmark is carried on the back, so it goes with it")
	await start(wp)
	var back := wm.parts["back"] as Node3D
	var hinge0 := wn.to_local(back.global_position)              ## (all in the watch's own space: the watch is turned as it's worked on)
	var plate0 := wn.to_local((back.get_node("Plate") as Node3D).global_position)
	await do_step(wp)                                        ## open the back
	await wait(0.8)
	var nrm: Vector3 = wm.view_of("movement")
	check(wn.to_local(back.global_position).distance_to(hinge0) < 0.0005 and (wn.to_local((back.get_node("Plate") as Node3D).global_position) - plate0).dot(nrm) > 0.005, "watch: the back swings out about its hinge on the rim")
	await do_step(wp)                                        ## brush the movement
	check(float(wp["item"]["repair"]["dust"]) == 0.0, "watch: the movement's dust is gone")
	await do_step(wp)                                        ## oil
	var gpos: Array = wm._gears.map(func(gg: Array) -> Vector3: return (gg[0] as Node3D).global_position)
	var grot: Array = wm._gears.map(func(gg: Array) -> Basis: return (gg[0] as Node3D).global_transform.basis)
	await do_step(wp)                                        ## wind
	await wait(0.6)
	var still := true
	var turned := true
	for i in wm._gears.size():
		var gn := wm._gears[i][0] as Node3D
		still = still and gn.global_position.distance_to(gpos[i]) < 0.0005
		turned = turned and not gn.global_transform.basis.is_equal_approx(grot[i])
	check(wm.running() and turned and still, "watch: wound, it runs: every wheel turns on its own arbor")
	await do_step(wp)                                        ## close
	await wait(0.8)
	check(Mechanism.fixed(wp["item"]) and wn.to_local((back.get_node("Plate") as Node3D).global_position).distance_to(plate0) < 0.0005, "watch: serviced, the back shut where it was")
	g.stop_restore()
	await wait(0.8)
	# ---------------- the music box
	var mp: Dictionary = await buy("music_box")
	var mn: Node3D = mp["node"]
	var mm := Mechanism.of(mn)
	check(mm != null and mm.parts.has("screw") and mm.parts.has("click"), "music box: it has its winding work: a ratchet, its click, the click spring's screw")
	check(Mechanism.run_share(mp["item"]) < 0.5, "music box: with its click worn, it runs short")
	await start(mp)
	var lv := mn.get_node("Living") as Living
	var short := lv.run_len
	while Mechanism.next_step(mp["item"])["id"] != "click":
		await do_step(mp)
	var screw := mm.parts["screw"] as Node3D
	var s_axis: Vector3 = mm._screw_rest.basis.y.normalized()
	var so0: Vector3 = screw.position - mm._screw_rest.origin                 ## (in its own parent's space)
	await do_step(mp)
	var so: Vector3 = screw.position - mm._screw_rest.origin
	check(so0.length() > 0.001 and so0.normalized().abs().dot(s_axis.abs()) > 0.98 and so.length() < 0.0002, "music box: the loose screw (%.1f mm proud) went in along its own axis, all the way" % (so0.length() * 1000.0))
	g._windup_bench(mn, mp["item"])
	check(lv.run_len > short * 2.5, "music box: its click put right, it holds a full wind (%.1f s, was %.1f)" % [lv.run_len, short])
	while not Mechanism.fixed(mp["item"]) and not Mechanism.next_step(mp["item"]).is_empty():
		await do_step(mp)
	check(Mechanism.fixed(mp["item"]) and lv.running + lv.winding > 0.0, "music box: the comb picked clean and wound, it plays")
	g.stop_restore()
	await wait(0.8)
	# ---------------- saved and loaded: the repairs come back
	g.cinematics = true
	g.save_game()
	g.cinematics = false
	g.queue_free()
	await frames(3)
	var h: Node3D = (load("res://main.tscn") as PackedScene).instantiate()
	h.cinematics = false
	h.seed_override = 4
	root.add_child(h)
	await frames(5)
	check(h.load_game(), "the week with three repaired pieces loads")
	h.delete_save()
	var all_fixed := true
	for st: Dictionary in h.stock:
		if String(st["item"]["kind"]) in Mechanism.PROTOTYPES:
			all_fixed = all_fixed and Mechanism.fixed(st["item"]) and Mechanism.of(st["node"]) != null
	check(all_fixed, "their repairs come back, each with its works")
	print("RESULT: repairs, %d failures" % fails)
	quit(1 if fails > 0 else 0)
