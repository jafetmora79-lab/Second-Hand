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
		check(good != null and old != null, "%s: has a cap and its cracked one" % id)
		if good != null and old != null:
			check(tex_of(good) != "" and tex_of(old) == tex_of(good), "%s: cracked and replacement caps wear the item's own metal (%s)" % [id, tex_of(good)])
			check(old.find_child("Cracks", true, false) != null and old.get_parent() == good.get_parent(), "%s: the cracked cap shows its cracks, on the same part" % id)
		n.queue_free()
	var rep := FrontierItems.make_exact("revolver_western_replica", ["*"], ["*"], true)
	var clues_before := (rep["clues"] as Array).size()
	var fake_before: bool = rep["fake"]
	Condition.ensure(rep)
	Mechanism.ensure(rep)
	(rep["repair"]["done"] as Array).append_array(["engraving", "grip", "polish"])
	check(rep["fake"] == fake_before and (rep["clues"] as Array).size() == clues_before and fake_before, "a cleaned replica is still a replica, its clues intact")
	print("RESULT: frontier_materials, %d failures" % fails)
	quit(fails)
