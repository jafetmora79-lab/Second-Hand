extends Node
class_name Mechanism
## The working insides of the three mechanical pieces, and how they are repaired on the bench (Phase 4's prototypes):
##   compass       clean the dial, clean the case, back the hinge pin out, oil the hinge, seat the pin, work the lid, test the needle
##   pocket_watch  open the back, brush the movement clean, oil its three pivots, wind it, close the back
##   music_box     clean the case, open the lid, tighten the click spring's screw, wind it and listen
##
## The Meshy models weren't made to come apart, so their geometry is fixed first, every time a piece is built (Models.build, then
## Mechanism.attach, then Dirt.prepare):
##   - the compass's card (its raised rose, needle and pivot cap) was fused into the body: it is cut out and hung on the dial's own
##     centre, where it turns and settles on north;
##   - the watch's back was a flat disc painted like the dial's paper: it is cut away, a hinged silver back takes its place (carrying
##     the hallmark struck on it), and behind it there is now a movement: a plate, a train of gears, a balance wheel, jewels, bridges;
##   - the music box gets the winding work it never had: a ratchet wheel on the key's arbor, the click that holds it, and the click
##     spring's screw.
## Every moving part turns about its own true pivot: the pin along the hinge's axis, the back about its hinge on the rim, each gear
## about its own arbor, the card about the dial's centre, the click about its stud, the screw along its own axis. New parts are low-poly
## primitives in flat colours, and each has a collision shape that follows it, so the tools and the loupe meet it where it is.
##
## Progress lives in the item: item["repair"] = {"done": [step ids], "dust": the movement's dust, "fixed": all done}. It survives the
## doorbell and saving; a step half-held when someone rings simply starts again.

const PROTOTYPES := ["compass", "pocket_watch", "music_box"]
const FIX := {"compass": 0.14, "pocket_watch": 0.3, "music_box": 0.22}   ## a repaired mechanism's share of the price, by kind (a
                                                                          ## running watch is worth far more than a freed lid), x quality

## Each step: what to do, how. "clean": the piece's grime (or the named meshes') is down to `below`; "tool": hold `tool` at `target`
## for `hold` seconds (0: one touch); "brush": rub `target` with `tool` until the movement's dust is gone; "button": the card's button.
const STEPS := {
	"compass": [
		{"id": "dial", "text": "Clean the dial", "kind": "clean", "meshes": ["Dial", "Card"], "below": 0.12},
		{"id": "case", "text": "Clean the case", "kind": "clean", "below": 0.15},
		{"id": "pin_out", "text": "Back the hinge pin out", "kind": "tool", "tool": "screwdriver", "target": "pin", "hold": 1.0},
		{"id": "oil_hinge", "text": "Oil the hinge", "kind": "tool", "tool": "oiler", "target": "hinge", "hold": 0.0, "cost": 3, "uses": "clock oil"},
		{"id": "pin_in", "text": "Seat the pin again", "kind": "tool", "tool": "screwdriver", "target": "pin", "hold": 1.0},
		{"id": "lid", "text": "Work the lid", "kind": "button", "button": "Work the lid"},
		{"id": "needle", "text": "Turn it: the needle should settle on north", "kind": "test"},
	],
	"pocket_watch": [
		{"id": "open", "text": "Open the back (screwdriver at the lip)", "kind": "tool", "tool": "screwdriver", "target": "lip", "hold": 0.8},
		{"id": "brush", "text": "Brush the movement clean", "kind": "brush", "tool": "soft_brush", "target": "movement"},
		{"id": "oil", "text": "Oil the three jewelled pivots", "kind": "tool", "tool": "oiler", "target": "jewels", "hold": 0.0, "cost": 6, "uses": "watch oil"},
		{"id": "wind", "text": "Wind it", "kind": "button", "button": "Wind it"},
		{"id": "close", "text": "Close the back", "kind": "button", "button": "Close the back"},
	],
	"music_box": [
		{"id": "case", "text": "Clean the case", "kind": "clean", "below": 0.15},
		{"id": "lid", "text": "Open the lid", "kind": "button", "button": "Open the lid"},
		{"id": "click", "text": "Fit a new click spring and tighten its screw", "kind": "tool", "tool": "screwdriver", "target": "click_screw", "hold": 1.2, "cost": 8, "uses": "a click spring"},
		{"id": "comb", "text": "Pick the grit out of the comb", "kind": "tool", "tool": "tweezers", "target": "comb", "hold": 0.8},
		{"id": "play", "text": "Wind it and listen", "kind": "button", "button": "Wind it"},
	],
}
## What the appraisal says once it's done.
const FIXED_TEXT := {"compass": "repaired: the lid swings free and the needle finds north", "pocket_watch": "serviced: it runs and keeps time",
	"music_box": "repaired: it holds a full wind and plays"}

var root: Node3D
var item: Dictionary
var kind := ""
var parts := {}                            ## name -> Node3D (the parts this script moves)
var targets := {}                          ## name -> [Node3D, local point, radius]
var views := {}                            ## name -> the side (item space) it's reached from: turn that side to the eye
var _shapes := {}                          ## name -> CollisionShape3D in the piece's Hit body, following that part
var _hold := 0.0                           ## how long the right tool has been held on the step's target
var _was_touching := false
var _mats: Array = []                      ## the movement's materials (dust dims them)
var _clean_cols: Array = []
var _run := 0.0                            ## the watch: seconds left running
var _tick_t := 0.0
var _osc := 0.0
var _back := 0.0                           ## the watch's back: 0 shut .. 1 open
var _back_want := 0.0
var _card_a := 0.0                         ## the compass card's turn, and its swing
var _card_w := 0.0
var _turned := 0.0                         ## how far the compass has been turned since its needle came free
var _prev_q := Quaternion.IDENTITY
var _lid_jiggle := 0.0
var _test_armed := false
var _oiled := {}                           ## the watch's jewels oiled so far (this sitting)
var on_bench := false                      ## the game sets this while the piece is on the bench
signal step_done(id: String, text: String)

# ---- building -----------------------------------------------------------------------------------------------------------------------

## Gives a freshly built piece its working parts (and fixes the model so they can move). Call right after Models.build.
static func attach(item_root: Node3D, it: Dictionary) -> Mechanism:
	var k := String(it.get("kind", ""))
	if not k in PROTOTYPES or not item_root.has_node("Hit"):
		return null
	ensure(it)
	var m := Mechanism.new()
	m.name = "Mechanism"
	m.root = item_root
	m.item = it
	m.kind = k
	item_root.add_child(m)
	match k:
		"compass":
			m._build_compass()
		"pocket_watch":
			m._build_watch()
		"music_box":
			m._build_box()
	m._apply_state()
	return m

static func of(item_root: Node3D) -> Mechanism:
	return item_root.get_node_or_null("Mechanism") as Mechanism if item_root != null and is_instance_valid(item_root) else null

static func ensure(it: Dictionary) -> void:
	if String(it.get("kind", "")) in PROTOTYPES and not it.has("repair"):
		it["repair"] = {"done": [], "dust": 1.0, "fixed": false}

static func fixed(it: Dictionary) -> bool:
	return (it.get("repair", {}) as Dictionary).get("fixed", false)

static func done(it: Dictionary, id: String) -> bool:
	return id in ((it.get("repair", {}) as Dictionary).get("done", []) as Array)

static func steps_of(it: Dictionary) -> Array:
	return STEPS.get(String(it.get("kind", "")), [])

## The step to do next ({} when it's all done).
static func next_step(it: Dictionary) -> Dictionary:
	for s: Dictionary in steps_of(it):
		if not done(it, s["id"]):
			return s
	return {}

static func _rel(r: Node3D, n: Node3D) -> Transform3D:
	return Dirt._rel(r, n)

static func _mat(c: Color, rough := 0.5, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _mesh_node(pname: String, mesh: Mesh, mat: Material, parent: Node3D, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = pname
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## A collision shape for `node`'s mesh in the piece's Hit body, kept on the node as it moves.
func _collide(pname: String, mi: MeshInstance3D) -> void:
	var body := root.get_node("Hit") as StaticBody3D
	var cs := CollisionShape3D.new()
	cs.shape = mi.mesh.create_trimesh_shape() if mi.mesh is ArrayMesh else mi.mesh.create_convex_shape()
	cs.transform = _rel(root, mi)
	body.add_child(cs)
	_shapes[pname] = [cs, mi]

## The body's own collision shape, rebuilt after its mesh was cut.
func _recollide(mi: MeshInstance3D) -> void:
	var xf := _rel(root, mi)
	for cs in root.get_node("Hit").get_children():
		if cs is CollisionShape3D and (cs as CollisionShape3D).transform.is_equal_approx(xf) and not cs.has_meta("living_part"):
			(cs as CollisionShape3D).shape = mi.mesh.create_trimesh_shape()
			return

## Cuts the triangles `pick` chooses (it gets each triangle's centroid and normal in root space) out of `mi`'s mesh: `mi` keeps the
## rest, and the cut ones come back as a mesh in `mi`'s own space (null if none were picked).
func _cut(mi: MeshInstance3D, pick: Callable) -> ArrayMesh:
	var xf := _rel(root, mi)
	var keep := ArrayMesh.new()
	var cut := ArrayMesh.new()
	var any := false
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		if idx.is_empty():
			idx.resize(v.size())
			for k in v.size():
				idx[k] = k
		var ik := PackedInt32Array()
		var ic := PackedInt32Array()
		for k in range(0, idx.size() - 2, 3):
			var a := v[idx[k]]
			var b := v[idx[k + 1]]
			var c := v[idx[k + 2]]
			var n: Vector3 = (b - a).cross(c - a)
			if nrm is PackedVector3Array and (nrm as PackedVector3Array).size() == v.size():
				n = (nrm[idx[k]] as Vector3) + (nrm[idx[k + 1]] as Vector3) + (nrm[idx[k + 2]] as Vector3)
			var take: bool = pick.call(xf * ((a + b + c) / 3.0), (xf.basis * n).normalized())
			(ic if take else ik).append_array([idx[k], idx[k + 1], idx[k + 2]])
		var mat := mi.get_surface_override_material(si)
		if mat == null:
			mat = mi.mesh.surface_get_material(si)
		for pair: Array in [[keep, ik], [cut, ic]]:
			if (pair[1] as PackedInt32Array).is_empty():
				continue
			var a2 := arr.duplicate()
			a2[Mesh.ARRAY_INDEX] = pair[1]
			(pair[0] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
			(pair[0] as ArrayMesh).surface_set_material((pair[0] as ArrayMesh).get_surface_count() - 1, mat)
		any = any or not ic.is_empty()
	if not any:
		return null
	mi.mesh = keep
	for si in mi.get_surface_override_material_count():
		mi.set_surface_override_material(si, null)
	_recollide(mi)
	return cut

## Moves the marks (clues, wear) that sit within `radius` of `at` and near the plane through it facing `n` onto `part`, so they go with it.
func _carry_marks(part: Node3D, at: Vector3, n: Vector3, radius: float) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.has_meta("clue") or not m.visible:
			continue
		var holder: Node3D = m if m.get_parent() == root else m.get_parent() as Node3D     ## (wear sits on its own little frame)
		if holder == null or holder.get_parent() != root:
			continue
		var p := (_rel(root, m) * m.get_aabb()).get_center()      ## (a decal's mesh is built where it lies: its node sits at the origin)
		if (p - at).length() < radius and absf((p - at).dot(n)) < radius * 0.25:
			var xf_root := _rel(root, holder)
			root.remove_child(holder)
			part.add_child(holder)
			holder.transform = _rel(root, part).affine_inverse() * xf_root

## A gear: a toothed disc `r` across, `teeth` teeth, `thick` thick, about its own +Y axis.
static func gear_mesh(r: float, teeth: int, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = []
	for t in teeth:
		var a0 := TAU * float(t) / float(teeth)
		var s := TAU / float(teeth)
		for f: Array in [[0.0, 0.84], [0.2, 1.0], [0.5, 1.0], [0.7, 0.84]]:
			pts.append(Vector2.from_angle(a0 + s * float(f[0])) * r * float(f[1]))
	var h := thick * 0.5
	for i in pts.size():
		var p0 := pts[i]
		var p1 := pts[(i + 1) % pts.size()]
		for side: float in [1.0, -1.0]:                       ## the two faces, fanned from the arbor
			st.set_normal(Vector3(0, side, 0))
			var tri := [Vector3(0, side * h, 0), Vector3(p0.x, side * h, p0.y), Vector3(p1.x, side * h, p1.y)]
			if side < 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for q: Vector3 in tri:
				st.add_vertex(q)
		var out := Vector3(p0.x + p1.x, 0, p0.y + p1.y).normalized()   ## the rim
		st.set_normal(out)
		var a := Vector3(p0.x, h, p0.y)
		var b := Vector3(p1.x, h, p1.y)
		var c := Vector3(p1.x, -h, p1.y)
		var d := Vector3(p0.x, -h, p0.y)
		for q: Vector3 in [a, c, b, a, d, c]:
			st.add_vertex(q)
	return st.commit()

static func _cyl(r: float, h: float, segs := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	return c

static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

## A basis whose +Y is `y` (and X as near `x` as it can be).
static func _frame(y: Vector3, x := Vector3.RIGHT) -> Basis:
	y = y.normalized()
	var xx := x - y * x.dot(y)
	if xx.length() < 0.01:
		xx = y.cross(Vector3.FORWARD)
	xx = xx.normalized()
	return Basis(xx, y, xx.cross(y))

# ---- the compass ----------------------------------------------------------------------------------------------------------------------

var _c_up := Vector3.UP
var _c_R := 0.07
var _pin_rest := Transform3D()
var _pin_len := 0.02

func _build_compass() -> void:
	var body := root.find_child("Body", true, false) as MeshInstance3D
	var dial := root.find_child("Dial", true, false) as MeshInstance3D
	var lv := root.get_node_or_null("Living") as Living
	if body == null or dial == null or lv == null:
		return
	var dab := _rel(root, dial) * dial.get_aabb()
	var c := dab.get_center()
	var R := dab.size.x * 0.5
	_c_R = R
	var y0 := dab.position.y
	dial.set_meta("bare", true)                              ## paper: no tarnish, no verdigris on it
	# the card: the raised rose, needle and pivot cap, cut out of the body and hung on the dial's centre
	var card_mesh := _cut(body, func(p: Vector3, _n: Vector3) -> bool:
		var h := (p.y - y0) / R
		return Vector2(p.x - c.x, p.z - c.z).length() / R < 0.62 and h > 0.006 and h < 0.4)
	if card_mesh != null:
		var pivot := Node3D.new()
		pivot.name = "CardPivot"
		pivot.position = c
		root.add_child(pivot)
		var xb := _rel(root, body)
		var card := _mesh_node("Card", card_mesh, null, pivot, Transform3D(xb.basis, xb.origin - c))
		card.material_override = body.material_override
		card.set_meta("bare", true)
		parts["card"] = pivot
		_collide("card", card)
	# the hinge pin, along the lid's hinge, its slotted head at one end of the knuckles
	var p: Dictionary = {}
	for q: Dictionary in lv.parts:
		if q["type"] == "hinge":
			p = q
	if p.is_empty():
		return
	var lid: Node3D = p["node"]
	var xp := _rel(root, lid.get_parent())
	var axis: Vector3 = (xp.basis * (p["axis"] as Vector3)).normalized()
	var piv: Vector3 = xp * (p["rest_pos"] as Vector3)
	var lo := INF
	var hi := -INF
	for mi in lid.find_children("*", "MeshInstance3D", true, false) + ([lid] if lid is MeshInstance3D else []):
		var m := mi as MeshInstance3D
		var xm := _rel(root, m)
		for f in m.mesh.get_faces():
			var w: Vector3 = xm * f
			var along := (w - piv).dot(axis)
			if ((w - piv) - axis * along).length() < R * 0.12:
				lo = minf(lo, along)
				hi = maxf(hi, along)
	if lo == INF:
		lo = -R * 0.25
		hi = R * 0.25
	_pin_len = hi - lo
	var pin := Node3D.new()
	pin.name = "Pin"
	root.add_child(pin)
	_pin_rest = Transform3D(_frame(axis), piv + axis * (lo + hi) * 0.5)
	pin.transform = _pin_rest
	var steel := _mat(Color(0.55, 0.5, 0.42), 0.35, 0.8)
	_mesh_node("Shank", _cyl(R * 0.03, _pin_len, 8), steel, pin)
	var head := _mesh_node("Head", _cyl(R * 0.07, R * 0.035, 12), steel, pin, Transform3D(Basis(), Vector3(0, _pin_len * 0.5 + R * 0.0175, 0)))
	_mesh_node("Slot", _box(R * 0.11, R * 0.012, R * 0.018), _mat(Color(0.12, 0.1, 0.08), 0.8), pin, Transform3D(Basis(), Vector3(0, _pin_len * 0.5 + R * 0.035, 0)))
	parts["pin"] = pin
	_collide("pin", head)
	targets["pin"] = [pin, Vector3(0, _pin_len * 0.5 + R * 0.035, 0), R * 0.14]
	targets["hinge"] = [pin, Vector3.ZERO, R * 0.42]               ## the knuckles, along the pin (oil goes in at the joint)
	var outward := Vector3(piv.x - c.x, 0, piv.z - c.z).normalized()       ## the hinge is on the compass's back edge
	views["pin"] = (axis * 0.85 + _c_up * 0.35 + outward * 0.2).normalized()
	views["hinge"] = views["pin"]

## The compass's card, each frame: stuck in its grime until the dial is clean, then a magnet on a pivot, swinging round to north.
func _compass_frame(delta: float) -> void:
	var pivot: Node3D = parts.get("card")
	if pivot == null:
		return
	var pin: Node3D = parts.get("pin")
	if pin != null:
		var out := 0.0
		var s := next_step(item)
		if done(item, "pin_out") and not done(item, "pin_in"):
			out = 1.0
		if s.get("id", "") == "pin_out":
			out = _hold / float(s["hold"])
		elif s.get("id", "") == "pin_in":
			out = 1.0 - _hold / float(s["hold"])
		pin.transform = _pin_rest * Transform3D(Basis(Vector3.UP, -out * TAU * 3.0), Vector3(0, out * _c_R * 0.2, 0))
	if not done(item, "dial"):
		return
	var q := root.global_transform.basis.get_rotation_quaternion()
	_turned += minf((q * _prev_q.inverse()).get_angle(), 0.5)
	_prev_q = q
	var up := root.global_transform.basis * _c_up
	var north := Vector3.FORWARD - up.normalized() * Vector3.FORWARD.dot(up.normalized())
	var needle := root.global_transform.basis * (Basis(_c_up, _card_a) * Vector3.RIGHT)
	needle -= up.normalized() * needle.dot(up.normalized())
	if north.length() < 0.05 or needle.length() < 0.05:
		return
	var err := needle.normalized().signed_angle_to(north.normalized(), up.normalized())
	_card_w += (err * 26.0 - _card_w * 2.2) * delta
	_card_a += _card_w * delta
	pivot.transform.basis = Basis(_c_up, _card_a)

## The needle has come to rest on north after a good turn of the compass.
func needle_settled() -> bool:
	var pivot: Node3D = parts.get("card")
	if pivot == null:
		return false
	var up := root.global_transform.basis * _c_up
	var north := Vector3.FORWARD - up.normalized() * Vector3.FORWARD.dot(up.normalized())
	var needle := root.global_transform.basis * (Basis(_c_up, _card_a) * Vector3.RIGHT)
	needle -= up.normalized() * needle.dot(up.normalized())
	return _turned > 1.5 and absf(_card_w) < 0.08 and needle.normalized().angle_to(north.normalized()) < 0.08

## The lid: stiff and grating until the hinge is oiled and the pin seated, then it swings free.
func work_lid() -> bool:
	var lv := root.get_node_or_null("Living") as Living
	if lv == null:
		return false
	var free := done(item, "pin_in") or kind != "compass"
	if not free:
		Sound.play("mech_creak", -6.0)
		_lid_jiggle = 0.6
		return false
	lv.toggle("")                                            ## shut ...
	Sound.play("tool_down", -10.0, 1.4)
	if kind == "compass" and root.is_inside_tree():
		root.get_tree().create_timer(Living.HINGE_TIME + 0.35).timeout.connect(func() -> void:
			if is_instance_valid(lv) and not lid_open():
				lv.toggle(""))                               ## ... and open again: worked through, and the dial in view for the test
	return true

func lid_open() -> bool:
	var lv := root.get_node_or_null("Living") as Living
	if lv == null:
		return false
	for p: Dictionary in lv.parts:
		if p["type"] == "hinge":
			return float(p["t"]) < 0.1                       ## (as modelled, the lids are open)
	return false

# ---- the pocket watch -----------------------------------------------------------------------------------------------------------------

const WATCH_BACK := {"centre": Vector2(-0.0115, -0.0645), "r": 0.176, "z": -0.275}   ## the painted disc, in the Meshy body's own units
var _w_back_rest := Transform3D()
var _w_axis := Vector3.UP
var _w_sign := 1.0
var _gears: Array = []                     ## [node, speed]
var _balance: Node3D

func _build_watch() -> void:
	var body := root.find_child("Body", true, false) as MeshInstance3D
	if body == null:
		return
	var xb := _rel(root, body)
	var s := xb.basis.get_scale().x
	var cen := xb * Vector3(WATCH_BACK["centre"].x, WATCH_BACK["centre"].y, WATCH_BACK["z"])
	var n := (xb.basis * Vector3(0, 0, -1)).normalized()                  ## the back faces out this way
	var rr: float = WATCH_BACK["r"] * s
	var inv := xb.affine_inverse()
	_cut(body, func(p: Vector3, nn: Vector3) -> bool:
		var lp := inv * p
		return lp.z < WATCH_BACK["z"] + 0.015 and nn.dot(n) > 0.6 and Vector2(lp.x, lp.y).distance_to(WATCH_BACK["centre"]) < WATCH_BACK["r"])
	# the back: a silver lid on a hinge at the rim, on the same side as the front cover's
	var left := (xb.basis * Vector3.LEFT).normalized()
	left = (left - n * left.dot(n)).normalized()
	_w_axis = n.cross(left).normalized()
	var hinge_at := cen + left * rr * 1.04
	var back := Node3D.new()
	back.name = "Back"
	root.add_child(back)
	_w_back_rest = Transform3D(Basis(), hinge_at)
	back.transform = _w_back_rest
	var silver := _mat(Color(0.8, 0.8, 0.82), 0.32, 0.4)
	var disc := _mesh_node("Plate", _cyl(rr * 1.06, rr * 0.06, 28), silver, back, Transform3D(_frame(n), -left * rr * 1.04 + n * rr * 0.03))
	var rim := TorusMesh.new()
	rim.inner_radius = rr * 0.92
	rim.outer_radius = rr * 1.04
	rim.rings = 24
	rim.ring_segments = 6
	_mesh_node("Bead", rim, _mat(Color(0.7, 0.7, 0.72), 0.35, 0.4), back, Transform3D(_frame(n).scaled(Vector3(1, 0.35, 1)), -left * rr * 1.04 + n * rr * 0.06))
	_mesh_node("Knuckle", _cyl(rr * 0.07, rr * 0.3, 10), silver, back, Transform3D(_frame(_w_axis), Vector3.ZERO))
	parts["back"] = back
	_collide("back", disc)
	_carry_marks(back, cen, n, rr * 1.1)
	# which way is "open": the back swings out, away from the case
	var test := Basis(_w_axis, 1.0) * (-left)
	_w_sign = 1.0 if test.dot(n) > 0.0 else -1.0
	targets["lip"] = [back, -left * rr * 2.06 + n * rr * 0.06, rr * 0.3]
	views["lip"] = (n * 0.8 - left * 0.6).normalized()
	# the movement, set into the case behind it
	var mv := Node3D.new()
	mv.name = "Movement"
	root.add_child(mv)
	mv.transform = Transform3D(_frame(n, left), cen - n * rr * 0.12)
	parts["movement"] = mv
	var brass := Color(0.92, 0.74, 0.32)                     ## the wheels bright; the plate a darker gilt under them, so the train reads
	var steel := Color(0.8, 0.82, 0.85)
	var plate := _mesh_node("Plate", _cyl(rr * 0.99, rr * 0.06, 28), _mat(Color(0.5, 0.4, 0.22), 0.7, 0.3), mv, Transform3D(Basis(), Vector3(0, -rr * 0.03, 0)))
	_collide("movement", plate)
	var train := [[Vector2(-0.38, -0.22), 0.36, 34, 0.25], [Vector2(0.05, 0.12), 0.3, 28, -1.0], [Vector2(0.42, -0.12), 0.2, 20, 4.0],
		[Vector2(0.36, -0.5), 0.12, 15, -14.0]]
	for i in train.size():
		var g: Array = train[i]
		var at: Vector2 = g[0] * rr
		var gn := Node3D.new()
		gn.name = "Gear%d" % i
		gn.position = Vector3(at.x, rr * 0.03 + rr * 0.02 * i, at.y)
		mv.add_child(gn)
		_mesh_node("Wheel", gear_mesh(float(g[1]) * rr, int(g[2]), rr * 0.03), _mat(brass if i != 3 else steel, 0.35, 0.4), gn)
		_mesh_node("Arbor", _cyl(rr * 0.03, rr * 0.12, 8), _mat(steel, 0.3, 0.4), gn)
		_gears.append([gn, float(g[3])])
	# the balance wheel and its cock
	_balance = Node3D.new()
	_balance.name = "Balance"
	_balance.position = Vector3(-0.3 * rr, rr * 0.08, 0.46 * rr)
	mv.add_child(_balance)
	var ring := TorusMesh.new()
	ring.inner_radius = rr * 0.22
	ring.outer_radius = rr * 0.27
	ring.rings = 20
	ring.ring_segments = 5
	_mesh_node("Ring", ring, _mat(Color(0.95, 0.8, 0.4), 0.3, 0.4), _balance, Transform3D(Basis().scaled(Vector3(1, 0.4, 1)), Vector3.ZERO))
	for k in 3:
		_mesh_node("Spoke%d" % k, _box(rr * 0.46, rr * 0.02, rr * 0.03), _mat(Color(0.95, 0.8, 0.4), 0.3, 0.4), _balance,
			Transform3D(Basis(Vector3.UP, PI * float(k) / 3.0), Vector3.ZERO))
	_mesh_node("Cock", _box(rr * 0.6, rr * 0.03, rr * 0.12), _mat(steel, 0.35, 0.4), mv, Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.25 * rr, rr * 0.13, 0.5 * rr)))
	_mesh_node("Bridge", _box(rr * 1.3, rr * 0.03, rr * 0.16), _mat(steel, 0.35, 0.4), mv, Transform3D(Basis(Vector3.UP, -0.35), Vector3(0.1 * rr, rr * 0.11, -0.05 * rr)))
	# three jewels: where the oil goes
	var jewels := [Vector3(0.05 * rr, rr * 0.13, 0.12 * rr), Vector3(0.42 * rr, rr * 0.13, -0.12 * rr), Vector3(-0.3 * rr, rr * 0.15, 0.46 * rr)]
	for k in jewels.size():
		var jw := _mesh_node("Jewel%d" % k, _cyl(rr * 0.045, rr * 0.03, 8), _mat(Color(0.75, 0.08, 0.12), 0.15, 0.2), mv, Transform3D(Basis(), jewels[k]))
		_collide("jewel%d" % k, jw)
		targets["jewel%d" % k] = [mv, jewels[k], rr * 0.3]       ## (a dab anywhere on the jewel's setting)
	targets["movement"] = [mv, Vector3(0, rr * 0.1, 0), rr * 0.95]
	for tn in ["movement", "jewel0", "jewel1", "jewel2"]:
		views[tn] = n
	for mi in mv.find_children("*", "MeshInstance3D", true, false):
		mi.set_meta("no_dirt", true)                        ## its dust is its own (it's inside the case: the case's grime can't reach it)
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		if m != null and not m in _mats:
			_mats.append(m)
			_clean_cols.append(m.albedo_color)

func _watch_frame(delta: float) -> void:
	var back: Node3D = parts.get("back")
	if back == null:
		return
	var s := next_step(item)
	if s.get("id", "") == "open" and _hold > 0.0:
		_back = minf(0.12, _hold / float(s["hold"]) * 0.12)  ## the lip lifting under the blade
	elif _back_want != _back:
		_back = move_toward(_back, _back_want, delta / 0.5)
	var e := _back * _back * (3.0 - 2.0 * _back)
	back.transform = Transform3D(Basis(_w_axis, _w_sign * 1.9 * e), _w_back_rest.origin)
	if _shapes.has("back"):
		pass
	var dust := float(item["repair"].get("dust", 1.0))
	for i in _mats.size():
		var cc: Color = _clean_cols[i]
		(_mats[i] as StandardMaterial3D).albedo_color = cc.lerp(Color(0.33, 0.29, 0.24), dust * 0.75)
		(_mats[i] as StandardMaterial3D).roughness = lerpf(0.35, 0.95, dust)
	if _run > 0.0:
		_run -= delta
		var k := clampf(_run / 2.0, 0.0, 1.0) if _run < 2.0 else 1.0
		for g: Array in _gears:
			(g[0] as Node3D).rotate_object_local(Vector3.UP, float(g[1]) * delta * k)
		_osc += delta * TAU * 2.5
		_balance.rotation.y = sin(_osc) * 2.4 * k
		_tick_t -= delta
		if _tick_t <= 0.0 and k > 0.2:
			_tick_t = 0.2
			Sound.play("mech_tick", -14.0, randf_range(0.97, 1.03))

## Winds the watch: it runs, if it's been cleaned and oiled.
func wind_watch() -> bool:
	Sound.play("mech_ratchet", -8.0)
	if not (done(item, "brush") and done(item, "oil")):
		return false
	_run = 14.0
	return true

func set_back(open: bool) -> void:
	if (_back_want > 0.5) != open:
		Sound.play("mech_pop", -6.0)
	_back_want = 1.0 if open else 0.0

func running() -> bool:
	return _run > 0.0

# ---- the music box ----------------------------------------------------------------------------------------------------------------------

var _click_rest := Transform3D()
var _screw_rest := Transform3D()
var _ratchet: Node3D
var _key_p: Dictionary = {}

func _build_box() -> void:
	var lv := root.get_node_or_null("Living") as Living
	var body := root.find_child("Body", true, false) as MeshInstance3D
	if lv == null or body == null:
		return
	for q: Dictionary in lv.parts:
		if q["type"] == "spin" and q["role"] == "key":
			_key_p = q
	if _key_p.is_empty():
		return
	var key: Node3D = _key_p["node"]
	var xk := _rel(root, key.get_parent())
	var axis: Vector3 = (xk.basis * (_key_p["axis"] as Vector3)).normalized()
	var kp := xk * key.position
	var bab := _rel(root, body) * body.get_aabb()
	var drum := root.find_child("Drum", true, false) as MeshInstance3D
	var dab := _rel(root, drum) * drum.get_aabb() if drum != null else bab
	# the winding work sits on the bedplate at the drum's height, just inside the key's wall, on the key's line across the box
	var floor_y := dab.position.y
	var x_in := bab.end.x - bab.size.x * 0.1
	var at := Vector3(x_in - bab.size.x * 0.06, floor_y, kp.z)
	var u := bab.size.x                                      ## the box's size: everything is scaled to it
	var steel := _mat(Color(0.62, 0.64, 0.66), 0.35, 0.85)
	var brass := _mat(Color(0.8, 0.62, 0.3), 0.4, 0.75)
	var work := Node3D.new()
	work.name = "Winding"
	work.position = at
	root.add_child(work)
	_mesh_node("Bracket", _box(u * 0.03, u * 0.07, u * 0.1), brass, work, Transform3D(Basis(), Vector3(u * 0.02, u * 0.035, 0)))
	_ratchet = Node3D.new()
	_ratchet.name = "Ratchet"
	_ratchet.transform = Transform3D(_frame(axis), Vector3(-u * 0.005, u * 0.07, 0))
	work.add_child(_ratchet)
	_mesh_node("Wheel", gear_mesh(u * 0.045, 16, u * 0.012), steel, _ratchet)
	_mesh_node("Arbor", _cyl(u * 0.008, u * 0.05, 8), steel, _ratchet)
	# the click: a pawl on its stud, dropped off the ratchet until its spring's screw is tight
	var click := Node3D.new()
	click.name = "Click"
	_click_rest = Transform3D(_frame(axis), Vector3(-u * 0.012, u * 0.07, -u * 0.07))
	click.transform = _click_rest
	work.add_child(click)
	_mesh_node("Pawl", _box(u * 0.008, u * 0.01, u * 0.05), steel, click, Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, 0, u * 0.025)))
	parts["click"] = click
	var screw := Node3D.new()
	screw.name = "Screw"
	_screw_rest = Transform3D(Basis(), Vector3(-u * 0.04, u * 0.002, -u * 0.07))
	screw.transform = _screw_rest
	work.add_child(screw)
	var head := _mesh_node("Head", _cyl(u * 0.014, u * 0.008, 12), steel, screw, Transform3D(Basis(), Vector3(0, u * 0.004, 0)))
	_mesh_node("Slot", _box(u * 0.024, u * 0.003, u * 0.004), _mat(Color(0.1, 0.1, 0.1), 0.8), screw, Transform3D(Basis(), Vector3(0, u * 0.0085, 0)))
	_mesh_node("Shank", _cyl(u * 0.006, u * 0.03, 8), steel, screw, Transform3D(Basis(), Vector3(0, -u * 0.012, 0)))
	parts["screw"] = screw
	_collide("screw", head)
	targets["click_screw"] = [screw, Vector3(0, u * 0.009, 0), u * 0.04]
	var lid_side := Vector3(0, 0, -1)                         ## the lid's hinge is along the back: come in over the front edge
	for q: Dictionary in lv.parts:
		if q["type"] == "hinge":
			var hp: Vector3 = _rel(root, (q["node"] as Node3D).get_parent()) * (q["rest_pos"] as Vector3)
			lid_side = Vector3(hp.x - bab.get_center().x, 0, hp.z - bab.get_center().z).normalized()
	views["click_screw"] = (Vector3.UP * 0.75 - lid_side * 0.55 + Vector3.RIGHT * 0.25).normalized()
	# the comb lies along the drum, on the side away from the lid's hinge: the tweezers go between its teeth
	var dc := dab.get_center()
	targets["comb"] = [root, Vector3(dc.x, dab.end.y - dab.size.y * 0.2, dc.z - lid_side.z * dab.size.z * 0.9), u * 0.07]
	views["comb"] = views["click_screw"]
	_u = u

var _u := 0.1

func _box_frame(_delta: float) -> void:
	if _ratchet == null:
		return
	if not _key_p.is_empty():
		_ratchet.transform.basis = _frame((_ratchet.transform.basis.y)) * Basis(Vector3.UP, float(_key_p.get("a", 0.0)))
	var tight := 1.0 if done(item, "click") else 0.0
	var s := next_step(item)
	if s.get("id", "") == "click":
		tight = _hold / float(s["hold"])
	var screw: Node3D = parts.get("screw")
	screw.transform = _screw_rest * Transform3D(Basis(Vector3.UP, tight * TAU * 2.5), Vector3(0, (1.0 - tight) * _u * 0.012, 0))
	var click: Node3D = parts.get("click")
	click.transform = _click_rest * Transform3D(Basis(Vector3.UP, (1.0 - tight) * 0.45), Vector3.ZERO)   ## swung off the wheel until held

## How much of a full run the box gives: a worn click lets the spring slip back, so a short one until it's put right.
static func run_share(it: Dictionary) -> float:
	if String(it.get("kind", "")) != "music_box":
		return 1.0
	return 1.0 if done(it, "click") else 0.3

# ---- each frame, and the bench's steps ------------------------------------------------------------------------------------------------

var _marker: MeshInstance3D

func _apply_state() -> void:
	_back = 0.0
	_back_want = 0.0
	_marker = MeshInstance3D.new()
	_marker.name = "Marker"
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 10
	sm.rings = 5
	_marker.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(1.0, 0.78, 0.35, 0.35)
	mm.no_depth_test = true
	_marker.material_override = mm
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	_marker.top_level = true
	_marker.set_meta("no_dirt", true)                       ## (no grime on it; it isn't a mark on the piece either)
	add_child(_marker)

## The faint ring of light at where the next step wants a tool (only on the bench).
func _mark_target() -> void:
	if _marker == null:
		return
	var ts := step_targets() if on_bench else []
	if ts.is_empty() or (kind == "pocket_watch" and String(next_step(item).get("id", "")) != "open" and _back < 0.9):
		_marker.visible = false
		return
	var tw := target_world(ts[0])
	if tw.is_empty():
		_marker.visible = false
		return
	var r: float = minf(float(tw[1]), 0.03)
	var pulse := 1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.006)
	_marker.global_transform = Transform3D(Basis().scaled(Vector3.ONE * r * pulse), tw[0])
	_marker.visible = true

func _process(delta: float) -> void:
	if root == null or not is_instance_valid(root) or not root.is_inside_tree():
		return
	match kind:
		"compass":
			_compass_frame(delta)
		"pocket_watch":
			_watch_frame(delta)
		"music_box":
			_box_frame(delta)
	if _lid_jiggle > 0.0:
		_lid_jiggle = maxf(0.0, _lid_jiggle - delta)
		var lv := root.get_node_or_null("Living") as Living
		if lv != null:
			for p: Dictionary in lv.parts:
				if p["type"] == "hinge":
					p["t"] = clampf(float(p["t"]) + sin(_lid_jiggle * 40.0) * 0.004, 0.0, 1.0)
					lv._pose(p)
	_mark_target()
	for k: String in _shapes:
		var sh: Array = _shapes[k]
		if is_instance_valid(sh[0]) and is_instance_valid(sh[1]):
			(sh[0] as CollisionShape3D).transform = _rel(root, sh[1])

## Where target `name` is in the world, and how near the tool must be.
func target_world(tname: String) -> Array:
	if not targets.has(tname):
		return []
	var t: Array = targets[tname]
	var n: Node3D = t[0]
	return [n.global_transform * (t[1] as Vector3), float(t[2]) * root.global_transform.basis.get_scale().x]

## The side target `tname` is reached from, in the piece's own space (UP if it has none).
func view_of(tname: String) -> Vector3:
	return views.get(tname, Vector3.UP)

## The targets the next step wants a tool at (the watch's jewels: those not yet oiled).
func step_targets() -> Array:
	var s := next_step(item)
	if s.get("kind", "") != "tool" and s.get("kind", "") != "brush":
		return []
	if s["target"] == "jewels":
		var out := []
		for k in 3:
			if not _oiled.has(k):
				out.append("jewel%d" % k)
		return out
	return [s["target"]]

## Each frame on the bench: is the next step done? `tip` is where the tool's tip is (INF if none), `tool` the one in hand, `touching`
## whether it's pressed on the piece, `moving` whether it's rubbing. Cleaning steps are checked against the piece's grime.
func bench_update(delta: float, tool: String, tip: Vector3, touching: bool, moving: bool) -> void:
	var s := next_step(item)
	if s.is_empty():
		return
	var started := touching and not _was_touching
	_was_touching = touching
	match String(s["kind"]):
		"clean":
			if _clean_enough(s):
				_complete(s)
		"test":
			if not _test_armed:                                  ## the test counts the turns made for it, not the ones before
				_test_armed = true
				_turned = 0.0
			if needle_settled():
				_complete(s)
		"tool", "brush":
			if tool != s["tool"] or not touching:
				_hold = 0.0
				return
			var near := ""
			for tn: String in step_targets():
				var tw := target_world(tn)
				if not tw.is_empty() and tip.distance_to(tw[0]) <= float(tw[1]):
					near = tn
			if near == "":
				_hold = 0.0
				return
			if s["kind"] == "brush":
				if moving:
					item["repair"]["dust"] = maxf(0.0, float(item["repair"]["dust"]) - delta * 0.45)
				if float(item["repair"]["dust"]) <= 0.05:
					item["repair"]["dust"] = 0.0
					_complete(s)
				return
			if float(s["hold"]) <= 0.0:
				if started:
					if s["target"] == "jewels":
						_oiled[int(near.trim_prefix("jewel"))] = true
						if _oiled.size() >= 3:
							_complete(s)
					else:
						_complete(s)
				return
			_hold += delta
			if _hold >= float(s["hold"]):
				_hold = 0.0
				if s["id"] == "open":
					set_back(true)
				_complete(s)

func _clean_enough(s: Dictionary) -> bool:
	var below := float(s["below"])
	if s.has("meshes"):
		var d: Dirt = Dirt.of(root, item, "dirt") if root.has_meta("dirt") else null
		return d != null and d.region_grime(s["meshes"]) <= below
	for layer: String in Condition.layers(item):
		if Condition.amount(item, layer) > below:
			return false
	return true

var wallet: Callable                       ## the game's purse: wallet.call(cost, what) pays for a step's materials (false: it can't)

## The card's button for the next step: [label, enabled] or [] if the step has none.
func button() -> Array:
	var s := next_step(item)
	if s.get("kind", "") != "button":
		return []
	return [s["button"], true]

## The card's button was pressed.
func press() -> void:
	var s := next_step(item)
	if s.get("kind", "") != "button":
		return
	match String(s["id"]):
		"lid":
			if kind == "compass":
				if work_lid():
					_complete(s)
			else:
				if not lid_open():
					work_lid()
				_complete(s)
		"wind":
			if wind_watch():
				_complete(s)
		"close":
			set_back(false)
			_complete(s)
		"play":
			var lv := root.get_node_or_null("Living") as Living
			if lv != null and lv.wind():
				_complete(s)

func _complete(s: Dictionary) -> void:
	var rep: Dictionary = item["repair"]
	if s["id"] in rep["done"]:
		return
	if int(s.get("cost", 0)) > 0 and wallet.is_valid() and not wallet.call(int(s["cost"]), String(s.get("uses", "materials"))):
		_hold = 0.0                                          ## no money for the materials: not done
		return
	(rep["done"] as Array).append(s["id"])
	_hold = 0.0
	if s["id"] == "dial":
		_turned = 0.0
		_prev_q = root.global_transform.basis.get_rotation_quaternion()
	if next_step(item).is_empty():
		rep["fixed"] = true
	step_done.emit(s["id"], s["text"])

## Done for this sitting: the watch's back shuts, a half-held step lets go.
func leave_bench() -> void:
	_hold = 0.0
	on_bench = false
	if kind == "pocket_watch" and done(item, "open") and not done(item, "close"):
		_back_want = 0.0                                     ## (it shuts on the shelf; open it again next time)
		item["repair"]["done"].erase("open")
	_oiled.clear()
	_test_armed = false
