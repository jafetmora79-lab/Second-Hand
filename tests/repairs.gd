extends SceneTree
## Phase 4: the mechanical repairs (scripts/mechanism.gd), headless, done with the real tools on the bench.
## For the compass, the pocket watch, the music box, the toy car, the lantern, the telephone, the camera, the snow globe,
## the dog bank, the carved bear, the duck decoy and the jug:
##   - the model was fixed first: the compass's card cut out of its body onto its own pivot, the watch's painted back cut away with a
##     hinged back and a movement in its place (the hallmark carried onto the back), the box given its winding work;
##   - every step done with its tool at its place, in order (a step out of turn does nothing), each part moving about its true pivot:
##     the pin along the hinge's axis, the back about its hinge, the wheels about their arbors, the card about the dial's centre, the
##     screw along its own axis;
##   - the toy car (a broken mainspring, a sound one, the copy with cross-head screws): its base plate cut out and carrying its print,
##     the card silent about the spring until it's been heard, each fastening bent about its own fold, the plate swung about its end,
##     the spring changed (paid for once), and, run, its wheels turning about their axles;
##   - the lantern: its globe cut free and tipped about its hinge over a new burner, the wick changed and paid for, the wheel turning
##     on its stem, the cap turned off along its thread, filled, and the flame burning only once it's lit and only on the bench;
##   - the telephone: earpiece, hook, mouthpiece and cord apart from the stand; the cord bending with the earpiece and staying put at
##     the base; the packed carbon brushed out; the new cord paid for; the oiled hook springing up about its pivot; hung up after;
##   - the camera (holed bellows, and sound ones): the card silent about them until they're held to the light; the patch covering the
##     holes; the haze polished off; the front sliding straight along the rails, bellows and engraving with it, the back staying put;
##   - the snow globe (leaking, and full): the felt cut out and swung about its edge, nothing showing through it when shut; the water
##     topped up and a new stopper paid for, or the old one brushed and refitted; the air gap gone; shaken, then upright again;
##   - the dog bank: rust caked in its coin slot, brushed out with the rust brush (no other), nothing to pay;
##   - the carved bear: waxed with the cloth (no other), the wood deepening and taking a shine, on this carving only;
##   - the duck decoy: a glass eye each side of its head, each polished by itself, bright with a glint after;
##   - the jug: its cork its own piece, drawn up out of the neck and back where it was, the neck brushed out between;
##   - a caller at the door mid-repair keeps what's done; so does saving the week; a half-held step starts again;
##   - the repair raises the price once; a music box with a worn click runs short until it's put right; the needle settles on north.
## Run: godot --headless -s tests/repairs.gd
var fails := 0
var g: Node3D
func _initialize() -> void:
	Mechanism.all_needs = true                              ## (every piece needs everything, so the whole of each repair is exercised)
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
func face(st: Dictionary, local_dir: Vector3, about := Vector3.INF) -> void:
	var n: Node3D = st["node"]
	g.bench_q = Quaternion(local_dir.normalized(), (g.cam.global_position - (n.global_position if about == Vector3.INF else about)).normalized())
	await frames(14)
	var calm := 0                                             ## (the piece settles on the mat as it is turned: wait until it has)
	var last := n.global_position.y
	for i in 150:
		await process_frame
		calm = calm + 1 if absf(n.global_position.y - last) < 0.00015 else 0
		last = n.global_position.y
		if calm >= 6:
			break
## Turns target `tn`'s side to the eye; true if the eye's ray through it then meets the piece within reach of it.
func reach(st: Dictionary, mech: Mechanism, tn: String) -> bool:
	await face(st, mech.view_of(tn))
	if _sees(st, mech, tn):
		return true
	var tw: Array = mech.target_world(tn)
	await face(st, mech.view_of(tn), tw[0])                   ## (the eye is close: look at the part itself, not the piece's middle)
	return _sees(st, mech, tn)
func _sees(st: Dictionary, mech: Mechanism, tn: String) -> bool:
	var tw: Array = mech.target_world(tn)
	var sp: Vector2 = g.cam.unproject_position(tw[0])
	var from: Vector3 = g.cam.project_ray_origin(sp)
	var hit: Dictionary = g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + g.cam.project_ray_normal(sp) * 3.0))
	return not hit.is_empty() and hit.get("collider") == (st["node"] as Node3D).get_node("Hit") and (hit["position"] as Vector3).distance_to(tw[0]) < float(tw[1])
## The tool in hand pressed on target `tn` for `t` seconds, the mouse held still (as a player's is, though the part may move).
func hold_on(mech: Mechanism, tn: String, t: float) -> void:
	g.bench_mouse = g.cam.unproject_position(mech.target_world(tn)[0])
	await frames(3)
	var hand: bool = g.tool_down                              ## (no tool in hand: the hands do it)
	g._hand_down = hand
	g._scrubbing = not hand
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
	g._scrubbing = false
	g._hand_down = false
	await frames(3)
func take(tool: String) -> void:
	if tool == "":
		g.put_tool_down()                                     ## by hand
	else:
		g.select_tool(tool)
	await wait(1.0)
## Cleans every layer of the piece. The first piece is scrubbed for real (each layer with its tool, side by side), so the clean step is
## proved to follow the bench's work; the rest are wiped at once, as a scrub would leave them (scrubbing is tests/bench.gd's to test,
## and doing it for every piece took most of this suite's time). FULL=1 in the environment scrubs them all.
var _scrubbed_one := false
func scrub_clean(st: Dictionary) -> void:
	if _scrubbed_one and OS.get_environment("FULL") == "":
		for d: Dirt in Dirt.all(st["node"], st["item"]):
			d.set_all(0.0)
			st["item"][Condition.KEYS[d.layer][0]] = 0.0
		g._rubbed = true                                         ## (the bench takes it from here, as after the last stroke)
		await frames(4)
		return
	_scrubbed_one = true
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
			while not Mechanism.done(it, s["id"]) and guard < 6:
				guard += 1
				var tn: String = mech.step_targets()[0]
				check(await reach(st, mech, tn), "%s: %s can be reached from its side" % [it["kind"], tn])
				await hold_on(mech, tn, float(s["hold"]) + 0.25)
				if guard >= 5:
					print("  (", tn, " not taken: held ", g.bench_tools.held, ", ", g.bench_tools.state, ", ready ", g._bench_ready, ", money ", g.money, ", next ", Mechanism.next_step(it).get("id", ""), ")")
		"brush":
			await take(s["tool"])
			await reach(st, mech, String(s["target"]))
			var c0: Vector2 = g.cam.unproject_position(mech.target_world(s["target"])[0])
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
			var t1 := Time.get_ticks_msec()
			while not Mechanism.done(it, s["id"]) and Time.get_ticks_msec() - t1 < 3000:    ## (winding is heard out)
				await process_frame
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
## A toy car as bought: with its spring broken or sound, `variant` 0 the real one (1: the copy with cross-head screws).
func buy_car(broken: bool, variant := 0) -> Dictionary:
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	g.item = Items.make("toy_car", g.rng, 0.0, variant)
	while Mechanism.spring_broken(g.item) != broken:
		g.item = Items.make("toy_car", g.rng, 0.0, variant)
	g.item["seller"] = "drifter"
	g._place_item()
	g._buy(50)
	await frames(3)
	return g.stock[-1]
func ids(it: Dictionary) -> Array:
	return Mechanism.steps_of(it).map(func(s: Dictionary) -> String: return s["id"])
## The line a wheel's disc stands across, in the piece's space.
func wheel_line(piece: Node3D, wheel: Node3D) -> Vector3:
	var ax := Mechanism.disc_axis((wheel as MeshInstance3D).mesh, Vector3(0.18, 0, -0.98))
	return (piece.global_transform.basis.inverse() * (wheel.global_transform.basis * ax)).normalized()
func test_car_broken() -> void:
	var tp: Dictionary = await buy_car(true)
	var tn: Node3D = tp["node"]
	var it: Dictionary = tp["item"]
	var tm := Mechanism.of(tn)
	check(tm != null and tm.parts.has("base") and tm.parts.has("works") and tm._gears.size() == 4 and tm._fast.size() == 4 and not tm._screwed,
		"toy car: a base plate cut out of the underside, four tin tabs, and works behind it (a spring, three wheels and a governor fly)")
	var base := tm.parts["base"] as Node3D
	var printed := false
	for mi in base.find_children("*", "MeshInstance3D", true, false):
		printed = printed or mi.has_meta("clue")
	check(printed, "toy car: the maker's print is on the base plate, so it goes with it")
	check("works" in ids(it) and not "old_spring" in ids(it) and not "brush" in ids(it), "toy car: before it's heard, the card doesn't say what the spring needs")
	check(is_equal_approx(Mechanism.worth(it, true), Mechanism.FIX["toy_car"]), "toy car: ...nor does the appraisal's forecast count a fault you haven't found")
	var v0 := int(it["value"])
	await start(tp)
	check(g.ui._guide_note.text.begins_with("Repair: 0 of "), "toy car: the strip counts the steps without listing them (%s)" % g.ui._guide_note.text)
	await do_step(tp)                                        ## clean
	await do_step(tp)                                        ## wind it and listen
	var lv := tn.get_node("Living") as Living
	check("spring" in it["found"] and "old_spring" in ids(it) and "new_spring" in ids(it) and not lv.works and lv.running == 0.0,
		"toy car: wound, the key slips: the broken spring is found, and the card asks for a new one")
	# a caller rings, half-way through a tab
	await take("pliers")
	await reach(tp, tm, "tab0")
	await hold_on(tm, "tab0", 0.2)
	g.stop_restore()
	await wait(0.8)
	check(not Mechanism.done(it, "tabs") and Mechanism.done(it, "listen"), "toy car: taken off the bench mid-step, it keeps what's done")
	await start(tp)
	var tab := tm._fast[0][0] as Node3D
	var tab0: Transform3D = tab.transform
	check(tab.transform.is_equal_approx(tm._fast[0][1]), "toy car: ...and the half-bent tab is flat again")
	await do_step(tp)                                        ## the tabs
	await frames(3)
	check(tab.transform.origin.distance_to(tab0.origin) < 0.0001 and not tab.transform.basis.is_equal_approx(tab0.basis), "toy car: each tab is bent up about its own fold")
	var hinge0 := base.position
	var free0 := base.transform * Vector3(-0.4, 0, 0)
	await do_step(tp)                                        ## open
	await wait(0.7)
	var swung := base.transform * Vector3(-0.4, 0, 0) - free0
	check(base.position.distance_to(hinge0) < 0.0001 and swung.y < -0.2, "toy car: the plate swings out about its end")
	# put back on the shelf with it open: it's shut and fastened there, and opened again next time
	g.stop_restore()
	await wait(0.8)
	check(not Mechanism.done(it, "plate") and not Mechanism.done(it, "tabs") and (base.transform * Vector3(-0.4, 0, 0)).distance_to(free0) < 0.001,
		"toy car: left on the shelf, its base is shut again")
	await start(tp)
	await do_step(tp)
	await do_step(tp)
	await do_step(tp)                                        ## the old spring out
	await frames(3)
	check(not tm._old_spring.visible and not tm._new_spring.visible, "toy car: the broken spring is out")
	var m0: int = g.money
	await do_step(tp)                                        ## the new one in
	await frames(3)
	check(tm._new_spring.visible and g.money == m0 - 12 and lv.works, "toy car: a new mainspring is seated, paid for ($12), and it will run")
	var m1: int = g.money
	await do_step(tp)                                        ## oil
	check(g.money == m1 - 4, "toy car: the arbors oiled, the oil paid for ($4)")
	await do_step(tp)                                        ## shut
	await wait(0.7)
	check((base.transform * Vector3(-0.4, 0, 0)).distance_to(free0) < 0.001, "toy car: the plate shuts where it was")
	await do_step(tp)                                        ## fasten
	await frames(3)
	check(tab.transform.is_equal_approx(tab0), "toy car: the tabs are folded flat again")
	var wheel := tn.find_child("Wheel0", true, false) as Node3D
	var gear := tm._gears[0][0] as Node3D
	var ax0 := wheel_line(tn, wheel)
	var w0 := wheel.transform.basis
	var gpos := gear.position                                 ## (in the works: the little car buzzes as it runs)
	var grot := gear.transform.basis
	await do_step(tp)                                        ## wind it and watch it run
	await wait(0.4)
	check(lv.running > 0.0 and not wheel.transform.basis.is_equal_approx(w0) and not gear.transform.basis.is_equal_approx(grot) and gear.position.distance_to(gpos) < 0.0001,
		"toy car: wound, it runs: the wheels and the train turn")
	var wobble := rad_to_deg(wheel_line(tn, wheel).angle_to(ax0))
	check(wobble < 0.5, "toy car: a running wheel turns about its axle, without wobbling (%.1f degrees)" % wobble)
	check(Mechanism.fixed(it) and Mechanism.fixed_text(it).begins_with("repaired"), "toy car: repaired")
	var vfix := int(it["value"])
	check(vfix == roundi(float(it["as_found"]) * Condition.gain(it)) and Condition.fix_gain(it) > 0.3 and vfix > v0, "toy car: with a new spring it's worth much more ($%d -> $%d)" % [v0, vfix])
	if g.restoring:
		g.stop_restore()
	await wait(0.8)
func test_lantern() -> void:
	var lp: Dictionary = await buy("lantern")
	var ln: Node3D = lp["node"]
	var it: Dictionary = lp["item"]
	var lm := Mechanism.of(ln)
	check(lm != null and lm.parts.has("glass") and lm.parts.has("burner") and lm.parts.has("cap"), "lantern: its globe cut free, a burner under it, a filler cap that comes off")
	var body := ln.find_child("geometry_0", true, false) as MeshInstance3D
	var globe := (lm.parts["glass"] as Node3D).get_node("Globe") as MeshInstance3D
	check(globe.mesh.get_faces().size() / 3 > 200 and (lm.parts["glass"] as Node3D).has_node("Guard") and body.mesh.get_aabb().end.y > 0.4 and body.mesh.get_aabb().position.y < -0.45,
		"lantern: the tank, tubes and chimney stay; the globe and its wire guard are their own")
	check(not lm._flame.visible, "lantern: unlit as bought")
	var v0 := int(it["value"])
	await start(lp)
	await do_step(lp)                                        ## clean
	var glass := lm.parts["glass"] as Node3D
	var at0 := glass.transform
	var low0: Vector3 = glass.transform * (Vector3(0, -0.2, 0) - Mechanism.LAMP["hinge"])
	await do_step(lp)                                        ## tip back
	await wait(0.8)
	var low1: Vector3 = glass.transform * (Vector3(0, -0.2, 0) - Mechanism.LAMP["hinge"])
	check(low1.z - low0.z < -0.1, "lantern: the globe tips back, clear of the burner")
	# a caller rings half-way through pulling the wick
	await take("tweezers")
	await reach(lp, lm, "wick")
	await hold_on(lm, "wick", 0.3)
	g.stop_restore()
	await wait(1.0)
	check(not Mechanism.done(it, "old_wick") and not Mechanism.done(it, "tilt") and glass.transform.is_equal_approx(at0), "lantern: put back mid-step, the glass is lowered and the wick still in")
	await start(lp)
	await do_step(lp)                                        ## tip again
	await do_step(lp)                                        ## old wick
	var m0: int = g.money
	await do_step(lp)                                        ## new wick
	await frames(3)
	check(g.money == m0 - 3 and lm._new_wick.visible and not lm._old_wick.visible, "lantern: a new wick in, paid for ($3)")
	var wheel := lm._wheel
	var wpos := wheel.position
	var wrot := wheel.basis
	await do_step(lp)                                        ## the wheel
	await wait(0.3)
	check(wheel.position.distance_to(wpos) < 0.0001 and not wheel.basis.is_equal_approx(wrot) and absf(wheel.basis.x.dot(Vector3.RIGHT)) > 0.999, "lantern: freed, the wick wheel turns about its stem")
	var cap := lm.parts["cap"] as Node3D
	var cap0 := cap.position
	await take("")                                            ## the cap comes off by hand
	await reach(lp, lm, "cap")
	g.bench_mouse = g.cam.unproject_position(lm.target_world("cap")[0])
	await frames(3)
	g._hand_down = true
	await wait(0.5)
	var off := cap.position - cap0
	check(off.length() > 0.005 and off.normalized().dot(lm._cap_axis) > 0.99, "lantern: the cap comes off along its thread")
	g._scrubbing = false
	await frames(3)
	await do_step(lp)                                        ## cap off
	var m1: int = g.money
	await do_step(lp)                                        ## fill
	check(g.money == m1 - 5 and lm._oil.visible, "lantern: filled with oil, paid for ($5)")
	await do_step(lp)                                        ## cap on
	await frames(3)
	check(cap.visible and cap.position.distance_to(cap0) < 0.0001, "lantern: the cap is screwed on where it was")
	await do_step(lp)                                        ## lower
	await wait(0.8)
	check(glass.transform.is_equal_approx(at0) and not lm._flame.visible, "lantern: the glass is lowered, not yet lit")
	await do_step(lp)                                        ## light
	await frames(3)
	check(lm._flame.visible and Mechanism.fixed(it), "lantern: lit, it burns")
	check(int(it["value"]) == roundi(float(it["as_found"]) * Condition.gain(it)) and Condition.fix_gain(it) > 0.1 and int(it["value"]) > v0, "lantern: repaired, worth more ($%d -> $%d)" % [v0, int(it["value"])])
	if g.restoring:
		g.stop_restore()
	await wait(0.8)
	check(not lm._flame.visible, "lantern: blown out on the shelf")
## The cord's corner nearest `at` as it was modelled, where it is now (mesh units).
func cord_at(m: Mechanism, at: Vector3) -> Vector3:
	var rest: PackedVector3Array = m._cord_arrays[Mesh.ARRAY_VERTEX]
	var best := 0
	for i in rest.size():
		if rest[i].distance_to(at) < rest[best].distance_to(at):
			best = i
	return (m._cord.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)[best]
func test_phone() -> void:
	var pp: Dictionary = await buy("candlestick_phone")
	var pn: Node3D = pp["node"]
	var it: Dictionary = pp["item"]
	var pm := Mechanism.of(pn)
	check(pm != null and pm.parts.has("earpiece") and pm.parts.has("hook") and pm.parts.has("mouthpiece") and pm.parts.has("cord"), "phone: earpiece, switch hook, mouthpiece and cord apart from the stand")
	check(not pm._capsule.visible, "phone: the transmitter is shut away behind the mouthpiece")
	var v0 := int(it["value"])
	await start(pp)
	await do_step(pp)                                        ## clean
	var ear := pm.parts["earpiece"] as Node3D
	var ear0 := ear.transform
	var top: Vector3 = Mechanism.PHONE["ferrule"]
	var rest: PackedVector3Array = pm._cord_arrays[Mesh.ARRAY_VERTEX]
	var base_end := rest[0]
	for i in rest.size():
		if pm._cord_w[i] < pm._cord_w[rest.find(base_end)]:
			base_end = rest[i]
	var c_top := cord_at(pm, top)
	var c_base := cord_at(pm, base_end)
	await do_step(pp)                                        ## listen
	check(ear.position.distance_to(ear0.origin) > 0.15, "phone: listening, the earpiece comes off its hook")
	check(cord_at(pm, top).distance_to(c_top) > 0.12 and cord_at(pm, base_end).distance_to(c_base) < 0.01, "phone: the cord bends after it, and stays put at the base")
	await wait(1.8)
	check(ear.transform.is_equal_approx(ear0) and cord_at(pm, top).distance_to(c_top) < 0.001, "phone: heard, it goes back, cord and all")
	await do_step(pp)                                        ## old cord
	await frames(3)
	check(not pm._cord.visible and not pm._fray.visible, "phone: the frayed cord is out")
	var m0: int = g.money
	await do_step(pp)                                        ## new cord, both ends
	await frames(3)
	check(g.money == m0 - 6 and pm._cord.visible and pm._cord.material_override == pm._cord_new, "phone: a new cord fastened at both ends, paid for once ($6)")
	var hook := pm.parts["hook"] as Node3D
	var hpos := hook.position
	await do_step(pp)                                        ## oil
	await do_step(pp)                                        ## try the line
	await wait(1.0)
	check(hook.position.distance_to(hpos) < 0.0001 and hook.basis.get_euler().z < -0.2 and ear.position.distance_to(ear0.origin) > 0.15, "phone: the freed hook springs up about its pivot as the earpiece lifts")
	await do_step(pp)                                        ## hang up
	await wait(1.0)
	check(ear.transform.is_equal_approx(ear0) and absf(hook.basis.get_euler().z) < 0.01 and Mechanism.fixed(it), "phone: hung up, repaired")
	check(int(it["value"]) == roundi(float(it["as_found"]) * Condition.gain(it)) and Condition.fix_gain(it) > 0.1 and int(it["value"]) > v0, "phone: worth more for it ($%d -> $%d)" % [v0, int(it["value"])])
	if g.restoring:
		g.stop_restore()
	await wait(0.8)
func test_camera(holed: bool) -> void:
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	g.item = Items.make("camera", g.rng, 0.0, 0)
	while Mechanism.bellows_holed(g.item) != holed:
		g.item = Items.make("camera", g.rng, 0.0, 0)
	g.item["seller"] = "drifter"
	g._place_item()
	g._buy(50)
	await frames(3)
	var cp: Dictionary = g.stock[-1]
	var n: Node3D = cp["node"]
	var it: Dictionary = cp["item"]
	var m := Mechanism.of(n)
	var tag := "camera" if holed else "camera sound"
	check(m != null and m.parts.has("front") and m.parts.has("bellows") and m.parts.has("lever") and n.find_children("LeftRail", "MeshInstance3D", true, false).size() == 1,
		"%s: the front standard and bellows apart from the case, a rail on each side" % tag)
	var engraved := false
	for mi in (m.parts["front"] as Node3D).find_children("*", "MeshInstance3D", true, false):
		engraved = engraved or mi.has_meta("clue")
	check(engraved, "%s: the lens engraving goes with the front" % tag)
	check("bellows_work" in ids(it) and not "patch" in ids(it) and not "folds" in ids(it) and is_equal_approx(Mechanism.worth(it, true), Mechanism.FIX["camera"]),
		"%s: before the bellows are looked at, neither the card nor the forecast says what they need" % tag)
	var v0 := int(it["value"])
	await start(cp)
	await do_step(cp)                                        ## clean
	check(absf(m.parts["front"].position.z - Mechanism.CAM_FOLDED) < 0.001 and not Mechanism.done(it, "unfold"), "%s: it comes folded, the front home against the case" % tag)
	await do_step(cp)                                        ## open it
	await wait(1.2)
	check(absf((m.parts["front"] as Node3D).position.z) < 0.001, "%s: opened, the front is drawn out on its rails to where it works" % tag)
	await do_step(cp)                                        ## to the light
	check(("bellows" in it["found"]) == holed and ("patch" in ids(it)) == holed and ("folds" in ids(it)) != holed, "%s: against the lamp, %s" % [tag, "the pinholes show and want a patch" if holed else "they're sound and want brushing"])
	check(holed or (m._fluff != null and m._fluff.get_child(0).visible), "%s: %s" % [tag, "no dust drawn in holed bellows" if holed else "dust lies in the folds"])
	var m0: int = g.money
	await do_step(cp)                                        ## patch, or brush
	await frames(3)
	if holed:
		var showing := 0
		for mi in m._pins.find_children("*", "MeshInstance3D", true, false):
			if mi != m._patch and mi.has_meta("clue") and mi.visible and (m._rel(m._pins, mi) * (mi as MeshInstance3D).get_aabb()).get_center().distance_to(m._pin_at) < 0.045:
				showing += 1
		check(g.money == m0 - 5 and m._patch.visible and showing == 0, "camera: a patch over the holes, paid for ($5)")
	else:
		check(g.money == m0 and not m._patch.visible, "camera sound: nothing to buy")
		check(not m._fluff.get_children().any(func(c: Node) -> bool: return (c as Node3D).visible), "camera sound: the dust is brushed out of the folds")
	check(m._haze.visible, "%s: the lens still hazed" % tag)
	await do_step(cp)                                        ## polish
	await frames(3)
	check(not m._haze.visible and float(it["repair"]["haze"]) == 0.0, "%s: the haze polished off" % tag)
	await do_step(cp)                                        ## rails
	var front := m.parts["front"] as Node3D
	var rest: PackedVector3Array = m._bellows_arrays[Mesh.ARRAY_VERTEX]
	var back_i := 0
	var tip_i := 0
	for i in rest.size():
		back_i = i if rest[i].z < rest[back_i].z else back_i
		tip_i = i if rest[i].z > rest[tip_i].z else tip_i
	m.press()                                                ## run
	var least := 0.0
	var most := 0.0
	var off_line := 0.0
	var back_moved := 0.0
	var tip_followed := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3200:
		least = minf(least, front.position.z)
		most = maxf(most, front.position.z)
		off_line = maxf(off_line, Vector2(front.position.x, front.position.y).length())
		var now: PackedVector3Array = m._bellows.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		back_moved = maxf(back_moved, now[back_i].distance_to(rest[back_i]))
		tip_followed = maxf(tip_followed, absf((now[tip_i].z - rest[tip_i].z) - front.position.z))
		await process_frame
	check(least < -0.09 and most > 0.03 and off_line < 0.0001 and absf(front.position.z) < 0.0001, "%s: the front runs in, out and home, straight along its rails" % tag)
	check(back_moved < 0.0001 and tip_followed < 0.0001, "%s: the bellows stay on the case and follow the front" % tag)
	var lever := m.parts["lever"] as Node3D
	var l0 := lever.basis
	await do_step(cp)                                        ## lever
	await wait(0.6)
	check(not lever.basis.is_equal_approx(l0), "%s: the shutter lever drops loose" % tag)
	m.press()                                                ## fire
	await frames(1)
	check(m._blades.visible, "%s: fired, the shutter blinks shut" % tag)
	await wait(0.5)
	check(not m._blades.visible and not Mechanism.fixed(it), "%s: ...and opens again; still to fold it shut" % tag)
	await do_step(cp)                                        ## fold it
	await wait(1.4)
	check(absf((m.parts["front"] as Node3D).position.z - Mechanism.CAM_FOLDED) < 0.002 and Mechanism.fixed(it), "%s: folded shut, done" % tag)
	var want: float = Mechanism.FIX_PATCH if holed else Mechanism.FIX["camera"]
	check(is_equal_approx(Mechanism.worth(it), want) and int(it["value"]) == roundi(float(it["as_found"]) * Condition.gain(it)) and int(it["value"]) > v0, "%s: worth more for it ($%d -> $%d)" % [tag, v0, int(it["value"])])
	if g.restoring:
		g.stop_restore()
	await wait(0.8)
func test_globe(leaks: bool) -> void:
	g.visitor = {"type": "seller", "id": "drifter", "info": People.FOLK["drifter"]}
	g.item = Items.make("snow_globe", g.rng, 0.0, 0)
	while Mechanism.leaking(g.item) != leaks:
		g.item = Items.make("snow_globe", g.rng, 0.0, 0)
	g.item["seller"] = "drifter"
	g._place_item()
	g._buy(50)
	await frames(3)
	var gp: Dictionary = g.stock[-1]
	var n: Node3D = gp["node"]
	var it: Dictionary = gp["item"]
	var m := Mechanism.of(n)
	var tag := "globe leaking" if leaks else "globe full"
	check(m != null and m.parts.has("felt") and m._water != null and (not leaks or m._gap != null), "%s: the felt cut out of its base, a stopper under it%s" % [tag, ", the air gap found on the dome" if leaks else ""])
	await frames(3)
	check(not m._plug_old.visible and m._felt.basis.is_equal_approx(Basis()), "%s: shut, nothing shows through the felt" % tag)
	check("water_work" in ids(it) and not "fill" in ids(it) and not "wash" in ids(it) and is_equal_approx(Mechanism.worth(it, true), Mechanism.FIX["snow_globe"]),
		"%s: before the dome is looked at, neither the card nor the forecast says what it needs" % tag)
	var v0 := int(it["value"])
	await start(gp)
	await do_step(gp)                                        ## clean
	await do_step(gp)                                        ## to the light
	check(("water" in it["found"]) == leaks and ("fill" in ids(it)) == leaks and ("wash" in ids(it)) != leaks, "%s: against the light, %s" % [tag, "the air gap shows" if leaks else "it's full"])
	var felt := m._felt
	var hinge := felt.position
	await do_step(gp)                                        ## felt
	await wait(1.0)
	check(felt.position.distance_to(hinge) < 0.0001 and (felt.basis * Vector3(0, 0, 0.5)).y < -0.3 and m._plug_old.visible, "%s: the felt swings down about its edge, showing the stopper" % tag)
	g.stop_restore()
	await wait(1.2)
	check(not Mechanism.done(it, "felt") and felt.basis.is_equal_approx(Basis()), "%s: put back open, it's closed up on the shelf" % tag)
	await start(gp)
	await do_step(gp)
	var in_at := m._plug_old.position
	await do_step(gp)                                        ## stopper
	await frames(3)
	check(m._plug_old.position.distance_to(in_at) > 0.15, "%s: the stopper is drawn out" % tag)
	var m0: int = g.money
	if leaks:
		await do_step(gp)                                    ## fill
		await frames(3)
		check(g.money == m0 - 4 and m._water.visible and not m._gap.visible and not m._plug_old.visible, "globe leaking: topped up ($4): the air gap is gone")
		await do_step(gp)                                    ## new stopper
		await frames(3)
		check(g.money == m0 - 6 and m._plug_new.visible and m._plug_new.position.distance_to(in_at) < 0.001, "globe leaking: a new stopper seated, paid for ($2)")
	else:
		await do_step(gp)                                    ## wash
		await do_step(gp)                                    ## refit
		await frames(3)
		check(g.money == m0 and m._plug_old.position.distance_to(in_at) < 0.001, "globe full: the old stopper brushed and fitted back, nothing to buy")
	await do_step(gp)                                        ## glue
	await wait(0.6)
	check(felt.basis.is_equal_approx(Basis()) and not m._plug_old.visible and not m._plug_new.visible, "%s: the felt pressed down flat" % tag)
	var model := (felt.get_parent() as Node3D).get_parent() as Node3D
	var rest := model.basis
	m.press()                                                ## shake
	await wait(0.3)
	var rocked := not model.basis.is_equal_approx(rest)
	await wait(2.4)
	check(rocked and model.basis.is_equal_approx(rest) and Mechanism.fixed(it), "%s: shaken, then still and upright: done" % tag)
	var want: float = Mechanism.FIX_REFILL if leaks else Mechanism.FIX["snow_globe"]
	check(is_equal_approx(Mechanism.worth(it), want) and int(it["value"]) == roundi(float(it["as_found"]) * Condition.gain(it)) and int(it["value"]) > v0, "%s: worth more for it ($%d -> $%d)" % [tag, v0, int(it["value"])])
	if g.restoring:
		g.stop_restore()
	await wait(0.8)
func test_bank() -> void:
	var bp: Dictionary = await buy("dog_bank")
	var it: Dictionary = bp["item"]
	var m := Mechanism.of(bp["node"])
	check(m != null and m._crust != null and m._crust.get_child_count() > 30 and ids(it) == ["case", "slot"], "dog bank: rust caked in its coin slot; two jobs, the bank and the slot")
	var v0 := int(it["value"])
	var m0: int = g.money
	await start(bp)
	await do_step(bp)                                        ## the rust off it
	check(m._crust.get_child(0).visible, "dog bank: cleaning the outside leaves the slot clogged")
	await take("soft_brush")
	await reach(bp, m, "slot")
	var c0: Vector2 = g.cam.unproject_position(m.target_world("slot")[0])
	g._scrubbing = true
	for i in 90:
		g.bench_mouse = c0 + Vector2(cos(i * 0.4), sin(i * 0.7)) * 20.0
		g._scrub(Vector2(4, 0), g.bench_mouse)
		await process_frame
	g._scrubbing = false
	check(not Mechanism.done(it, "slot") and float(it["repair"].get("slot", 1.0)) == 1.0, "dog bank: the soft brush doesn't shift the rust in the slot")
	await do_step(bp)                                        ## the slot
	await frames(3)
	check(not m._crust.get_children().any(func(c: Node) -> bool: return (c as Node3D).visible), "dog bank: the rust brush clears the slot")
	check(Mechanism.fixed(it) and g.money == m0 and int(it["value"]) == roundi(float(it["as_found"]) * Condition.gain(it)) and int(it["value"]) > v0, "dog bank: restored, worth more, nothing to buy ($%d -> $%d)" % [v0, int(it["value"])])
	if g.restoring:
		g.stop_restore()
	await wait(0.8)
func test_bear() -> void:
	var bp: Dictionary = await buy("carved_bear")
	var it: Dictionary = bp["item"]
	var m := Mechanism.of(bp["node"])
	check(m != null and not m._wax.is_empty() and ids(it) == ["case", "wax"], "carved bear: two jobs, cleaning and waxing")
	var wood := m._wax[0][0] as BaseMaterial3D
	var came: Color = m._wax[0][1]
	var rough: float = m._wax[0][2]
	var v0 := int(it["value"])
	var m0: int = g.money
	await start(bp)
	await do_step(bp)                                        ## clean
	await frames(3)
	check(wood.albedo_color.is_equal_approx(came) and is_equal_approx(wood.roughness, rough), "carved bear: clean, the wood is as it came: no wax yet")
	await do_step(bp)                                        ## wax
	await frames(3)
	check(wood.albedo_color.r < came.r and wood.roughness < rough - 0.1, "carved bear: waxed and buffed, the wood is deeper and shines")
	var other := Models.build(it)
	var fresh := (other.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_active_material(0) as BaseMaterial3D
	check(fresh.albedo_color.is_equal_approx(came) and is_equal_approx(fresh.roughness, rough), "carved bear: only this carving was waxed")
	other.free()
	check(Mechanism.fixed(it) and g.money == m0 and int(it["value"]) == roundi(float(it["as_found"]) * Condition.gain(it)) and int(it["value"]) > v0, "carved bear: restored, worth more, nothing to buy ($%d -> $%d)" % [v0, int(it["value"])])
	if g.restoring:
		g.stop_restore()
	await wait(0.8)
func test_duck() -> void:
	var dp: Dictionary = await buy("duck_decoy")
	var it: Dictionary = dp["item"]
	var m := Mechanism.of(dp["node"])
	check(m != null and m._eyes.size() == 2 and ids(it) == ["case", "eye_l", "eye_r"], "duck decoy: a glass eye each side; three jobs")
	var left: Vector3 = (m.targets["eye_l"][0] as Node3D).position
	var right: Vector3 = (m.targets["eye_r"][0] as Node3D).position
	check(left.x > 0.03 and right.x < -0.03 and absf(left.y - right.y) < 0.01 and absf(left.z - right.z) < 0.01, "duck decoy: the eyes sit level, one each side of the head")
	var v0 := int(it["value"])
	var m0: int = g.money
	await start(dp)
	await do_step(dp)                                        ## clean
	await frames(3)
	check((m._eyes[0][2] as MeshInstance3D).visible and (m._eyes[1][2] as MeshInstance3D).visible, "duck decoy: clean, the eyes are still dull")
	await do_step(dp)                                        ## left
	await frames(3)
	check(not (m._eyes[0][2] as MeshInstance3D).visible and (m._eyes[0][3] as MeshInstance3D).visible and (m._eyes[1][2] as MeshInstance3D).visible, "duck decoy: the left eye polished bright, the right still dull")
	await do_step(dp)                                        ## right
	await frames(3)
	check(not (m._eyes[1][2] as MeshInstance3D).visible and (m._eyes[1][3] as MeshInstance3D).visible, "duck decoy: both eyes bright")
	check(Mechanism.fixed(it) and g.money == m0 and int(it["value"]) == roundi(float(it["as_found"]) * Condition.gain(it)) and int(it["value"]) > v0, "duck decoy: restored, worth more, nothing to buy ($%d -> $%d)" % [v0, int(it["value"])])
	if g.restoring:
		g.stop_restore()
	await wait(0.8)
func test_jug() -> void:
	var jp: Dictionary = await buy("jug")
	var it: Dictionary = jp["item"]
	var m := Mechanism.of(jp["node"])
	check(m != null and m.parts.has("cork") and ids(it) == ["case", "uncork", "neck", "cork"], "jug: its cork its own piece; four jobs")
	var cork := m.parts["cork"] as Node3D
	var home := cork.position
	await frames(3)
	check(not m._muck.get_children().any(func(c: Node) -> bool: return (c as Node3D).visible), "jug: corked, nothing shows in the neck")
	var v0 := int(it["value"])
	var m0: int = g.money
	await start(jp)
	await do_step(jp)                                        ## clean
	await do_step(jp)                                        ## uncork
	await wait(0.6)
	check(not cork.visible and cork.position.y > home.y + 0.1 and m._muck.get_child(0).visible, "jug: the cork drawn up out of the neck, the muck showing")
	g.stop_restore()
	await wait(0.9)
	check(not Mechanism.done(it, "uncork") and cork.visible and cork.position.distance_to(home) < 0.001, "jug: put back open, it's corked again on the shelf")
	await start(jp)
	await do_step(jp)
	await do_step(jp)                                        ## brush
	await frames(3)
	check(not m._muck.get_children().any(func(c: Node) -> bool: return (c as Node3D).visible), "jug: the neck brushed out")
	await do_step(jp)                                        ## cork
	await wait(0.6)
	check(cork.visible and cork.position.distance_to(home) < 0.001 and Mechanism.fixed(it), "jug: corked where it was")
	check(g.money == m0 and int(it["value"]) == roundi(float(it["as_found"]) * Condition.gain(it)) and int(it["value"]) > v0, "jug: restored, worth more, nothing to buy ($%d -> $%d)" % [v0, int(it["value"])])
	if g.restoring:
		g.stop_restore()
	await wait(0.8)
func test_car_other(broken: bool, variant: int) -> void:
	var tp: Dictionary = await buy_car(broken, variant)
	var it: Dictionary = tp["item"]
	var tm := Mechanism.of(tp["node"])
	var v0 := int(it["value"])
	check(tm._screwed == (variant == 1), "toy car %s: held by %s" % ["copy" if variant else "sound", "cross-head screws" if tm._screwed else "tin tabs"])
	await start(tp)
	var m0: int = g.money
	var guard := 0
	while not Mechanism.next_step(it).is_empty() and guard < 14:
		guard += 1
		await do_step(tp)
	if variant == 0:
		check("brush" in ids(it) and not "new_spring" in ids(it) and g.money == m0 - 4 and float(it["repair"]["dust"]) == 0.0, "toy car sound: no spring to buy: its works brushed and oiled ($4)")
		check(Mechanism.fixed(it) and is_equal_approx(Mechanism.worth(it), Mechanism.FIX["toy_car"]) and int(it["value"]) > v0, "toy car sound: serviced, worth a little more ($%d -> $%d)" % [v0, int(it["value"])])
	else:
		check(Mechanism.fixed(it) and int(it["value"]) == v0, "toy car copy: it can be mended, but a copy is worth no more for it ($%d)" % v0)
	if g.restoring:
		g.stop_restore()
	await wait(0.8)
func run() -> void:
	g = (load("res://main.tscn") as PackedScene).instantiate()
	g.cinematics = false
	g.seed_override = 31
	root.add_child(g)
	await frames(5)
	g.skip_tutorial()
	g.queue.clear()
	g.state = "idle"
	g.equip_all()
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
	for k in 8:
		if Mechanism.next_step(cp["item"])["id"] != "lid":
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
	check(wm != null and wm.parts.has("back") and wm.parts.has("movement") and wm._gears.size() == 5 and wm._balance != null and wm._pallet != null, "watch: a hinged back and a movement behind it (barrel, three train wheels and the escape wheel, a pallet fork, a balance)")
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
	# ---------------- the toy car
	await test_car_broken()
	await test_car_other(false, 0)
	await test_car_other(true, 1)
	# ---------------- the lantern
	await test_lantern()
	# ---------------- the telephone
	await test_phone()
	# ---------------- the camera
	await test_camera(true)
	await test_camera(false)
	# ---------------- the snow globe
	await test_globe(true)
	await test_globe(false)
	# ---------------- the dog bank
	await test_bank()
	# ---------------- the carved bear
	await test_bear()
	# ---------------- the duck decoy
	await test_duck()
	# ---------------- the jug
	await test_jug()
	# ---------------- back on their shelves, they stand on them (the bench's target mark is no part of a piece's size)
	g._settle_return()                                       ## (the last one may still be on its way in)
	await process_frame
	var standing := 0
	var worst := 0.0
	for st: Dictionary in g.stock:
		var bare := Models.build(st["item"])
		var want: float = g._seat(bare, st["slot"]).origin.y
		worst = maxf(worst, absf((st["node"] as Node3D).global_position.y - want))
		standing += 1
		bare.free()
	check(standing >= 15 and worst < 0.02, "all %d repaired pieces stand on their shelves, none floating (off by %.0f mm at most)" % [standing, worst * 1000.0])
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
	check(h.load_game(), "the week with the repaired pieces loads")
	h.delete_save()
	var all_fixed := true
	for st: Dictionary in h.stock:
		if String(st["item"]["kind"]) in Mechanism.PROTOTYPES:
			all_fixed = all_fixed and Mechanism.fixed(st["item"]) and Mechanism.of(st["node"]) != null
	check(all_fixed, "their repairs come back, each with its works")
	print("RESULT: repairs, %d failures" % fails)
	quit(1 if fails > 0 else 0)
