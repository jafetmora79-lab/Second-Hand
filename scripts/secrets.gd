extends RefCounted
class_name Secrets
## The writing hidden under the grime, one for each kind of antique (art: tools/extract_secrets.py). It is laid on the piece when the
## piece is built, fades in as the dirt over it is rubbed off (shaders/secret_mark.gdshader, fed by scripts/dirt.gd), and once it can
## be read it becomes a detail like any other: in your findings, worth more, and somebody is looking for it.

const MULT := 1.35
const READ := 0.65                          ## the share of a layer over the writing at which it can be read
## kind: [side, spot on that side, width in metres, buyer, what it means]
const TABLE := {
	"music_box": ["front", Vector2(0, -0.5), 0.075, "teacher", "A gift to Ned himself. The town will want to remember that."],
	"pocket_watch": ["front", Vector2(0, 0), 0.045, "decorator", "A wedding year keepsake. Somebody loved the man who wore it."],
	"compass": ["front", Vector2(0, 0), 0.065, "ranger", "A Pinecrest patrol carried this through the passes."],
	"carved_bear": ["front", Vector2(0, -0.78), 0.06, "collector_b", "The carver's very first bear. There is only one first."],
	"lantern": ["front", Vector2(0, -0.74), 0.07, "ranger", "Issued at the old Pinecrest mine."],
	"camera": ["back", Vector2(0, 0), 0.085, "teacher", "The town newspaper's own camera."],
	"snow_globe": ["bottom", Vector2(0, 0), 0.07, "decorator", "Rosie's Christmas present, label and all."],
	"toy_car": ["back", Vector2(0, 0), 0.06, "decorator", "Tommy guarded this one. It was loved hard."],
	"candlestick_phone": ["bottom", Vector2(0, 0.5), 0.042, "teacher", "The very first line from the town exchange."],
	"dog_bank": ["front", Vector2(0, -0.8), 0.055, "decorator", "A child saved for a puppy in this."],
	"duck_decoy": ["bottom", Vector2(0, 0.55), 0.055, "collector_b", "A. Vale's own brand, number twelve."],
	"jug": ["front", Vector2(0, -0.68), 0.075, "collector_b", "A Hollow Creek kiln piece. The kiln is long gone."],
	"carriage_clock": ["bottom", Vector2(0, 0.55), 0.06, "teacher", "Given for thirty years of service."],
	"belt_buckle": ["bottom", Vector2(0, 0.6), 0.05, "collector_b", "A prize from the 1912 rodeo."],
	"canteen": ["front", Vector2(0, -0.68), 0.075, "ranger", "Carried by the party that first surveyed the valley."],
	"flask": ["back", Vector2(0, 0), 0.08, "ranger", "A present to the old mountain doctor."],
	"revolver": ["top", Vector2(0.3, 0), 0.042, "collector_b", "Sheriff Cole's own, from the county's first years."],
	"sheriff_badge": ["bottom", Vector2(0, 0.55), 0.042, "teacher", "The first deputy's badge."],
}
## Written on a moving part (the inside of a lid or cover, as the model is made: open).
const ON := {"music_box": "Lid", "compass": "Lid", "pocket_watch": "Cover"}
const DARK_CARD := ["camera", "toy_car", "dog_bank", "lantern", "flask", "revolver", "pocket_watch"]     ## pale lettering: it needs a dark ground on the card
static var _shader: Shader

static func mark(kind: String) -> Dictionary:
	var t: Array = TABLE[kind]
	var c := {"id": "secret", "from": t[0], "at": t[1], "w": t[2], "tex": "secret/" + kind}
	if ON.has(kind):
		c["on"] = ON[kind]
	return c

## Aims a mark written on a part at that part alone; returns the part's triangles (else the whole piece's).
static func _on_part(root: Node3D, c: Dictionary, tris: PackedVector3Array) -> PackedVector3Array:
	var part := root.find_child(String(c.get("on", "-")), true, false) as MeshInstance3D
	if part == null:
		return tris
	var xf := Models._rel(root, part)
	var own := PackedVector3Array()
	for v in part.mesh.get_faces():
		own.append(xf * v)
	var box := xf * part.mesh.get_aabb()
	var n: Vector3 = Models.SIDES[c["from"]]
	var at: Vector2 = c["at"]
	var half := box.size * 0.5
	var origin := box.get_center() + Vector3(at.x * half.x, at.y * half.y, 0) + n * (half.z + 0.05)      ## (front and back only)
	var hit := Models._ray(own, origin, -n)
	if hit == Vector3.INF:
		return tris
	c["pos"] = hit
	c["normal"] = n
	var best := 0.001
	for i in range(0, own.size(), 3):                        ## the face it landed on: lids and covers lean as they are made
		var at_face = Geometry3D.segment_intersects_triangle(origin, origin - n * (box.size.length() + 0.1), own[i], own[i + 1], own[i + 2])
		if at_face != null and (at_face as Vector3).distance_to(hit) < best:
			var lean := (own[i + 1] - own[i]).cross(own[i + 2] - own[i]).normalized()
			lean = lean if lean.dot(n) >= 0.0 else -lean
			if lean.dot(n) > 0.4:
				best = (at_face as Vector3).distance_to(hit)
				c["normal"] = lean
	return own

## Lays the writing on a piece being built.
static func lay(root: Node3D, item: Dictionary, tris: PackedVector3Array) -> void:
	var c: Dictionary = item["secret_mark"]
	if tris.is_empty() or not c.has("pos"):
		return
	if c.has("on"):
		tris = _on_part(root, c, tris)
	var m := Marks.patch(root, tris, c["pos"], c["normal"], String(c["tex"]), float(c["w"]))
	if m == null:
		return
	if _shader == null:
		_shader = load("res://shaders/secret_mark.gdshader")
	_lift(root, m, c["normal"])
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.render_priority = 2
	mat.set_shader_parameter("start", started(item, "dirt"))
	mat.set_shader_parameter("art", load(Marks.DIR % String(c["tex"])))
	m.material_override = mat
	m.name = "SecretMark"
	m.set_meta("secret_mark", true)
	m.set_meta("clue_id", "secret")                      ## (so it rides a lid or a back)
	m.visible = item.has("grime") or item.has("secret")     ## (not before the piece has its grime to hide under)

## A mark follows its surface in a coarse grid, so a ridge or an inlay between its points can cover part of it: the whole mark is then
## moved out by as far as it is covered (never more than CLEAR, so it can't float).
const CLEAR := 0.006
static func _lift(root: Node3D, m: MeshInstance3D, normal: Vector3) -> void:
	var body := PackedVector3Array()
	var around := (m.mesh.get_aabb()).grow(0.02)
	for o: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if o.mesh == null or o.has_meta("clue") or o.name == "Globe":
			continue
		var xf := Models._rel(root, o)
		var f := o.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var a := xf * f[i]
			var b := xf * f[i + 1]
			var c := xf * f[i + 2]
			if AABB(a, Vector3.ZERO).expand(b).expand(c).intersects(around):
				body.append_array([a, b, c])
	var out := normal.normalized()
	var faces := m.mesh.get_faces()
	var need := 0.0
	for i in range(0, faces.size(), 3):
		for w: Vector3 in [Vector3(1, 1, 1) / 3.0, Vector3(0.8, 0.1, 0.1), Vector3(0.1, 0.8, 0.1), Vector3(0.1, 0.1, 0.8)]:
			var p := faces[i] * w.x + faces[i + 1] * w.y + faces[i + 2] * w.z
			var hit := Models._ray(body, p + out * CLEAR, -out)
			if hit != Vector3.INF:
				need = maxf(need, (hit - p).dot(out))
	if need > 0.0:
		m.position += out * minf(need + 0.0006, CLEAR)

## The mark's middle, its way out and its across, where the dirt has them: a mark on a lid lies with the shut lid, not where it was built.
static func spot(n: Node3D, c: Dictionary) -> Array:
	var m := n.find_child("SecretMark*", true, false) as Node3D
	var xf := Transform3D.IDENTITY
	if m != null:
		xf = m.get_meta("dirt_rest") if m.has_meta("dirt_rest") else Models._rel(n, m)
	var normal: Vector3 = c["normal"]
	return [xf * (c["pos"] as Vector3), (xf.basis * normal).normalized(), (xf.basis * Models._frame(normal).x).normalized()]

## How much of `layer` the piece came in with (never nothing, so it can be divided by).
static func started(item: Dictionary, layer: String) -> float:
	return maxf(float((item.get("cond0", {}) as Dictionary).get(layer, 1.0)), 0.05)

## Whether enough of the grime over the writing is gone to read it.
static func uncovered(n: Node3D, item: Dictionary) -> bool:
	var c: Dictionary = item["secret_mark"]
	if not c.has("pos"):
		return false
	var s := spot(n, c)
	var side: Vector3 = (s[2] as Vector3) * float(c["w"]) * 0.3
	for d: Dirt in Dirt.all(n, item):
		if d.layer != "dirt":                                ## (rust and tarnish wait for tools you may not have: the grime is enough)
			continue
		for p: Vector3 in [s[0], (s[0] as Vector3) + side, (s[0] as Vector3) - side]:
			if d.at(p, s[1]) > READ * started(item, d.layer):     ## (what the brush leaves is well under this)
				return false
	return true
