extends RefCounted
class_name ClueMount
## Which part of an antique each detail belongs to. A detail on a lid, cover or other moving part rides it: its artwork becomes a
## child of that part, and where it is (for pointing, the glass, Insight's flecks and the close look) is asked of that part as it
## stands now. Everything else stays with the piece. Called once, when the piece's working parts are put in (Mechanism.attach).

const REACH := 0.014                       ## metres: how near a part's surface must be to a detail to own it
const TIE := 0.004                         ## a moving part this close to as near wins (the seam between a lid and its box)

static func mount(root: Node3D, it: Dictionary) -> void:
	if root.has_meta("riders"):
		return
	var riders := {}
	root.set_meta("riders", riders)
	var living := root.get_node_or_null("Living") as Living
	if living == null:
		return
	var moving: Array = living.parts.map(func(p: Dictionary) -> Node: return p["node"])
	var meshes: Array = []                    ## [mesh, to root, moves]
	for found in root.find_children("*", "MeshInstance3D", true, false):
		var m := found as MeshInstance3D
		if m.mesh == null or m.has_meta("clue") or not m.visible:
			continue
		var moves := false
		var up: Node = m
		while up != null and up != root:
			if up in moving:
				moves = true
				break
			up = up.get_parent()
		meshes.append([m, Models._rel(root, m), moves])
	var all: Array = (it.get("clues", []) as Array).duplicate()
	if it.has("secret_mark") and not it.has("secret"):
		all.append(it["secret_mark"])
	for c: Dictionary in all:
		if c.get("ear_only", false) or not c.has("pos"):
			continue
		var pos: Vector3 = c["pos"]
		var best: Array = []
		var near := REACH
		var near_moving := REACH
		var best_moving: Array = []
		for e: Array in meshes:
			var m: MeshInstance3D = e[0]
			var xf: Transform3D = e[1]
			if not (xf * m.get_aabb()).grow(REACH).has_point(pos):
				continue
			var d := _distance(m.mesh, xf, pos, near + TIE)
			if e[2] and d < near_moving:
				near_moving = d
				best_moving = e
			if d < near:
				near = d
				best = e
		if best_moving.is_empty() or near_moving > near + TIE:
			continue                                              ## it belongs to the piece's still body
		var rider: Node3D = best_moving[0]
		var to_root: Transform3D = best_moving[1]
		var n: Vector3 = c.get("normal", Vector3(0, 0, 1))
		riders[String(c["id"])] = [rider, to_root.affine_inverse() * pos, (to_root.basis.inverse() * n).normalized()]
		for child in root.get_children():
			if child is Node3D and String(child.get_meta("clue_id", "")) == String(c["id"]):
				var xf := (child as Node3D).transform
				root.remove_child(child)
				rider.add_child(child)
				(child as Node3D).transform = to_root.affine_inverse() * xf

## How far `p` (in root space) is from the surface of `mesh` placed by `xf`, giving up beyond `limit`.
static func _distance(mesh: Mesh, xf: Transform3D, p: Vector3, limit: float) -> float:
	var f := mesh.get_faces()
	var best := limit
	for i in range(0, f.size(), 3):
		var a := xf * f[i]
		var b := xf * f[i + 1]
		var c := xf * f[i + 2]
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-14:
			continue
		n = n.normalized()
		var off := (p - a).dot(n)
		if absf(off) >= best:
			continue
		var q := p - n * off
		if Geometry3D.ray_intersects_triangle(q + n, -n, a, b, c) != null or Geometry3D.ray_intersects_triangle(q - n, n, a, b, c) != null:
			best = absf(off)
			continue
		for s: Array in [[a, b], [b, c], [c, a]]:
			best = minf(best, p.distance_to(Geometry3D.get_closest_point_to_segment(p, s[0], s[1])))
	return best

## Where detail `c` of the piece `root` is now, in the world.
static func at(root: Node3D, c: Dictionary) -> Vector3:
	var r: Array = (root.get_meta("riders", {}) as Dictionary).get(String(c.get("id", "")), [])
	if not r.is_empty() and is_instance_valid(r[0]):
		return (r[0] as Node3D).global_transform * (r[1] as Vector3)
	return root.global_transform * (c.get("pos", Vector3.ZERO) as Vector3)

## ...and the way its surface faces.
static func facing(root: Node3D, c: Dictionary) -> Vector3:
	var r: Array = (root.get_meta("riders", {}) as Dictionary).get(String(c.get("id", "")), [])
	if not r.is_empty() and is_instance_valid(r[0]):
		return ((r[0] as Node3D).global_transform.basis * (r[2] as Vector3)).normalized()
	return (root.global_transform.basis * (c.get("normal", Vector3(0, 0, 1)) as Vector3)).normalized()
