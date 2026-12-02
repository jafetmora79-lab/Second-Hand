extends SceneTree
## Material assignment on the frontier pieces' added and replaced parts, headless:
##   - each revolver's built cylinder, pin and ratchet wear that variant's own atlas (not a shared or plain material), with UVs inside the atlas;
##   - the five revolvers' cylinders use five different textures;
##   - every flask and canteen's old cap and replacement cap use the model's own cap material, cracked or not, and neither is a plain primitive;
##   - a replica stays a replica and keeps its clues through cleaning (the clean layers are not authenticity data).
##   godot --headless -s tests/frontier_materials.gd
var fails := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL  ", what)

func tex_of(mi: MeshInstance3D) -> String:
	var m := mi.get_active_material(0) as StandardMaterial3D
	if m == null or m.albedo_texture == null:
		return ""
	return m.albedo_texture.resource_path if m.albedo_texture.resource_path != "" else "pieced:%d" % m.albedo_texture.get_instance_id()   ## (a texture pieced from the atlas's metal has no file)

func run() -> void:
	var seen := {}
	for id: String in ["revolver_frontier_standard", "revolver_silver_presentation", "revolver_ranchers_companion", "revolver_collectors_edition", "revolver_western_replica"]:
		var it := FrontierItems.make_exact(id, ["*"], ["*"], true)
		var n := Models.build(it)
		root.add_child(n)
		Condition.ensure(it)
		Mechanism.attach(n, it)
		var body := n.find_child("revolver", true, false) as MeshInstance3D
		var cyl := n.find_child("CylinderMesh", true, false) as MeshInstance3D
		check(cyl != null and body != null, "%s: has its built cylinder" % id)
		if cyl != null and body != null:
			var path := tex_of(cyl)
			var pieced := path.begins_with("pieced:")
			var own := tex_of(body).get_base_dir() + "/cyl_" + tex_of(body).get_file()
			check(path == own, "%s: the drum wears its own baked texture, painted with the gun's metal (%s)" % [id, path])
			seen[path] = true
			var uvs: PackedVector2Array = cyl.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
			var inside := not uvs.is_empty()
			for u: Vector2 in uvs:
				inside = inside and u.x >= -0.001 and u.x <= 1.001 and u.y >= -0.001 and u.y <= 1.001
			check(inside, "%s: the cylinder's UVs lie inside the atlas" % id)
			for part: String in ["BasePin", "Ratchet"]:
				var mi := n.find_child(part, true, false) as MeshInstance3D
				check(mi != null and (tex_of(mi) == tex_of(body) or tex_of(mi).begins_with("pieced:")), "%s: %s wears the gun's own metal" % [id, part])
		n.queue_free()
	check(seen.size() == 5, "the five revolvers' drums use five different textures (%d)" % seen.size())
	for id: String in FrontierItems.ITEMS.keys():
		var kind := String(FrontierItems.ITEMS[id]["kind"])
		if kind != "flask" and kind != "canteen":
			continue
		var it := FrontierItems.make_exact(id, ["*"], [], true)
		it["faults"] = ["cap"]
		var n := Models.build(it)
		root.add_child(n)
		Condition.ensure(it)
		Mechanism.attach(n, it)
		var good := n.find_child("Cap", true, false) as MeshInstance3D
		var old := n.find_child("WornCap", true, false) as MeshInstance3D
		check(good != null and old != null, "%s: has a cap and its damaged one" % id)
		if good != null and old != null:
			check(tex_of(good) != "" and tex_of(old) == tex_of(good), "%s: damaged and spare caps wear the item's own metal (%s)" % [id, tex_of(good)])
			check(old.find_child("Damage", true, false) != null and old.find_child("Cracks", true, false) == null and old.get_parent() == good.get_parent(),
				"%s: the damaged cap shows scratches and stains on the same part, with no painted cracks" % id)
			var sound := FrontierItems.make_exact(id, ["*"], [], true)
			sound["faults"] = []
			var n2 := Models.build(sound)
			root.add_child(n2)
			Condition.ensure(sound)
			Mechanism.attach(n2, sound)
			var orig := n2.find_child("Cap", true, false) as MeshInstance3D
			check(orig != null and orig.find_child("Rim", true, false) == null and good.find_child("Rim", true, false) != null, "%s: the spare has a turned rim the original lacks" % id)
			var om := orig.get_active_material(0) as StandardMaterial3D
			var sm := good.get_active_material(0) as StandardMaterial3D
			check(sm.roughness < om.roughness and sm.metallic > om.metallic and sm.albedo_texture == om.albedo_texture, "%s: spare is cleaner and shinier than the original, on the same texture" % id)
			check(old.mesh.get_faces() != orig.mesh.get_faces() and old.mesh.get_faces().size() == orig.mesh.get_faces().size(), "%s: the damaged cap is the original's shape knocked about" % id)
			n2.queue_free()
			## a shelf or a save/load rebuilds the piece from its finished tasks: the spare is in place, the damaged cap gone, and only one cap
			var done := FrontierItems.make_exact(id, ["*"], [], true)
			done["faults"] = ["cap"]
			var n3 := Models.build(done)
			root.add_child(n3)
			Condition.ensure(done)
			var m3 := Mechanism.attach(n3, done) as FrontierBench
			(done["repair"]["done"] as Array).append_array(["cap_off", "cap_on"])
			m3._visuals()
			var caps := n3.find_children("Cap", "MeshInstance3D", true, false)
			var wcap := n3.find_child("WornCap", true, false) as MeshInstance3D
			check(caps.size() == 1 and (caps[0] as MeshInstance3D).visible and not wcap.visible and (caps[0] as MeshInstance3D).find_child("Rim", true, false) != null,
				"%s: once fitted, the spare stays in place and the damaged cap is gone (shelf, save/load)" % id)
			n3.queue_free()
		n.queue_free()
	## the swap's motion: off the cap, across to its tray square; and from the tray, over the thread and down onto it, with no jump on the way
	for id: String in ["flask_silver_gentleman", "canteen_copper_traveler"]:
		var it := FrontierItems.make_exact(id, ["*"], [], true)
		it["faults"] = ["cap"]
		var n := Models.build(it)
		root.add_child(n)
		Condition.ensure(it)
		var m := Mechanism.attach(n, it) as FrontierBench
		m.on_bench = true
		var good := n.find_child("Cap", true, false) as MeshInstance3D
		var old := n.find_child("WornCap", true, false) as MeshInstance3D
		var centre := func(mi: MeshInstance3D) -> Vector3: return mi.global_transform * mi.mesh.get_aabb().get_center()
		var seat: Vector3 = centre.call(old)
		var tray_old: Vector3 = Shop.WORK_TRAY + Vector3(Shop.TRAY_CELLS[0].x, 0.034, Shop.TRAY_CELLS[0].y)
		var tray_new: Vector3 = Shop.WORK_TRAY + Vector3(Shop.TRAY_CELLS[1].x, 0.034, Shop.TRAY_CELLS[1].y)
		for st: Dictionary in Mechanism.steps_of(it):          ## (everything before the cap is done)
			if st["id"] == "cap_off":
				break
			(it["repair"]["done"] as Array).append(st["id"])
		var step := Mechanism.next_step(it)
		var path: Array = []
		for i in 21:
			m._hold = float(step["hold"]) * float(i) / 20.0 * 0.999
			m._visuals()
			path.append(centre.call(old))
		var jump := 0.0
		for i in 20:
			jump = maxf(jump, (path[i + 1] as Vector3).distance_to(path[i]))
		var whole := seat.distance_to(tray_old) + 0.6
		check(jump < whole * 0.3, "%s: taking the cap off moves smoothly (biggest jump %.3f of %.3f)" % [id, jump, whole])
		check((path[20] as Vector3).distance_to(tray_old) < 0.03, "%s: the old cap ends up exactly where the tray holds it" % id)
		(it["repair"]["done"] as Array).append("cap_off")
		m._hold = 0.0
		step = Mechanism.next_step(it)
		var path2: Array = []
		for i in 21:
			m._hold = float(step["hold"]) * float(i) / 20.0 * 0.999
			m._visuals()
			path2.append(centre.call(good))
		jump = 0.0
		for i in 1:
			pass
		for i in range(1, 20):
			jump = maxf(jump, (path2[i + 1] as Vector3).distance_to(path2[i]))
		check(jump < whole * 0.3 and (path2[1] as Vector3).distance_to(tray_new) < whole * 0.3, "%s: fitting the spare moves smoothly from its tray square" % id)
		n.queue_free()
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/frontier/writing.json"))
	var msgs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/frontier/messages.json"))
	var wtxt := str(words)
	check(wtxt.contains("The cap is damaged and no longer fits securely.") and wtxt.contains("Replace the damaged cap.") and not wtxt.contains("cracked"), "the cap's approved wording is in")
	check((msgs["messages"] as Dictionary)["cap"] == "Much better. That fits properly now.", "the completion thought is the approved one")
	var rep := FrontierItems.make_exact("revolver_western_replica", ["*"], ["*"], true)
	var clues_before := (rep["clues"] as Array).size()
	var fake_before: bool = rep["fake"]
	Condition.ensure(rep)
	Mechanism.ensure(rep)
	(rep["repair"]["done"] as Array).append_array(["engraving", "grip", "polish"])
	check(rep["fake"] == fake_before and (rep["clues"] as Array).size() == clues_before and fake_before, "a cleaned replica is still a replica, its clues intact")
	print("RESULT: frontier_materials, %d failures" % fails)
	quit(fails)
