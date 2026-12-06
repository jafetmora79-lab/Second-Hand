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
	"engraving": {"kind": "brush", "tool": "soft_brush", "mark": "engraving", "share": 0.02},
	"grip": {"kind": "brush", "tool": "cloth", "mark": "grip", "share": 0.02},
	"covering": {"kind": "brush", "tool": "soft_brush", "mark": "covering", "share": 0.03},
	"leather": {"kind": "brush", "tool": "soft_brush", "mark": "leather", "share": 0.03},
	"decor": {"kind": "brush", "tool": "soft_brush", "mark": "decor", "share": 0.02},
	# mechanical repair kit
	"stud_off": {"kind": "tool", "tool": "pliers", "hold": 1.0, "fault": "stud"},
	"stud_on": {"kind": "tool", "tool": "pliers", "hold": 1.1, "fault": "stud", "cost": 4, "final": true},
	"cap_off": {"kind": "tool", "tool": "", "hold": 0.8, "fault": "cap"},
	"cap_on": {"kind": "tool", "tool": "", "hold": 0.9, "fault": "cap", "cost": 4, "final": true},
	# advanced restoration kit
	"rust": {"kind": "clean", "layers": ["corrosion"], "below": 0.15, "kit": "advanced"},
	"polish": {"kind": "brush", "tool": "cloth", "mark": "polish", "kit": "advanced", "cost": 2, "share": 0.05},
	"strap_off": {"kind": "tool", "tool": "", "hold": 1.0, "fault": "strap"},
	"strap_on": {"kind": "tool", "tool": "", "hold": 1.4, "fault": "strap", "cost": 6, "final": true},
	"stitch": {"kind": "tool", "tool": "needle_thread", "hold": 2.2, "fault": "stitch", "kit": "advanced", "cost": 2, "final": true},
	# precision restoration kit
	"stone": {"kind": "tool", "tool": "tweezers", "hold": 1.6, "fault": "stone", "kit": "precision", "cost": 12, "final": true},
	"pin_off": {"kind": "tool", "tool": "pliers", "hold": 0.9, "fault": "pin"},
	"pin_on": {"kind": "tool", "tool": "pliers", "hold": 1.2, "fault": "pin", "cost": 3, "final": true},
	"cyl_off": {"kind": "tool", "tool": "", "hold": 1.0, "fault": "stuck"},                        ## (the revolver: the cylinder slid out of its frame,
	"cyl_oil": {"kind": "tool", "tool": "oiler", "hold": 0.0, "fault": "stuck", "cost": 3},          ##  its bearing and ratchet oiled, and slid home;
	"cyl_on": {"kind": "tool", "tool": "", "hold": 1.0, "fault": "stuck", "final": true},          ##  a sluggish trigger freed with a drop at its pivot)
	"trig_oil": {"kind": "tool", "tool": "oiler", "hold": 0.0, "fault": "stiff", "cost": 2, "final": true},
	"straighten": {"kind": "tool", "tool": "pliers", "hold": 2.0, "fault": "bent", "final": true},
}
## The order steps are done in (after "case"): by the equipment they need, so nothing waits behind a tool not yet delivered.
const ORDER := ["engraving", "grip", "covering", "leather", "decor", "cap_off", "cap_on", "strap_off", "strap_on",       ## (by hand: no kit at all)
	"stud_off", "stud_on", "pin_off", "pin_on", "straighten", "trig_oil", "cyl_off", "cyl_oil", "cyl_on",              ## (the pliers; the oiler)
	"rust", "polish", "stitch", "stone"]                                                                              ## (the advanced kit, then the precision tweezers)
## A part that comes off and its replacement goes on: the step pairs.
const PAIRS := [["stud_off", "stud_on"], ["cap_off", "cap_on"], ["strap_off", "strap_on"], ["pin_off", "pin_on"]]

## Where each step is worked, per kind: step -> [side, spot (model units, as FrontierItems' clues), reach (metres, item space)].
const PLACES := {
	"belt_buckle": {"engraving": ["top", Vector2(0.0, 0.02), 0.05], "polish": ["top", Vector2(0.12, 0.08), 0.06],
		"stud_off": ["bottom", Vector2(-0.265, 0.0), 0.022], "stud_on": ["bottom", Vector2(-0.265, 0.0), 0.024], "stone": ["top", Vector2(0.293, 0.0), 0.022]},
	"revolver": {"engraving": ["top", Vector2(0.06, -0.045), 0.045], "grip": ["top", Vector2(0.37, 0.12), 0.045], "polish": ["top", Vector2(-0.2, -0.155), 0.06],
		"cyl_off": ["top", Vector2(0.06, -0.13), 0.05], "cyl_oil": ["top", Vector2(0.06, -0.13), 0.035], "cyl_on": ["top", Vector2(0.06, -0.13), 0.05],
		"trig_oil": ["top", Vector2(0.15, 0.045), 0.03]},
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
const BEND := 0.58                         ## ...by this much (radians)
static var bench_size := 1.25              ## how large the piece in hand is drawn (main.gd sets it): parts in the tray match it

static var _layer_mats := {}
static var _props: PackedScene

var _model: Node3D
var _overlays := {}                        ## layer key -> its materials on this piece
var _old := {}                             ## fault -> the damaged part, standing where it broke
var _new := {}                             ## fault -> the part as it should be
var _seat := {}                            ## fault -> the good part's own transform
var _worn_seat := {}                       ## fault -> the damaged part's
var _neck: MeshInstance3D                  ## the bare thread under a canteen or flask cap that is off (the model has the cap baked into its body)
var _bend_meshes: Array = []               ## [MeshInstance3D, its mesh as made]
var _bent_by := -1.0
var _thread: Node3D                        ## the loose ends at a burst seam
var _rev_cyl: Node3D                       ## the revolver's cylinder, cut out of the model and turning on its own axis
var _rev_hammer: Node3D
var _rev_trigger: Node3D
var _rev_angle := 0.0                      ## where the cylinder is turned to (it comes to rest a chamber at a time)
var _rev_want := 0.0
var _rev_cocked := false
var _rev_pull := 0.0                       ## how far the trigger is drawn (0..1) and, with it, the hammer
var _rev_pull_t := -1.0
var _rev_jig := 0.0                        ## a seized cylinder's shudder
var _rev_held := false                      ## the cylinder is in the player's hand (being spun)
var _rev_cv := 0.0                          ## the cylinder's own spring: it overshoots a hair and settles, as the bolt drops into its notch
var _rev_err := 0.0
var _ham := 0.0                             ## the hammer's angle (0 down .. 0.55 full cock)
var _ham_t := 9.0                           ## seconds since the hammer last landed (it rebounds a little)
var _rev_drop := false                      ## this trigger pull only lets a cocked hammer fall
var _rev_fired := false
var _rev_ticks := 0
var _rev_vel := 0.0                        ## how fast it is spinning on its own, radians a second
var _new_stitches: Array = []              ## the new stitches, laid one by one along the seam as the needle works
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
	var out: Array = [{"id": "case", "text": FrontierText.task("case", "text"), "kind": "clean", "layers": first, "below": 0.15}]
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
		s["text"] = FrontierText.task(id, "text")
		if s.has("cost"):
			s["uses"] = FrontierText.task(id, "uses")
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
		mended.append(FrontierText.fault(f, "appraisal"))
	if mended.is_empty():
		return FrontierText.appraisal("restored_clean")
	return FrontierText.appraisal("restored_prefix") + ", ".join(mended)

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
		if s["id"] == "straighten":                          ## seen from the side of the point, so its lift shows
			views[s["id"]] = Vector3(0.55, 0.6, -0.15).normalized()
	for f: String in faults:
		if PART.has(f):
			_build_part(f)
		elif f == "bent":
			for mi in _model.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if m.mesh != null:
					_bend_meshes.append([m, m.mesh])
	if kind == "revolver":
		_build_revolver()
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
		old.mesh = _model.get_meta("torn_strap", good.mesh) if f == "strap" else (_damaged_cap(good.mesh) if f == "cap" else good.mesh)
		good.get_parent().add_child(old)
		for si in old.mesh.get_surface_count():
			var mat := good.get_active_material(si) as StandardMaterial3D
			if mat != null:
				var worn := mat.duplicate() as StandardMaterial3D
				worn.albedo_color = Color(0.55, 0.46, 0.4) if f != "pin" else Color(0.62, 0.5, 0.4)
				if f == "cap":
					worn.albedo_color = Color(0.82, 0.78, 0.74)      ## (a damaged cap is still this piece's own metal, only duller, darker where it was struck)
					worn.vertex_color_use_as_albedo = true
				worn.roughness = 0.92
				worn.metallic = worn.metallic * 0.4
				old.set_surface_override_material(si, worn)
		old.transform = good.transform * _broken(f, good.mesh)
		if f == "cap":
			old.add_child(_cap_marks(old.mesh))                 ## scratches and stains across it, on the same part
			_spare_cap(good)                                    ## and its replacement is a clean spare of the same metal
			_open_neck(good)                                    ## and with the cap off, a clean threaded neck shows, not the cap's baked-in shape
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
			return Transform3D.IDENTITY                       ## (the old cap sits where it always did: whole, upright, cracked through)
		"stud":
			pivot = Vector3(c.x, b.end.y, c.z)                ## (its foot, against the back plate)
			turn = Basis(Vector3.BACK, 0.62)
		"pin":
			pivot = Vector3(b.position.x, c.y, c.z)           ## swung out about its hinge, in the badge's own plane
			turn = Basis(Vector3.UP, 0.42)
		_:
			return Transform3D.IDENTITY
	return Transform3D(turn, pivot - turn * pivot)

## A cap's own frame: the middle of its round body (a lug or chain ring sticking out one side of the box is left out), its radius and the height of its top.
func _cap_frame(src: Mesh) -> Dictionary:
	var b := src.get_aabb()
	var r := minf(b.size.x, b.size.z) * 0.5
	var c := b.get_center()
	if b.size.x > b.size.z * 1.1:
		c.x = b.position.x + r
	elif b.size.z > b.size.x * 1.1:
		c.z = b.position.z + r
	var top := b.position.y
	for v: Vector3 in src.get_faces():
		if Vector2(v.x - c.x, v.z - c.z).length() < r * 0.7:
			top = maxf(top, v.y)
	return {"c": c, "r": r, "top": top, "box": b}

static func _hash3(p: Vector3, k: float) -> float:
	return fposmod(sin(p.x * 91.7 + p.y * 33.1 + p.z * 57.3 + k * 12.9) * 43758.5453, 1.0)

## The damaged cap: the sound cap's own shape knocked about. A little off true (the rim sits lower on one side), three shallow dents, a chewed edge,
## and the metal darker round every blow (vertex colour): no painted cracks. Every vertex moves by its position alone, so the mesh never tears at a seam.
func _damaged_cap(src: Mesh) -> ArrayMesh:
	var fr := _cap_frame(src)
	var c: Vector3 = fr["c"]
	var r: float = fr["r"]
	var b: AABB = fr["box"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var dents: Array = []
	for k in 3:
		var ang := TAU * (float(k) + rng.randf_range(0.0, 0.7)) / 3.0
		var rad := r * rng.randf_range(0.35, 0.95)
		var on_top := k != 1                                    ## (two on the top, one on the side)
		var pos := Vector3(c.x + cos(ang) * (rad if on_top else r), float(fr["top"]) - (0.0 if on_top else b.size.y * 0.3), c.z + sin(ang) * (rad if on_top else r))
		dents.append([pos, r * rng.randf_range(0.26, 0.4), r * rng.randf_range(0.05, 0.085)])
	var tdir := Vector2(cos(rng.randf() * TAU), sin(rng.randf() * TAU))
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var a := src.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var col := PackedColorArray()
		col.resize(v.size())
		for i in v.size():
			var p := v[i]
			var q := Vector2(p.x - c.x, p.z - c.z)
			var rad := q.length()
			var h := clampf((p.y - b.position.y) / maxf(b.size.y, 0.0001), 0.0, 1.0)
			var body := 1.0 if rad < r * 1.12 else 0.0           ## (the lug is left alone)
			var dark := 0.0
			p.y -= 0.05 * r * (q.dot(tdir) / r) * h * body        ## off true: one side of the rim sits lower
			for d: Array in dents:
				var dist := (p - (d[0] as Vector3)).length()
				var w := exp(-pow(dist / float(d[1]), 2.0)) * body
				if w > 0.001:
					var nn := n[i] if i < n.size() else Vector3.UP
					p -= nn * float(d[2]) * w
					dark += w
			if h > 0.55 and rad > r * 0.82 and body > 0.0:        ## the rim's edge chewed: it bites in at a few places
				var ang := atan2(q.y, q.x)
				var bite := maxf(sin(ang * 3.0 + 0.7) * sin(ang * 7.0 + 2.1), 0.0)
				var nz := _hash3(Vector3(roundf(ang * 6.0), 0, 0), 3.0)
				var chip := bite * (0.5 + nz) * smoothstep(0.55, 0.9, h)
				if rad > 0.001:
					p.x -= q.x / rad * r * 0.06 * chip
					p.z -= q.y / rad * r * 0.06 * chip
				p.y -= r * 0.03 * chip
				dark += chip * 0.8
			var stain := _hash3(Vector3(roundf(p.x / r * 3.0), roundf(p.y / r * 3.0), roundf(p.z / r * 3.0)), 7.0)
			var d2 := clampf(dark * 0.8, 0.0, 0.75)
			var tint := 1.0 - 0.1 * stain                          ## (a little blotchy where it has been knocked and handled)
			col[i] = Color(tint * (1.0 - d2), tint * (1.0 - d2 * 1.05), tint * (1.0 - d2 * 1.1))
			v[i] = p
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_COLOR] = col
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(si, src.surface_get_material(si))
	return out

static var _marks_tex: ImageTexture
## A transparent sheet of scratches, stains and pits, mapped in the cap's own space (triplanar, so it needs no UVs), the same on every variant.
static func _marks_texture() -> ImageTexture:
	if _marks_tex != null:
		return _marks_tex
	var N := 128
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in 6:                                                ## stains: soft dark patches
		var cx := rng.randf() * N
		var cy := rng.randf() * N
		var rad := rng.randf_range(9.0, 20.0)
		for y in N:
			for x in N:
				var d := Vector2(x - cx, y - cy).length() / rad
				if d < 1.0:
					var al := (1.0 - d) * 0.42
					var old := img.get_pixel(x, y)
					img.set_pixel(x, y, Color(0.06, 0.045, 0.035, maxf(old.a, al)))
	for k in 16:                                               ## scratches: thin, pale, short, mostly one way
		var p := Vector2(rng.randf() * N, rng.randf() * N)
		var ang := rng.randfn(0.5, 0.5)
		var len := rng.randf_range(8.0, 34.0)
		for i in int(len):
			var q := p + Vector2(cos(ang), sin(ang)) * float(i)
			img.set_pixel(posmod(int(q.x), N), posmod(int(q.y), N), Color(0.9, 0.86, 0.8, 0.62))
	for k in 20:                                               ## pits
		img.set_pixel(rng.randi() % N, rng.randi() % N, Color(0.03, 0.025, 0.02, 0.85))
	_marks_tex = ImageTexture.create_from_image(img)
	return _marks_tex

func _cap_marks(mesh: Mesh) -> MeshInstance3D:
	var fr := _cap_frame(mesh)
	var c: Vector3 = fr["c"]
	var r: float = fr["r"]
	var mi := MeshInstance3D.new()
	mi.name = "Damage"
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _marks_texture()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE / (r * 2.0)
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for si in mesh.get_surface_count():
		mi.set_surface_override_material(si, m)
	mi.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.004), c - c * 1.004)
	mi.set_meta("no_layer", true)
	mi.set_meta("no_dirt", true)
	return mi

## The model has its cap baked into the body: take those triangles out (the cap part, whole or damaged, covers the place), and put a clean, round, threaded
## neck there that shows only while the cap is off, so nothing jagged is left on the bottle.
func _open_neck(cap: MeshInstance3D) -> void:
	var fr := _cap_frame(cap.mesh)
	var cb: AABB = fr["box"]
	var c: Vector3 = fr["c"]
	var r: float = fr["r"]
	var floor_y := cb.position.y - 0.01
	var inv := cap.transform.affine_inverse()
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m == cap or m.mesh == null or m.get_parent() != cap.get_parent() or m.name in ["Rim", "WornCap", "Damage", "Strap"]:
			continue
		var out := ArrayMesh.new()
		var changed := false
		for si in m.mesh.get_surface_count():
			if m.mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES:
				out = null
				break
			var arr := m.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if idx.is_empty():
				idx.resize(vs.size())
				for k in vs.size():
					idx[k] = k
			var keep := PackedInt32Array()
			for t in range(0, idx.size() - 2, 3):
				var inside := true
				for k in 3:
					var v: Vector3 = inv * (m.transform * vs[idx[t + k]])
					if v.y < floor_y or Vector2(v.x - c.x, v.z - c.z).length() > r * 1.25:
						inside = false
						break
				if inside:
					changed = true
				else:
					keep.append_array(PackedInt32Array([idx[t], idx[t + 1], idx[t + 2]]))
			arr[Mesh.ARRAY_INDEX] = keep
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			out.surface_set_material(si, m.mesh.surface_get_material(si))
		if out != null and changed:
			m.mesh = out
	var metal := cap.get_active_material(0) as StandardMaterial3D
	_neck = MeshInstance3D.new()
	_neck.name = "Neck"
	var cyl := CylinderMesh.new()
	cyl.top_radius = r * 0.8
	cyl.bottom_radius = r * 0.9
	cyl.height = 0.1
	cyl.radial_segments = 24
	cyl.rings = 1
	_neck.mesh = cyl
	var nm := (metal.duplicate() as StandardMaterial3D) if metal != null else StandardMaterial3D.new()
	nm.albedo_color = Color(0.9, 0.88, 0.85)
	nm.roughness = 0.55
	_neck.material_override = nm
	_neck.position = Vector3(c.x, cb.position.y + 0.005, c.z)
	_neck.set_meta("no_layer", true)
	_neck.set_meta("no_dirt", true)
	var thread := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = r * 0.8
	tor.outer_radius = r * 0.88
	tor.rings = 24
	tor.ring_segments = 6
	thread.mesh = tor
	thread.material_override = nm
	thread.scale = Vector3(1.0, 0.7, 1.0)
	thread.position = Vector3(0.0, 0.035, 0.0)
	thread.set_meta("no_layer", true)
	thread.set_meta("no_dirt", true)
	_neck.add_child(thread)
	var mouth := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = r * 0.62
	disc.bottom_radius = r * 0.62
	disc.height = 0.004
	disc.radial_segments = 20
	mouth.mesh = disc
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.04, 0.035, 0.03)
	dm.roughness = 1.0
	mouth.material_override = dm
	mouth.position = Vector3(0.0, 0.051, 0.0)
	mouth.set_meta("no_layer", true)
	mouth.set_meta("no_dirt", true)
	_neck.add_child(mouth)
	_neck.visible = false
	cap.get_parent().add_child(_neck)

## The spare: the same cap, kept clean. Its metal is the piece's own but brighter and more polished, with less patina, and a bright turned rim gives
## it a crisp edge. (Used for the cap fitted in place of the damaged one; a sound piece keeps its original, aged cap.)
func _spare_cap(good: MeshInstance3D) -> void:
	for si in good.mesh.get_surface_count():
		var mat := good.get_active_material(si) as StandardMaterial3D
		if mat == null:
			continue
		var spare := mat.duplicate() as StandardMaterial3D
		spare.albedo_color = Color(1.16, 1.13, 1.08)
		spare.roughness = clampf(mat.roughness * 0.62, 0.22, 0.7)
		spare.metallic = clampf(mat.metallic + 0.2, 0.0, 0.85)
		good.set_surface_override_material(si, spare)
	var fr := _cap_frame(good.mesh)
	var r: float = fr["r"]
	var rim := MeshInstance3D.new()
	rim.name = "Rim"
	var tor := TorusMesh.new()
	tor.inner_radius = r * 0.9
	tor.outer_radius = r * 0.99
	tor.rings = 20
	tor.ring_segments = 4
	rim.mesh = tor
	var rm := StandardMaterial3D.new()
	var base := good.get_active_material(0) as StandardMaterial3D
	rm.albedo_color = (base.albedo_color if base != null else Color(0.8, 0.8, 0.8)).lerp(Color(1, 0.96, 0.88), 0.35)
	rm.metallic = 0.7
	rm.roughness = 0.25
	rim.material_override = rm
	var c: Vector3 = fr["c"]
	rim.position = Vector3(c.x, float(fr["top"]) - r * 0.08, c.z)
	rim.scale = Vector3(1.0, 0.55, 1.0)
	rim.set_meta("no_layer", true)
	rim.set_meta("no_dirt", true)
	good.add_child(rim)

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
		m.cull_mode = BaseMaterial3D.CULL_DISABLED          ## (dirt lies on both sides, as the skin is drawn)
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
		if m.mesh == null or String(m.name).begins_with("Gem") or String(m.name).begins_with("Bezel") or m.get_meta("no_layer", false):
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
	var thread_mat := Mechanism._mat(Color(0.55, 0.42, 0.24), 0.9)       ## the new waxed thread: short stitches across the seam, one after another
	for k in 8:
		var sx := -0.034 + 0.068 * float(k) / 7.0
		var st := _mesh_node("NewStitch%d" % k, Mechanism._box(0.0015, 0.0085, 0.0011), thread_mat, root,
			Transform3D(Basis(Vector3.BACK, 0.35), _seam_at + Vector3(sx, 0.0, 0.0028)))
		st.set_meta("no_dirt", true)
		st.set_meta("marker", true)
		st.visible = false
		_new_stitches.append(st)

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
	for cm: StandardMaterial3D in _cyl_mats:                   ## the pieced cylinder tarnishes and polishes with the rest of the metal
		cm.albedo_color = Color(1, 1, 1).lerp(Color(0.72, 0.69, 0.64), _left("polish"))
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
		var cell: Vector2 = Shop.TRAY_CELLS[i % 3]                       ## (the top row of squares: old part, new part, materials)
		var at := Shop.WORK_TRAY + Vector3(cell.x, 0.034, cell.y)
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
			for ch in src.get_children():
				if ch is MeshInstance3D:
					n.add_child(ch.duplicate())
			_tray.add_child(n)
			var size := _model.scale.x * bench_size * (0.6 if what[1] == "strap" else 1.0)
			var lay := Basis(Vector3.BACK, PI * 0.5) if what[1] == "strap" else Basis.IDENTITY
			var c := src.mesh.get_aabb().get_center()
			n.global_transform = Transform3D(lay.scaled(Vector3.ONE * size), at - lay * c * size)

# ---------------------------------------------------------------- the revolver: a cylinder, a hammer and a trigger that work

const REV_CYL := Vector3(0.07, 0.006, -0.115)      ## the cylinder's axis (along x) in the model's own units, and its size
const REV_CYL_R := 0.073                      ## (the drum is slimmer than the fused one it replaces: the frame's window is cut to REV_CUT_R)
const REV_CUT_R := 0.077
const REV_CYL_X := Vector2(-0.03, 0.17)
const REV_HAMMER := Vector3(0.285, 0.0, -0.148)  ## the hammer's pivot (it turns in the profile's plane: about y)
const REV_TRIGGER := Vector3(0.135, 0.0, -0.01)

## The cylinder, hammer and trigger are cut out of the model (they were fused into it) and hung on their own pivots, so they really
## move: the trigger drawn back draws the hammer and turns the cylinder one chamber; the hammer cocked by hand does the same. A seized
## cylinder won't turn, and a gummed trigger drags, until they are seen to at the bench. There is no cartridge in it, ever: a click.
func _build_revolver() -> void:
	var mi: MeshInstance3D = null
	for m in _model.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).mesh != null:
			mi = m
			break
	if mi == null:
		return
	var inv := _rel(root, mi).affine_inverse()
	var make := func(pname: String, pivot: Vector3, pick: Callable) -> Node3D:
		var cut := _cut(mi, func(p: Vector3, _n: Vector3) -> bool: return pick.call(inv * p))
		if cut == null:
			return null
		var holder := Node3D.new()
		holder.name = pname
		holder.position = pivot
		mi.add_child(holder)
		var part := _mesh_node(pname + "Mesh", cut, null, holder, Transform3D(Basis(), -pivot))
		part.material_override = mi.material_override
		for si in cut.get_surface_count():
			if mi.get_surface_override_material(si) != null:
				part.set_surface_override_material(si, mi.get_surface_override_material(si))
		_collide(pname.to_lower(), part)
		(_shapes[pname.to_lower()][0] as CollisionShape3D).set_meta("living_part", pname.to_lower())
		return holder
	var gone := _cut(mi, func(p: Vector3, _n: Vector3) -> bool:              ## the model's own fused cylinder goes (every triangle in it, big or small); a clean one is built in its place
		var u: Vector3 = inv * p
		return u.x > REV_CYL_X.x - 0.004 and u.x < REV_CYL_X.y + 0.004 and Vector2(u.y - REV_CYL.y, u.z - REV_CYL.z).length() < REV_CUT_R * 1.04, true)
	for tid: String in ["cyl_oil", "cyl_on"]:                  ## (with the cylinder out, these are worked on the bay's floor, not on the cylinder's top)
		if targets.has(tid):
			var pl: Array = (PLACES["revolver"] as Dictionary)[tid]
			targets[tid] = [_model, _model.transform.affine_inverse() * _surface(String(pl[0]), pl[1], ""), float(pl[2])]
	_rev_cyl = Node3D.new()
	_rev_cyl.name = "Cylinder"
	_rev_cyl.position = REV_CYL
	mi.add_child(_rev_cyl)
	## The new cylinder wears the piece's own skin: the material of the surface it was cut from, mapped onto the texture patch the old cylinder used,
	## so its metal, wear and pixel density are this variant's own (and its dirt and rust layers lie on it as on the rest of the gun).
	var skin := _skin_patch(gone, mi.mesh)
	var cyl_skin := skin
	var base_mat: Material = gone.surface_get_material(0) if gone != null else null
	var base_tex: Texture2D = (base_mat as StandardMaterial3D).albedo_texture if base_mat is StandardMaterial3D else null
	if base_tex != null and base_tex.resource_path != "":      ## the drum's own baked texture (engraved band, notches, wear), painted with the same metal as the frame
		var own_path := base_tex.resource_path.get_base_dir() + "/cyl_" + base_tex.resource_path.get_file()
		if ResourceLoader.exists(own_path):
			cyl_skin = _patch_result(base_mat, {"tex": load(own_path), "rect": Rect2(0.0, 0.0, 1.0, 1.0)})
	var body_mesh := _cylinder_mesh(cyl_skin["rect"])
	body_mesh.surface_set_material(0, cyl_skin["mat"])
	var body := _mesh_node("CylinderMesh", body_mesh, null, _rev_cyl)
	if cyl_skin.has("pieced"):
		body.set_meta("no_layer", true)                        ## (its own texture: the atlas's rust and polish layers don't map onto it; polishing lifts its tarnish instead)
	var holes := _mat(Color(0.05, 0.04, 0.035), 0.9)
	for end: float in [-1.0, 1.0]:                             ## the six chambers, bored through from both ends
		for k in 6:
			var a := TAU * float(k) / 6.0
			_mesh_node("Chamber", _cyl(REV_CYL_R * 0.27, 0.004, 10), holes, _rev_cyl,
				Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(end * ((REV_CYL_X.y - REV_CYL_X.x) * 0.5 + 0.0002), sin(a) * REV_CYL_R * 0.62, cos(a) * REV_CYL_R * 0.62)))
	_collide("cylinder", body)
	(_shapes["cylinder"][0] as CollisionShape3D).set_meta("living_part", "cylinder")
	_rev_hammer = make.call("Hammer", REV_HAMMER, func(u: Vector3) -> bool:
		return u.x > 0.245 and u.x < 0.43 and u.z > -0.23 and u.z < -0.13)
	_rev_trigger = make.call("Trigger", REV_TRIGGER, func(u: Vector3) -> bool:
		return u.x > 0.122 and u.x < 0.192 and u.z > 0.0 and u.z < 0.068)
	if _rev_cyl != null:                                       ## what lies behind it: the bolt window's dark, the base pin it turns on and its ratchet star
		var dark := _mat(Color(0.04, 0.035, 0.03), 0.9)
		var win := _mesh_node("Window", _box(REV_CYL_X.y - REV_CYL_X.x, REV_CUT_R * 1.2, REV_CUT_R * 1.2), dark, mi,
			Transform3D(Basis(), Vector3((REV_CYL_X.x + REV_CYL_X.y) * 0.5, REV_CYL.y, REV_CYL.z)))
		win.set_meta("no_dirt", true)
		var pin := _mesh_node("BasePin", _skinned(_cyl(0.008, REV_CYL_X.y - REV_CYL_X.x + 0.04, 8), skin), null, mi,
			Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(REV_CYL.x, REV_CYL.y, REV_CYL.z)))
		pin.set_meta("no_dirt", true)
		pin.set_meta("no_layer", skin.has("pieced"))
		var star := _mesh_node("Ratchet", _skinned(gear_mesh(0.03, 6, 0.012), skin), null, _rev_cyl, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3((REV_CYL_X.y - REV_CYL_X.x) * 0.5 + 0.002, 0.0, 0.0)))
		star.set_meta("no_dirt", true)
		star.set_meta("no_layer", skin.has("pieced"))
		targets["cylinder"] = [mi, REV_CYL + Vector3(0, 0.06, 0), 0.06]

static var _patches := {}                  ## (texture path -> its plain-metal patch, and for some atlases a patchwork texture: made once)
const PATCHWORK := ["silver_presentation", "ranchers_companion", "western_replica"]   ## (atlases with no big enough bare window: the cylinder gets a texture pieced from their clean metal)
var _cyl_mats: Array = []                  ## the cylinder's own materials: tarnish lifts from them as the metal is polished

## The surface material and a patch of its texture (a Rect2 in UV space) for the new cylinder: the plainest bare-metal window of this variant's own atlas,
## as near the colour of the frame's flanks beside the cylinder as can be found, so there is no lettering, wood or rust in it, and its size
## follows the model's own pixel density. (The cylinder's UVs run twice round it, mirrored, so the window is not stretched.)
func _skin_patch(cut: Mesh, body: Mesh) -> Dictionary:
	var mat: Material = cut.surface_get_material(0) if cut != null else null
	if mat == null:
		mat = _mat(Color(0.5, 0.47, 0.44), 0.55, 0.6)
	var tex: Texture2D = (mat as StandardMaterial3D).albedo_texture if mat is StandardMaterial3D else null
	var key := tex.resource_path if tex != null else ""
	if key != "" and _patches.has(key):
		return _patch_result(mat, _patches[key])
	var img: Image = tex.get_image() if tex != null else null
	var us: Array = []                                         ## the frame's flat flank faces beside the cylinder: where plain metal is known to be
	var vs: Array = []
	var density: Array = []
	for si in body.get_surface_count():
		var a := body.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var t: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		for k in range(0, idx.size() - 2, 3):
			var cross := (v[idx[k + 1]] - v[idx[k]]).cross(v[idx[k + 2]] - v[idx[k]])
			var area := cross.length() * 0.5
			var cen := (v[idx[k]] + v[idx[k + 1]] + v[idx[k + 2]]) / 3.0
			if area < 0.00002 or area > 0.002 or absf(cross.normalized().y) < 0.8 or absf(cen.y) < 0.03:
				continue
			if cen.x < REV_CYL_X.x - 0.02 or cen.x > REV_CYL_X.y + 0.02 or absf(cen.z - REV_CYL.z) > REV_CYL_R:
				continue
			var area_uv := absf((t[idx[k + 1]] - t[idx[k]]).cross(t[idx[k + 2]] - t[idx[k]])) * 0.5
			if area_uv > 0.0:
				density.append(sqrt(area_uv / area))
			us.append((t[idx[k]].x + t[idx[k + 1]].x + t[idx[k + 2]].x) / 3.0)
			vs.append((t[idx[k]].y + t[idx[k + 1]].y + t[idx[k + 2]].y) / 3.0)
	density.sort()
	var per_unit := float(density[density.size() / 2]) if density.size() > 3 else 1.0
	var half := (REV_CYL_X.y - REV_CYL_X.x) * 0.5
	var size := Vector2(clampf(TAU * REV_CYL_R * 0.5 * per_unit, 0.06, 0.3), clampf(half * 2.0 * per_unit, 0.06, 0.3))
	var rect := Rect2(0.4, 0.4, size.x, size.y)
	var pieced: ImageTexture = null
	if img != null and img.get_width() > 8:
		if img.is_compressed():
			img.decompress()
		var w := img.get_width()
		var h := img.get_height()
		var mean_lum := 0.4
		var ref := Color(0.5, 0.5, 0.5)                          ## the flanks' own metal: the middle colour of the texels under their triangles
		if us.size() > 3:
			var rs: Array = []
			var gs: Array = []
			var bs: Array = []
			for k in us.size():
				var c := img.get_pixel(clampi(int(float(us[k]) * w), 0, w - 1), clampi(int(float(vs[k]) * h), 0, h - 1))
				rs.append(c.r)
				gs.append(c.g)
				bs.append(c.b)
			var tot := 0.0
			for k in rs.size():
				tot += Color(float(rs[k]), float(gs[k]), float(bs[k])).get_luminance()
			mean_lum = tot / float(rs.size())
			rs.sort()
			gs.sort()
			bs.sort()
			ref = Color(float(rs[int(rs.size() * 0.65)]), float(gs[int(gs.size() * 0.65)]), float(bs[int(bs.size() * 0.65)]))
		var full := size
		var best := INF
		for shrink: float in [1.0, 0.7, 0.5, 0.35]:             ## (a smaller window if no big enough stretch of bare metal exists: a little more stretch beats lettering or wood)
			size = full * shrink
			var step := 0.02
			var nx := int((1.0 - size.x) / step)
			var ny := int((1.0 - size.y) / step)
			best = INF
			for gx in nx + 1:
				for gy in ny + 1:
					var o := Vector2(float(gx) * step, float(gy) * step)
					var score := 0.0
					var worst := 0.0
					for sx in 16:
						for sy in 16:
							var c := img.get_pixel(int((o.x + size.x * (float(sx) + 0.5) / 16.0) * w), int((o.y + size.y * (float(sy) + 0.5) / 16.0) * h))
							var d := absf(c.r - ref.r) + absf(c.g - ref.g) + absf(c.b - ref.b)
							score += d
							worst = maxf(worst, d)
					score = score / 256.0 + worst * 0.7          ## (near the metal's colour throughout, with no lettering or wood anywhere in it)
					if score < best:
						best = score
						rect = Rect2(o, size)
			if best < 0.32:
				break
		for name: String in PATCHWORK:
			if key.contains(name):
				pieced = _patchwork(img, ref, per_unit, key, mean_lum)
	var found := {"rect": rect, "tex": pieced}
	if key != "":
		_patches[key] = found
	return _patch_result(mat, found)

## The skin for one piece: its own copy of the material when the texture was pieced (so polishing it never touches another piece's).
func _patch_result(mat: Material, found: Dictionary) -> Dictionary:
	var tex: Texture2D = found["tex"]
	if tex == null or not mat is StandardMaterial3D:
		return {"mat": mat, "rect": found["rect"]}
	var own := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
	own.albedo_texture = tex
	own.uv1_scale = Vector3.ONE
	own.uv1_offset = Vector3.ZERO
	own.normal_texture = null
	own.roughness_texture = null
	own.metallic_texture = null
	own.ao_texture = null
	own.next_pass = null
	_cyl_mats.append(own)
	return {"mat": own, "rect": Rect2(0.0, 0.0, 1.0, 1.0), "pieced": true}

## A texture for the cylinder pieced from the atlas's own plain metal: small tiles with no lettering, wood or long scratches, in the colour
## of the frame's flanks, laid overlapping with soft edges at the atlas's own pixel density.
func _patchwork(img: Image, ref: Color, per_unit: float, key: String, mean_lum: float) -> ImageTexture:
	var w := img.get_width()
	var h := img.get_height()
	var tile := 28
	var cands: Array = []
	for gx in range(0, w - tile, 20):
		for gy in range(0, h - tile, 20):
			var score := 0.0
			var worst := 0.0
			var edge := 0.0
			for sx in 10:
				for sy in 10:
					var c := img.get_pixel(gx + sx * 2, gy + sy * 2)
					var d := absf(c.r - ref.r) + absf(c.g - ref.g) + absf(c.b - ref.b)
					score += d
					worst = maxf(worst, d)
					var c2 := img.get_pixel(gx + sx * 2 + 1, gy + sy * 2)
					edge += absf(c.get_luminance() - c2.get_luminance())
			cands.append([score / 100.0 + worst * 0.5 + edge / 100.0 * 3.0, gx, gy])
	cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var pick: Array = []
	for c: Array in cands:
		var apart := true
		for q: Array in pick:
			if absf(float(c[1]) - float(q[1])) < tile * 0.75 and absf(float(c[2]) - float(q[2])) < tile * 0.75:
				apart = false
				break
		if apart:
			pick.append(c)
		if pick.size() >= 16:
			break
	var px := per_unit * float(w)                               ## texels per model unit
	var ow := clampi(int(TAU * REV_CYL_R * 0.5 * px * 5.0), 256, 960)
	var oh := clampi(int((REV_CYL_X.y - REV_CYL_X.x) * px * 5.0), 128, 480)
	var out := Image.create(ow, oh, false, Image.FORMAT_RGBA8)
	out.fill(ref)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	for ty in range(-6, oh, 20):
		for tx in range(-6, ow, 20):
			var src: Array = pick[rng.randi() % pick.size()]
			var flip := rng.randf() < 0.5
			for yy in tile:
				for xx in tile:
					var ox := tx + xx
					var oy := ty + yy
					if ox < 0 or oy < 0 or ox >= ow or oy >= oh:
						continue
					var f := minf(minf(float(xx), float(tile - 1 - xx)), minf(float(yy), float(tile - 1 - yy))) / 7.0
					var col := img.get_pixel(int(src[1]) + (tile - 1 - xx if flip else xx), int(src[2]) + yy)
					out.set_pixel(ox, oy, out.get_pixel(ox, oy).lerp(col, clampf(f, 0.0, 1.0)))
	var lum := 0.0                                              ## (as light overall as the frame's own flanks are)
	for y in range(0, oh, 3):
		for x in range(0, ow, 3):
			lum += out.get_pixel(x, y).get_luminance()
	lum /= float(((oh + 2) / 3) * ((ow + 2) / 3))
	var lift := 1.4 if key.contains("ranchers_companion") else 1.0   ## (its frame reads lighter than its texels' average: its pale scratches and patches catch the light)
	var k := clampf(mean_lum * lift / maxf(lum, 0.01), 0.85, 2.2)
	if absf(k - 1.0) > 0.03:
		for y in oh:
			for x in ow:
				var c := out.get_pixel(x, y)
				out.set_pixel(x, y, Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0)))
	return ImageTexture.create_from_image(out)

## `m` as an ArrayMesh that wears the skin: every vertex at the middle of its texture patch, so it takes the metal's colour and wear.
func _skinned(m: Mesh, skin: Dictionary) -> ArrayMesh:
	var out := ArrayMesh.new()
	var rect: Rect2 = skin["rect"]
	for si in m.get_surface_count():
		var a := m.surface_get_arrays(si)
		var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var uv := PackedVector2Array()
		uv.resize(n)
		uv.fill(rect.get_center())
		a[Mesh.ARRAY_TEX_UV] = uv
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(si, skin["mat"])
	return out

## The cylinder: a round drum along x with six flutes between the chambers and a step at each end, its UVs laid on `patch` (round it, along it).
func _cylinder_mesh(patch: Rect2) -> ArrayMesh:
	var half := (REV_CYL_X.y - REV_CYL_X.x) * 0.5
	var R := REV_CYL_R
	var rings: Array = [[-half, 0.84], [-half * 0.96, 0.96], [-half * 0.88, 0.96], [-half * 0.82, 1.0], [half * 0.82, 1.0], [half * 0.88, 0.96], [half * 0.96, 0.96], [half, 0.84]]   ## (x, radius scale): turned shoulders at each end
	var n := 36
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(x: float, rad: float, flute: float, i: int) -> Vector3:
		var a := TAU * float(i) / float(n)
		var d := absf(fposmod(a - TAU / 12.0, TAU / 6.0) - TAU / 12.0)   ## angle from the middle of a flute (between two chambers)
		var dip := 1.0 - flute * exp(-pow(d / 0.2, 2.0))
		return Vector3(x, sin(a) * rad * dip, cos(a) * rad * dip)
	var uv_at := func(x: float, i: int) -> Vector2:
		var around := absf(fposmod(float(i) * 2.0 / float(n), 2.0) - 1.0) if i < n else 1.0     ## (twice round, mirrored: no seam, and no stretch)
		around = 1.0 - absf(fposmod(float(i) * 2.0 / float(n), 2.0) - 1.0) if i < n else 0.0
		return Vector2(patch.position.x + patch.size.x * around, patch.position.y + patch.size.y * (x + half) / (2.0 * half))
	var prev: Array = []
	var prev_x := 0.0
	for r: Array in rings:
		var x := float(r[0])
		var fl := 0.0 if absf(x) > half * 0.83 else 0.12
		var cur: Array = []
		for i in n + 1:
			cur.append(pt.call(x, float(r[1]) * R, fl, i % n))
		if not prev.is_empty():
			for i in n:
				for q: Array in [[prev, prev_x, i], [cur, x, i + 1], [cur, x, i], [prev, prev_x, i], [prev, prev_x, i + 1], [cur, x, i + 1]]:
					st.set_uv(uv_at.call(q[1], q[2]))
					st.add_vertex((q[0] as Array)[q[2]])
		prev = cur
		prev_x = x
	for sgn: float in [-1.0, 1.0]:                             ## the two flat ends
		var edge: Array = []
		for i in n + 1:
			edge.append(pt.call(sgn * half, R * 0.84, 0.0, i % n))
		for i in n:
			var tri: Array = [Vector3(sgn * half, 0, 0), edge[i], edge[i + 1]] if sgn > 0.0 else [Vector3(sgn * half, 0, 0), edge[i + 1], edge[i]]
			for v: Vector3 in tri:
				st.set_uv(patch.get_center() + Vector2(v.y, v.z) * patch.size.x * 0.4)
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

## True for a piece with moving works (the revolver): what a right-click on a part does.
func has_fidget() -> bool:
	return _rev_cyl != null

## What the pointer says over a part: "" if it is not one of the works.
func fidget_label(part: String) -> String:
	match part:
		"cylinder":
			return "Turn the cylinder"
		"trigger":
			return "Pull the trigger"
		"hammer":
			return "Release the hammer" if _rev_cocked else "Cock the hammer"
	return ""

func _cylinder_free() -> bool:
	return not ("stuck" in (item.get("faults", []) as Array)) or Mechanism.done(item, "cyl_on")

func _trigger_free() -> bool:
	return not ("stiff" in (item.get("faults", []) as Array)) or Mechanism.done(item, "trig_oil")

## The player works a part by hand. The cylinder is turned a chamber; the trigger drawn: the hammer goes back and falls and the cylinder
## comes round one chamber; the hammer cocked or let down by hand, the cylinder coming round as it is cocked. Seized: it only shudders.
func fidget(part: String) -> void:
	if _rev_cyl == null or (Mechanism.done(item, "cyl_off") and not Mechanism.done(item, "cyl_on")):
		return                                                 ## (the cylinder is out of the frame: nothing to work)
	match part:
		"cylinder":
			_advance()
		"trigger":
			if _rev_pull_t >= 0.0:
				return                                         ## (still being drawn)
			_rev_pull_t = 0.0
			_rev_fired = false
			_rev_ticks = 0
			_rev_drop = _rev_cocked
			if not _trigger_free():
				Sound.play("mech_creak", -8.0, 1.0)            ## (gummed: slow, and it gives only part of its travel)
			if _rev_cocked:
				_rev_cocked = false                            ## (already cocked: the trigger only lets it fall)
			else:
				_advance(true)                                 ## (not cocked: drawn right through, it cocks, turns the cylinder and drops the hammer)
		"hammer":
			if _rev_pull_t >= 0.0:
				return
			if _rev_cocked:
				_rev_cocked = false                            ## (eased down: it falls and lands with a click, frame by frame below)
			else:
				_rev_cocked = true
				_advance(true)                                 ## (the cylinder comes round as the hammer goes back, each click a tooth of the ratchet)

## The cylinder spun by hand, as in the westerns: dragged round with the pointer (`d` radians), a click at each chamber it passes; let go, it
## spins on and slows to the nearest chamber. Seized, it will only rock a little and creak.
func spin_by(d: float) -> void:
	if _rev_cyl == null or (Mechanism.done(item, "cyl_off") and not Mechanism.done(item, "cyl_on")):
		return
	_rev_held = true
	if not _cylinder_free():
		_rev_jig = 0.3
		_rev_angle = clampf(_rev_angle + d * 0.15, _rev_want - 0.12, _rev_want + 0.12)
		return
	var before := floorf(_rev_angle / (TAU / 6.0))
	_rev_angle += d
	_rev_vel = lerpf(_rev_vel, d / maxf(get_process_delta_time(), 0.004), 0.5)
	_rev_want = _rev_angle
	if floorf(_rev_angle / (TAU / 6.0)) != before:
		Sound.play("mech_ratchet", -12.0, 1.5)

## The pointer let go of the cylinder: whatever speed it was given carries it on.
func spin_end() -> void:
	_rev_held = false
	_rev_vel = clampf(_rev_vel, -40.0, 40.0)

func _advance(quiet := false) -> void:
	if _cylinder_free():
		_rev_want += TAU / 6.0
		if not quiet:
			Sound.play("mech_ratchet", -10.0, 1.4)
	else:
		_rev_jig = 0.3                                         ## seized: it shudders and creaks, and goes nowhere
		Sound.play("mech_creak", -8.0, 0.9)

func _revolver_frame(delta: float) -> void:
	if _rev_cyl == null:
		return
	var s := Mechanism.next_step(item)
	var id := String(s.get("id", ""))
	var out := 0.0                                             ## the cylinder slid out of the frame, up and out to the side of the frame, clear of the bay
	if id == "cyl_off":
		out = _fraction("cyl_off")
	elif id == "cyl_on":
		out = 1.0 - _fraction("cyl_on")
	elif Mechanism.done(item, "cyl_off") and not Mechanism.done(item, "cyl_on"):
		out = 1.0
	_rev_cyl.position = REV_CYL + Vector3(0.0, 0.12, 0.23) * (out * out * (3.0 - 2.0 * out))
	if _rev_held:
		pass                                                   ## (in the hand: spin_by moves it)
	elif absf(_rev_vel) > 1.2 and _cylinder_free():            ## spinning on by itself, slowing as it goes
		var before := floorf(_rev_angle / (TAU / 6.0))
		_rev_angle += _rev_vel * delta
		_rev_vel *= pow(0.2, delta)
		if floorf(_rev_angle / (TAU / 6.0)) != before:
			Sound.play("mech_ratchet", -14.0, 1.5)
		_rev_want = _rev_angle
	else:
		if _rev_vel != 0.0:
			_rev_vel = 0.0
			_rev_cv = 0.0
			_rev_want = roundf(_rev_angle / (TAU / 6.0)) * (TAU / 6.0)         ## (it comes to rest in a chamber)
		if not _cylinder_free():
			_rev_angle = move_toward(_rev_angle, _rev_want, delta * 11.0)
		else:                                                  ## a spring, a little under-damped: it rolls round, overshoots a hair and drops into its notch
			var before_tick := floorf(_rev_angle / (TAU / 6.0))
			_rev_cv += ((_rev_want - _rev_angle) * 360.0 - _rev_cv * 24.0) * delta
			_rev_angle += _rev_cv * delta
			var err := _rev_want - _rev_angle
			if floorf(_rev_angle / (TAU / 6.0)) != before_tick and absf(_rev_cv) > 1.5:
				Sound.play("mech_ratchet", -15.0, 1.7)
			if err * _rev_err < 0.0 and absf(_rev_cv) > 0.8:
				Sound.play("click", -13.0, 1.9)                ## (the bolt drops in)
			_rev_err = err
	var jig := 0.0
	if _rev_jig > 0.0:
		_rev_jig = maxf(0.0, _rev_jig - delta)
		jig = sin(_rev_jig * 70.0) * 0.07 * (_rev_jig / 0.3)
	_rev_cyl.rotation = Vector3(_rev_angle + jig, 0.0, 0.0)
	var drag := 1.0 if _trigger_free() else 0.45                ## a gummed trigger is slow and gives only part of its travel
	var cock := 0.55
	var h := _ham
	if _rev_pull_t >= 0.0:                                     ## the trigger drawn: back (the hammer rising, the ratchet ticking), the hammer let go, the trigger snapping home
		_rev_pull_t += delta * (1.0 if _trigger_free() else 0.5)
		var t := clampf(_rev_pull_t / 0.55, 0.0, 1.0)
		var back := 0.45 if _rev_drop else 0.6
		var go := back + 0.04
		var draw := smoothstep(0.0, back, t)
		var snap := 1.0 - pow(1.0 - clampf((t - go) / 0.2, 0.0, 1.0), 2.0)
		_rev_pull = draw * (1.0 - snap) * drag
		var up := 1.0 if _rev_drop else draw
		var fall := clampf((t - go) / 0.07, 0.0, 1.0)
		h = cock * drag * up * (1.0 - fall * fall)
		if not _rev_drop:
			for i in 3:
				if _rev_ticks == i and h > cock * drag * (0.25 + 0.25 * float(i)):
					_rev_ticks += 1
					Sound.play("mech_ratchet", -13.0, 1.5 + 0.15 * float(i))
		if t >= go and not _rev_fired:
			_rev_fired = true
			_ham_t = 0.0
			if drag >= 1.0:
				Sound.play("click", -4.0, 1.15)
				_rev_jig = 0.1
		if t >= 1.0:
			_rev_pull_t = -1.0
			_rev_pull = 0.0
			h = 0.0
		_ham = h
	else:                                                      ## by hand: the hammer rises tooth by tooth, or falls and lands
		var target := cock if _rev_cocked else 0.0
		if _ham < target - 0.001:
			var before := _ham
			_ham = minf(target, _ham + delta * 1.9)
			for th: float in [0.14, 0.30, 0.46, 0.55]:
				if before < th and _ham >= th:
					Sound.play("mech_ratchet", -12.0, 1.4 + th)
		elif _ham > target + 0.001:
			_ham = maxf(target, _ham - delta * 9.0)
			if _ham <= 0.001:
				_ham_t = 0.0
				Sound.play("click", -5.0, 1.15)
				_rev_jig = 0.08
		h = _ham
		_rev_pull = 0.0
	_ham_t += delta
	var rebound := 0.045 * exp(-_ham_t * 16.0) * sin(_ham_t * 55.0) if _ham_t < 0.5 and h < 0.05 else 0.0     ## (a little bounce as it lands)
	if _rev_trigger != null:
		_rev_trigger.rotation = Vector3(0.0, _rev_pull * 0.5, 0.0)
	if _rev_hammer != null:
		_rev_hammer.rotation = Vector3(0.0, -(h + maxf(rebound, 0.0)), 0.0)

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
		old.transform = _cap_travel(_worn_seat[f], 1.0 - out, 0, old) if f == "cap" else _away(f, _worn_seat[f], out)
		_present("new_" + f, good, on or (off and in_ > 0.0))
		if f == "cap" and _neck != null:
			_neck.visible = (off or out > 0.0) and not on
		good.transform = _seat[f] if on else (_cap_travel(_seat[f], in_, 1, good) if f == "cap" else _away(f, _seat[f], 1.0 - in_))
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
	var move: Vector3 = {"cap": Vector3(0, 0.28, 0), "stud": Vector3(0, -0.14, 0), "strap": Vector3(-0.14, 0.03, 0), "pin": Vector3(0, -0.13, 0),
		"stone": Vector3(0, 0.15, 0)}[f]
	var t := seat
	t.origin += move * k
	if f in ["cap", "stud"]:                                   ## turned out, turned in
		var c: Vector3 = (_new[f] as MeshInstance3D).mesh.get_aabb().get_center()
		var spin := Basis(Vector3.UP, k * TAU * 1.5)
		t = t * Transform3D(spin, c - spin * c)
	return t

## A cap's journey between its seat and its square in the parts tray, `e` 0 (lying in the tray) .. 1 (seated): across and up in one short arc, then turned down
## into its thread (a three-quarter turn, easing in). Run backwards it is the way off. It starts and ends exactly where the tray's copy lies, so nothing pops.
func _cap_travel(seat: Transform3D, e: float, cell: int, part: MeshInstance3D) -> Transform3D:
	if e >= 1.0:
		return seat
	var c := part.mesh.get_aabb().get_center()
	var lift := func(h: float, spin: float) -> Transform3D:
		var t := seat
		t.origin += Vector3(0.0, h, 0.0)
		var sp := Basis(Vector3.UP, spin)
		return t * Transform3D(sp, c - sp * c)
	var turn := TAU * 0.75
	var parent := part.get_parent() as Node3D
	if e >= 0.5 or not on_bench or parent == null or not parent.is_inside_tree():
		var v := smoothstep(0.0, 1.0, clampf((e - 0.5) * 2.0, 0.0, 1.0))
		return lift.call(0.28 * (1.0 - v), turn * (1.0 - v))
	var size := _model.scale.x * bench_size
	var cc: Vector2 = Shop.TRAY_CELLS[cell]
	var at := Shop.WORK_TRAY + Vector3(cc.x, 0.034, cc.y)
	var tray := parent.global_transform.affine_inverse() * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at - c * size)
	var u := smoothstep(0.0, 1.0, e * 2.0)
	var t := tray.interpolate_with(lift.call(0.28, turn) as Transform3D, u)
	t.origin.y += sin(u * PI) * 0.05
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
				if v[i].z < -BEND_FROM - 0.001 and absf(v[i].x) < 0.2:    ## (the crease line itself stays)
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

## The new stitches appearing along the seam as the needle (the real tool, in the player's hand) works along it. Nothing else is drawn
## over the real tools: the needle and the pliers on the bench are the ones that do the work.
func _held() -> void:
	if _new_stitches.is_empty():
		return
	var s := Mechanism.next_step(item)
	var id := String(s.get("id", "")) if on_bench and not locked else ""
	var k := 1.0 if Mechanism.done(item, "stitch") else (_fraction("stitch") if id == "stitch" else 0.0)
	for i in _new_stitches.size():
		(_new_stitches[i] as Node3D).visible = (float(i) + 0.5) / float(_new_stitches.size()) <= k

func _process(delta: float) -> void:
	super(delta)
	if root == null or not is_instance_valid(root) or not root.is_inside_tree():
		return
	_visuals()
	_held()
	_revolver_frame(delta)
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
				c["text"] = FrontierText.fault(String(t["fault"]), "after_repair")
	match String(s["id"]):
		"stud_off", "cap_off", "pin_off", "strap_off":
			Sound.play("mech_pop", -14.0, 0.75)
		"stud_on", "cap_on", "pin_on", "stone":
			Sound.play("click", -10.0, 0.85)
		"straighten":
			Sound.play("mech_creak", -14.0, 0.9)
		"cyl_on", "trig_oil":
			Sound.play("mech_ratchet", -10.0, 1.1)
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
