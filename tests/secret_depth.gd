extends SceneTree
## How much of each hidden mark lies under its own piece's surface (points across the mark with the model in front of them).
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var rng := RandomNumberGenerator.new()
	var bad := 0
	for kind: String in Secrets.TABLE:
		for first: bool in ([false, true] if kind == "music_box" else [false]):
			var it := Items.make(kind, rng, 0.0, 0)
			it["secret_mark"] = Secrets.mark(kind, first)
			var n := Models.build(it)
			root.add_child(n)
			var m := n.find_child("SecretMark*", true, false) as MeshInstance3D
			var c: Dictionary = it["secret_mark"]
			var out: Vector3 = c["normal"]
			var body := PackedVector3Array()
			for o: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				if o.mesh == null or o.has_meta("clue") or o.name == "Globe":
					continue
				var xf := Models._rel(n, o)
				for v in o.mesh.get_faces():
					body.append(xf * v)
			var faces := m.mesh.get_faces()
			var mx := Models._rel(n, m)
			var hidden := 0
			var deepest := 0.0
			var total := 0
			for i in range(0, faces.size(), 3):
				for w: Vector3 in [Vector3(1, 1, 1) / 3.0, Vector3(0.8, 0.1, 0.1), Vector3(0.1, 0.8, 0.1), Vector3(0.1, 0.1, 0.8)]:
					var p := mx * (faces[i] * w.x + faces[i + 1] * w.y + faces[i + 2] * w.z)
					total += 1
					var hit := Models._ray(body, p + out * 0.02, -out)
					if hit != Vector3.INF and (hit - p).dot(out) > 0.0002:
						hidden += 1
						deepest = maxf(deepest, (hit - p).dot(out))
			var pct := 100.0 * hidden / maxf(total, 1)
			if pct > 1.0:
				bad += 1
			print("depth %-18s %s buried %.0f%% (deepest %.4f)" % [kind, "lesson" if first else "      ", pct, deepest])
			n.free()
	print("depth kinds over 1%: ", bad)
	quit()
