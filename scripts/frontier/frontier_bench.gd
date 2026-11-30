extends Mechanism
class_name FrontierBench
## The frontier collection's work on the restoration bench, on the game's own step engine (Mechanism): the same tools, glowing
## marks, hold-and-rub timing, materials paid from the till, progress kept in item["repair"] (so it survives a caller at the door
## and a save), and eligibility through Restore.step. Needs the small hooks in docs/frontier/integration.patch.
##
## A piece carries item["marks"] (dirt in particular places, a dull finish: cosmetic) and item["faults"] (broken things, each also
## a clue the loupe can find). Its steps come from those, cheapest equipment first, so a step that needs a later kit never holds
## back one that can be done now. Everything shown is worked out from the item's state: nothing can be fitted or paid twice.
##
## Cosmetic work only on the revolver, which is a seized display piece: no works, no repairs.

## step id -> what it is. "kit": the kit it needs beyond owning its tool. "share": what finishing it adds to a genuine piece's price.
const TASKS := {
	# cleaning kit
	"engraving": {"text": "Clean out the engraving", "kind": "brush", "tool": "soft_brush", "mark": "engraving", "share": 0.02},
	"grip": {"text": "Clean the wooden grip", "kind": "brush", "tool": "cloth", "mark": "grip", "share": 0.02},
	"covering": {"text": "Clean the covering and straps", "kind": "brush", "tool": "soft_brush", "mark": "covering", "share": 0.03},
	"leather": {"text": "Clean the leather", "kind": "brush", "tool": "soft_brush", "mark": "leather", "share": 0.03},
	"decor": {"text": "Clean the decoration", "kind": "brush", "tool": "soft_brush", "mark": "decor", "share": 0.02},
	# mechanical repair kit
	"stud_off": {"text": "Back out the bent hook stud", "kind": "tool", "tool": "screwdriver", "hold": 1.0, "fault": "stud"},
	"stud_on": {"text": "Fit a new hook stud", "kind": "tool", "tool": "screwdriver", "hold": 1.1, "fault": "stud", "cost": 4, "uses": "a hook stud", "final": true},
	"cap_off": {"text": "Take off the damaged cap", "kind": "tool", "tool": "screwdriver", "hold": 1.0, "fault": "cap"},
	"cap_on": {"text": "Fit a replacement cap", "kind": "tool", "tool": "screwdriver", "hold": 1.2, "fault": "cap", "cost": 4, "uses": "a replacement cap", "final": true},
	# advanced restoration kit
	"rust": {"text": "Take the stains off the metal", "kind": "clean", "layers": ["corrosion"], "below": 0.15, "kit": "advanced"},
	"polish": {"text": "Polish the metal to a finish", "kind": "brush", "tool": "cloth", "mark": "polish", "kit": "advanced", "cost": 2, "uses": "polishing compound", "share": 0.05},
	"strap_off": {"text": "Draw out the torn strap", "kind": "tool", "tool": "tweezers", "hold": 1.0, "fault": "strap", "kit": "advanced"},
	"strap_on": {"text": "Lace in a new strap", "kind": "tool", "tool": "tweezers", "hold": 1.4, "fault": "strap", "kit": "advanced", "cost": 6, "uses": "a leather strap", "final": true},
	"stitch": {"text": "Stitch up the burst seam", "kind": "tool", "tool": "tweezers", "hold": 2.2, "fault": "stitch", "kit": "advanced", "cost": 2, "uses": "waxed thread", "final": true},
	# precision restoration kit
	"stone": {"text": "Set a matching turquoise", "kind": "tool", "tool": "tweezers", "hold": 1.6, "fault": "stone", "kit": "precision", "cost": 12, "uses": "a turquoise", "final": true},
	"pin_off": {"text": "Take out the sprung pin", "kind": "tool", "tool": "tweezers", "hold": 0.9, "fault": "pin", "kit": "precision"},
	"pin_on": {"text": "Seat a new pin", "kind": "tool", "tool": "tweezers", "hold": 1.2, "fault": "pin", "kit": "precision", "cost": 3, "uses": "a badge pin", "final": true},
	"straighten": {"text": "Ease the bent point back", "kind": "tool", "tool": "tweezers", "hold": 2.0, "fault": "bent", "kit": "precision", "final": true},
}
## The order steps are done in (after "case"): by the equipment they need, so nothing waits behind a tool not yet delivered.
const ORDER := ["engraving", "grip", "covering", "leather", "decor", "stud_off", "stud_on", "cap_off", "cap_on", "rust", "polish",
	"strap_off", "strap_on", "stitch", "stone", "pin_off", "pin_on", "straighten"]
## A part that comes off and its replacement goes on: the step pairs.
const PAIRS := [["stud_off", "stud_on"], ["cap_off", "cap_on"], ["strap_off", "strap_on"], ["pin_off", "pin_on"]]

## Where each step is worked, per kind: step -> [side, spot (model units, as FrontierItems' clues), reach (metres, item space)].
const PLACES := {
	"belt_buckle": {"engraving": ["top", Vector2(0.0, 0.02), 0.05], "polish": ["top", Vector2(0.12, 0.08), 0.06],
		"stud_off": ["bottom", Vector2(-0.265, 0.0), 0.022], "stud_on": ["bottom", Vector2(-0.265, 0.0), 0.024], "stone": ["top", Vector2(0.293, 0.0), 0.022]},
	"revolver": {"engraving": ["top", Vector2(0.06, -0.045), 0.045], "grip": ["top", Vector2(0.37, 0.12), 0.045], "polish": ["top", Vector2(-0.2, -0.155), 0.06]},
	"canteen": {"covering": ["front", Vector2(0.03, -0.27), 0.07], "decor": ["front", Vector2(0.03, -0.1), 0.05], "cap_off": ["top", Vector2(0.0, 0.0), 0.028],
		"cap_on": ["top", Vector2(0.0, 0.0), 0.045], "strap_off": ["left", Vector2(0.09, -0.2), 0.04], "strap_on": ["left", Vector2(0.09, -0.2), 0.06]},
	"flask": {"leather": ["front", Vector2(-0.17, -0.22), 0.06], "decor": ["front", Vector2(0.02, -0.07), 0.05], "polish": ["front", Vector2(0.1, -0.43), 0.05],
		"cap_off": ["top", Vector2(0.05, 0.0), 0.028], "cap_on": ["top", Vector2(0.05, 0.0), 0.05], "stitch": ["front", Vector2(-0.065, 0.172), 0.035]},
	"sheriff_badge": {"engraving": ["top", Vector2(0.0, 0.0), 0.045], "polish": ["top", Vector2(0.1, 0.1), 0.06], "pin_off": ["bottom", Vector2(0.05, 0.0), 0.025],
		"pin_on": ["bottom", Vector2(0.05, 0.0), 0.035], "straighten": ["top", Vector2(0.0, -0.36), 0.045]},
}
const VIEW := {"top": Vector3(0, 1, 0.12), "bottom": Vector3(0, -1, 0.12), "front": Vector3(0, 0.12, 1), "back": Vector3(0, 0.12, -1),
	"left": Vector3(-1, 0.15, 0.25), "right": Vector3(1, 0.15, 0.25)}
## Which part each fault replaces.
const PART := {"stud": "Stud", "cap": "Cap", "strap": "Strap", "pin": "PinBar", "stone": "Gem1"}
## Which transparent layers a mark lays on the model: mark -> {surface material name ("" any) -> layer file}.
const BUCKLE_LAYERS := {"engraving": {"Face": "engraving"}, "polish": {"Face": "polish_face", "Body": "polish_body"}}
const BEND_FROM := 0.27                    ## the badge's top point bends from here out (model units)
const BEND := 0.5                          ## ...by this much (radians)
const BENCH_SIZE := 1.25                   ## main.gd BENCH_SCALE: parts laid in the tray are drawn as large as on the piece

static var _layer_mats := {}
static var _props: PackedScene

var _model: Node3D
var _overlays := {}                        ## layer key -> its materials on this piece
var _old := {}                             ## fault -> the damaged part, standing where it broke
var _new := {}                             ## fault -> the part as it should be
var _seat := {}                            ## fault -> the good part's own transform
var _worn_seat := {}                       ## fault -> the damaged part's
var _bend_meshes: Array = []               ## [MeshInstance3D, its mesh as made]
var _bent_by := -1.0
var _thread: Node3D                        ## the loose ends at a burst seam
var _stitch_props: Array = []
var _tray: Node3D                          ## what lies in the bench's parts tray while this piece is worked on
var _tray_has := ""
var _held_props := {}                      ## "needle", "pliers"
var _seam_at := Vector3.ZERO

# ---------------------------------------------------------------- the steps and what they're worth

static func steps(it: Dictionary) -> Array:
	var kind := String(it.get("kind", ""))
	var layers: Array = FrontierItems.CONDITION[kind]["layers"]
	var first := layers.filter(func(l: String) -> bool: return l != "corrosion")
	var out: Array = [{"id": "case", "text": "Brush and wipe it clean", "kind": "clean", "layers": first, "below": 0.15}]
	for id: String in ORDER:
		var t: Dictionary = TASKS[id]
		var wanted := false
		if id == "rust":
			wanted = "corrosion" in layers
		elif t.has("fault"):
			wanted = String(t["fault"]) in (it.get("faults", []) as Array)
		else:
			wanted = String(t["mark"]) in (it.get("marks", []) as Array)
		if not wanted:
			continue
		var s := t.duplicate()
		s["id"] = id
		if s["kind"] != "clean":
			s["target"] = id
			if s["kind"] == "brush":
				s["meter"] = id
			elif not s.has("hold"):
				s["hold"] = 1.0
		out.append(s)
	return out

## What a finished step adds, as a share of the price as found. A repair gives back most of what the fault took off.
static func share(id: String) -> float:
	var t: Dictionary = TASKS.get(id, {})
	if t.get("final", false):
		return 0.8 * (1.0 / float(FrontierItems.FAULTS[t["fault"]]["mult"]) - 1.0)
	return float(t.get("share", 0.0))

## The price rise from the steps done so far. `known`: a fault not yet found counts for nothing in the player's own forecast.
static func gain(it: Dictionary, known := false) -> float:
	var g := 0.0
	for s: Dictionary in steps(it):
		if Mechanism.done(it, s["id"]) and (not known or _seen(it, s)):
			g += share(s["id"])
	return g

## The most the steps can add.
static func full(it: Dictionary, known := false) -> float:
	var g := 0.0
	for s: Dictionary in steps(it):
		if not known or _seen(it, s):
			g += share(s["id"])
	return g

static func _seen(it: Dictionary, s: Dictionary) -> bool:
	return not s.has("fault") or (String(s["fault"]) + "_fault") in (it.get("found", []) as Array)

static func restored_text(it: Dictionary) -> String:
	var mended: Array = []
	for f: String in it.get("faults", []):
		mended.append(FrontierItems.FAULTS[f]["done"])
	return "restored: cleaned and finished" if mended.is_empty() else "restored: " + ", ".join(mended)

# ---------------------------------------------------------------- building

static func attach_frontier(item_root: Node3D, it: Dictionary) -> Mechanism:
	if not item_root.has_node("Hit"):
		return null
	Mechanism.ensure(it)
	var m := FrontierBench.new()
	m.name = "Mechanism"
	m.root = item_root
	m.item = it
	m.kind = String(it["kind"])
	item_root.add_child(m)
	m._build_frontier()
	m._visuals()
	return m

func _build_frontier() -> void:
	for c: Node in root.get_children():
		if c is Node3D and not c.find_children("*", "MeshInstance3D", true, false).is_empty() and c.name != "Hit":
			_model = c as Node3D
			break
	var faults: Array = item.get("faults", [])
	# where each step is worked: on the surface as it is with the broken part taken away (so a new one can be offered up to it)
	var places: Dictionary = PLACES[kind]
	for s: Dictionary in steps(item):
		if s["kind"] == "clean" or not places.has(s["id"]):
			continue
		var p: Array = places[s["id"]]
		var without := String(PART.get(s.get("fault", ""), "")) if not String(s["id"]).ends_with("_off") else ""
		var hit := _surface(String(p[0]), p[1], without)
		targets[s["id"]] = [_model, _model.transform.affine_inverse() * hit, float(p[2])]
		views[s["id"]] = (VIEW[p[0]] as Vector3).normalized()
	for f: String in faults:
		if PART.has(f):
			_build_part(f)
		elif f == "bent":
			for mi in _model.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if m.mesh != null:
					_bend_meshes.append([m, m.mesh])
	_build_layers()
	if "stitch" in faults:
		_build_thread()

## The point on the piece (root space) straight in from `side` at `spot`, passing through the part named `without`.
func _surface(side: String, spot: Vector2, without: String) -> Vector3:
	var tris := PackedVector3Array()
	var box := AABB()
	var first := true
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var xf := Mechanism._rel(root, m)
		for v in m.mesh.get_faces():
			var w: Vector3 = xf * v
			box = AABB(w, Vector3.ZERO) if first else box.expand(w)
			first = false
			if String(m.name) != without:
				tris.append(w)
	var n: Vector3 = Models.SIDES[side]
	var at := FrontierItems.at(kind, side, spot)
	var half := box.size * 0.5
	var ua := Vector3(1, 0, 0) if absf(n.x) < 0.5 else Vector3(0, 0, 1)
	var va := Vector3(0, 0, 1) if absf(n.y) > 0.5 else Vector3(0, 1, 0)
	for ring in 6:
		for k in (1 if ring == 0 else 8):
			var a2 := at + Vector2.from_angle(TAU * float(k) / 8.0) * 0.06 * float(ring)
			var origin := box.get_center() + ua * a2.x * ua.abs().dot(half) + va * a2.y * va.abs().dot(half) + n * (n.abs().dot(half) + 0.05)
			var hit := Models._ray(tris, origin, -n)
			if hit != Vector3.INF:
				return hit
	return box.get_center() + n * n.abs().dot(half)

func _build_part(f: String) -> void:
	var good := _model.find_child(String(PART[f]), true, false) as MeshInstance3D
	if good == null:
		return
	_drop_shape(good)
	_new[f] = good
	_seat[f] = good.transform
	if f != "stone":                                          ## (a lost stone leaves nothing behind but its seat)
		var old := MeshInstance3D.new()
		old.name = "Worn" + String(PART[f])
		old.mesh = _torn(good.mesh) if f == "strap" else good.mesh
		good.get_parent().add_child(old)
		for si in old.mesh.get_surface_count():
			var mat := good.get_active_material(si) as StandardMaterial3D
			if mat != null:
				var worn := mat.duplicate() as StandardMaterial3D
				worn.albedo_color = Color(0.55, 0.46, 0.4) if f != "pin" else Color(0.62, 0.5, 0.4)
				worn.roughness = 0.92
				worn.metallic = worn.metallic * 0.4
				old.set_surface_override_material(si, worn)
		old.transform = good.transform * _broken(f, good.mesh)
		_old[f] = old
		_worn_seat[f] = old.transform
		_collide("old_" + f, old)
	_collide("new_" + f, good)

## How a part sits when it's broken: a crushed, crooked cap; a stud bent over; a pin sprung from its catch.
func _broken(f: String, mesh: Mesh) -> Transform3D:
	var b := mesh.get_aabb()
	var c := b.get_center()
	var pivot := c
	var turn := Basis.IDENTITY
	match f:
		"cap":
			pivot = Vector3(c.x, b.position.y, c.z)
			turn = Basis(Vector3.BACK, 0.2) * Basis.from_scale(Vector3(1.06, 0.8, 0.94))
		"stud":
			pivot = Vector3(c.x, b.end.y, c.z)                ## (its foot, against the back plate)
			turn = Basis(Vector3.BACK, 0.62)
		"pin":
			pivot = Vector3(b.position.x, c.y, c.z)           ## swung out about its hinge, in the badge's own plane
			turn = Basis(Vector3.UP, 0.42)
		_:
			return Transform3D.IDENTITY
	return Transform3D(turn, pivot - turn * pivot)

## The strap with a piece torn out of its outer loop.
func _torn(mesh: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			var m := (v[idx[i]] + v[idx[i + 1]] + v[idx[i + 2]]) / 3.0
			var ragged := sin(m.z * 180.0) * 0.012
			if not (m.x < -0.33 and m.y > -0.2 + ragged and m.y < -0.075 + ragged):
				keep.append_array([idx[i], idx[i + 1], idx[i + 2]])
		a[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(si, mesh.surface_get_material(si))
	return out

## Takes away the loupe's shape that Models.build made for `mi` (the bench keeps its own, which follows the part).
func _drop_shape(mi: MeshInstance3D) -> void:
	var xf := Mechanism._rel(root, mi)
	var faces := mi.mesh.get_faces().size()
	for cs in root.get_node("Hit").get_children():
		if cs is CollisionShape3D and (cs as CollisionShape3D).transform.is_equal_approx(xf) \
				and (cs as CollisionShape3D).shape is ConcavePolygonShape3D and ((cs as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces().size() == faces:
			cs.get_parent().remove_child(cs)
			cs.queue_free()
			return

# ---- the layers of dirt, stain and dullness ------------------------------------------------------------------------------------------

static func layer_material(path: String) -> StandardMaterial3D:
	if not _layer_mats.has(path):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(path)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.roughness = 0.95
		m.metallic_specular = 0.1
		m.render_priority = 1
		_layer_mats[path] = m
	return _layer_mats[path]

## The layers this piece carries: key (its step, or "strapwear") -> surface name -> file.
func _wanted_layers() -> Dictionary:
	var out := {}
	for m: String in item.get("marks", []):
		out[m] = BUCKLE_LAYERS.get(m, {}) if kind == "belt_buckle" else {"": m}
	if "stitch" in (item.get("faults", []) as Array):
		out["stitch"] = {"": "stitch"}
	return out

func _build_layers() -> void:
	var wanted := _wanted_layers()
	var meshes: Array = _model.find_children("*", "MeshInstance3D", true, false)
	for mi in meshes:
		var m := mi as MeshInstance3D
		if m.mesh == null or String(m.name).begins_with("Gem") or String(m.name).begins_with("Bezel"):
			continue
		var torn := String(m.name) == "WornStrap"
		for si in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(si)
			var surface := String(src.resource_name) if src != null else ""
			var list: Array = []
			for key: String in wanted:
				var files: Dictionary = wanted[key]
				var file := String(files.get(surface, files.get("", "")))
				if file != "":
					list.append([key, file])
			if torn:
				list.append(["strapwear", "strapwear"])
			if list.is_empty() or m.get_active_material(si) == null:
				continue
			var base := m.get_active_material(si).duplicate() as Material          ## this piece's own: the shared skin stays clean
			m.set_surface_override_material(si, base)
			var last := base
			for pair: Array in list:
				var over := layer_material("res://assets/frontier/%s/layer_%s.png" % [kind, pair[1]]).duplicate() as StandardMaterial3D
				last.next_pass = over
				last = over
				if not _overlays.has(pair[0]):
					_overlays[pair[0]] = []
				_overlays[pair[0]].append(over)

## A few loose ends of thread standing out of the burst seam.
func _build_thread() -> void:
	_thread = Node3D.new()
	_thread.name = "LooseThread"
	root.add_child(_thread)
	var t: Array = targets.get("stitch", [])
	if t.is_empty():
		return
	_seam_at = _model.transform * (t[1] as Vector3)
	var mat := Mechanism._mat(Color(0.82, 0.66, 0.4), 0.85)
	for k in 4:
		var at := _seam_at + Vector3(-0.022 + k * 0.014, sin(k * 2.3) * 0.002, 0.0025)
		var bit := _mesh_node("Thread%d" % k, Mechanism._box(0.0012, 0.011, 0.0012), mat, _thread,
			Transform3D(Basis(Vector3.BACK, 0.9 * sin(k * 1.9)) * Basis(Vector3.RIGHT, 0.6), at))
		bit.set_meta("no_dirt", true)
		bit.set_meta("marker", true)

# ---- things on the bench -------------------------------------------------------------------------------------------------------------

## One of the bench props (assets/frontier/bench/props.glb), its pixels left crisp.
static func prop(pname: String) -> Node3D:
	if _props == null:
		_props = load("res://assets/frontier/bench/props.glb") as PackedScene
	var all := _props.instantiate()
	var found := all.find_child(pname, true, false) as MeshInstance3D
	var out := MeshInstance3D.new()
	out.name = pname
	out.mesh = found.mesh
	for si in out.mesh.get_surface_count():
		var mat := (out.mesh.surface_get_material(si) as StandardMaterial3D).duplicate() as StandardMaterial3D
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		out.set_surface_override_material(si, mat)
	all.free()
	out.set_meta("marker", true)
	out.set_meta("no_dirt", true)
	return out

## What should be lying in the parts tray now: the old part once it's off, its replacement until it goes on, and the step's materials.
func _tray_contents() -> Array:
	var out: Array = []
	var s := Mechanism.next_step(item)
	var id := String(s.get("id", ""))
	for pair: Array in PAIRS:
		var f := String(TASKS[pair[0]]["fault"])
		if Mechanism.done(item, pair[0]) and not Mechanism.done(item, pair[1]):
			out.append(["old", f])
			if _fraction(pair[1]) <= 0.0:
				out.append(["new", f])
	if id == "stone" and _fraction("stone") <= 0.0:
		out.append(["new", "stone"])
	if id == "polish":
		out.append(["prop", "Tin"])
	if id == "stitch":
		out.append(["prop", "Spool"])
		out.append(["prop", "Awl"])
	return out

func _show_tray() -> void:
	var list := _tray_contents() if on_bench else []
	var key := str(list)
	if key == _tray_has:
		return
	_tray_has = key
	if _tray != null:
		_tray.queue_free()
		_tray = null
	if list.is_empty() or root.get_parent() == null:
		return
	_tray = Node3D.new()
	_tray.name = "FrontierTray"
	root.get_parent().add_child(_tray)
	var t := _tray
	root.tree_exiting.connect(func() -> void:
		if is_instance_valid(t):
			t.queue_free(), CONNECT_ONE_SHOT)
	for i in list.size():
		var what: Array = list[i]
		var at := Shop.WORK_TRAY + Vector3(0.0, 0.034, -0.075 + 0.075 * (i % 3))
		var n: MeshInstance3D
		if what[0] == "prop":
			n = prop(what[1])
			_tray.add_child(n)
			var lie: bool = what[1] == "Awl"
			n.global_transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5) if lie else Basis.IDENTITY, at + Vector3(0, -0.014, 0.0))
		else:
			var src: MeshInstance3D = (_old if what[0] == "old" else _new).get(what[1])
			if src == null:
				continue
			n = MeshInstance3D.new()
			n.mesh = src.mesh
			for si in src.mesh.get_surface_count():
				n.set_surface_override_material(si, src.get_active_material(si))
			_tray.add_child(n)
			var size := _model.scale.x * BENCH_SIZE * (0.6 if what[1] == "strap" else 1.0)
			var lay := Basis(Vector3.BACK, PI * 0.5) if what[1] == "strap" else Basis.IDENTITY
			var c := src.mesh.get_aabb().get_center()
			n.global_transform = Transform3D(lay.scaled(Vector3.ONE * size), at - lay * c * size)

# ---------------------------------------------------------------- each frame

## How far the hold on step `id` has got, 0 .. 1.
func _fraction(id: String) -> float:
	var s := Mechanism.next_step(item)
	if String(s.get("id", "")) != id or s.get("kind", "") != "tool":
		return 0.0
	return clampf(_hold / maxf(float(s["hold"]), 0.01), 0.0, 1.0)

func _left(id: String) -> float:
	if Mechanism.done(item, id):
		return 0.0
	return clampf(float(item["repair"].get(id, 1.0)), 0.0, 1.0)

## Puts every part and layer where the item's state says. Safe to call at any time.
func _visuals() -> void:
	for key: String in _overlays:
		var a := 1.0
		if key == "stitch":
			a = 0.0 if Mechanism.done(item, "stitch") else 1.0 - _fraction("stitch")
		elif key != "strapwear":
			a = _left(key)
		for m: StandardMaterial3D in _overlays[key]:
			m.albedo_color = Color(1, 1, 1, a)
	for pair: Array in PAIRS:
		var f := String(TASKS[pair[0]]["fault"])
		if not _new.has(f):
			continue
		var off := Mechanism.done(item, pair[0])
		var on := Mechanism.done(item, pair[1])
		var old: MeshInstance3D = _old[f]
		var good: MeshInstance3D = _new[f]
		var out := _fraction(pair[0])
		var in_ := _fraction(pair[1])
		_present("old_" + f, old, not off and not on)
		old.transform = _away(f, _worn_seat[f], out)
		_present("new_" + f, good, on or (off and in_ > 0.0))
		good.transform = _seat[f] if on else _away(f, _seat[f], 1.0 - in_)
	if _new.has("stone"):
		var set_ := Mechanism.done(item, "stone")
		var k := _fraction("stone")
		var gem: MeshInstance3D = _new["stone"]
		_present("new_stone", gem, set_ or k > 0.0)
		gem.transform = _seat["stone"] if set_ else _away("stone", _seat["stone"], 1.0 - k)
	if not _bend_meshes.is_empty():
		var bend := 0.0 if Mechanism.done(item, "straighten") else BEND * (1.0 - _fraction("straighten"))
		if absf(bend - _bent_by) > 0.004 or (bend == 0.0 and _bent_by != 0.0):
			_bend(bend)
	if _thread != null:
		_thread.visible = not Mechanism.done(item, "stitch") and _fraction("stitch") < 0.7

## A part drawn `k` of the way out of its place (toward the tool: up off a cap, down off the back, aside for a strap).
func _away(f: String, seat: Transform3D, k: float) -> Transform3D:
	if k <= 0.0:
		return seat
	var move: Vector3 = {"cap": Vector3(0, 0.16, 0), "stud": Vector3(0, -0.14, 0), "strap": Vector3(-0.14, 0.03, 0), "pin": Vector3(0, -0.13, 0),
		"stone": Vector3(0, 0.15, 0)}[f]
	var t := seat
	t.origin += move * k
	if f in ["cap", "stud"]:                                   ## turned out, turned in
		var c: Vector3 = (_new[f] as MeshInstance3D).mesh.get_aabb().get_center()
		var spin := Basis(Vector3.UP, k * TAU * 1.5)
		t = t * Transform3D(spin, c - spin * c)
	return t

func _present(pname: String, mi: MeshInstance3D, there: bool) -> void:
	mi.visible = there
	if _shapes.has(pname):
		(_shapes[pname][0] as CollisionShape3D).disabled = not there

## The badge's top point, bent up out of true by `angle`.
func _bend(angle: float) -> void:
	_bent_by = angle
	var turn := Basis(Vector3.RIGHT, angle)
	var pivot := Vector3(0, 0, -BEND_FROM)
	for pair: Array in _bend_meshes:
		var mi: MeshInstance3D = pair[0]
		var src: Mesh = pair[1]
		var out := ArrayMesh.new()
		for si in src.get_surface_count():
			var a := src.surface_get_arrays(si)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for i in v.size():
				if v[i].z < -BEND_FROM and absf(v[i].x) < 0.17:
					v[i] = pivot + turn * (v[i] - pivot)
					n[i] = turn * n[i]
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = n
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			out.surface_set_material(si, src.surface_get_material(si))
		var keep: Array = []
		for si in src.get_surface_count():
			keep.append(mi.get_surface_override_material(si))
		var xf := Mechanism._rel(root, mi)
		var cs_old: CollisionShape3D = null
		for cs in root.get_node("Hit").get_children():
			if cs is CollisionShape3D and (cs as CollisionShape3D).transform.is_equal_approx(xf):
				if (cs as CollisionShape3D).shape is ConcavePolygonShape3D \
						and ((cs as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces().size() == src.get_faces().size():
					cs_old = cs
		mi.mesh = out
		for si in keep.size():
			mi.set_surface_override_material(si, keep[si])
		if cs_old != null and (angle == 0.0 or angle == BEND):   ## the loupe's shape follows once it comes to rest
			cs_old.shape = out.create_trimesh_shape()

## The needle in the seam while it is stitched, the pliers on the bent point while it is eased.
func _held() -> void:
	var s := Mechanism.next_step(item)
	var id := String(s.get("id", "")) if on_bench and not locked else ""
	_hold_prop("needle", "Needle", id == "stitch" and _fraction("stitch") > 0.0)
	_hold_prop("pliers", "Pliers", id == "straighten")
	if _held_props.has("needle") and (_held_props["needle"] as Node3D).visible:
		var k := _fraction("stitch")
		var at := _seam_at + Vector3(-0.036 + 0.072 * k, 0.003 * sin(k * 40.0), 0.0015 + 0.004 * maxf(0.0, sin(k * 40.0)))
		(_held_props["needle"] as Node3D).transform = Transform3D(Basis(Vector3.BACK, -0.9) * Basis(Vector3.RIGHT, 0.7), at)
	if _held_props.has("pliers") and (_held_props["pliers"] as Node3D).visible:
		var angle := BEND * (1.0 - _fraction("straighten"))
		var pivot := Vector3(0, 0, -BEND_FROM)
		var tip := pivot + Basis(Vector3.RIGHT, angle) * (Vector3(0, 0.0, -0.46) - pivot)
		var out := Basis(Vector3.RIGHT, angle) * Vector3(0, 0.1, -1).normalized()          ## the handles run away from the point
		var x := Vector3.RIGHT
		(_held_props["pliers"] as Node3D).transform = Transform3D(Basis(x, out, x.cross(out)).scaled(Vector3.ONE * 0.8), _model.transform * tip)

func _hold_prop(key: String, pname: String, show_it: bool) -> void:
	if show_it and not _held_props.has(key):
		var n := prop(pname)
		root.add_child(n)
		_held_props[key] = n
	if _held_props.has(key):
		(_held_props[key] as Node3D).visible = show_it

func _process(delta: float) -> void:
	super(delta)
	if root == null or not is_instance_valid(root) or not root.is_inside_tree():
		return
	_visuals()
	_held()
	_show_tray()

func _clean_enough(s: Dictionary) -> bool:
	for layer: String in s.get("layers", Condition.layers(item)):
		if Condition.amount(item, layer) > float(s["below"]):
			return false
	return true

func _complete(s: Dictionary) -> void:
	var was := Mechanism.done(item, s["id"])
	var t: Dictionary = TASKS.get(s["id"], {})
	super(s)
	if was or not Mechanism.done(item, s["id"]):
		return
	if t.get("final", false):                                 ## the loupe now reads the mend
		for c: Dictionary in item["clues"]:
			if c["id"] == String(t["fault"]) + "_fault":
				c["repaired"] = true
				c["text"] = FrontierItems.FAULTS[t["fault"]]["after"]
	match String(s["id"]):
		"stud_off", "cap_off", "pin_off", "strap_off":
			Sound.play("mech_pop", -14.0, 0.75)
		"stud_on", "cap_on", "pin_on", "stone":
			Sound.play("click", -10.0, 0.85)
		"straighten":
			Sound.play("mech_creak", -14.0, 0.9)
		"stitch", "strap_on":
			Sound.play("tool_tweeze", -10.0, 0.8)

## Set aside for a caller, everything stays as it is. Put back on the shelf, a part taken off and not yet replaced goes back on.
func leave_bench(keep_open: bool = false) -> void:
	super(keep_open)
	if not keep_open:
		for pair: Array in PAIRS:
			if Mechanism.done(item, pair[0]) and not Mechanism.done(item, pair[1]):
				(item["repair"]["done"] as Array).erase(pair[0])
	_visuals()
	_held()
	_show_tray()
